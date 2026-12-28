/// A scale or chord described by its degrees, independent of any root.
///
/// `id` is stable and meant for saving; `name` is for display and may change.
public struct Formula: Hashable, Identifiable, Sendable {
    public enum Kind: Sendable { case scale, chord }

    public let id: String
    public let name: String
    public let kind: Kind
    public let degrees: [Degree]
    /// What follows the root in a chord symbol, such as "m7". Nil for scales.
    public let symbol: String?
}

extension Formula {
    private static func scale(_ id: String, _ name: String, _ degrees: [Degree]) -> Formula {
        Formula(id: id, name: name, kind: .scale, degrees: degrees, symbol: nil)
    }

    private static func chord(
        _ id: String, _ name: String, _ symbol: String, _ degrees: [Degree]
    ) -> Formula {
        Formula(id: id, name: name, kind: .chord, degrees: degrees, symbol: symbol)
    }

    // MARK: Scales

    public static let major = scale("major", "Major (Ionian)", [1, 2, 3, 4, 5, 6, 7])
    public static let naturalMinor = scale(
        "natural-minor", "Natural Minor (Aeolian)", [1, 2, .flat(3), 4, 5, .flat(6), .flat(7)])

    private static let majorAndMinor: [Formula] = [
        major,
        naturalMinor,
        scale("harmonic-minor", "Harmonic Minor", [1, 2, .flat(3), 4, 5, .flat(6), 7]),
        scale("melodic-minor", "Melodic Minor", [1, 2, .flat(3), 4, 5, 6, 7]),
    ]

    private static let pentatonicAndBlues: [Formula] = [
        scale("major-pentatonic", "Major Pentatonic", [1, 2, 3, 5, 6]),
        scale("minor-pentatonic", "Minor Pentatonic", [1, .flat(3), 4, 5, .flat(7)]),
        scale("major-blues", "Major Blues", [1, 2, .flat(3), 3, 5, 6]),
        scale("minor-blues", "Minor Blues", [1, .flat(3), 4, .flat(5), 5, .flat(7)]),
    ]

    /// Ionian and Aeolian are listed as major and natural minor.
    private static let modes: [Formula] = [
        scale("dorian", "Dorian", [1, 2, .flat(3), 4, 5, 6, .flat(7)]),
        scale("phrygian", "Phrygian", [1, .flat(2), .flat(3), 4, 5, .flat(6), .flat(7)]),
        scale("lydian", "Lydian", [1, 2, 3, .sharp(4), 5, 6, 7]),
        scale("mixolydian", "Mixolydian", [1, 2, 3, 4, 5, 6, .flat(7)]),
        scale("locrian", "Locrian", [1, .flat(2), .flat(3), 4, .flat(5), .flat(6), .flat(7)]),
    ]

    public static let scales = majorAndMinor + pentatonicAndBlues + modes

    // MARK: Chords

    public static let chords: [Formula] = [
        chord("maj", "Major", "", [1, 3, 5]),
        chord("min", "Minor", "m", [1, .flat(3), 5]),
        chord("5", "Power Chord (5)", "5", [1, 5]),
        chord("dim", "Diminished", "°", [1, .flat(3), .flat(5)]),
        chord("aug", "Augmented", "+", [1, 3, .sharp(5)]),
        chord("sus2", "Suspended 2nd", "sus2", [1, 2, 5]),
        chord("sus4", "Suspended 4th", "sus4", [1, 4, 5]),
        chord("6", "Major 6th", "6", [1, 3, 5, 6]),
        chord("min6", "Minor 6th", "m6", [1, .flat(3), 5, 6]),
        chord("7", "Dominant 7th", "7", [1, 3, 5, .flat(7)]),
        chord("maj7", "Major 7th", "maj7", [1, 3, 5, 7]),
        chord("min7", "Minor 7th", "m7", [1, .flat(3), 5, .flat(7)]),
        chord("min7b5", "Half-Diminished (m7♭5)", "m7♭5", [1, .flat(3), .flat(5), .flat(7)]),
        chord("dim7", "Diminished 7th", "°7", [1, .flat(3), .flat(5), Degree(7, -2)]),
        chord("min-maj7", "Minor-Major 7th", "mMaj7", [1, .flat(3), 5, 7]),
        chord("aug-maj7", "Augmented Major 7th", "+maj7", [1, 3, .sharp(5), 7]),
        chord("add9", "Added 9th", "add9", [1, 3, 5, 9]),
        chord("9", "Dominant 9th", "9", [1, 3, 5, .flat(7), 9]),
        chord("maj9", "Major 9th", "maj9", [1, 3, 5, 7, 9]),
        chord("min9", "Minor 9th", "m9", [1, .flat(3), 5, .flat(7), 9]),
    ]

    static let triads = chords.filter { ["maj", "min", "dim", "aug"].contains($0.id) }
    static let sevenths = chords.filter {
        ["7", "maj7", "min7", "min7b5", "dim7", "min-maj7", "aug-maj7"].contains($0.id)
    }

    // MARK: Groups

    /// A headed section of a selection list.
    public struct Group: Identifiable, Sendable {
        public let name: String
        public let formulas: [Formula]

        public var id: String { name }
    }

    /// All scales and chords in the order to offer them.
    public static let groups = [
        Group(name: "Major and Minor", formulas: majorAndMinor),
        Group(name: "Pentatonic and Blues", formulas: pentatonicAndBlues),
        Group(name: "Modes", formulas: modes),
        Group(name: "Chords", formulas: chords),
    ]
}
