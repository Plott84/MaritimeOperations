import XCTest

extension XCUIApplication {
    /// Back from the current screen.
    ///
    /// iPhone Duo can keep two `BackButton` elements in the tree. Tapping the
    /// identifier query fails as ambiguous, so this takes the first hittable
    /// match and otherwise uses the navigation-bar button.
    func tapBack() {
        let matches = buttons.matching(identifier: "BackButton")
        let target = matches.allElementsBoundByIndex.first { $0.isHittable }
            ?? navigationBars.buttons.firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 5))

        let bars = navigationBars.allElementsBoundByIndex
        let leavingBarID = (bars.last { $0.isHittable } ?? bars.last)?.identifier

        target.tap()

        if let leavingBarID, !leavingBarID.isEmpty {
            _ = navigationBars[leavingBarID].waitForNonExistence(timeout: 5)
        }
    }
}
