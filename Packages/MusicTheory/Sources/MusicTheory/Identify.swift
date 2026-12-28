/// A chord found from its notes.
public struct ChordMatch: Hashable, Sendable {
    public let chord: ToneSet
    /// The lowest note, if it is not the root, as in C/E.
    public let bass: NoteName?

    /// Such as "Am7" or "C/E".
    public var symbol: String {
        (chord.chordSymbol ?? "") + (bass.map { "/\($0)" } ?? "")
    }
}

extension ToneSet {
    /// The chords made of exactly these notes, in any octave. Those with the root as the lowest
    /// note come first: C E G A is C6, with Am7/C as the second answer.
    public static func chords(matching pitches: some Collection<Pitch>) -> [ChordMatch] {
        guard let lowest = pitches.min() else { return [] }
        let wanted = Set(pitches.map(\.pitchClass))
        return (0..<12).flatMap { interval in
            Formula.chords
                .map { ToneSet(rootPitchClass: lowest.pitchClass + interval, formula: $0) }
                .filter { Set($0.tones.map(\.name.pitchClass)) == wanted }
                .map { ChordMatch(chord: $0, bass: interval == 0 ? nil : $0.tone(at: lowest)?.name) }
        }
    }

    /// The scales that start on the lowest note and contain all the others, closest fit first.
    public static func scales(containing pitches: some Collection<Pitch>) -> [ToneSet] {
        guard let lowest = pitches.min() else { return [] }
        let wanted = Set(pitches.map(\.pitchClass))
        let scales = Formula.scales
            .map { ToneSet(rootPitchClass: lowest.pitchClass, formula: $0) }
            .filter { wanted.isSubset(of: $0.tones.map(\.name.pitchClass)) }
        // Not `sorted`, which does not promise to keep the usual order among equals.
        let sizes = Set(scales.map(\.tones.count)).sorted()
        return sizes.flatMap { size in scales.filter { $0.tones.count == size } }
    }
}
