import XCTest

/// Anchor handling book (Log → Anchor handling) and its entry form. Rows are Rig Move records.
final class RigMovesUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testEmptyBookAndRequiredRigName() throws {
        let app = XCUIApplication.launchedClean()
        app.openLogBook(.anchorHandling)
        XCTAssertTrue(app.staticTexts["No rig moves yet"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Add a rig move to the Anchor handling book."].exists)
        XCTAssertTrue(app.buttons["New rig move"].exists)
        XCTAssertFalse(app.staticTexts["Rig Moves"].exists)

        let add = app.buttons["addRigMovePill"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        XCTAssertTrue(app.navigationBars["New entry"].waitForExistence(timeout: 5))
        app.buttons["rigMoveSave"].tap()
        XCTAssertTrue(app.staticTexts["Rig name is required."].waitForExistence(timeout: 5))
        app.buttons["rigMoveCancel"].tap()
    }

    /// AH create stays on the AH Home hero after the Rig Moves tab is gone. DP Home has no New Rig Move.
    func testAHHomeHeroOpensNewRigMoveForm() throws {
        let app = XCUIApplication.launchedClean()
        XCTAssertTrue(app.buttons["Start DP"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["New Rig Move"].exists)
        app.buttons["homeBookStar"].tap()
        let ah = app.buttons["homeBookOption_ah"]
        XCTAssertTrue(ah.waitForExistence(timeout: 5))
        ah.tap()
        let open = app.buttons["New rig move"]
        XCTAssertTrue(open.waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["New Rig Move"].exists)
        open.tap()
        XCTAssertTrue(app.navigationBars["New entry"].waitForExistence(timeout: 6))
    }

    func testFormShowsAHFieldsWithEmptyDefaults() throws {
        let app = XCUIApplication.launchedClean()
        app.openLogBook(.anchorHandling)
        app.buttons["addRigMovePill"].tap()
        XCTAssertTrue(app.textFields["ahRigName"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["ahVessel"].exists)
        XCTAssertTrue(app.textFields["ahFieldArea"].exists)
        let position = app.buttons["ahPositionPicker"]
        XCTAssertTrue(position.exists)
        XCTAssertEqual(position.value as? String, "Not set")
        XCTAssertEqual(app.buttons["ahUnitTypePicker"].value as? String, "Not set")
        XCTAssertTrue(app.buttons["ahJobType_rigMove"].isSelected, "Job type defaults to Rig move")
        XCTAssertFalse(app.buttons["ahControl_dp"].isSelected)
        XCTAssertFalse(app.buttons["ahControl_manual"].isSelected)
        XCTAssertFalse(app.buttons["ahTask_recoverAnchor"].isSelected)

        // More details is collapsed on a new entry; older rig move fields live inside it.
        XCTAssertFalse(app.textFields["Client or operator"].exists)
        let more = app.buttons["ahMoreDetailsToggle"]
        more.swipeUpUntilHittable(in: app)
        more.tap()
        XCTAssertTrue(app.buttons["ahSupervised_yes"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["ahSupervised_yes"].isSelected)
        XCTAssertFalse(app.buttons["ahSupervised_no"].isSelected)
        XCTAssertTrue(app.textFields["ahWaterDepth"].exists)
    }

    func testPositionPickerOffersEngineersAndABButDPRankPickerDoesNot() throws {
        let app = XCUIApplication.launchedClean()
        app.openLogBook(.anchorHandling)
        app.buttons["addRigMovePill"].tap()
        let position = app.buttons["ahPositionPicker"]
        XCTAssertTrue(position.waitForExistence(timeout: 5))
        position.tap()
        XCTAssertTrue(app.buttons["2nd Eng."].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["3rd Eng."].exists)
        XCTAssertTrue(app.buttons["AB"].exists)
        let master = app.buttons["Master"].frame.minY
        let ab = app.buttons["AB"].frame.minY
        let chiefEng = app.buttons["Ch. Eng."].frame.minY
        XCTAssertLessThan(master, chiefEng, "Deck officers before engineers")
        XCTAssertLessThan(chiefEng, ab, "AB last")
        app.buttons["AB"].tap()
        XCTAssertEqual(app.buttons["ahPositionPicker"].value as? String, "Able Seaman")
    }
}

extension XCUIElement {
    /// Tap, then wait until this field has keyboard focus, so the next keys are not
    /// delivered to whichever field was focused before.
    /// `hasFocus` is the tvOS focus flag and stays false on iOS. Keyboard focus is
    /// the KVC key `hasKeyboardFocus` (1 while the field is editing). Each check is
    /// fresh. Done is only tapped when focus was not reached, because Done clears it.
    func tapAndWaitForKeyboardFocus(
        in app: XCUIApplication,
        timeout: TimeInterval = 4,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        if isKeyboardFocused { return }

        if !isHittable {
            dismissKeyboardIfNeeded(in: app)
            swipeUpUntilHittable(in: app)
        }
        if isHittable { tap() }
        if waitForKeyboardFocus(timeout: timeout) { return }

        dismissKeyboardIfNeeded(in: app)
        swipeUpUntilHittable(in: app)
        XCTAssertTrue(isHittable, "\(self) is not on screen for a second tap", file: file, line: line)
        tap()
        XCTAssertTrue(
            waitForKeyboardFocus(timeout: timeout),
            "\(self) did not take keyboard focus",
            file: file,
            line: line
        )
    }

    /// KVC boxes the flag as a number (1 / 0) or a Bool. Either counts.
    private var isKeyboardFocused: Bool {
        switch value(forKey: "hasKeyboardFocus") {
        case let flag as Bool:
            return flag
        case let number as NSNumber:
            return number.boolValue
        default:
            return false
        }
    }

    private func waitForKeyboardFocus(timeout: TimeInterval) -> Bool {
        if isKeyboardFocused { return true }
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if isKeyboardFocused { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        return isKeyboardFocused
    }

    /// Wait for the form to scroll the field to centre, then check it sits above the keyboard.
    func assertSitsAboveTheKeyboard(
        in app: XCUIApplication,
        timeout: TimeInterval = 2,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, frame.maxY > app.keyboards.firstMatch.frame.minY {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        let keyboard = app.keyboards.firstMatch
        XCTAssertLessThanOrEqual(
            frame.maxY,
            keyboard.frame.minY,
            "\(self) \(frame) is under the keyboard \(keyboard.frame)",
            file: file,
            line: line
        )
    }

    private func dismissKeyboardIfNeeded(in app: XCUIApplication) {
        guard app.keyboards.firstMatch.exists else { return }
        let done = app.buttons["craneKeyboardDone"]
        if done.exists, done.isHittable {
            done.tap()
            return
        }
        app.buttons["Done"].firstMatch.tap()
    }

    /// Scrolls the app up until this element can be tapped (form cards below the fold).
    func swipeUpUntilHittable(in app: XCUIApplication, maxSwipes: Int = 6) {
        var swipes = 0
        while !(exists && isHittable) && swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
    }

    /// Scrolls in small, momentum-free steps until the element sits in the clear content area:
    /// below the nav bar and above the bottom edge. `isHittable` is true under the glass nav bar,
    /// so the frame is checked as well.
    func scrollIntoView(in app: XCUIApplication, maxSteps: Int = 10) {
        let window = app.windows.firstMatch
        for _ in 0..<maxSteps {
            let w = window.frame
            let navBottom = app.navigationBars.allElementsBoundByIndex
                .filter { $0.exists && $0.isHittable }
                .map { $0.frame.maxY }
                .max() ?? 0
            let top = max(navBottom, 80) + 8
            let bottom = w.maxY - 40
            if exists && isHittable && frame.minY >= top && frame.maxY <= bottom { return }
            let scrollBack = exists && frame.minY < top
            let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: scrollBack ? 0.40 : 0.65))
            let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: scrollBack ? 0.60 : 0.45))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.4)
        }
    }
}
