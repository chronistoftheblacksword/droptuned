import Foundation
import MusicTheory

enum NoteLabel: String, CaseIterable, Codable {
    case notes, degrees
}

/// What the user picked. Saved as a whole and restored at launch.
struct Settings: Codable, Equatable {
    var instrument = Instrument.guitar6
    var tuningName = Instrument.guitar6.standardTuning.name
    var rootPitchClass = 0
    var formulaID = Formula.major.id
    var noteLabel = NoteLabel.notes
    var isLeftHanded = false
    /// Where on the neck the user wants to play, or nil for the whole neck. Optional, so that
    /// settings saved before positions existed still load.
    var positionFret: Int?
    /// Nil means four frets.
    var positionSystem: PositionSystem?
}

@Observable
final class NeckModel {
    private static let settingsKey = "settings"
    private static let customTuningsKey = "customTunings"

    @ObservationIgnored private let defaults: UserDefaults

    var settings: Settings {
        didSet {
            if settings.rootPitchClass != oldValue.rootPitchClass
                || settings.formulaID != oldValue.formulaID
            {
                shownChord = nil
            }
            save(settings, forKey: Self.settingsKey)
        }
    }

    /// The user's own tunings by `Instrument.rawValue`.
    private var allCustomTunings: [String: [Tuning]] {
        didSet { save(allCustomTunings, forKey: Self.customTuningsKey) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        settings = Self.load(from: defaults, forKey: Self.settingsKey) ?? Settings()
        allCustomTunings = Self.load(from: defaults, forKey: Self.customTuningsKey) ?? [:]
    }

    /// Falls back to standard if the instrument lacks the chosen tuning, e.g. Drop D on a
    /// 5-string bass. The choice is kept for when the user switches back.
    var tuning: Tuning {
        get {
            tunings.first { $0.name == settings.tuningName }
                ?? settings.instrument.standardTuning
        }
        set { settings.tuningName = newValue.name }
    }

    /// Built-in tunings of the current instrument, then the user's own.
    var tunings: [Tuning] { settings.instrument.tunings + customTunings }

    /// The user's own tunings for the current instrument.
    private(set) var customTunings: [Tuning] {
        get { allCustomTunings[settings.instrument.rawValue] ?? [] }
        set { allCustomTunings[settings.instrument.rawValue] = newValue }
    }

    /// Tunings are chosen by name, so a name may appear only once per instrument.
    func isTuningNameTaken(_ name: String, except original: Tuning? = nil) -> Bool {
        tunings.contains {
            $0.name != original?.name && $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
        }
    }

    /// Adds a tuning, or replaces `original`, and shows it on the neck.
    func saveCustomTuning(_ tuning: Tuning, replacing original: Tuning? = nil) {
        if let index = customTunings.firstIndex(where: { $0.name == original?.name }) {
            customTunings[index] = tuning
        } else {
            customTunings.append(tuning)
        }
        self.tuning = tuning
    }

    func deleteCustomTunings(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            customTunings.remove(at: index)
        }
    }

    var formula: Formula {
        get {
            (Formula.scales + Formula.chords).first { $0.id == settings.formulaID } ?? .major
        }
        set { settings.formulaID = newValue.id }
    }

    /// A chord of the chosen scale that the neck shows instead of the whole scale. Not saved.
    var shownChord: ToneSet?

    /// What the neck shows and the play button plays.
    var shownToneSet: ToneSet { shownChord ?? toneSet }

    /// The chosen scale or chord.
    var toneSet: ToneSet { toneSet(onRoot: settings.rootPitchClass) }

    /// The chosen scale or chord on another root, used to label the root buttons.
    func toneSet(onRoot pitchClass: Int) -> ToneSet {
        ToneSet(rootPitchClass: pitchClass, formula: formula)
    }

    /// Chooses a scale or chord found elsewhere, such as by identifying notes.
    func choose(_ toneSet: ToneSet) {
        settings.rootPitchClass = toneSet.root.pitchClass
        settings.formulaID = toneSet.formula.id
        shownChord = nil
    }

    var fretboard: Fretboard { Fretboard(tuning: tuning) }

    // MARK: Positions

    var positionSystem: PositionSystem {
        get { settings.positionSystem ?? .fourFrets }
        set { settings.positionSystem = newValue }
    }

    var positions: [HandPosition] {
        fretboard.handPositions(of: shownToneSet, system: positionSystem)
    }

    /// The position nearest to the chosen place, so that a new root or scale stays in that area
    /// of the neck. Nil shows the whole neck.
    var position: HandPosition? {
        guard let fret = settings.positionFret else { return nil }
        return positions.min { abs($0.startFret - fret) < abs($1.startFret - fret) }
    }

    var selectedStartFret: Int? {
        get { position?.startFret }
        set { settings.positionFret = newValue }
    }

    func canStepPosition(by offset: Int) -> Bool { positionIndex(after: offset) != nil }

    func stepPosition(by offset: Int) {
        guard let index = positionIndex(after: offset) else { return }
        settings.positionFret = positions[index].startFret
    }

    /// Going up from the whole neck starts at the first position.
    private func positionIndex(after offset: Int) -> Int? {
        let positions = positions
        let current = position.flatMap { positions.firstIndex(of: $0) } ?? -1
        let index = current + offset
        return positions.indices.contains(index) ? index : nil
    }

    // MARK: Playback

    /// What the play button plays, as notes struck together one after the other: the shown
    /// position up and down, a scale up and down, or a chord note by note and then together.
    var playbackSteps: [[Pitch]] {
        if let position { return upAndDown(position.places.map(\.pitch)) }
        guard let lowest = tuning.strings.min() else { return [] }
        let pitches = shownToneSet.ascendingPitches(from: lowest)
        return switch shownToneSet.formula.kind {
        case .scale: upAndDown(pitches)
        case .chord: pitches.map { [$0] } + [pitches]
        }
    }

    private func upAndDown(_ pitches: [Pitch]) -> [[Pitch]] {
        (pitches + pitches.dropLast().reversed()).map { [$0] }
    }

    // MARK: Storage

    private func save(_ value: some Encodable, forKey key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    private static func load<Value: Decodable>(
        from defaults: UserDefaults, forKey key: String
    ) -> Value? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }
}
