import Foundation

enum Phase: String, CaseIterable, Codable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: Self { self }

    var title: String {
        switch self {
        case .focus: "Foco"
        case .shortBreak: "Pausa curta"
        case .longBreak: "Pausa longa"
        }
    }

    var symbol: String {
        self == .focus ? "timer" : "cup.and.saucer"
    }

    var startTitle: String {
        self == .focus ? "Iniciar foco" : "Iniciar pausa"
    }

    var completionTitle: String {
        self == .focus ? "Foco concluído" : "Pausa concluída"
    }

    var completionMessage: String {
        self == .focus ? "Hora de fazer uma pausa." : "Mais uma sessão de foco quando você quiser."
    }
}

struct PomodoroPreferences: Codable, Equatable {
    static let allowedMinutes = 1...120

    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var notificationsEnabled = true
    var soundEnabled = true

    subscript(phase: Phase) -> Int {
        get {
            switch phase {
            case .focus: focusMinutes
            case .shortBreak: shortBreakMinutes
            case .longBreak: longBreakMinutes
            }
        }
        set {
            let minutes = min(max(newValue, Self.allowedMinutes.lowerBound), Self.allowedMinutes.upperBound)
            switch phase {
            case .focus: focusMinutes = minutes
            case .shortBreak: shortBreakMinutes = minutes
            case .longBreak: longBreakMinutes = minutes
            }
        }
    }

    func duration(for phase: Phase) -> TimeInterval {
        TimeInterval(self[phase] * 60)
    }
}

struct PomodoroSession: Codable, Equatable {
    static let focusesPerCycle = 4

    struct Running: Codable, Equatable {
        let end: Date
        let duration: TimeInterval
        var notificationID = UUID()
    }

    enum Status: Codable, Equatable {
        case ready
        case running(Running)
        case paused(remaining: TimeInterval, duration: TimeInterval)
    }

    private(set) var phase: Phase = .focus
    private(set) var completedFocuses = 0
    private(set) var status: Status = .ready
    private(set) var completedPhase: Phase?

    var running: Running? {
        guard case let .running(running) = status else { return nil }
        return running
    }

    var cyclePosition: Int {
        phase == .focus ? completedFocuses + 1 : completedFocuses
    }

    func remaining(at now: Date, preferences: PomodoroPreferences) -> TimeInterval {
        switch status {
        case .ready: preferences.duration(for: phase)
        case let .running(running): min(running.duration, max(0, running.end.timeIntervalSince(now)))
        case let .paused(remaining, _): remaining
        }
    }

    func duration(preferences: PomodoroPreferences) -> TimeInterval {
        switch status {
        case .ready: preferences.duration(for: phase)
        case let .running(running): running.duration
        case let .paused(_, duration): duration
        }
    }

    mutating func start(at now: Date, preferences: PomodoroPreferences) {
        guard running == nil else { return }
        let end = now.addingTimeInterval(remaining(at: now, preferences: preferences))
        status = .running(Running(end: end, duration: duration(preferences: preferences)))
        completedPhase = nil
    }

    mutating func pause(at now: Date) {
        guard let running, now < running.end else { return }
        let remaining = min(running.duration, running.end.timeIntervalSince(now))
        status = .paused(remaining: remaining, duration: running.duration)
    }

    mutating func restart() {
        status = .ready
    }

    mutating func renewNotificationID() {
        guard var running else { return }
        running.notificationID = UUID()
        status = .running(running)
    }

    @discardableResult
    mutating func finishIfDue(at now: Date) -> Bool {
        guard let running, now >= running.end else { return false }

        completedPhase = phase
        switch phase {
        case .focus:
            completedFocuses += 1
            phase = completedFocuses == Self.focusesPerCycle ? .longBreak : .shortBreak
        case .shortBreak:
            phase = .focus
        case .longBreak:
            completedFocuses = 0
            phase = .focus
        }

        status = .ready
        return true
    }
}
