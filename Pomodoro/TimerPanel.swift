import AppKit
import SwiftUI

struct TimerPanel: View {
    let timer: PomodoroTimer

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    private var palette: Palette {
        Palette(dark: colorScheme == .dark, increasedContrast: contrast == .increased)
    }

    private var primaryTitle: String {
        switch timer.session.status {
        case .ready: timer.session.phase.startTitle
        case .running: "Pausar"
        case .paused: "Continuar"
        }
    }

    private var primarySymbol: String {
        timer.session.running == nil ? "play.fill" : "pause.fill"
    }

    var body: some View {
        VStack(spacing: 0) {
            if let completedPhase = timer.session.completedPhase {
                Label(completedPhase.completionTitle, systemImage: "checkmark.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 10)
            }

            phaseHeader

            Text(timer.timeText)
                .font(.system(size: 66, weight: .light))
                .monospacedDigit()
                .tracking(-3)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
                .foregroundStyle(palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.top, 16)
                .padding(.bottom, 14)
                .accessibilityLabel("Tempo restante")
                .accessibilityValue(timer.accessibleTime)

            progressTrack
                .padding(.bottom, 22)

            Button(action: timer.performPrimaryAction) {
                Label(primaryTitle, systemImage: primarySymbol)
                    .font(.system(size: 13, weight: .semibold))
            }
            .buttonStyle(PrimaryButtonStyle(palette: palette))

            footer
                .padding(.top, 17)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 19)
        .frame(width: 302)
        .background(palette.paper)
        .onAppear { timer.refresh() }
    }

    private var phaseHeader: some View {
        HStack(spacing: 7) {
            Image(systemName: timer.session.phase.symbol)
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)

            Text(timer.session.phase.title)
                .foregroundStyle(palette.ink)

            if case .paused = timer.session.status {
                Text("Pausado")
                    .fontWeight(.medium)
                    .foregroundStyle(palette.muted)
            }

            Spacer(minLength: 10)

            Text("\(timer.session.cyclePosition) de \(PomodoroSession.focusesPerCycle)")
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(palette.muted)
                .accessibilityLabel("Sessão \(timer.session.cyclePosition) de \(PomodoroSession.focusesPerCycle)")
        }
        .font(.system(size: 13, weight: .semibold))
    }

    private var progressTrack: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.track)

                Capsule()
                    .fill(palette.accent)
                    .frame(width: geometry.size.width * timer.progress)
            }
        }
        .frame(height: 3)
        .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack(spacing: 13) {
            SettingsLink {
                Label("Ajustes", systemImage: "gearshape")
            }

            Spacer(minLength: 3)

            Button(action: timer.restart) {
                Label("Reiniciar", systemImage: "arrow.counterclockwise")
            }
            .disabled(timer.session.status == .ready)
            .opacity(timer.session.status == .ready ? 0.55 : 1)

            Menu {
                Button("Encerrar Pomodoro", systemImage: "power") {
                    NSApp.terminate(nil)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: 16, height: 16)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Mais opções")
            .help("Mais opções")
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(palette.muted)
        .buttonStyle(.plain)
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let palette: Palette
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10)

        configuration.label
            .foregroundStyle(palette.onAccent)
            .frame(maxWidth: .infinity, minHeight: 41)
            .background(palette.accent.opacity(configuration.isPressed ? 0.84 : 1), in: shape)
            .overlay {
                shape
                    .strokeBorder(palette.onAccent, lineWidth: 2)
                    .padding(3)
                    .opacity(isFocused ? 1 : 0)
            }
            .contentShape(shape)
    }
}

private struct Palette {
    let paper: Color
    let ink: Color
    let muted: Color
    let track: Color
    let accent: Color
    let onAccent: Color

    init(dark: Bool, increasedContrast: Bool) {
        if dark {
            paper = Color(red: 0.106, green: 0.137, blue: 0.133)
            ink = Color(red: 0.961, green: 0.961, blue: 0.914)
            muted = increasedContrast ? ink : Color(red: 0.671, green: 0.733, blue: 0.706)
            track = Color(red: 0.243, green: 0.302, blue: 0.282)
            accent = Color(red: 0.608, green: 0.839, blue: 0.757)
            onAccent = Color(red: 0.055, green: 0.161, blue: 0.125)
        } else {
            paper = Color(red: 0.969, green: 0.957, blue: 0.918)
            ink = Color(red: 0.102, green: 0.176, blue: 0.153)
            muted = increasedContrast ? ink : Color(red: 0.318, green: 0.400, blue: 0.361)
            track = Color(red: 0.824, green: 0.851, blue: 0.800)
            accent = Color(red: 0.082, green: 0.369, blue: 0.322)
            onAccent = .white
        }
    }
}
