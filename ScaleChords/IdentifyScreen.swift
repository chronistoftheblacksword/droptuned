import MusicTheory
import SwiftUI

/// Names the chords and scales made of the notes the user taps on the neck.
struct IdentifyScreen: View {
    let model: NeckModel
    let player: NotePlayer
    @State private var selection: Set<Place> = []
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private struct Place: Hashable {
        let string: Int
        let fret: Int
    }

    private var pitches: [Pitch] {
        selection.map { model.fretboard.pitch(string: $0.string, fret: $0.fret) }.sorted()
    }

    /// With fewer notes, nearly every scale would fit.
    private var hasEnoughForScales: Bool { Set(pitches.map(\.pitchClass)).count >= 3 }

    var body: some View {
        let chords = ToneSet.chords(matching: pitches)
        let scales = hasEnoughForScales ? ToneSet.scales(containing: pitches) : []
        VStack(spacing: 0) {
            NeckView(
                stringCount: model.tuning.strings.count, fretCount: model.fretboard.fretCount,
                isLeftHanded: model.settings.isLeftHanded
            ) { string, fret in
                cell(Place(string: string, fret: fret), spelling: chords.first?.chord ?? scales.first)
            }
            .padding(.vertical, 8)
            if verticalSizeClass != .compact {
                results(chords: chords, scales: scales)
            }
        }
        .navigationTitle(chords.first?.symbol ?? "Identify")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Clear", systemImage: "trash") { selection = [] }
                .disabled(selection.isEmpty)
            Button("Play", systemImage: "play.fill") {
                player.strum(pitches, on: model.settings.instrument)
            }
            .disabled(selection.isEmpty)
        }
    }

    private func cell(_ place: Place, spelling: ToneSet?) -> some View {
        let pitch = model.fretboard.pitch(string: place.string, fret: place.fret)
        let isSelected = selection.contains(place)
        let tone = spelling?.tone(at: pitch)
        let name = (tone?.name ?? pitch.name(preferring: .flats)).description
        let description = placeDescription(
            string: place.string, fret: place.fret, stringCount: model.tuning.strings.count)
        return Button {
            if isSelected {
                selection.remove(place)
            } else {
                selection.insert(place)
                player.play(pitch, on: model.settings.instrument)
            }
        } label: {
            Group {
                if isSelected {
                    NeckMarker(text: name, isRoot: tone?.isRoot ?? false)
                } else if place.fret == 0 {
                    Text(name)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    Color.clear
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(description): \(name)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private func results(chords: [ChordMatch], scales: [ToneSet]) -> some View {
        if selection.isEmpty {
            ContentUnavailableView(
                "Tap Notes on the Neck", systemImage: "hand.tap",
                description: Text("Droptuned names the chords and scales they belong to."))
        } else {
            Form {
                Section("Chords") {
                    if chords.isEmpty {
                        Text(selection.count == 1 ? "Add another note" : "No matching chord")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(chords, id: \.self) { match in
                        row(match.symbol, detail: match.chord.formula.name, shows: match.chord)
                    }
                }
                if hasEnoughForScales {
                    Section {
                        if scales.isEmpty {
                            Text("No matching scale").foregroundStyle(.secondary)
                        }
                        ForEach(scales, id: \.self) { scale in
                            row(scale.title, detail: nil, shows: scale)
                        }
                    } header: {
                        Text("Scales from the Lowest Note")
                    } footer: {
                        Text("Tap a chord or scale to show it on the neck.")
                    }
                }
            }
        }
    }

    private func row(_ title: String, detail: String?, shows toneSet: ToneSet) -> some View {
        Button {
            model.choose(toneSet)
            dismiss()
        } label: {
            LabeledContent(title, value: detail ?? "")
        }
        .tint(.primary)
    }
}
