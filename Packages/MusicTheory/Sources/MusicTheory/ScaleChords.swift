extension ToneSet {
    /// Chord symbol such as "E♭maj7". Nil for a scale.
    public var chordSymbol: String? { formula.symbol.map { root.description + $0 } }

    /// The triads made only of notes of this scale, in scale order.
    public var triadsInScale: [ToneSet] { chordsInScale(Formula.triads) }

    /// The seventh chords made only of notes of this scale, in scale order.
    public var seventhsInScale: [ToneSet] { chordsInScale(Formula.sevenths) }

    /// Compares spelled names, not sounds. A minor has C+ in its harmonic form, but not the
    /// equal-sounding E+, whose B♯ the scale does not contain.
    private func chordsInScale(_ formulas: [Formula]) -> [ToneSet] {
        let names = Set(tones.map(\.name))
        return tones.flatMap { tone in
            formulas.map { ToneSet(root: tone.name, formula: $0) }
                .filter { names.isSuperset(of: $0.tones.map(\.name)) }
        }
    }
}
