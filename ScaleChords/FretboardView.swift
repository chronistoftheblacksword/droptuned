import MusicTheory
import SwiftUI

/// The neck as the player sees it in tablature: thinnest string on top. The open strings stay
/// in place while the frets scroll.
struct FretboardView: View {
    let fretboard: Fretboard
    let toneSet: ToneSet
    /// Tones outside this position are dimmed. Nil shows all of them.
    let position: HandPosition?
    let noteLabel: NoteLabel
    let isLeftHanded: Bool
    let player: NotePlayer
    let instrument: Instrument

    private static let fretWidth: CGFloat = 54
    private static let numberHeight: CGFloat = 24
    private static let singleMarkers: Set = [3, 5, 7, 9, 15, 17, 19, 21]
    private static let doubleMarkers: Set = [12, 24]

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Slightly tighter on a phone in landscape, so that seven strings fit.
    private var rowHeight: CGFloat { verticalSizeClass == .compact ? 36 : 40 }
    private var stringCount: Int { fretboard.tuning.strings.count }
    private var neckHeight: CGFloat { CGFloat(stringCount) * rowHeight }

    var body: some View {
        HStack(spacing: 0) {
            if isLeftHanded {
                frets
                nut
                openStrings
            } else {
                openStrings
                nut
                frets
            }
        }
        .frame(height: neckHeight + Self.numberHeight)
    }

    private var nut: some View {
        Rectangle()
            .fill(.primary)
            .frame(width: 5, height: neckHeight)
            .frame(maxHeight: .infinity, alignment: .top)
    }

    private var openStrings: some View {
        column(fret: 0)
            .frame(width: Self.fretWidth)
    }

    private var frets: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    let numbers = Array(1...fretboard.fretCount)
                    ForEach(isLeftHanded ? numbers.reversed() : numbers, id: \.self) { fret in
                        column(fret: fret)
                            .frame(width: Self.fretWidth)
                            .background(alignment: .top) { wood(fret: fret) }
                    }
                }
            }
            .defaultScrollAnchor(isLeftHanded ? .trailing : .leading)
            .onAppear { scrollToPosition(proxy) }
            .onChange(of: position?.frets) {
                withAnimation { scrollToPosition(proxy) }
            }
        }
        .id(isLeftHanded)  // Start at the nut again when the neck flips.
    }

    private func scrollToPosition(_ proxy: ScrollViewProxy) {
        guard let frets = position?.frets else { return }
        // The open strings are not part of the scrolling area.
        proxy.scrollTo(max(1, (frets.lowerBound + frets.upperBound) / 2), anchor: .center)
    }

    private func isInPosition(string: Int, fret: Int) -> Bool {
        guard let position else { return true }
        return position.places.contains { $0.string == string && $0.fret == fret }
    }

    private func column(fret: Int) -> some View {
        VStack(spacing: 0) {
            ForEach(fretboard.tuning.strings.indices.reversed(), id: \.self) { string in
                cell(string: string, fret: fret)
                    .frame(height: rowHeight)
            }
            Text(fret == 0 ? "" : "\(fret)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(height: Self.numberHeight)
                .accessibilityHidden(true)
        }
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
            ToneMarker(tone: tone, noteLabel: noteLabel, isPlaying: isPlaying)
        } else if fret == 0 {
            Text(pitch.name(preferring: .flats).description)
                .font(.callout)
                .foregroundStyle(.secondary)
        } else {
            Color.clear
        }
    }

    private func description(of tone: Tone, string: Int, fret: Int) -> String {
        // Players count strings from the thinnest.
        let place = fret == 0 ? "open" : "fret \(fret)"
        let role = tone.isRoot ? "root" : "degree \(tone.degree)"
        return "String \(stringCount - string), \(place): \(tone.name), \(role)"
    }

    /// Fret wire, strings and position dots behind one fret.
    private func wood(fret: Int) -> some View {
        Canvas { context, size in
            let wireX = isLeftHanded ? 1 : size.width - 1
            context.stroke(
                Path { $0.addLines([CGPoint(x: wireX, y: 0), CGPoint(x: wireX, y: size.height)]) },
                with: .color(.secondary.opacity(0.6)), lineWidth: 2)

            // Double markers sit between two strings, where notes do not cover them.
            let dots: [CGFloat] =
                if Self.doubleMarkers.contains(fret) {
                    [rowHeight, size.height - rowHeight]
                } else if Self.singleMarkers.contains(fret) {
                    [size.height / 2]
                } else {
                    []
                }
            for dot in dots {
                let center = CGPoint(x: size.width / 2, y: dot)
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12)),
                    with: .color(.secondary.opacity(0.35)))
            }

            for string in 0..<stringCount {
                let y = size.height - (CGFloat(string) + 0.5) * rowHeight
                let thickness = 1 + 0.5 * CGFloat(stringCount - 1 - string)
                context.stroke(
                    Path { $0.addLines([CGPoint(x: 0, y: y), CGPoint(x: size.width, y: y)]) },
                    with: .color(.secondary), lineWidth: thickness)
            }
        }
        .frame(height: neckHeight)
        .background(Color(.secondarySystemBackground))
        .accessibilityHidden(true)
    }
}

/// A note on the neck. The root differs in shape as well as colour, and a playing note in size.
private struct ToneMarker: View {
    let tone: Tone
    let noteLabel: NoteLabel
    let isPlaying: Bool

    private var fill: Color {
        if isPlaying { .green } else if tone.isRoot { .orange } else { Color(.label) }
    }

    var body: some View {
        Text(noteLabel == .notes ? tone.name.description : tone.degree.description)
            .font(.system(size: 15, weight: .semibold))
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .padding(.horizontal, 2)
            .foregroundStyle(isPlaying || tone.isRoot ? .black : Color(.systemBackground))
            .frame(width: 32, height: 32)
            .background(fill, in: .rect(cornerRadius: tone.isRoot ? 7 : 16))
            .scaleEffect(isPlaying ? 1.2 : 1)
    }
}
