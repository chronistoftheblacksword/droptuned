import MusicTheory
import SwiftUI

struct NeckScreen: View {
    @Bindable var model: NeckModel
    @Bindable var player: NotePlayer
    @AppStorage("appearance") private var appearance = Appearance.system
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                FretboardView(
                    fretboard: model.fretboard,
                    toneSet: model.toneSet,
                    position: model.position,
                    noteLabel: model.settings.noteLabel,
                    isLeftHanded: model.settings.isLeftHanded,
                    player: player,
                    instrument: model.settings.instrument
                )
                .padding(.vertical, 8)

                // A phone in landscape shows only the neck.
                if verticalSizeClass != .compact {
                    PositionBar(model: model)
                        .padding(.bottom, 8)
                    controls
                }
            }
            .navigationTitle("\(model.toneSet.root.description) \(model.formula.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if verticalSizeClass == .compact {
                    ToolbarItem(placement: .topBarLeading) { PositionBar(model: model) }
                }
                ToolbarItem(placement: .primaryAction) { playButton }
            }
        }
        .task(id: model.settings.instrument) { player.prepare(for: model.settings.instrument) }
        // While playing, carry on with the new position, scale or tuning.
        .onChange(of: model.playbackSteps) {
            if player.isPlayingSequence {
                player.play(model.playbackSteps, on: model.settings.instrument)
            }
        }
        // Both hands are on the instrument, so keep the screen from locking.
        .onChange(of: player.isPlayingSequence) {
            UIApplication.shared.isIdleTimerDisabled = player.isPlayingSequence
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background { player.suspend() }
        }
        .preferredColorScheme(appearance.colorScheme)
    }

    private var playButton: some View {
        Button(
            player.isPlayingSequence ? "Stop" : "Play",
            systemImage: player.isPlayingSequence ? "stop.fill" : "play.fill"
        ) {
            if player.isPlayingSequence {
                player.stop()
            } else {
                player.play(model.playbackSteps, on: model.settings.instrument)
            }
        }
    }

    private var controls: some View {
        Form {
            Section("Root") {
                RootPicker(model: model)
            }
            Section {
                Picker("Scale or Chord", selection: $model.formula) {
                    ForEach(Formula.groups) { group in
                        Section(group.name) {
                            ForEach(group.formulas) { Text($0.name).tag($0) }
                        }
                    }
                }
                .pickerStyle(.navigationLink)
                LabeledContent("Notes", value: list(model.toneSet.tones.map(\.name)))
                LabeledContent("Degrees", value: list(model.toneSet.tones.map(\.degree)))
            }
            Section("Playback") {
                LabeledContent("Tempo", value: "\(player.tempo) BPM")
                Slider(
                    value: Binding {
                        Double(player.tempo)
                    } set: {
                        player.tempo = Int($0)
                    },
                    in: Double(NotePlayer.tempoRange.lowerBound)...Double(
                        NotePlayer.tempoRange.upperBound),
                    step: 5
                ) {
                    Text("Tempo")
                }
                .accessibilityValue("\(player.tempo) beats per minute")
                Toggle("Loop", isOn: $player.isLooping)
            }
            Section {
                Picker("Instrument", selection: $model.settings.instrument) {
                    ForEach(Instrument.allCases) { Text($0.name).tag($0) }
                }
                Picker("Tuning", selection: $model.tuning) {
                    ForEach(model.tunings, id: \.self) {
                        Text($0.name).tag($0)
                    }
                }
                LabeledContent("Open Strings", value: model.tuning.openStringNames)
                NavigationLink("My Tunings") { TuningsScreen(model: model, player: player) }
            }
            Section("Display") {
                Picker("Labels", selection: $model.settings.noteLabel) {
                    Text("Notes").tag(NoteLabel.notes)
                    Text("Degrees").tag(NoteLabel.degrees)
                }
                .pickerStyle(.segmented)
                Toggle("Left-Handed", isOn: $model.settings.isLeftHanded)
                Picker("Appearance", selection: $appearance) {
                    Text("System").tag(Appearance.system)
                    Text("Light").tag(Appearance.light)
                    Text("Dark").tag(Appearance.dark)
                }
            }
            Section {
                NavigationLink("Sound Licenses") { LicensesScreen() }
            }
        }
    }

    private func list(_ items: [some CustomStringConvertible]) -> String {
        items.map(\.description).joined(separator: " ")
    }
}

/// The twelve roots, each spelled the way the chosen scale or chord would spell it.
private struct RootPicker: View {
    let model: NeckModel

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)) {
            ForEach(0..<12, id: \.self) { pitchClass in
                let isSelected = pitchClass == model.settings.rootPitchClass
                Button {
                    model.settings.rootPitchClass = pitchClass
                } label: {
                    Text(model.toneSet(onRoot: pitchClass).root.description)
                        .fontWeight(isSelected ? .bold : .regular)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(isSelected ? .black : .primary)
                        .background(
                            isSelected ? Color.orange : Color(.tertiarySystemFill),
                            in: .rect(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NeckScreen(model: NeckModel(), player: NotePlayer())
}
