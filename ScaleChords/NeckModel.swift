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
}

@Observable
final class NeckModel {
    private static let settingsKey = "settings"
    private static let customTuningsKey = "customTunings"

    @ObservationIgnored private let defaults: UserDefaults

    var settings: Settings {
        didSet { save(settings, forKey: Self.settingsKey) }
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

    var toneSet: ToneSet { toneSet(onRoot: settings.rootPitchClass) }

    /// The chosen scale or chord on another root, used to label the root buttons.
    func toneSet(onRoot pitchClass: Int) -> ToneSet {
        ToneSet(rootPitchClass: pitchClass, formula: formula)
    }

    var fretboard: Fretboard { Fretboard(tuning: tuning) }

    private func save(_ value: some Encodable, forKey key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    private static func load<Value: Decodable>(
        from defaults: UserDefaults, forKey key: String
    ) -> Value? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }
}
