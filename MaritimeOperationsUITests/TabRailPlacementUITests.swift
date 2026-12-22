import XCTest

/// On-screen position of the Duo rail on folded and unfolded screens.
/// The layout maths are unit-tested; this checks the button the simulator draws.
final class TabRailPlacementUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Folded outer screen is 466 pt wide with an 84 pt trailing strip.
    /// The pill centre is 466 − 42. Other iPhones keep the bottom bar and skip.
    func testFoldedRailTabIsCentredInTheTrailingStrip() throws {
        try assertRailCentred(expectedWidth: 466, skip: "Not the folded 466 pt Duo outer screen.")
    }

    /// Unfolded Duo is about 951 pt wide with the same trailing strip.
    /// The rail stays on the right; the bottom bar does not return.
    func testUnfoldedRailTabIsCentredInTheTrailingStrip() throws {
        try assertRailCentred(expectedWidth: 951, skip: "Not the unfolded 951 pt Duo inner screen.")
    }

    func testMainRailShowsBooksAndSettings() throws {
        let app = XCUIApplication.launchedClean()
        XCTAssertTrue(app.buttons["tab_main"].waitForExistence(timeout: 8))
        guard Self.isSideRail(app) else {
            throw XCTSkip("Not a Duo trailing-strip rail.")
        }
        let books = app.buttons["homeBookStar"]
        let settings = app.buttons["mainSettings"]
        XCTAssertTrue(books.waitForExistence(timeout: 3))
        XCTAssertTrue(settings.waitForExistence(timeout: 3))
        XCTAssertTrue(books.isHittable)
        XCTAssertTrue(settings.isHittable)
        XCTAssertGreaterThanOrEqual(books.frame.height, 44)
        XCTAssertGreaterThanOrEqual(settings.frame.height, 44)
        XCTAssertGreaterThanOrEqual(books.frame.width, 44)
        XCTAssertGreaterThanOrEqual(settings.frame.width, 44)
        let tabMidX = app.buttons["tab_main"].frame.midX
        XCTAssertEqual(books.frame.midX, tabMidX, accuracy: 2)
        XCTAssertEqual(settings.frame.midX, tabMidX, accuracy: 2)
        XCTAssertGreaterThan(books.frame.minY, 150, "Books should sit below the system cluster")
    }

    /// Back and + sit in the trailing strip on the Crane book. The rail must
    /// start below them, so both stay hittable and clear of every tab button.
    func testCraneStripToolbarClearsTheRail() throws {
        let app = XCUIApplication.launchedClean()
        let window = app.windows.firstMatch.frame
        guard Self.isSideRail(app), abs(window.width - 466) < 2 else {
            throw XCTSkip("Not the folded 466 pt Duo outer screen.")
        }
        app.openLogBook(.crane)
        XCTAssertTrue(app.navigationBars["Crane"].waitForExistence(timeout: 8))
        let add = app.buttons["navAddCraneEntry"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        // Back lives in a separate full-screen Toolbar, identifier BackButton, not in the nav bar.
        let namedBack = app.buttons["BackButton"]
        let back = namedBack.waitForExistence(timeout: 3)
            ? namedBack
            : app.toolbars["Crane"].buttons.firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 3), "Crane back button missing")
        XCTAssertTrue(add.isHittable, "New crane entry is covered. frame \(add.frame)")
        XCTAssertTrue(back.isHittable, "Back is covered. frame \(back.frame)")
        for identifier in ["tab_main", "tab_log", "tab_tools", "tab_export"] {
            let tab = app.buttons[identifier]
            XCTAssertTrue(tab.exists, identifier)
            XCTAssertFalse(
                add.frame.intersects(tab.frame),
                "\(identifier) \(tab.frame) overlaps New crane entry \(add.frame)"
            )
            XCTAssertFalse(
                back.frame.intersects(tab.frame),
                "\(identifier) \(tab.frame) overlaps Back \(back.frame)"
            )
        }
        XCTAssertEqual(app.buttons["tab_main"].frame.midX, window.width - 42, accuracy: 2)
    }

    private func assertRailCentred(expectedWidth: CGFloat, skip: String) throws {
        let app = XCUIApplication.launchedClean()
        let main = app.buttons["tab_main"]
        XCTAssertTrue(main.waitForExistence(timeout: 8))
        let window = app.windows.firstMatch.frame
        guard Self.isSideRail(app), abs(window.width - expectedWidth) < 3 else {
            throw XCTSkip(skip)
        }
        XCTAssertGreaterThan(
            main.frame.midX,
            window.width - 84,
            "tab_main midX \(main.frame.midX) should sit in the trailing strip of \(window.width)"
        )
        XCTAssertEqual(
            main.frame.midX,
            window.width - 42,
            accuracy: 8,
            "tab_main midX \(main.frame.midX) window \(window.width); expected the strip centre"
        )
        XCTAssertGreaterThanOrEqual(main.frame.height, 44)
        XCTAssertGreaterThanOrEqual(main.frame.width, 44)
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
