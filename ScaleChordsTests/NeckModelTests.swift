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
}
