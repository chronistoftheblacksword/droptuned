import MusicTheory
import Testing

@testable import ScaleChords

/// Uses the real audio output, so these are briefly audible.
@Suite(.serialized)
struct NotePlayerTests {
    private let powerChord = Formula.chords.first { $0.id == "5" }!
    private let lowE = Pitch(midi: 40)

    @Test func sequenceEndsByItself() async throws {
        let player = NotePlayer()
        player.play(ToneSet(root: NoteName(.e), formula: powerChord), from: lowE, on: .guitar6)
        #expect(player.isPlayingSequence)
        // Takes about 1.2 s, but other tests can keep the main thread busy.
        let deadline = ContinuousClock.now + .seconds(20)
        while player.isPlayingSequence && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(!player.isPlayingSequence)
    }

    @Test func tappingANoteEndsTheSequence() {
        let player = NotePlayer()
        player.play(ToneSet(root: NoteName(.e), formula: .major), from: lowE, on: .guitar6)
        player.play(lowE, on: .guitar6)
        #expect(!player.isPlayingSequence)
        player.suspend()
    }
}
