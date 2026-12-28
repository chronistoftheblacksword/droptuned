/// The seven natural notes.
public enum Letter: Int, CaseIterable, Codable, Sendable {
    case c, d, e, f, g, a, b

    /// Semitones above C.
    public var semitones: Int { [0, 2, 4, 5, 7, 9, 11][rawValue] }

    var symbol: String { ["C", "D", "E", "F", "G", "A", "B"][rawValue] }
}

/// Whether to write black-key notes as sharps or flats when there is no key to decide it.
public enum AccidentalPreference: String, CaseIterable, Codable, Sendable {
    case sharps, flats
}

/// A spelled note without an octave. E♭ and D♯ sound the same but are different names.
public struct NoteName: Hashable, Codable, Sendable {
    public let letter: Letter
    /// Semitones added to the letter: -1 is flat, +1 is sharp.
    public let accidental: Int

    public init(_ letter: Letter, _ accidental: Int = 0) {
        self.letter = letter
        self.accidental = accidental
    }

    /// Spells a pitch class (0 = C) without key context.
    public init(pitchClass: Int, preferring preference: AccidentalPreference) {
        let target = pitchClass.wrapped(to: 12)
        if let natural = Letter.allCases.first(where: { $0.semitones == target }) {
            self.init(natural)
            return
        }
        // Every pitch class that is not natural lies between two naturals.
        let accidental = preference == .sharps ? 1 : -1
        let letter = Letter.allCases.first { $0.semitones == target - accidental }!
        self.init(letter, accidental)
    }

    /// 0 = C through 11 = B.
    public var pitchClass: Int { (letter.semitones + accidental).wrapped(to: 12) }

    /// The note this degree lands on when `self` is the root, with the correct letter.
    public func applying(_ degree: Degree) -> NoteName {
        let steps = letter.rawValue + degree.number - 1
        let target = Letter(rawValue: steps.wrapped(to: 7))!
        let natural = target.semitones + 12 * (steps / 7)
        let wanted = letter.semitones + accidental + degree.semitones
        return NoteName(target, wanted - natural)
    }
}

extension NoteName: CustomStringConvertible {
    public var description: String { letter.symbol + accidentalSymbols(accidental) }
}

func accidentalSymbols(_ accidental: Int) -> String {
    switch accidental {
    case 2: "𝄪"
    case -2: "𝄫"
    default: String(repeating: accidental > 0 ? "♯" : "♭", count: abs(accidental))
    }
}

extension Int {
    /// Remainder that is never negative.
    func wrapped(to modulus: Int) -> Int {
        let remainder = self % modulus
        return remainder < 0 ? remainder + modulus : remainder
    }
}
