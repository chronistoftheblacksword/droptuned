import AVFoundation
import MusicTheory
import OSLog

/// Plays notes with sampled guitar and bass sounds.
@Observable
final class NotePlayer {
    /// True while a scale or chord plays, not for single tapped notes.
    private(set) var isPlayingSequence = false
    /// The notes of the current step, for showing them on the neck.
    private(set) var playingPitches: Set<Pitch> = []

    /// Notes per minute. Can change while playing.
    var tempo: Int {
        didSet { defaults.set(tempo, forKey: Self.tempoKey) }
    }
    /// Starts over at the end. Can change while playing.
    var isLooping: Bool {
        didSet { defaults.set(isLooping, forKey: Self.loopKey) }
    }

    static let tempoRange = 40...300
    private static let defaultTempo = 150
    private static let tempoKey = "tempo"
    private static let loopKey = "loop"

    @ObservationIgnored private let defaults: UserDefaults

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let sampler = AVAudioUnitSampler()
    @ObservationIgnored private var loadedProgram: UInt8?
    @ObservationIgnored private var sequence: Task<Void, Never>?
    @ObservationIgnored private var releases: [Pitch: Task<Void, Never>] = [:]

    private static let logger = Logger(subsystem: "ScaleChords", category: "audio")
    private static let velocity: UInt8 = 100
    private static let ringTime = Duration.seconds(2)

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.object(forKey: Self.tempoKey) as? Int ?? Self.defaultTempo
        tempo = min(max(saved, Self.tempoRange.lowerBound), Self.tempoRange.upperBound)
        isLooping = defaults.bool(forKey: Self.loopKey)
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

    /// Plays steps at an even pace. The notes of one step sound together.
    func play(_ steps: [[Pitch]], on instrument: Instrument) {
        stop()
        guard start(for: instrument) else { return }
        isPlayingSequence = true
        sequence = Task {
            let clock = ContinuousClock()
            var next = clock.now
            var index = 0
            while index < steps.count {
                playingPitches = Set(steps[index])
                steps[index].forEach(strike)
                // Counted from the planned time, so that small delays do not add up. After a long
                // one, carry on from now instead of rushing to catch up.
                let stepTime = Duration.seconds(60) / tempo
                if clock.now - next > stepTime { next = clock.now }
                next += stepTime
                try? await clock.sleep(until: next, tolerance: .zero)
                // Whoever cancelled this has already reset the state.
                if Task.isCancelled { return }
                index += 1
                if index == steps.count, isLooping {
                    // Going up and down ends where it began. Do not play that note twice.
                    index = steps.count > 1 && steps.first == steps.last ? 1 : 0
                }
            }
            stop()
        }
    }

    /// Ends a running scale or chord. Notes already struck ring out.
    func stop() {
        sequence?.cancel()
        sequence = nil
        isPlayingSequence = false
        playingPitches = []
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
