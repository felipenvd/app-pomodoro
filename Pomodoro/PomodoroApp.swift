import SwiftUI

@main
struct PomodoroApp: App {
    @State private var timer = PomodoroTimer(migratingFrom: "local.pomodoro.menubar")

    var body: some Scene {
        MenuBarExtra {
            TimerPanel(timer: timer)
        } label: {
            if let completedPhase = timer.session.completedPhase {
                Label(completedPhase.completionTitle, systemImage: "checkmark")
                    .labelStyle(.iconOnly)
                    .accessibilityLabel(completedPhase.completionTitle)
            } else if timer.session.status == .ready {
                Label("Pomodoro", systemImage: "timer")
                    .labelStyle(.iconOnly)
            } else {
                Label {
                    Text(timer.timeText)
                        .monospacedDigit()
                } icon: {
                    Image(systemName: timer.session.running == nil ? "pause.circle" : "timer")
                }
                .labelStyle(.titleAndIcon)
                .accessibilityLabel("Pomodoro, \(timer.session.phase.title), \(timer.accessibleTime)")
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(timer: timer)
        }
    }
}
