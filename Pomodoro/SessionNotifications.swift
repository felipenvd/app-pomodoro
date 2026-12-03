import AppKit
import Foundation
import UserNotifications

@MainActor
final class SessionNotifications: NSObject, UNUserNotificationCenterDelegate {
    private static let soundFileName = "PomodoroComplete.wav"

    private let center = UNUserNotificationCenter.current()
    private var schedules: [UUID: Task<Void, Never>] = [:]
    private var authorizationRequest: Task<Bool, Error>?
    private lazy var completionSound = Bundle.main.url(forResource: Self.soundFileName, withExtension: nil)
        .flatMap { NSSound(contentsOf: $0, byReference: false) }

    override init() {
        super.init()
        center.delegate = self
    }

    func requestPermissionAfterMigration() {
        Task {
            do {
                let settings = await center.notificationSettings()
                _ = try await authorizeIfNeeded(settings.authorizationStatus)
            } catch {
                NSLog("Pomodoro: não foi possível pedir permissão para avisos: %@", error.localizedDescription)
            }
        }
    }

    private func authorizeIfNeeded(_ status: UNAuthorizationStatus) async throws -> Bool {
        guard status == .notDetermined else { return status == .authorized }
        if let authorizationRequest { return try await authorizationRequest.value }

        let request = Task { try await center.requestAuthorization(options: [.alert, .sound]) }
        authorizationRequest = request
        defer { authorizationRequest = nil }
        return try await request.value
    }

    func previewSound() {
        completionSound?.stop()
        completionSound?.play()
    }

    func schedule(_ running: PomodoroSession.Running, phase: Phase, withSound: Bool) {
        let id = running.notificationID

        schedules[id] = Task {
            defer { schedules[id] = nil }

            do {
                let settings = await center.notificationSettings()
                guard !Task.isCancelled, running.end > .now else { return }

                guard try await authorizeIfNeeded(settings.authorizationStatus) else { return }

                let seconds = running.end.timeIntervalSinceNow
                guard !Task.isCancelled, seconds > 0 else { return }

                let content = UNMutableNotificationContent()
                content.title = phase.completionTitle
                content.body = phase.completionMessage
                if withSound {
                    content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: Self.soundFileName))
                }

                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
                let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
                try await center.add(request)

                if Task.isCancelled {
                    center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
                    center.removeDeliveredNotifications(withIdentifiers: [id.uuidString])
                }
            } catch {
                NSLog("Pomodoro: não foi possível agendar o aviso: %@", error.localizedDescription)
            }
        }
    }

    func cancel(_ id: UUID) {
        schedules[id]?.cancel()
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
        center.removeDeliveredNotifications(withIdentifiers: [id.uuidString])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        let visual: UNNotificationPresentationOptions = [.banner, .list]
        return notification.request.content.sound == nil ? visual : visual.union(.sound)
    }
}
