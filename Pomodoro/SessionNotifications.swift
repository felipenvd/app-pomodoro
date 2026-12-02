import Foundation
import UserNotifications

@MainActor
final class SessionNotifications: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private var schedules: [UUID: Task<Void, Never>] = [:]

    override init() {
        super.init()
        center.delegate = self
    }

    func schedule(_ running: PomodoroSession.Running, phase: Phase, withSound: Bool) {
        let id = running.notificationID

        schedules[id] = Task {
            defer { schedules[id] = nil }

            do {
                let settings = await center.notificationSettings()
                guard !Task.isCancelled, running.end > .now else { return }

                if settings.authorizationStatus == .notDetermined {
                    let granted = try await center.requestAuthorization(options: [.alert, .sound])
                    guard granted else { return }
                } else {
                    guard settings.authorizationStatus == .authorized else { return }
                }

                let seconds = running.end.timeIntervalSinceNow
                guard !Task.isCancelled, seconds > 0 else { return }

                let content = UNMutableNotificationContent()
                content.title = phase == .focus ? "Foco concluído" : "\(phase.title) concluída"
                content.body = phase.completionMessage
                content.sound = withSound ? .default : nil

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
        [.banner, .list, .sound]
    }
}
