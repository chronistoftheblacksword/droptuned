import XCTest

final class MainFlowTests: XCTestCase {
    @MainActor private var app: XCUIApplication!

    @MainActor override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Launch arguments hide whatever an earlier run saved: "<7b7d>" is the JSON "{}".
        app.launchArguments = [
            "-tempo", "150", "-loop", "NO", "-click", "NO",
            "-countIn", "NO", "-playsNotes", "YES", "-settings", "<7b7d>", "-customTunings", "<7b7d>", "-appearance", "system",
        ]
        app.launch()
    }

    @MainActor func testAddEditAndDeleteATuning() {
        openMyTunings()
        app.buttons["Add Tuning"].tap()
        let save = app.buttons["Save"]
        let name = app.textFields["Name"]
        XCTAssertFalse(save.isEnabled)

        name.tap()
        name.typeText("Drop D")
        XCTAssertTrue(app.staticTexts["There is already a tuning with this name."].exists)
        XCTAssertFalse(save.isEnabled)

        name.typeText(" Flat\n")
        lower(string: 6, times: 3)
        attachScreenshot("Editor")
        save.tap()

        XCTAssertTrue(row("D♭ A D G B E").waitForExistence(timeout: 5))
        row("Drop D Flat").tap()
        lower(string: 5, times: 1)
        app.buttons["Save"].tap()
        XCTAssertTrue(row("D♭ A♭ D G B E").waitForExistence(timeout: 5))

        // The neck shows the new tuning: C moved from fret 8 to 11 on the low string.
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        attachScreenshot("Settings")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["String 6, fret 11: C, root"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["String 6, fret 8: C, root"].exists)
        attachScreenshot("Main")

        openMyTunings()
        row("Drop D Flat").swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["No Tunings Yet"].waitForExistence(timeout: 5))
    }

    @MainActor func testRotatingKeepsATuningBeingEdited() {
        openMyTunings()
        app.buttons["Add Tuning"].tap()
        let name = app.textFields["Name"]
        name.tap()
        name.typeText("Draft\n")

        defer { XCUIDevice.shared.orientation = .portrait }
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let isTurned = NSPredicate { [app] _, _ in
                MainActor.assumeIsolated {
                    (app!.frame.width > app!.frame.height) == orientation.isLandscape
                }
            }
            wait(for: [XCTNSPredicateExpectation(predicate: isTurned, object: nil)], timeout: 10)
            sleep(1)
            XCTAssertEqual(name.exists ? name.value as? String : nil, "Draft")
        }
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["My Tunings"].waitForExistence(timeout: 5))
    }

    @MainActor func testSevenStringsFitInLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        relaunchWithSevenStringsInDropA()

        let lowest = app.buttons["String 7, open: A, root"]
        XCTAssertTrue(lowest.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(app.frame.width, app.frame.height)
        app.buttons["Higher Position"].tap()
        app.buttons["Lower Position"].firstMatch.tap()
        for name in ["Loop", "Metronome", "Slower", "Faster", "Play", "Settings"] {
            XCTAssertTrue(app.descendants(matching: .any)[name].firstMatch.isHittable, name)
        }
        attachScreenshot("Landscape")
        // The fret numbers below the lowest string need 24 points as well.
        XCTAssertLessThanOrEqual(lowest.frame.maxY + 24, app.frame.maxY)
        let highest = app.buttons["String 1, fret 3: G, degree ♭7"]
        XCTAssertGreaterThanOrEqual(highest.frame.minY, app.navigationBars.firstMatch.frame.maxY)
    }

    @MainActor func testAllNotesFollowTheTuning() {
        relaunchWithSevenStringsInDropA(appearance: "dark")
        app.buttons["Settings"].tap()
        app.buttons["All Notes"].tap()
        XCTAssertTrue(app.navigationBars["All Notes"].waitForExistence(timeout: 5))
        // Drop A lowers the thickest string from B to A. The string above it is E.
        for note in ["String 7, open: A", "String 7, fret 1: B♭", "String 7, fret 3: C",
            "String 6, fret 1: F", "String 1, open: E"]
        {
            XCTAssertTrue(app.buttons[note].isHittable, note)
        }
        app.buttons["String 7, fret 3: C"].tap()
        attachScreenshot("AllNotes")

        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let lowest = app.buttons["String 7, open: A"]
        XCTAssertTrue(lowest.waitForExistence(timeout: 5))
        sleep(1)
        XCTAssertGreaterThan(app.frame.width, app.frame.height)
        XCTAssertLessThanOrEqual(lowest.frame.maxY + 24, app.frame.maxY)
        attachScreenshot("AllNotesLandscape")
    }

    @MainActor func testSteppingThroughPositions() {
        let position = app.buttons["position"]
        XCTAssertEqual(position.label, "Whole Neck")
        XCTAssertFalse(app.buttons["Lower Position"].isEnabled)

        // C major from the open low E string, then from F, G and A.
        app.buttons["Higher Position"].tap()
        XCTAssertTrue(position.label.hasPrefix("Position 3"), position.label)
        for _ in 0..<3 { app.buttons["Higher Position"].tap() }
        XCTAssertEqual(position.label, "Position 6 · Frets 4–8")
        XCTAssertTrue(app.buttons["String 6, fret 5: A, degree 6"].isHittable)
        XCTAssertFalse(app.buttons["String 6, fret 1: F, degree 4"].exists)
        attachScreenshot("Position")

        position.tap()
        app.buttons["Whole Neck"].tap()
        XCTAssertTrue(app.buttons["String 6, fret 1: F, degree 4"].waitForExistence(timeout: 5))
    }

    @MainActor func testLoopKeepsPlayingWhileThePositionChanges() {
        let loop = app.descendants(matching: .any)["Loop"].firstMatch
        loop.tap()
        XCTAssertTrue(loop.isSelected || loop.value as? String == "1", loop.debugDescription)

        app.buttons["Play"].tap()
        let tempo = app.descendants(matching: .any)["tempo"].firstMatch
        XCTAssertEqual(tempo.value as? String, "150 beats per minute")
        app.buttons["Faster"].tap()
        XCTAssertEqual(tempo.value as? String, "155 beats per minute")
        app.buttons["Slower"].tap()
        XCTAssertEqual(tempo.value as? String, "150 beats per minute")
        app.buttons["Higher Position"].tap()
        XCTAssertTrue(app.buttons["Stop"].exists)
        attachScreenshot("Looping")
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 2))
    }

    @MainActor func testShowingAChordOfTheScale() {
        let chord = app.buttons["D Minor"]
        scroll(to: chord)
        chord.tap()
        XCTAssertTrue(app.navigationBars["D Minor"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["String 5, fret 5: D, root"].exists)
        XCTAssertFalse(app.buttons["String 5, fret 3: C, root"].exists)
        attachScreenshot("Chord")

        chord.tap()
        XCTAssertTrue(app.navigationBars["C Major (Ionian)"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["String 5, fret 3: C, root"].exists)
    }

    @MainActor func testIdentifyingAChord() {
        app.buttons["Identify"].tap()
        XCTAssertTrue(app.staticTexts["Tap Notes on the Neck"].waitForExistence(timeout: 5))
        app.buttons["String 5, open: A"].tap()
        app.buttons["String 4, fret 2: E"].tap()
        XCTAssertTrue(app.navigationBars["A5"].waitForExistence(timeout: 5))
        app.buttons["String 2, fret 1: C"].tap()
        XCTAssertTrue(app.navigationBars["Am"].waitForExistence(timeout: 5))
        attachScreenshot("Identify")

        // Taking a note away again changes the answer.
        app.buttons["String 2, fret 1: C"].tap()
        XCTAssertTrue(app.navigationBars["A5"].waitForExistence(timeout: 5))
        app.buttons["String 2, fret 1: C"].tap()

        row("Am").tap()
        XCTAssertTrue(app.navigationBars["A Minor"].waitForExistence(timeout: 5))
    }

    @MainActor func testPlayButtonAndNeck() {
        app.buttons["Play"].tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 2))
        attachScreenshot("Playing")
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 2))

        app.buttons["Play"].tap()
        app.buttons["String 5, fret 3: C, root"].tap()
        XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 2))
    }

    @MainActor private func relaunchWithSevenStringsInDropA(appearance: String = "system") {
        app.terminate()
        let settings = #"{"instrument":"guitar7","tuningName":"Drop A","rootPitchClass":9,"#
            + #""formulaID":"minor-pentatonic","noteLabel":"notes","isLeftHanded":false}"#
        let hex = settings.utf8.map { String(format: "%02x", $0) }.joined()
        app.launchArguments = [
            "-settings", "<\(hex)>", "-customTunings", "<7b7d>", "-appearance", appearance,
        ]
        app.launch()
    }

    /// A list row is one element whose label joins all its texts.
    @MainActor private func row(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor private func openMyTunings() {
        app.buttons["Settings"].tap()
        let link = app.buttons["My Tunings"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        scroll(to: link)
        link.tap()
    }

    /// Scrolls the settings down in small steps; a full swipe can go past a row.
    @MainActor private func scroll(to element: XCUIElement) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
        for _ in 0..<10 where !(element.exists && element.isHittable) {
            start.press(forDuration: 0.05, thenDragTo: end)
        }
    }

    @MainActor private func lower(string: Int, times: Int) {
        let button = app.steppers["string-\(string)"].buttons.element(boundBy: 0)
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        for _ in 0..<times { button.tap() }
    }

    @MainActor private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
