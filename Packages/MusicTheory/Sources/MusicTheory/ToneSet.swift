/// One note of a scale or chord, with its role relative to the root.
public struct Tone: Hashable, Sendable {
    public let name: NoteName
    public let degree: Degree

    public var isRoot: Bool { degree == Degree(1) }
}

/// A scale or chord built on a concrete root, such as C natural minor.
public struct ToneSet: Hashable, Sendable {
    public let root: NoteName
    public let formula: Formula
    public let tones: [Tone]

    public init(root: NoteName, formula: Formula) {
        self.root = root
        self.formula = formula
        self.tones = formula.degrees.map { Tone(name: root.applying($0), degree: $0) }
    }

    /// Builds on a root given only by pitch class, using the spelling with the fewest
    /// accidentals: D♭ major rather than C♯ major. `tieBreaker` settles F♯ against G♭ major.
    public init(rootPitchClass: Int, formula: Formula, tieBreaker: AccidentalPreference = .sharps) {
        let other: AccidentalPreference = tieBreaker == .sharps ? .flats : .sharps
        let preferred = ToneSet(
            root: NoteName(pitchClass: rootPitchClass, preferring: tieBreaker), formula: formula)
        let alternative = ToneSet(
            root: NoteName(pitchClass: rootPitchClass, preferring: other), formula: formula)
        self = alternative.accidentalCount < preferred.accidentalCount ? alternative : preferred
    }

    /// The tone sounding at this pitch, or nil if the pitch is not in the set.
    public func tone(at pitch: Pitch) -> Tone? {
        tones.first { $0.name.pitchClass == pitch.pitchClass }
    }

    private var accidentalCount: Int { tones.reduce(0) { $0 + abs($1.name.accidental) } }
}

extension ToneSet {
    /// The set as single notes going up from the first root at or above `lowest`. Scales end on
    /// the octave.
    public func ascendingPitches(from lowest: Pitch) -> [Pitch] {
        let start = lowest.transposed(by: (root.pitchClass - lowest.pitchClass).wrapped(to: 12))
        let octave = formula.kind == .scale ? [12] : []
        return (formula.degrees.map(\.semitones) + octave).map { start.transposed(by: $0) }
    }
}
