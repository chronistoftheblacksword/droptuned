import AVFoundation
import MusicTheory
import OSLog

/// Plays notes with sampled guitar and bass sounds.
@Observable
final class NotePlayer {
    /// True while a scale or chord plays, not for single tapped notes.
    private(set) var isPlayingSequence = false

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let sampler = AVAudioUnitSampler()
    @ObservationIgnored private var loadedProgram: UInt8?
    @ObservationIgnored private var sequence: Task<Void, Never>?
    @ObservationIgnored private var releases: [Pitch: Task<Void, Never>] = [:]

    private static let logger = Logger(subsystem: "ScaleChords", category: "audio")
    private static let velocity: UInt8 = 100
    private static let ringTime = Duration.seconds(2)
    private static let stepTime = Duration.milliseconds(400)

    init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
    }

    /// Loads the instrument's sound ahead of time, so the first note is not late.
    func prepare(for instrument: Instrument) {
        guard loadedProgram != instrument.soundProgram else { return }
        do {
            try Self.loadSound(of: instrument, into: sampler)
            loadedProgram = instrument.soundProgram
        } catch {
            Self.logger.error("Loading the sound failed: \(error)")
        }
    }

    static func loadSound(of instrument: Instrument, into sampler: AVAudioUnitSampler) throws {
        guard let url = Bundle.main.url(forResource: "GuitarAndBass", withExtension: "sf2") else {
            throw CocoaError(.fileNoSuchFile)
        }
        try sampler.loadSoundBankInstrument(
            at: url, program: instrument.soundProgram,
            bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
            bankLSB: UInt8(kAUSampler_DefaultBankLSB))
    }

    func play(_ pitch: Pitch, on instrument: Instrument) {
        stop()
        guard start(for: instrument) else { return }
        strike(pitch)
    }

    /// Plays a scale up and down, or a chord note by note and then together.
    func play(_ toneSet: ToneSet, from lowest: Pitch, on instrument: Instrument) {
        stop()
        guard start(for: instrument) else { return }
        let pitches = toneSet.ascendingPitches(from: lowest)
        let steps: [[Pitch]] =
            switch toneSet.formula.kind {
            case .scale: (pitches + pitches.dropLast().reversed()).map { [$0] }
            case .chord: pitches.map { [$0] } + [pitches]
            }
        isPlayingSequence = true
        sequence = Task {
            // Timed from the start, so that small delays do not add up.
            let clock = ContinuousClock()
            let start = clock.now
            for (index, step) in steps.enumerated() {
                step.forEach(strike)
                let next = start.advanced(by: Self.stepTime * (index + 1))
                try? await clock.sleep(until: next, tolerance: .zero)
                // Whoever cancelled this has already reset the state.
                if Task.isCancelled { return }
            }
            isPlayingSequence = false
        }
    }

    /// Ends a running scale or chord. Notes already struck ring out.
    func stop() {
        sequence?.cancel()
        sequence = nil
        isPlayingSequence = false
    }

    /// Silences everything and frees the audio hardware, for when the app leaves the screen.
    func suspend() {
        stop()
        for (pitch, release) in releases {
            release.cancel()
            sampler.stopNote(UInt8(pitch.midi), onChannel: 0)
        }
        releases = [:]
        engine.pause()
    }

    private func start(for instrument: Instrument) -> Bool {
        prepare(for: instrument)
        guard loadedProgram == instrument.soundProgram else { return false }
        if engine.isRunning { return true }
        do {
            // Audible with the silent switch on, and mixed with a backing track from another app.
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, options: .mixWithOthers)
            try session.setActive(true)
            try engine.start()
            return true
        } catch {
            Self.logger.error("Starting audio failed: \(error)")
            return false
        }
    }

    private func strike(_ pitch: Pitch) {
        let note = UInt8(pitch.midi)
        // A pending release of the same note would cut the new one short.
        if let pending = releases[pitch] {
            pending.cancel()
            sampler.stopNote(note, onChannel: 0)
        }
        sampler.startNote(note, withVelocity: Self.velocity, onChannel: 0)
        releases[pitch] = Task {
            try? await Task.sleep(for: Self.ringTime)
            if Task.isCancelled { return }
            sampler.stopNote(note, onChannel: 0)
            releases[pitch] = nil
        }
    }
}

extension Instrument {
    /// Preset number in GuitarAndBass.sf2.
    var soundProgram: UInt8 {
        switch self {
        case .guitar6, .guitar7: 27  // Clean Guitar
        case .bass4, .bass5, .bass6: 33  // Fingered Bass
        }
    }
}
