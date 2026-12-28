import Testing

@testable import MusicTheory

private func pitches(_ midi: [Int]) -> [Pitch] { midi.map(Pitch.init(midi:)) }

@Test(arguments: [
    ([48, 52, 55], ["C"]),
    ([40, 48, 55], ["C/E"]),
    ([40, 47, 52, 55, 59, 64], ["Em"]),  // open E minor on guitar
    ([48, 52, 55, 57], ["C6", "Am7/C"]),
    ([45, 48, 52, 55], ["Am7", "C6/A"]),
    ([23, 30], ["B5"]),
    ([30, 23], ["B5"]),
    ([48, 53, 55], ["Csus4", "Fsus2/C"]),
    ([48, 49, 50], []),
    ([], []),
])
func namesChords(midi: [Int], expected: [String]) {
    #expect(ToneSet.chords(matching: pitches(midi)).map(\.symbol) == expected)
}

@Test func findsScalesFromTheLowestNote() {
    let found = ToneSet.scales(containing: pitches([45, 48, 50, 52, 55]))  // A C D E G
    #expect(found.first?.formula.id == "minor-pentatonic")
    #expect(found.allSatisfy { $0.root == NoteName(.a) })
    #expect(Set(found.map(\.formula.id)) == [
        "minor-pentatonic", "minor-blues", "natural-minor", "dorian", "phrygian",
    ])
}

@Test func everyChordAndScaleFindsItself() {
    for pitchClass in 0..<12 {
        for formula in Formula.chords {
            let chord = ToneSet(rootPitchClass: pitchClass, formula: formula)
            let notes = chord.ascendingPitches(from: Pitch(midi: 40))
            #expect(ToneSet.chords(matching: notes).first?.chord == chord, "\(chord.root) \(formula.name)")
        }
        for formula in Formula.scales {
            let scale = ToneSet(rootPitchClass: pitchClass, formula: formula)
            let notes = scale.ascendingPitches(from: Pitch(midi: 40))
            #expect(ToneSet.scales(containing: notes).first == scale, "\(scale.root) \(formula.name)")
        }
    }
}
