import Testing

@testable import MusicTheory

private func formula(_ id: String) throws -> Formula {
    try #require((Formula.scales + Formula.chords).first { $0.id == id })
}

/// Frets per string from the lowest, such as "5 8 | 5 7".
private func tab(_ position: HandPosition, strings: Int) -> String {
    (0..<strings).map { string in
        position.places.filter { $0.string == string }.map { "\($0.fret)" }.joined(separator: " ")
    }.joined(separator: " | ")
}

/// The five boxes as found in any guitar method, plus shapes worked out by hand.
@Test(arguments: [
    (Instrument.guitar6, NoteName(.a), "minor-pentatonic", 1, "5 8 | 5 7 | 5 7 | 5 7 | 5 8 | 5 8"),
    (.guitar6, NoteName(.a), "minor-pentatonic", 2, "8 10 | 7 10 | 7 10 | 7 9 | 8 10 | 8 10"),
    (.guitar6, NoteName(.a), "minor-pentatonic", 3, "10 12 | 10 12 | 10 12 | 9 12 | 10 13 | 10 12"),
    (.guitar6, NoteName(.a), "minor-pentatonic", 4, "0 3 | 0 3 | 0 2 | 0 2 | 1 3 | 0 3"),
    (.guitar6, NoteName(.a), "minor-pentatonic", 5, "3 5 | 3 5 | 2 5 | 2 5 | 3 5 | 3 5"),
    (.guitar6, NoteName(.a), "minor-blues", 1, "5 8 | 5 6 7 | 5 7 | 5 7 8 | 5 8 | 5 8"),
    (.guitar6, NoteName(.e), "major", 1, "0 2 4 | 0 2 4 | 1 2 4 | 1 2 | 0 2 4 | 0 2 4"),
    (.guitar6, NoteName(.e), "natural-minor", 1, "0 2 3 | 0 2 3 | 0 2 4 | 0 2 | 0 1 3 | 0 2 3"),
    (.guitar6, NoteName(.g), "major", 6, "0 2 3 | 0 2 3 | 0 2 4 | 0 2 | 0 1 3 | 0 2 3"),
    (.bass4, NoteName(.c), "major", 1, "8 10 | 7 8 10 | 7 9 10 | 7 9 10"),
    (.bass4, NoteName(.c), "natural-minor", 1, "8 10 11 | 8 10 11 | 8 10 | 7 8 10"),
    (.guitar6, NoteName(.c), "maj", 1, "8 | 7 10 | 10 | 9 | 8 | 8"),
])
func matchesKnownShapes(
    instrument: Instrument, root: NoteName, id: String, number: Int, expected: String
) throws {
    let positions = Fretboard(tuning: instrument.standardTuning)
        .handPositions(of: ToneSet(root: root, formula: try formula(id)))
    let position = try #require(positions.first { $0.number == number })
    #expect(tab(position, strings: instrument.stringCount) == expected)
}

@Test func leavesOutNoTonesOnAnyInstrumentAndTuning() {
    for instrument in Instrument.allCases {
        for tuning in instrument.tunings {
            let fretboard = Fretboard(tuning: tuning)
            for formula in Formula.scales + Formula.chords {
                let toneSet = ToneSet(root: NoteName(.c), formula: formula)
                let positions = fretboard.handPositions(of: toneSet)
                let context = "\(instrument) \(tuning.name) \(formula.name)"
                #expect(!positions.isEmpty, "\(context)")
                #expect(
                    Set(positions.map(\.number)).count == formula.degrees.count, "\(context)")
                for position in positions {
                    let played = position.places.map(\.pitch.midi)
                    let all = (played.first!...played.last!).filter {
                        toneSet.tone(at: Pitch(midi: $0)) != nil
                    }
                    #expect(played == all, "\(context) \(position.number)")
                    #expect(position.frets.lowerBound >= 0 && position.frets.upperBound <= 24)
                }
            }
        }
    }
}

@Test func everyKeyHasAPositionAtTheNut() {
    for instrument in Instrument.allCases {
        let fretboard = Fretboard(tuning: instrument.standardTuning)
        for formula in Formula.scales where formula.degrees.count == 7 {
            for pitchClass in 0..<12 {
                let toneSet = ToneSet(rootPitchClass: pitchClass, formula: formula)
                let first = fretboard.handPositions(of: toneSet).first
                #expect((first?.startFret ?? 99) <= 2, "\(instrument) \(toneSet.root) \(formula.name)")
            }
        }
    }
}

@Test func staysWithinFiveFretsInStandardTuning() {
    for instrument in Instrument.allCases {
        let fretboard = Fretboard(tuning: instrument.standardTuning)
        for formula in Formula.scales {
            for position in fretboard.handPositions(of: ToneSet(root: NoteName(.c), formula: formula)) {
                #expect(position.frets.count <= 5, "\(instrument) \(formula.name) \(position.frets)")
            }
        }
    }
}

@Test func hasNoPositionsWhereTheStringsAreTooFarApart() {
    let tuning = Tuning(name: "Odd", midi: [28, 76])
    let positions = Fretboard(tuning: tuning)
        .handPositions(of: ToneSet(root: NoteName(.c), formula: .major))
    #expect(positions.isEmpty)
}

@Test func threeNotesPerString() throws {
    let fretboard = Fretboard(tuning: Instrument.guitar6.standardTuning)
    let gMajor = ToneSet(root: NoteName(.g), formula: .major)
    let positions = fretboard.handPositions(of: gMajor, system: .threeNotesPerString)
    #expect(tab(try #require(positions.first { $0.startFret == 3 }), strings: 6)
        == "3 5 7 | 3 5 7 | 4 5 7 | 4 5 7 | 5 7 8 | 5 7 8")
    #expect(Set(positions.map(\.number)) == Set(1...7))

    // Too few notes for three on a string, so the boxes stay as they are.
    let pentatonic = ToneSet(root: NoteName(.a), formula: try formula("minor-pentatonic"))
    #expect(
        fretboard.handPositions(of: pentatonic, system: .threeNotesPerString)
            == fretboard.handPositions(of: pentatonic))
}

@Test func threeNotesPerStringWorksOnAnyInstrumentAndTuning() {
    for instrument in Instrument.allCases {
        for tuning in instrument.tunings {
            for formula in Formula.scales where formula.degrees.count == 7 {
                let positions = Fretboard(tuning: tuning).handPositions(
                    of: ToneSet(root: NoteName(.c), formula: formula), system: .threeNotesPerString)
                let context = "\(instrument) \(tuning.name) \(formula.name)"
                #expect(Set(positions.map(\.number)).count == 7, "\(context)")
                #expect(positions.allSatisfy { $0.places.count == 3 * instrument.stringCount })
            }
        }
    }
}
