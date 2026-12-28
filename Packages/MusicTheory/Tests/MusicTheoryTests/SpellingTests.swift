import Testing

@testable import MusicTheory

private func formula(_ id: String) throws -> Formula {
    try #require((Formula.scales + Formula.chords).first { $0.id == id })
}

private func spelled(_ toneSet: ToneSet) -> String {
    toneSet.tones.map(\.name.description).joined(separator: " ")
}

@Test(arguments: [
    (NoteName(.c), "natural-minor", "C D E♭ F G A♭ B♭"),
    (NoteName(.c), "major", "C D E F G A B"),
    (NoteName(.f, 1), "major", "F♯ G♯ A♯ B C♯ D♯ E♯"),
    (NoteName(.g, -1), "major", "G♭ A♭ B♭ C♭ D♭ E♭ F"),
    (NoteName(.b), "locrian", "B C D E F G A"),
    (NoteName(.a), "harmonic-minor", "A B C D E F G♯"),
    (NoteName(.g, 1), "harmonic-minor", "G♯ A♯ B C♯ D♯ E F𝄪"),
    (NoteName(.a), "minor-pentatonic", "A C D E G"),
    (NoteName(.e, -1), "major-pentatonic", "E♭ F G B♭ C"),
    (NoteName(.e), "minor-blues", "E G A B♭ B D"),
    (NoteName(.b), "dim7", "B D F A♭"),
    (NoteName(.c), "dim7", "C E♭ G♭ B𝄫"),
    (NoteName(.b, -1), "9", "B♭ D F A♭ C"),
])
func spellsNotesForTheKey(root: NoteName, id: String, expected: String) throws {
    #expect(spelled(ToneSet(root: root, formula: try formula(id))) == expected)
}

@Test func labelsDegrees() {
    let labels = Formula.naturalMinor.degrees.map(\.description)
    #expect(labels == ["1", "2", "♭3", "4", "5", "♭6", "♭7"])
}

@Test func picksTheSimplestRootSpelling() {
    #expect(ToneSet(rootPitchClass: 1, formula: .major).root == NoteName(.d, -1))
    #expect(ToneSet(rootPitchClass: 1, formula: .naturalMinor).root == NoteName(.c, 1))
    #expect(ToneSet(rootPitchClass: 6, formula: .major).root == NoteName(.f, 1))
    #expect(
        ToneSet(rootPitchClass: 6, formula: .major, tieBreaker: .flats).root == NoteName(.g, -1))
}

@Test func spelledNotesSoundAtTheirDegree() {
    for formula in Formula.scales + Formula.chords {
        for letter in Letter.allCases {
            for accidental in -1...1 {
                let root = NoteName(letter, accidental)
                for tone in ToneSet(root: root, formula: formula).tones {
                    let expected = (root.pitchClass + tone.degree.semitones) % 12
                    #expect(tone.name.pitchClass == expected, "\(root) \(formula.name)")
                }
            }
        }
    }
}

@Test func everyFormulaIsOfferedOnce() {
    let offered = Formula.groups.flatMap(\.formulas).map(\.id)
    #expect(offered.sorted() == (Formula.scales + Formula.chords).map(\.id).sorted())
}

@Test func formulasAreWellFormed() {
    let all = Formula.scales + Formula.chords
    #expect(Set(all.map(\.id)).count == all.count)
    for formula in all {
        let semitones = formula.degrees.map(\.semitones)
        #expect(formula.degrees.first == Degree(1), "\(formula.name)")
        #expect(semitones == Set(semitones).sorted(), "\(formula.name)")
    }
}

@Test func ascendsFromTheLowestRootOnTheNeck() throws {
    let lowE = Pitch(midi: 40)
    let cMajor = ToneSet(root: NoteName(.c), formula: .major)
    #expect(cMajor.ascendingPitches(from: lowE).map(\.midi) == [48, 50, 52, 53, 55, 57, 59, 60])

    let eAdd9 = ToneSet(root: NoteName(.e), formula: try formula("add9"))
    #expect(eAdd9.ascendingPitches(from: lowE).map(\.midi) == [40, 44, 47, 54])
}
