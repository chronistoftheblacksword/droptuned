import MusicTheory
import SwiftUI

struct NeckScreen: View {
    @Bindable var model: NeckModel
    @Bindable var player: NotePlayer
    @AppStorage("appearance") private var appearance = Appearance.system
    @State private var isIdentifying = false
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                FretboardView(
                    fretboard: model.fretboard,
                    toneSet: model.shownToneSet,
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
            .navigationTitle(model.shownToneSet.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if verticalSizeClass == .compact {
                    ToolbarItem(placement: .topBarLeading) { PositionBar(model: model) }
                } else {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Identify", systemImage: "magnifyingglass") {
                            player.stop()
                            isIdentifying = true
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) { playButton }
            }
            .navigationDestination(isPresented: $isIdentifying) {
                IdentifyScreen(model: model, player: player)
            }
        }
        .task(id: model.settings.instrument) { player.prepare(for: model.settings.instrument) }
        // While playing, carry on with the new position, scale or tuning.
        .onChange(of: model.playbackSteps) {
            if player.isPlayingSequence { player.change(to: model.playbackSteps) }
        }
        // Both hands are on the instrument, so keep the screen from locking.
        .onChange(of: player.isPlayingSequence) {
            UIApplication.shared.isIdleTimerDisabled = player.isPlayingSequence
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
            if model.formula.kind == .scale {
                ScaleChordsSection(model: model)
            }
            if model.toneSet.allowsThreeNotesPerString {
                Section("Hand Positions") {
                    Picker("Hand Positions", selection: $model.positionSystem) {
                        Text("Four Frets").tag(PositionSystem.fourFrets)
                        Text("Three per String").tag(PositionSystem.threeNotesPerString)
                    }
                    .pickerStyle(.segmented)
                }
            }
            Section {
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
                Toggle("Metronome", isOn: $player.isClickOn)
                Toggle("Count-In", isOn: $player.countsIn)
                Toggle("Play Notes", isOn: $player.playsNotes)
            } header: {
                Text("Playback")
            } footer: {
                Text("Turn off Play Notes to follow the lights and play them yourself.")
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
                ChoiceButton(
                    title: model.toneSet(onRoot: pitchClass).root.description,
                    isSelected: isSelected
                ) {
                    model.settings.rootPitchClass = pitchClass
                }
            }
        }
        .padding(.vertical, 4)
    }
}

extension ToneSet {
    /// Such as "C Natural Minor (Aeolian)".
    var title: String { "\(root) \(formula.name)" }
}

#Preview {
    NeckScreen(model: NeckModel(), player: NotePlayer())
}
