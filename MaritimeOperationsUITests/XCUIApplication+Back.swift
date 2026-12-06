import XCTest

extension XCUIApplication {
    /// Back from the current screen. On iPhone Duo, Back sits outside the navigation bar.
    func tapBack() {
        let back = buttons["BackButton"]
        if back.exists {
            back.tap()
        } else {
            navigationBars.buttons.firstMatch.tap()
        }
    }
}
