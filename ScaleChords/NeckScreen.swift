import MusicTheory
import SwiftUI

struct NeckScreen: View {
    @Bindable var model: NeckModel
    @AppStorage("appearance") private var appearance = Appearance.system
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                FretboardView(
                    fretboard: model.fretboard,
                    toneSet: model.toneSet,
                    noteLabel: model.settings.noteLabel,
                    isLeftHanded: model.settings.isLeftHanded
                )
                .padding(.vertical, 8)

                // A phone in landscape shows only the neck.
                if verticalSizeClass != .compact {
                    controls
                }
            }
            .navigationTitle("\(model.toneSet.root.description) \(model.formula.name)")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(appearance.colorScheme)
    }

    private var controls: some View {
        Form {
            Section("Root") {
                RootPicker(model: model)
            }
            Section {
                Picker("Scale or Chord", selection: $model.formula) {
                    Section("Scales") {
                        ForEach(Formula.scales) { Text($0.name).tag($0) }
                    }
                    Section("Chords") {
                        ForEach(Formula.chords) { Text($0.name).tag($0) }
                    }
                }
                .pickerStyle(.navigationLink)
                LabeledContent("Notes", value: list(model.toneSet.tones.map(\.name)))
                LabeledContent("Degrees", value: list(model.toneSet.tones.map(\.degree)))
            }
            Section {
                Picker("Instrument", selection: $model.settings.instrument) {
                    ForEach(Instrument.allCases) { Text($0.name).tag($0) }
                }
                Picker("Tuning", selection: $model.tuning) {
                    ForEach(model.settings.instrument.tunings, id: \.self) {
                        Text($0.name).tag($0)
                    }
                }
                LabeledContent(
                    "Open Strings",
                    value: list(model.tuning.strings.map { $0.name(preferring: .flats) }))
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
    NeckScreen(model: NeckModel())
}
