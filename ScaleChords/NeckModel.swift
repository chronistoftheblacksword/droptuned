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

    @ObservationIgnored private let defaults: UserDefaults

    var settings: Settings {
        didSet { save() }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        settings = defaults.data(forKey: Self.settingsKey)
            .flatMap { try? JSONDecoder().decode(Settings.self, from: $0) } ?? Settings()
    }

    /// Falls back to standard if the instrument lacks the chosen tuning, e.g. Drop D on a
    /// 5-string bass. The choice is kept for when the user switches back.
    var tuning: Tuning {
        get {
            settings.instrument.tunings.first { $0.name == settings.tuningName }
                ?? settings.instrument.standardTuning
        }
        set { settings.tuningName = newValue.name }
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

    private func save() {
        defaults.set(try? JSONEncoder().encode(settings), forKey: Self.settingsKey)
    }
}
