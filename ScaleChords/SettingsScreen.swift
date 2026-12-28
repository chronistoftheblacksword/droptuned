import MusicTheory
import SwiftUI

/// What is set up once, unlike the root, scale and tempo, which stay below the neck.
struct SettingsScreen: View {
    @Bindable var model: NeckModel
    @Bindable var player: NotePlayer
    @AppStorage("appearance") private var appearance = Appearance.system

    var body: some View {
        Form {
            Section("Instrument") {
                Picker("Instrument", selection: $model.settings.instrument) {
                    ForEach(Instrument.allCases) { Text($0.name).tag($0) }
                }
                Picker("Tuning", selection: $model.tuning) {
                    ForEach(model.tunings, id: \.self) {
                        Text($0.name).tag($0)
                    }
                }
                LabeledContent("Open Strings", value: model.tuning.openStringNames)
                NavigationLink("All Notes") { AllNotesScreen(model: model, player: player) }
                NavigationLink("My Tunings") { TuningsScreen(model: model, player: player) }
            }
            Section("Neck") {
                Picker("Labels", selection: $model.settings.noteLabel) {
                    Text("Notes").tag(NoteLabel.notes)
                    Text("Degrees").tag(NoteLabel.degrees)
                }
                Toggle("Left-Handed", isOn: $model.settings.isLeftHanded)
            }
            Section {
                Picker("Hand Positions", selection: $model.positionSystem) {
                    Text("Four Frets").tag(PositionSystem.fourFrets)
                    Text("Three per String").tag(PositionSystem.threeNotesPerString)
                }
            } footer: {
                Text("Three notes per string needs a seven-note scale. Others use four frets.")
            }
            Section {
                Toggle("Count-In", isOn: $player.countsIn)
                Toggle("Play Notes", isOn: $player.playsNotes)
            } header: {
                Text("Playback")
            } footer: {
                Text("Turn off Play Notes to follow the lights and play them yourself.")
            }
            Section("App") {
                Picker("Appearance", selection: $appearance) {
                    Text("System").tag(Appearance.system)
                    Text("Light").tag(Appearance.light)
                    Text("Dark").tag(Appearance.dark)
                }
                NavigationLink("Sound Licenses") { LicensesScreen() }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { SettingsScreen(model: NeckModel(), player: NotePlayer()) }
}
