import MusicTheory
import SwiftUI

/// Every note on the neck in the chosen tuning, to look things up. There is no key here, so no
/// root is marked and the notes between the naturals are written as flats, like open strings.
struct AllNotesScreen: View {
    let model: NeckModel
    let player: NotePlayer
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var stringCount: Int { model.tuning.strings.count }

    var body: some View {
        VStack(spacing: 0) {
            NeckView(
                stringCount: stringCount, fretCount: model.fretboard.fretCount,
                isLeftHanded: model.settings.isLeftHanded, cell: cell
            )
            .padding(.vertical, 8)
            if verticalSizeClass != .compact {
                Form {
                    Section {
                        LabeledContent("Same Note", value: Self.pairs)
                    } footer: {
                        Text("Tap a note to hear it.")
                    }
                }
            }
        }
        .navigationTitle("All Notes")
        .navigationSubtitle("\(model.settings.instrument.name) · \(model.tuning.name)")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func cell(string: Int, fret: Int) -> some View {
        let pitch = model.fretboard.pitch(string: string, fret: fret)
        let name = pitch.name(preferring: .flats)
        let place = placeDescription(string: string, fret: fret, stringCount: stringCount)
        return Button {
            player.play(pitch, on: model.settings.instrument)
        } label: {
            NeckMarker(text: name.description, isRoot: false, isQuiet: name.accidental != 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(place): \(name.description)")
    }

    /// Such as "C♯ = D♭", for each note that has two common names.
    private static let pairs = (0..<12).compactMap { pitchClass in
        let sharp = NoteName(pitchClass: pitchClass, preferring: .sharps)
        let flat = NoteName(pitchClass: pitchClass, preferring: .flats)
        return sharp == flat ? nil : "\(sharp) = \(flat)"
    }.joined(separator: ", ")
}

#Preview {
    NavigationStack { AllNotesScreen(model: NeckModel(), player: NotePlayer()) }
}
