/// A place on the neck that belongs to the shown scale or chord.
public struct FretPosition: Hashable, Sendable {
    /// Index into `Tuning.strings`, so 0 is the thickest string.
    public let string: Int
    /// 0 is the open string.
    public let fret: Int
    public let pitch: Pitch
    public let tone: Tone
}

/// A neck: a tuning and a number of frets.
public struct Fretboard: Hashable, Sendable {
    public let tuning: Tuning
    public let fretCount: Int

    public init(tuning: Tuning, fretCount: Int = 24) {
        precondition(fretCount >= 0, "Fret count cannot be negative")
        self.tuning = tuning
        self.fretCount = fretCount
    }

    public func pitch(string: Int, fret: Int) -> Pitch {
        tuning.strings[string].transposed(by: fret)
    }

    /// Every position on the neck that sounds a tone of the set, by string and then fret.
    public func positions(of toneSet: ToneSet) -> [FretPosition] {
        tuning.strings.indices.flatMap { string in
            (0...fretCount).compactMap { fret in
                let pitch = pitch(string: string, fret: fret)
                return toneSet.tone(at: pitch).map {
                    FretPosition(string: string, fret: fret, pitch: pitch, tone: $0)
                }
            }
        }
    }
}
