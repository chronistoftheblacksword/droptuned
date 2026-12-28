import AVFoundation
import Foundation
import MusicTheory
import Testing

@testable import ScaleChords

/// Uses the real audio output, so these are briefly audible.
@Suite(.serialized)
struct NotePlayerTests {
    private let defaults: UserDefaults
    private let player: NotePlayer
    private let low = Pitch(midi: 40)
    private let high = Pitch(midi: 47)

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        player = NotePlayer(defaults: defaults)
        player.tempo = 300
    }

    @Test func showsEachStepAndEndsByItself() async throws {
        player.play([[low], [high], [low, high]], on: .guitar6)
        #expect(player.isPlayingSequence)
        #expect(try await shown(until: { !player.isPlayingSequence })
            == [[low], [high], [low, high], []])
    }

    @Test func loopsWithoutRepeatingTheTurningPoint() async throws {
        player.isLooping = true
        player.play([[low], [high], [low]], on: .guitar6)
        var changes = 0
        let shown = try await shown(until: {
            changes += 1
            if changes == 6 { player.isLooping = false }
            return !player.isPlayingSequence
        })
        // A repeated low note would show up as a missing change here.
        #expect(shown.count >= 6)
        #expect(shown.last == [])
        for (first, second) in zip(shown, shown.dropFirst()) { #expect(first != second) }
    }

    @Test func tappingANoteEndsTheSequence() {
        player.play([[low], [low], [low]], on: .guitar6)
        player.play(low, on: .guitar6)
        #expect(!player.isPlayingSequence)
        #expect(player.playingPitches.isEmpty)
        player.suspend()
    }

    @Test func stopsWhenHeadphonesAreUnpluggedOrACallComesIn() async throws {
        let center = NotificationCenter.default
        let unplugged = AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        player.isLooping = true

        player.play([[low], [high]], on: .guitar6)
        center.post(
            name: AVAudioSession.routeChangeNotification, object: nil,
            userInfo: [AVAudioSessionRouteChangeReasonKey: unplugged])
        #expect(!player.isPlayingSequence)

        player.play([[low], [high]], on: .guitar6)
        center.post(name: AVAudioSession.interruptionNotification, object: nil)
        #expect(!player.isPlayingSequence)
    }

    @Test func playsAgainAfterAudioServicesRestart() {
        player.play([[low], [high]], on: .guitar6)
        NotificationCenter.default.post(
            name: AVAudioSession.mediaServicesWereResetNotification, object: nil)
        #expect(!player.isPlayingSequence)
        player.play([[low], [high]], on: .guitar6)
        #expect(player.isPlayingSequence)
        player.suspend()
    }

    @Test func remembersTempoAndLoop() {
        player.tempo = 85
        player.isLooping = true
        let relaunched = NotePlayer(defaults: defaults)
        #expect(relaunched.tempo == 85)
        #expect(relaunched.isLooping)
    }

    @Test func ignoresAnImpossibleSavedTempo() {
        defaults.set(0, forKey: "tempo")
        #expect(NotePlayer(defaults: defaults).tempo == 40)
    }

    /// Collects `playingPitches` every time they change. `isDone` runs once per change.
    private func shown(until isDone: () -> Bool) async throws -> [Set<Pitch>] {
        var result: [Set<Pitch>] = []
        // Other tests can keep the main thread busy, so be generous.
        let deadline = ContinuousClock.now + .seconds(30)
        while ContinuousClock.now < deadline {
            if player.playingPitches != result.last ?? [] {
                result.append(player.playingPitches)
                if isDone() { return result }
            }
            try await Task.sleep(for: .milliseconds(5))
        }
        Issue.record("Still playing after 30 seconds")
        return result
    }
}
