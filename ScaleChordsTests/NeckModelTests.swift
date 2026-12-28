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

    @Test func loadsSettingsSavedBeforePositionsExisted() {
        let old = #"{"instrument":"bass5","tuningName":"Standard","rootPitchClass":2,"#
            + #""formulaID":"dorian","noteLabel":"degrees","isLeftHanded":true}"#
        defaults.set(Data(old.utf8), forKey: "settings")
        let model = NeckModel(defaults: defaults)
        #expect(model.settings.instrument == .bass5)
        #expect(model.position == nil)
    }

    @Test func stepsThroughPositionsFromNutToEnd() {
        let model = NeckModel(defaults: defaults)
        #expect(!model.canStepPosition(by: -1))
        model.stepPosition(by: 1)
        #expect(model.position == model.positions.first)
        #expect(!model.canStepPosition(by: -1))
        for _ in 1..<model.positions.count { model.stepPosition(by: 1) }
        #expect(model.position == model.positions.last)
        #expect(!model.canStepPosition(by: 1))
        model.selectedStartFret = nil
        #expect(model.position == nil)
    }

    @Test func aNewRootStaysInTheSameAreaOfTheNeck() throws {
        let model = NeckModel(defaults: defaults)
        model.settings.rootPitchClass = 9
        model.formula = try #require(Formula.scales.first { $0.id == "minor-pentatonic" })
        model.selectedStartFret = 5
        #expect(model.position?.number == 1)
        model.settings.rootPitchClass = 2
        #expect(model.position?.startFret == 5)
        #expect(model.position?.number == 4)
    }

    @Test func playsOnlyTheShownPosition() throws {
        let model = NeckModel(defaults: defaults)
        #expect(model.playbackSteps.map { $0.map(\.midi) }
            == [48, 50, 52, 53, 55, 57, 59, 60, 59, 57, 55, 53, 52, 50, 48].map { [$0] })
        model.formula = try #require(Formula.chords.first { $0.id == "maj" })
        #expect(model.playbackSteps.last?.map(\.midi) == [48, 52, 55])
        model.selectedStartFret = 8
        #expect(model.playbackSteps.map { $0.map(\.midi) }
            == [48, 52, 55, 60, 64, 67, 72, 67, 64, 60, 55, 52, 48].map { [$0] })
    }

    @Test func aChordOfTheScaleStaysInPlaceAndKeepsTheScale() throws {
        let model = NeckModel(defaults: defaults)
        model.formula = .naturalMinor
        model.selectedStartFret = 8
        let gMinor = try #require(model.toneSet.triadsInScale.first { $0.chordSymbol == "Gm" })

        model.shownChord = gMinor
        #expect(model.shownToneSet == gMinor)
        #expect(model.formula == .naturalMinor)
        let position = try #require(model.position)
        #expect(abs(position.startFret - 8) <= 2)
        #expect(position.places.allSatisfy { [7, 10, 2].contains($0.pitch.pitchClass) })

        model.shownChord = nil
        #expect(model.position?.startFret == 8)
        #expect(model.shownToneSet == model.toneSet)
    }

    @Test func aNewScaleOrRootDropsTheShownChord() {
        let model = NeckModel(defaults: defaults)
        model.shownChord = model.toneSet.triadsInScale[1]
        model.settings.isLeftHanded = true
        #expect(model.shownChord != nil)
        model.settings.rootPitchClass = 5
        #expect(model.shownChord == nil)

        model.shownChord = model.toneSet.triadsInScale[1]
        model.formula = .naturalMinor
        #expect(model.shownChord == nil)
    }

    @Test func threeNotesPerStringAppliesToSevenNoteScalesOnly() throws {
        let model = NeckModel(defaults: defaults)
        model.positionSystem = .threeNotesPerString
        model.selectedStartFret = 8
        #expect(model.position?.places.count == 18)
        model.shownChord = model.toneSet.triadsInScale[0]
        #expect((model.position?.places.count ?? 99) < 18)
        #expect(NeckModel(defaults: defaults).positionSystem == .threeNotesPerString)
    }

    @Test func choosesAnIdentifiedChord() throws {
        let model = NeckModel(defaults: defaults)
        let match = try #require(
            ToneSet.chords(matching: [45, 48, 52].map(Pitch.init(midi:))).first)
        model.choose(match.chord)
        #expect(model.shownToneSet == match.chord)
    }
}
