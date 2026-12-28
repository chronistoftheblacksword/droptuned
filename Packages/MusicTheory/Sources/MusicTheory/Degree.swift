/// A step of a scale or chord relative to the major scale, such as 5, ♭3 or ♯4.
public struct Degree: Hashable, Codable, Sendable {
    /// Position in the major scale, starting at 1. Chord extensions go past 7, e.g. 9.
    public let number: Int
    public let accidental: Int

    public init(_ number: Int, _ accidental: Int = 0) {
        precondition(number >= 1, "Degrees start at 1")
        self.number = number
        self.accidental = accidental
    }

    /// Distance from the root.
    public var semitones: Int {
        let index = number - 1
        return Letter(rawValue: index % 7)!.semitones + 12 * (index / 7) + accidental
    }
}

extension Degree: CustomStringConvertible {
    public var description: String { accidentalSymbols(accidental) + String(number) }
}

extension Degree {
    static func flat(_ number: Int) -> Degree { Degree(number, -1) }
    static func sharp(_ number: Int) -> Degree { Degree(number, 1) }
}

extension Degree: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int) { self.init(value) }
}
