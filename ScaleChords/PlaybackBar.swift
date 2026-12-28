import SwiftUI

/// Loop, metronome, tempo and play. Drawn as one view instead of separate toolbar items, because
/// iOS moves items that do not fit on a narrow phone into a menu.
struct PlaybackBar: View {
    let model: NeckModel
    @Bindable var player: NotePlayer

    var body: some View {
        HStack(spacing: 4) {
            Group {
                Toggle("Loop", systemImage: "repeat", isOn: $player.isLooping)
                Toggle("Metronome", systemImage: "metronome", isOn: $player.isClickOn)
            }
            .toggleStyle(BarToggleStyle())
            Spacer(minLength: 0)
            TempoControl(player: player)
            Spacer(minLength: 0)
            playButton
        }
        .labelStyle(.iconOnly)
        .tint(.primary)
    }

    private var playButton: some View {
        Button {
            if player.isPlayingSequence {
                player.stop()
            } else {
                player.play(model.playbackSteps, on: model.settings.instrument)
            }
        } label: {
            Label(
                player.isPlayingSequence ? "Stop" : "Play",
                systemImage: player.isPlayingSequence ? "stop.fill" : "play.fill"
            )
            .font(.title3)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
        }
    }
}

/// A round button that is filled while on.
private struct BarToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            configuration.label
                .foregroundStyle(configuration.isOn ? Color.white : Color.primary)
                .frame(width: 44, height: 44)
                .background(configuration.isOn ? Color.blue : Color.clear, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? [.isToggle, .isSelected] : .isToggle)
    }
}

/// Holding a button keeps changing the tempo.
private struct TempoControl: View {
    let player: NotePlayer

    var body: some View {
        HStack(spacing: 0) {
            stepButton("Slower", systemImage: "minus", by: -NotePlayer.tempoStep)
            VStack(spacing: 0) {
                Text("\(player.tempo)").font(.headline).monospacedDigit()
                Text("BPM").font(.caption2).foregroundStyle(.secondary)
            }
            .frame(minWidth: 36)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tempo")
            .accessibilityValue("\(player.tempo) beats per minute")
            .accessibilityIdentifier("tempo")
            stepButton("Faster", systemImage: "plus", by: NotePlayer.tempoStep)
        }
    }

    private func stepButton(_ title: String, systemImage: String, by step: Int) -> some View {
        Button {
            player.stepTempo(by: step)
        } label: {
            Label(title, systemImage: systemImage)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonRepeatBehavior(.enabled)
        .disabled(
            player.tempo == (step < 0 ? NotePlayer.tempoRange.lowerBound : NotePlayer.tempoRange.upperBound))
    }
}
