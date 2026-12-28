/// A sounding pitch, stored as a MIDI note number (60 = C4, middle C).
public struct Pitch: Hashable, Comparable, Codable, Sendable {
    public let midi: Int

    public init(midi: Int) { self.midi = midi }

    /// 0 = C through 11 = B.
    public var pitchClass: Int { midi.wrapped(to: 12) }

    /// Scientific octave number, where middle C is in octave 4.
    public var octave: Int { (midi - pitchClass) / 12 - 1 }

    public func transposed(by semitones: Int) -> Pitch { Pitch(midi: midi + semitones) }

    public func name(preferring preference: AccidentalPreference) -> NoteName {
        NoteName(pitchClass: pitchClass, preferring: preference)
    }

    public static func < (lhs: Pitch, rhs: Pitch) -> Bool { lhs.midi < rhs.midi }
}
