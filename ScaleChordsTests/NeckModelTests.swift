import Foundation
import MusicTheory
import Testing

@testable import ScaleChords

struct NeckModelTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
    }

    @Test func restoresSettingsAfterRelaunch() {
        let model = NeckModel(defaults: defaults)
        model.settings.instrument = .bass5
        model.tuning = Instrument.bass5.tunings[2]
        model.formula = .naturalMinor
        model.settings.isLeftHanded = true

        let relaunched = NeckModel(defaults: defaults)
        #expect(relaunched.settings == model.settings)
        #expect(relaunched.tuning.name == "Full Step Down")
        #expect(relaunched.formula == .naturalMinor)
    }

    @Test func fallsBackToStandardWhenTheInstrumentLacksTheTuning() throws {
        let model = NeckModel(defaults: defaults)
        model.tuning = try #require(Instrument.guitar6.tunings.first { $0.name == "Drop D" })

        model.settings.instrument = .bass5
        #expect(model.tuning == Instrument.bass5.standardTuning)

        model.settings.instrument = .bass4
        #expect(model.tuning.name == "Drop D")
        #expect(model.tuning.strings.count == 4)
    }

    @Test func startsWithDefaultsWhenSavedDataIsUnreadable() {
        defaults.set(Data("nonsense".utf8), forKey: "settings")
        #expect(NeckModel(defaults: defaults).settings == Settings())
    }

    @Test func customTuningIsSavedAndSelected() {
        let model = NeckModel(defaults: defaults)
        let openG = Tuning(name: "Open G", strings: [38, 43, 50, 55, 59, 62].map(Pitch.init(midi:)))
        model.saveCustomTuning(openG)
        #expect(model.tuning == openG)

        let relaunched = NeckModel(defaults: defaults)
        #expect(relaunched.tuning == openG)
        relaunched.settings.instrument = .bass4
        #expect(relaunched.customTunings.isEmpty)
        #expect(relaunched.tuning == Instrument.bass4.standardTuning)
    }

    @Test func renamingReplacesTheTuning() {
        let model = NeckModel(defaults: defaults)
        let old = Tuning(name: "Old", strings: Instrument.guitar6.standardTuning.strings)
        let new = Tuning(name: "New", strings: old.strings)
        model.saveCustomTuning(old)
        model.saveCustomTuning(new, replacing: old)
        #expect(model.customTunings == [new])
        #expect(model.tuning == new)
    }

    @Test func deletingTheSelectedTuningFallsBackToStandard() {
        let model = NeckModel(defaults: defaults)
        model.saveCustomTuning(Tuning(name: "Mine", strings: [Pitch(midi: 36)]))
        model.deleteCustomTunings(at: [0])
        #expect(model.customTunings.isEmpty)
        #expect(model.tuning == Instrument.guitar6.standardTuning)
    }

    @Test func tuningNamesAreUniquePerInstrument() {
        let model = NeckModel(defaults: defaults)
        let mine = Tuning(name: "Mine", strings: Instrument.guitar6.standardTuning.strings)
        model.saveCustomTuning(mine)
        #expect(model.isTuningNameTaken("standard"))
        #expect(model.isTuningNameTaken("MINE"))
        #expect(!model.isTuningNameTaken("mine", except: mine))
        #expect(!model.isTuningNameTaken("Other"))
    }
}
