import Foundation
import Testing

@testable import MusicTheory

private func openStrings(_ tuning: Tuning) -> String {
    tuning.strings.map { "\($0.name(preferring: .flats))\($0.octave)" }.joined(separator: " ")
}

@Test(arguments: [
    (Instrument.guitar6, "Standard", "E2 A2 D3 G3 B3 E4"),
    (.guitar6, "Half Step Down", "E♭2 A♭2 D♭3 G♭3 B♭3 E♭4"),
    (.guitar6, "Drop D", "D2 A2 D3 G3 B3 E4"),
    (.guitar7, "Standard", "B1 E2 A2 D3 G3 B3 E4"),
    (.guitar7, "Full Step Down", "A1 D2 G2 C3 F3 A3 D4"),
    (.guitar7, "Drop A", "A1 E2 A2 D3 G3 B3 E4"),
    (.bass4, "Standard", "E1 A1 D2 G2"),
    (.bass4, "Drop D", "D1 A1 D2 G2"),
    (.bass5, "Standard", "B0 E1 A1 D2 G2"),
    (.bass5, "Full Step Down", "A0 D1 G1 C2 F2"),
    (.bass6, "Standard", "B0 E1 A1 D2 G2 C3"),
])
func builtInTunings(instrument: Instrument, name: String, expected: String) throws {
    let tuning = try #require(instrument.tunings.first { $0.name == name })
    #expect(openStrings(tuning) == expected)
}

@Test func dropDIsOnlyOfferedWhereTheLowestStringIsE() {
    let instruments = Instrument.allCases.filter { $0.tunings.contains { $0.name == "Drop D" } }
    #expect(instruments == [.guitar6, .bass4])
}

@Test func cMinorOnFiveStringBassAFullStepDown() throws {
    let tuning = try #require(Instrument.bass5.tunings.first { $0.name == "Full Step Down" })
    let positions = Fretboard(tuning: tuning)
        .positions(of: ToneSet(root: NoteName(.c), formula: .naturalMinor))

    // Lowest string (A), first octave, worked out by hand.
    let lowest = positions.filter { $0.string == 0 && $0.fret <= 12 }
    #expect(lowest.map(\.fret) == [1, 3, 5, 6, 8, 10, 11])
    #expect(lowest.map(\.tone.name.description) == ["B♭", "C", "D", "E♭", "F", "G", "A♭"])
    #expect(lowest.map(\.tone.degree.description) == ["♭7", "1", "2", "♭3", "4", "5", "♭6"])

    let roots = positions.filter { $0.tone.isRoot && $0.fret <= 12 }
    #expect(roots.map { [$0.string, $0.fret] } == [[0, 3], [1, 10], [2, 5], [3, 0], [3, 12], [4, 7]])
}

@Test func includesOpenStringAndLastFret() {
    let tuning = Tuning(name: "One string", midi: [36])
    let positions = Fretboard(tuning: tuning, fretCount: 24)
        .positions(of: ToneSet(root: NoteName(.c), formula: .major))
    #expect(positions.first?.fret == 0)
    #expect(positions.last?.fret == 24)
    #expect(positions.count == 15)
}

@Test func customTuningSurvivesSaving() throws {
    let tuning = Tuning(name: "Open G", midi: [38, 43, 50, 55, 59, 62])
    let data = try JSONEncoder().encode(tuning)
    #expect(try JSONDecoder().decode(Tuning.self, from: data) == tuning)
}
