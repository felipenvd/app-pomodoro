import SwiftUI

struct SettingsView: View {
    @Bindable var timer: PomodoroTimer

    var body: some View {
        Form {
            Section("Durações") {
                ForEach(Phase.allCases) { phase in
                    durationRow(for: phase)
                }
            }

            Section("Avisos") {
                Toggle("Notificar ao fim da fase", isOn: $timer.preferences.notificationsEnabled)
                Toggle("Tocar som", isOn: $timer.preferences.soundEnabled)
                    .disabled(!timer.preferences.notificationsEnabled)

                Button("Ouvir som", systemImage: "speaker.wave.2", action: timer.previewCompletionSound)
            }
        }
        .formStyle(.grouped)
        .frame(width: 372)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func durationRow(for phase: Phase) -> some View {
        let minutes = Binding(
            get: { timer.preferences[phase] },
            set: { timer.preferences[phase] = $0 }
        )

        return LabeledContent(phase.title) {
            HStack(spacing: 6) {
                TextField(phase.title, value: minutes, format: .number.grouping(.never))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 44)
                    .accessibilityLabel("Minutos de \(phase.title.lowercased())")

                Text("min")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                Stepper(phase.title, value: minutes, in: PomodoroPreferences.allowedMinutes)
                    .labelsHidden()
            }
        }
    }
}
