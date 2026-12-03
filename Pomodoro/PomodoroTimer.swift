import AppKit
import Combine
import Foundation
import Observation

@MainActor
@Observable
final class PomodoroTimer {
    private static let sessionKey = "pomodoro.session"
    private static let preferencesKey = "pomodoro.preferences"
    private static let migrationKey = "pomodoro.migratedLegacyDefaults"

    private(set) var session: PomodoroSession
    private(set) var secondsRemaining = 0

    var preferences: PomodoroPreferences {
        didSet {
            save(preferences, key: Self.preferencesKey)
            updateDisplay(at: .now)

            guard oldValue.notificationsEnabled != preferences.notificationsEnabled ||
                    oldValue.soundEnabled != preferences.soundEnabled else { return }
            refresh()
            guard let running = session.running else { return }
            notifications.cancel(running.notificationID)
            session.renewNotificationID()
            saveSession()
            scheduleNotification()
        }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let notifications = SessionNotifications()
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var wakeObserver: AnyCancellable?

    init(defaults: UserDefaults = .standard, migratingFrom legacyDomain: String? = nil) {
        let migrated = legacyDomain.map { Self.migrateDefaults(from: $0, into: defaults) } ?? false
        self.defaults = defaults
        let decoder = JSONDecoder()
        session = defaults.data(forKey: Self.sessionKey)
            .flatMap { try? decoder.decode(PomodoroSession.self, from: $0) } ?? PomodoroSession()
        preferences = defaults.data(forKey: Self.preferencesKey)
            .flatMap { try? decoder.decode(PomodoroPreferences.self, from: $0) } ?? PomodoroPreferences()

        refresh()
        updateTicker()
        wakeObserver = NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in self?.refresh() }
            }

        if migrated && preferences.notificationsEnabled {
            notifications.requestPermissionAfterMigration()
        }
    }

    var timeText: String {
        String(format: "%02d:%02d", secondsRemaining / 60, secondsRemaining % 60)
    }

    var accessibleTime: String {
        Duration.seconds(secondsRemaining).formatted(.units(
            allowed: [.minutes, .seconds],
            width: .wide,
            zeroValueUnits: .hide,
            valueLength: nil,
            fractionalPart: .hide
        ).locale(Locale(identifier: "pt_BR")))
    }

    var progress: Double {
        guard session.status != .ready else { return 0 }
        return 1 - Double(secondsRemaining) / session.duration(preferences: preferences)
    }

    func performPrimaryAction() {
        let now = Date.now
        if refresh(at: now) { return }

        if let running = session.running {
            session.pause(at: now)
            notifications.cancel(running.notificationID)
        } else {
            session.start(at: now, preferences: preferences)
            scheduleNotification()
        }

        saveSession()
        updateDisplay(at: now)
        updateTicker()
    }

    func restart() {
        let now = Date.now
        if refresh(at: now) { return }
        if let running = session.running {
            notifications.cancel(running.notificationID)
        }
        session.restart()
        saveSession()
        updateDisplay(at: now)
        updateTicker()
    }

    func previewCompletionSound() {
        notifications.previewSound()
    }

    @discardableResult
    func refresh(at now: Date = .now) -> Bool {
        let finished = session.finishIfDue(at: now)
        if finished {
            saveSession()
            updateTicker()
        }
        updateDisplay(at: now)
        return finished
    }

    private func updateDisplay(at now: Date) {
        let seconds = Int(ceil(session.remaining(at: now, preferences: preferences)))
        if seconds != secondsRemaining {
            secondsRemaining = seconds
        }
    }

    private func updateTicker() {
        guard session.running != nil else {
            ticker?.invalidate()
            ticker = nil
            return
        }
        guard ticker == nil else { return }

        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refresh() }
        }
        timer.tolerance = 0.05
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func scheduleNotification() {
        guard preferences.notificationsEnabled, let running = session.running else { return }
        notifications.schedule(running, phase: session.phase, withSound: preferences.soundEnabled)
    }

    private static func migrateDefaults(from legacyDomain: String, into defaults: UserDefaults) -> Bool {
        guard !defaults.bool(forKey: migrationKey) else { return false }
        defer { defaults.set(true, forKey: migrationKey) }

        guard let legacy = defaults.persistentDomain(forName: legacyDomain) else { return false }
        var copied = false

        for key in [sessionKey, preferencesKey] where defaults.object(forKey: key) == nil {
            guard let data = legacy[key] as? Data else { continue }
            defaults.set(data, forKey: key)
            copied = true
        }

        return copied
    }

    private func saveSession() {
        save(session, key: Self.sessionKey)
    }

    private func save(_ value: some Encodable, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }
}
