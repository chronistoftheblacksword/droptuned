import MusicTheory
import SwiftUI

/// A scale or chord on the neck.
struct FretboardView: View {
    let fretboard: Fretboard
    let toneSet: ToneSet
    /// Tones outside this position are dimmed. Nil shows all of them.
    let position: HandPosition?
    let noteLabel: NoteLabel
    let isLeftHanded: Bool
    let player: NotePlayer
    let instrument: Instrument

    private var stringCount: Int { fretboard.tuning.strings.count }

    var body: some View {
        NeckView(
            stringCount: stringCount, fretCount: fretboard.fretCount, isLeftHanded: isLeftHanded,
            visibleFrets: position?.frets, cell: cell)
    }

    private func isInPosition(string: Int, fret: Int) -> Bool {
        guard let position else { return true }
        return position.places.contains { $0.string == string && $0.fret == fret }
    }

    /// Every place on the neck can be played, but VoiceOver only stops at the highlighted tones.
    private func cell(string: Int, fret: Int) -> some View {
        let pitch = fretboard.pitch(string: string, fret: fret)
        let tone = toneSet.tone(at: pitch)
        let isHighlighted = tone != nil && isInPosition(string: string, fret: fret)
        return Button {
            player.play(pitch, on: instrument)
        } label: {
            cellContent(
                tone: tone, pitch: pitch, fret: fret,
                isPlaying: isHighlighted && player.playingPitches.contains(pitch)
            )
            .opacity(tone == nil || isHighlighted ? 1 : 0.2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tone.map { description(of: $0, string: string, fret: fret) } ?? "")
        .accessibilityHidden(!isHighlighted)
    }

    @ViewBuilder
    private func cellContent(
        tone: Tone?, pitch: Pitch, fret: Int, isPlaying: Bool
    ) -> some View {
        if let tone {
            NeckMarker(
                text: noteLabel == .notes ? tone.name.description : tone.degree.description,
                isRoot: tone.isRoot, isPlaying: isPlaying)
        } else if fret == 0 {
            Text(pitch.name(preferring: .flats).description)
                .font(.callout)
                .foregroundStyle(.secondary)
        } else {
            Color.clear
        }
    }

    private func description(of tone: Tone, string: Int, fret: Int) -> String {
        let place = placeDescription(string: string, fret: fret, stringCount: stringCount)
        return "\(place): \(tone.name), \(tone.isRoot ? "root" : "degree \(tone.degree)")"
    }
}
