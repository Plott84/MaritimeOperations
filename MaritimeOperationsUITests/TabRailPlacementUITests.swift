import XCTest

/// On-screen position of the folded Duo rail. The layout maths are unit-tested;
/// this checks the button the simulator actually draws.
final class TabRailPlacementUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Folded outer screen is 466 pt wide with an 84 pt trailing strip.
    /// The pill centre is 466 − 42. Other iPhones keep the bottom bar and skip.
    func testFoldedRailTabIsCentredInTheTrailingStrip() throws {
        let app = XCUIApplication.launchedClean()
        let main = app.buttons["tab_main"]
        XCTAssertTrue(main.waitForExistence(timeout: 8))
        let window = app.windows.firstMatch.frame
        guard Self.isSideRail(app), abs(window.width - 466) < 2 else {
            throw XCTSkip("Not the folded 466 pt Duo outer screen.")
        }
        XCTAssertEqual(
            main.frame.midX,
            window.width - 42,
            accuracy: 2,
            "tab_main midX \(main.frame.midX) window \(window.width); expected the strip centre 424"
        )
    }

    /// Tab buttons stacked in a narrow column, not spread along the bottom bar.
    private static func isSideRail(_ app: XCUIApplication) -> Bool {
        let frames = ["tab_main", "tab_log", "tab_tools", "tab_export"].compactMap { id -> CGRect? in
            let button = app.buttons[id]
            guard button.exists else { return nil }
            let frame = button.frame
            guard frame.width > 1, frame.height > 1 else { return nil }
            return frame
        }
        guard frames.count >= 2 else { return false }
        let minX = frames.map(\.minX).min() ?? 0
        let maxX = frames.map(\.maxX).max() ?? 0
        let minY = frames.map(\.minY).min() ?? 0
        let maxY = frames.map(\.maxY).max() ?? 0
        return (maxY - minY) > (maxX - minX)
    }
}
