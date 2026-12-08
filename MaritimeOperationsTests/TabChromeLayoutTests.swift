import SwiftUI
import Testing
@testable import MaritimeOperations

/// Folded outer screen vs bottom bar. The decision is the safe-area geometry,
/// not a device name.
@MainActor
struct TabChromeLayoutTests {
    @Test func compactWithLargeTrailingInsetUsesRail() {
        let layout = TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 85)
        #expect(layout == .rail)
    }

    @Test func regularWidthKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 85) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 200) == .bottomBar)
    }

    @Test func compactWithoutTrailingInsetKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 0) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 20) == .bottomBar)
    }

    @Test func equalLeadingAndTrailingKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 47, trailing: 47) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 0) == .bottomBar)
    }

    @Test func trailingMustLeadByAtLeast44Points() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 43.9) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 44) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 10, trailing: 54) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 10, trailing: 53.9) == .bottomBar)
    }

    @Test func unspecifiedSizeClassKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: nil, leading: 0, trailing: 100) == .bottomBar)
    }

    @Test func foldedDuoWindowCentresTheRailInTheTrailingStrip() {
        let band = TabRailPlacement.band(
            containerWidth: 466,
            containerHeight: 678,
            top: 54,
            bottom: 21,
            trailing: 84,
            trailingOnRight: true
        )
        let expectedX = 466 - 84 / 2 - TabRailMetrics.width / 2
        #expect(abs(band.x - expectedX) < 0.001)
        #expect(abs(expectedX - 392) < 0.001)
        #expect(abs((expectedX + TabRailMetrics.width) - 456) < 0.001)
    }

    @Test func pillStartsBelowTrailingStripControls() {
        #expect(TabRailMetrics.stripControlClearance == 8)
        #expect(TabRailPlacement.stripClearanceTop(lowestMaxY: 0) == 0)
        #expect(TabRailPlacement.stripClearanceTop(lowestMaxY: 276) == 284)
        // Main: centred top already clears a high control, so the pill stays put.
        #expect(TabRailPlacement.pillTop(centeredTop: 233, clearanceTop: 0) == 233)
        #expect(TabRailPlacement.pillTop(centeredTop: 233, clearanceTop: 90) == 233)
        // Crane book: plus maxY 276, so the pill starts at 284 (Pixel’s 285).
        #expect(TabRailPlacement.pillTop(centeredTop: 233, clearanceTop: 284) == 284)
        #expect(TabRailPlacement.isInTrailingStrip(minX: 399, containerWidth: 466, trailing: 84))
        #expect(TabRailPlacement.isInTrailingStrip(minX: 405, containerWidth: 466, trailing: 84))
        #expect(!TabRailPlacement.isInTrailingStrip(minX: 300, containerWidth: 466, trailing: 84))
    }

    @Test func bandStartsBelowTheToolbarRow() {
        let band = TabRailPlacement.band(
            containerWidth: 466,
            containerHeight: 678,
            top: 54,
            bottom: 21,
            trailing: 84,
            trailingOnRight: true,
            minimumTop: 120
        )
        #expect(band.y == 120)
        #expect(band.y >= 54 + 16)
        #expect(abs(band.x - (466 - 84 / 2 - 32)) < 0.001)
    }

    @Test func railIsCentredInTheReportedTrailingInset() {
        let frame = TabRailPlacement.frame(
            containerWidth: 420,
            containerHeight: 900,
            top: 54,
            bottom: 34,
            trailing: 85,
            railHeight: 260,
            trailingOnRight: true
        )
        let expectedX = 420 - 85 / 2 - TabRailMetrics.width / 2
        #expect(abs(frame.x - expectedX) < 0.001)
        let bandTop: CGFloat = 54 + 16
        let bandBottom: CGFloat = 900 - 34 - 16
        let expectedY = bandTop + (bandBottom - bandTop - 260) / 2
        #expect(abs(frame.y - expectedY) < 0.001)
        #expect(frame.y >= 54)
        #expect(frame.viewportHeight == 260)
        #expect(!frame.scrolls)
        #expect(TabRailMetrics.width == 64)
        #expect(TabRailPlacement.contentOverlap(trailing: 85) == 0)
    }

    @Test func shortBandScrollsAndStaysAtOrBelowTheTopInset() {
        let frame = TabRailPlacement.frame(
            containerWidth: 320,
            containerHeight: 220,
            top: 47,
            bottom: 21,
            trailing: 44,
            railHeight: 500,
            trailingOnRight: true
        )
        #expect(frame.scrolls)
        #expect(abs(frame.y - (47 + 16)) < 0.001)
        #expect(frame.y >= 47)
        let bandHeight: CGFloat = 220 - 21 - 16 - (47 + 16)
        #expect(abs(frame.viewportHeight - bandHeight) < 0.001)
        #expect(abs(TabRailPlacement.contentOverlap(trailing: 44) - 10) < 0.001)
    }

    @Test func trailingOnTheLeftCentresInThatStrip() {
        let frame = TabRailPlacement.frame(
            containerWidth: 400,
            containerHeight: 800,
            top: 40,
            bottom: 20,
            trailing: 80,
            railHeight: 200,
            trailingOnRight: false
        )
        let expectedX = 80 / 2 - TabRailMetrics.width / 2
        #expect(abs(frame.x - expectedX) < 0.001)
        #expect(frame.y >= 40)
    }

    @Test func railClearsAStripItIsWiderThan() {
        #expect(TabRailPlacement.contentOverlap(trailing: 64) == 0)
        #expect(TabRailPlacement.contentOverlap(trailing: 85) == 0)
        #expect(TabRailPlacement.contentOverlap(trailing: 44) == 10)
    }

    @Test func railTabIdentifiersSitBesideTheExistingOnes() {
        #expect(AppTab.main.railAccessibilityIdentifier == "railTab.main")
        #expect(AppTab.log.railAccessibilityIdentifier == "railTab.entries")
        #expect(AppTab.tools.railAccessibilityIdentifier == "railTab.tools")
        #expect(AppTab.export.railAccessibilityIdentifier == "railTab.export")
        #expect(AppTab.log.rawValue == "log")
    }

    @Test func suppressedChromeReservesNoBottomClearance() {
        #expect(TabBarClearance.reserved(suppressed: true, measured: 62, fallback: 62) == 0)
        #expect(TabBarClearance.reserved(suppressed: true, measured: 0, fallback: 62) == 0)
        #expect(TabBarClearance.reserved(suppressed: false, measured: 0, fallback: 62) == 62)
        #expect(TabBarClearance.reserved(suppressed: false, measured: 70, fallback: 62) == 70)
    }

    @Test func insetOverlayLaunchArgumentRequiresYes() {
        #expect(!LaunchEnvironment.insetOverlayRequested(arguments: []))
        #expect(!LaunchEnvironment.insetOverlayRequested(arguments: ["-MOShowInsets"]))
        #expect(!LaunchEnvironment.insetOverlayRequested(arguments: ["-MOShowInsets", "NO"]))
        #expect(LaunchEnvironment.insetOverlayRequested(arguments: ["-MOShowInsets", "YES"]))
        #expect(
            LaunchEnvironment.insetOverlayRequested(
                arguments: ["-UITestResetState", "YES", "-MOShowInsets", "YES"]
            )
        )
    }
}
