import MusicTheory
import SwiftUI

/// The chords that fit the chosen scale. Tapping one shows it on the neck.
struct ScaleChordsSection: View {
    let model: NeckModel

    var body: some View {
        let scale = model.toneSet
        Section {
            grid(scale.triadsInScale)
            if !scale.seventhsInScale.isEmpty {
                grid(scale.seventhsInScale)
            }
        } header: {
            Text("Chords in This Scale")
        } footer: {
            Text("Tap a chord to show it on the neck. Tap it again to return to the scale.")
        }
    }

    private func grid(_ chords: [ToneSet]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)) {
            ForEach(chords, id: \.self) { chord in
                let isSelected = chord == model.shownChord
                ChoiceButton(title: chord.chordSymbol ?? chord.title, isSelected: isSelected) {
                    model.shownChord = isSelected ? nil : chord
                }
                .accessibilityLabel(chord.title)
            }
        }
        .padding(.vertical, 4)
    }
}
