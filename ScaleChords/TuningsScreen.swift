import MusicTheory
import SwiftUI

/// The user's own tunings for the current instrument.
struct TuningsScreen: View {
    let model: NeckModel
    let player: NotePlayer
    @State private var draft: TuningDraft?

    var body: some View {
        List {
            ForEach(model.customTunings, id: \.name) { tuning in
                Button {
                    draft = TuningDraft(tuning: tuning, original: tuning)
                } label: {
                    LabeledContent(tuning.name, value: tuning.openStringNames)
                }
                .tint(.primary)
                .accessibilityHint("Edits this tuning")
            }
            .onDelete(perform: model.deleteCustomTunings)
        }
        .overlay {
            if model.customTunings.isEmpty {
                ContentUnavailableView(
                    "No Tunings Yet", systemImage: "tuningfork",
                    description: Text("Tap + to add one for \(model.settings.instrument.name)."))
            }
        }
        .navigationTitle("My Tunings")
        .toolbar {
            Button("Add Tuning", systemImage: "plus") {
                let start = Tuning(name: "", strings: model.tuning.strings)
                draft = TuningDraft(tuning: start, original: nil)
            }
        }
        .sheet(item: $draft) { TuningEditor(model: model, player: player, draft: $0) }
    }
}

/// A tuning being edited. `original` is nil for a new one.
struct TuningDraft: Identifiable {
    let id = UUID()
    let tuning: Tuning
    let original: Tuning?
}

private struct TuningEditor: View {
    let model: NeckModel
    let player: NotePlayer
    let original: Tuning?
    @State private var name: String
    @State private var strings: [Pitch]
    @Environment(\.dismiss) private var dismiss

    init(model: NeckModel, player: NotePlayer, draft: TuningDraft) {
        self.model = model
        self.player = player
        original = draft.original
        _name = State(initialValue: draft.tuning.name)
        _strings = State(initialValue: draft.tuning.strings)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isNameTaken: Bool { model.isTuningNameTaken(trimmedName, except: original) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                } footer: {
                    if isNameTaken {
                        Text("There is already a tuning with this name.")
                            .foregroundStyle(.red)
                    }
                }
                Section {
                    // Thinnest string on top, like the neck.
                    ForEach(strings.indices.reversed(), id: \.self) { index in
                        stringRow(index)
                    }
                } header: {
                    Text("Strings")
                } footer: {
                    Text("Each step is one semitone, up to an octave from standard tuning.")
                }
            }
            .navigationTitle(original == nil ? "New Tuning" : "Edit Tuning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.saveCustomTuning(
                            Tuning(name: trimmedName, strings: strings), replacing: original)
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty || isNameTaken)
                }
            }
        }
    }

    private func stringRow(_ index: Int) -> some View {
        let number = strings.count - index
        let pitch = strings[index]
        let note = "\(pitch.name(preferring: .flats))\(pitch.octave)"
        let standard = model.settings.instrument.standardTuning.strings[index].midi
        let midi = Binding {
            pitch.midi
        } set: {
            strings[index] = Pitch(midi: $0)
            player.play(strings[index], on: model.settings.instrument)
        }
        return Stepper(value: midi, in: (standard - 12)...(standard + 12)) {
            LabeledContent("String \(number)", value: note)
        }
        .accessibilityLabel("String \(number)")
        .accessibilityValue(note)
        .accessibilityIdentifier("string-\(number)")
    }
}

extension Tuning {
    /// Open strings from the thickest to the thinnest, such as "E A D G".
    var openStringNames: String {
        strings.map { $0.name(preferring: .flats).description }.joined(separator: " ")
    }
}
