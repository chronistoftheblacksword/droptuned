import Testing

@testable import MusicTheory

private func symbols(_ chords: [ToneSet]) -> String {
    chords.compactMap(\.chordSymbol).joined(separator: " ")
}

@Test(arguments: [
    (NoteName(.c), "major", "C Dm Em F G Am B°", "Cmaj7 Dm7 Em7 Fmaj7 G7 Am7 Bm7♭5"),
    (NoteName(.c), "natural-minor", "Cm D° E♭ Fm Gm A♭ B♭",
        "Cm7 Dm7♭5 E♭maj7 Fm7 Gm7 A♭maj7 B♭7"),
    (NoteName(.a), "harmonic-minor", "Am B° C+ Dm E F G♯°",
        "AmMaj7 Bm7♭5 C+maj7 Dm7 E7 Fmaj7 G♯°7"),
    (NoteName(.c), "melodic-minor", "Cm Dm E♭+ F G A° B°",
        "CmMaj7 Dm7 E♭+maj7 F7 G7 Am7♭5 Bm7♭5"),
    (NoteName(.a), "minor-pentatonic", "Am C", "Am7"),
])
func findsTheChordsOfAScale(root: NoteName, id: String, triads: String, sevenths: String) throws {
    let formula = try #require(Formula.scales.first { $0.id == id })
    let scale = ToneSet(root: root, formula: formula)
    #expect(symbols(scale.triadsInScale) == triads)
    #expect(symbols(scale.seventhsInScale) == sevenths)
}

@Test func everyScaleHasChordsOnEveryRoot() {
    for formula in Formula.scales {
        for pitchClass in 0..<12 {
            let scale = ToneSet(rootPitchClass: pitchClass, formula: formula)
            #expect(!scale.triadsInScale.isEmpty, "\(scale.root) \(formula.name)")
            if formula.degrees.count == 7 {
                #expect(scale.triadsInScale.count == 7, "\(scale.root) \(formula.name)")
                #expect(scale.seventhsInScale.count == 7, "\(scale.root) \(formula.name)")
            }
        }
    }
}
