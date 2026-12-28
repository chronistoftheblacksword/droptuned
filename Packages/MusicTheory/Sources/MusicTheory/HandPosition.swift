/// How to divide the neck into positions.
public enum PositionSystem: String, CaseIterable, Codable, Sendable {
    /// The hand stays within four frets, one per finger.
    case fourFrets
    /// Even groups for fast playing, with wider stretches. Only for seven-note scales.
    case threeNotesPerString
}

extension ToneSet {
    /// With fewer notes, three on a string are out of reach.
    public var allowsThreeNotesPerString: Bool { formula.kind == .scale && tones.count == 7 }
}

/// The notes of a scale or chord that one hand reaches without moving along the neck.
public struct HandPosition: Hashable, Sendable {
    /// Counted by the tone it starts on, so 1 starts on the root. For pentatonic scales these are
    /// the five boxes. The same number comes back an octave higher on the neck.
    public let number: Int
    /// By string and then fret, which is also from low to high.
    public let places: [FretPosition]
    public let frets: ClosedRange<Int>

    /// Where the position starts on the lowest string. Unique among the positions of a neck.
    public var startFret: Int { places[0].fret }
}

extension Fretboard {
    /// One fret per finger.
    private static let handSpan = 4

    /// All positions that fit on the neck, from the nut upwards. Uses four frets where the system
    /// does not suit the scale or chord.
    public func handPositions(
        of toneSet: ToneSet, system: PositionSystem = .fourFrets
    ) -> [HandPosition] {
        let isInThrees = system == .threeNotesPerString && toneSet.allowsThreeNotesPerString
        guard let lowest = tuning.strings.first else { return [] }
        let tonesFromRoot = toneSet.tones.map { $0.degree.semitones.wrapped(to: 12) }.sorted()
        return (0...fretCount).compactMap { fret in
            let start = lowest.transposed(by: fret)
            let fromRoot = (start.pitchClass - toneSet.root.pitchClass).wrapped(to: 12)
            guard let index = tonesFromRoot.firstIndex(of: fromRoot),
                let places = isInThrees
                    ? placesInThrees(of: toneSet, from: start) : places(of: toneSet, from: start)
            else { return nil }
            let frets = places.map(\.fret)
            return HandPosition(
                number: index + 1, places: places, frets: frets.min()!...frets.max()!)
        }
    }

    /// Follows the tones upwards, three on each string. Nil if that runs off the neck.
    private func placesInThrees(of toneSet: ToneSet, from start: Pitch) -> [FretPosition]? {
        var places: [FretPosition] = []
        var next = start
        for (string, open) in tuning.strings.enumerated() {
            for _ in 0..<3 {
                let fret = next.midi - open.midi
                guard (0...fretCount).contains(fret), let tone = toneSet.tone(at: next) else {
                    return nil
                }
                places.append(FretPosition(string: string, fret: fret, pitch: next, tone: tone))
                next = toneSet.nextTone(above: next)
            }
        }
        return places
    }

    /// Follows the tones upwards from a pitch on the lowest string without leaving any out, moving
    /// to the next string where the hand ends. Nil if that runs off the neck.
    private func places(of toneSet: ToneSet, from start: Pitch) -> [FretPosition]? {
        var places: [FretPosition] = []
        var next = start
        var handFret = start.midi - tuning.strings[0].midi
        for (string, open) in tuning.strings.enumerated() {
            let firstFret = next.midi - open.midi
            // Reaching back one fret is normal. Further back, as after a dropped low string, the
            // hand has to move.
            if firstFret < handFret - 1 { handFret = firstFret }
            // Open strings need no finger, which leaves the hand free to reach fret 4.
            let lastFret = handFret == 0 ? Self.handSpan : handFret + Self.handSpan - 1
            let nextOpen = tuning.strings.dropFirst(string + 1).first
            func belongsHere(_ pitch: Pitch) -> Bool {
                let isInReach = pitch.midi - open.midi <= lastFret
                guard let nextOpen else { return isInReach }
                // Prefer the next open string to a fingered note, and stretch for a note that is
                // too low for the next string.
                return pitch < nextOpen || (isInReach && handFret > 0)
            }
            while belongsHere(next) {
                let fret = next.midi - open.midi
                guard (0...fretCount).contains(fret), let tone = toneSet.tone(at: next) else {
                    return nil
                }
                places.append(FretPosition(string: string, fret: fret, pitch: next, tone: tone))
                next = toneSet.nextTone(above: next)
            }
        }
        return places
    }
}

extension ToneSet {
    fileprivate func nextTone(above pitch: Pitch) -> Pitch {
        var next = pitch
        repeat { next = next.transposed(by: 1) } while tone(at: next) == nil
        return next
    }
}
