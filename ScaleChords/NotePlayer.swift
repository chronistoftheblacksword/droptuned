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

    /// Clicks on every beat, with an accent on the first of four.
    var isClickOn: Bool {
        didSet { defaults.set(isClickOn, forKey: Self.clickKey) }
    }
    /// Clicks four beats before the first note.
    var countsIn: Bool {
        didSet { defaults.set(countsIn, forKey: Self.countInKey) }
    }
    /// When off, the notes only light up, for playing them yourself.
    var playsNotes: Bool {
        didSet { defaults.set(playsNotes, forKey: Self.notesKey) }
    }

    static let tempoRange = 40...300
    static let tempoStep = 5
    private static let beatsPerBar = 4
    private static let defaultTempo = 150
    private static let tempoKey = "tempo"
    private static let loopKey = "loop"
    private static let clickKey = "click"
    private static let countInKey = "countIn"
    private static let notesKey = "playsNotes"

    @ObservationIgnored private let defaults: UserDefaults

    @ObservationIgnored private var engine = AVAudioEngine()
    @ObservationIgnored private var sampler = AVAudioUnitSampler()
    @ObservationIgnored private var loadedProgram: UInt8?
    @ObservationIgnored private var clicker = AVAudioPlayerNode()
    @ObservationIgnored private let accentedClick = ClickSound.buffer(frequency: 1_600)
    @ObservationIgnored private let click = ClickSound.buffer(frequency: 1_100)
    @ObservationIgnored private var sequence: Task<Void, Never>?
    @ObservationIgnored private var steps: [[Pitch]] = []
    @ObservationIgnored private var nextStep = 0
    @ObservationIgnored private var releases: [Pitch: Task<Void, Never>] = [:]

    private static let logger = Logger(subsystem: "ScaleChords", category: "audio")
    private static let velocity: UInt8 = 100
    private static let ringTime = Duration.seconds(2)

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.object(forKey: Self.tempoKey) as? Int ?? Self.defaultTempo
        tempo = min(max(saved, Self.tempoRange.lowerBound), Self.tempoRange.upperBound)
        isLooping = defaults.bool(forKey: Self.loopKey)
        isClickOn = defaults.bool(forKey: Self.clickKey)
        countsIn = defaults.bool(forKey: Self.countInKey)
        playsNotes = defaults.object(forKey: Self.notesKey) as? Bool ?? true
        connect()
        observeAudioSystem()
    }

    /// Stays within `tempoRange`.
    func stepTempo(by step: Int) {
        tempo = min(max(tempo + step, Self.tempoRange.lowerBound), Self.tempoRange.upperBound)
    }

    private func connect() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        engine.attach(clicker)
        engine.connect(clicker, to: engine.mainMixerNode, format: ClickSound.format)
    }

    // MARK: Interruptions

    /// The audio engine stops by itself when the outside world changes. Without these, the app
    /// would go on showing notes in silence.
    private func observeAudioSystem() {
        observe(AVAudioSession.interruptionNotification) { player, _ in
            player.stop()
        }
        observe(AVAudioSession.routeChangeNotification) { player, userInfo in
            let reason = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt
            // Unplugged headphones: do not go on playing through the speaker.
            if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                player.stop()
            }
        }
        observe(.AVAudioEngineConfigurationChange) { player, _ in
            player.resumeAfterConfigurationChange()
        }
        observe(AVAudioSession.mediaServicesWereResetNotification) { player, _ in
            player.rebuild()
        }
    }

    private func observe(
        _ name: Notification.Name,
        handler: @escaping @MainActor (NotePlayer, [String: any Sendable]) -> Void
    ) {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
            [weak self] notification in
            // Only the number is needed, and unlike the notification it may cross to the main actor.
            let key = AVAudioSessionRouteChangeReasonKey
            let userInfo = (notification.userInfo?[key] as? UInt).map { [key: $0] } ?? [:]
            MainActor.assumeIsolated {
                if let self { handler(self, userInfo) }
            }
        }
    }

    /// Such as newly connected headphones. Carries on with the next note.
    private func resumeAfterConfigurationChange() {
        guard isPlayingSequence, !engine.isRunning else { return }
        do {
            try engine.start()
        } catch {
            Self.logger.error("Restarting audio failed: \(error)")
            stop()
        }
    }

    /// After iOS restarts its audio services, existing audio objects no longer work.
    private func rebuild() {
        stop()
        releases.values.forEach { $0.cancel() }
        releases = [:]
        engine = AVAudioEngine()
        sampler = AVAudioUnitSampler()
        clicker = AVAudioPlayerNode()
        loadedProgram = nil
        connect()
    }

    // MARK: Playing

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

    /// Sounds notes together, once.
    func strum(_ pitches: [Pitch], on instrument: Instrument) {
        stop()
        guard start(for: instrument) else { return }
        pitches.forEach(strike)
    }

    /// Plays steps at an even pace, one per beat. The notes of one step sound together.
    func play(_ steps: [[Pitch]], on instrument: Instrument) {
        stop()
        guard start(for: instrument) else { return }
        self.steps = steps
        nextStep = 0
        isPlayingSequence = true
        sequence = Task {
            var pulse = Pulse()
            var beat = 0
            if countsIn {
                while beat < Self.beatsPerBar {
                    sound(clickFor: beat)
                    beat += 1
                    await pulse.wait(tempo: tempo)
                    // Whoever cancelled this has already reset the state.
                    if Task.isCancelled { return }
                }
            }
            while nextStep < self.steps.count {
                let step = self.steps[nextStep]
                nextStep += 1
                playingPitches = Set(step)
                if playsNotes { step.forEach(strike) }
                if isClickOn { sound(clickFor: beat) }
                beat += 1
                await pulse.wait(tempo: tempo)
                if Task.isCancelled { return }
                if nextStep == self.steps.count, isLooping {
                    // Going up and down ends where it began. Do not play that note twice.
                    let returns = self.steps.count > 1 && self.steps.first == self.steps.last
                    nextStep = returns ? 1 : 0
                }
            }
            stop()
        }
    }

    /// Goes over to other steps on the next beat, without disturbing the pulse.
    func change(to steps: [[Pitch]]) {
        self.steps = steps
        nextStep = 0
    }

    private func sound(clickFor beat: Int) {
        // Starting a player node on a stopped engine would crash.
        guard engine.isRunning else { return }
        let sound = beat.isMultiple(of: Self.beatsPerBar) ? accentedClick : click
        clicker.scheduleBuffer(sound, at: nil, options: .interrupts)
        clicker.play()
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

/// Beats timed from the planned time of the last one, so that small delays do not add up.
private struct Pulse {
    private let clock = ContinuousClock()
    private var next = ContinuousClock.now

    mutating func wait(tempo: Int) async {
        let beat = Duration.seconds(60) / tempo
        // After a long delay, carry on from now instead of rushing to catch up.
        if clock.now - next > beat { next = clock.now }
        next += beat
        try? await clock.sleep(until: next, tolerance: .zero)
    }
}

/// The metronome's sound: a short beep that dies away.
enum ClickSound {
    static let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

    static func buffer(frequency: Double) -> AVAudioPCMBuffer {
        let frameCount = Int(format.sampleRate * 0.04)
        let buffer = AVAudioPCMBuffer(
            pcmFormat: format, frameCapacity: AVAudioFrameCount(frameCount))!
        buffer.frameLength = AVAudioFrameCount(frameCount)
        for frame in 0..<frameCount {
            let time = Double(frame) / format.sampleRate
            let level = 0.5 * exp(-time * 150)
            buffer.floatChannelData![0][frame] = Float(level * sin(2 * .pi * frequency * time))
        }
        return buffer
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
