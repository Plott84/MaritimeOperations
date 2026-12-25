import SwiftUI
import Testing
@testable import MaritimeOperations

/// Reserved-strip rail vs bottom bar. The decision is the safe-area geometry,
/// not a device name or size class.
@MainActor
struct TabChromeLayoutTests {
    @Test func compactWithLargeTrailingInsetUsesRail() {
        let layout = TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 85)
        #expect(layout == .rail)
    }

    /// Folded Duo landscape reports leading 84 and trailing 0. That strip is
    /// wide enough for the same rail; the bottom bar must not return.
    @Test func compactWithLargeLeadingInsetUsesRail() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 84, trailing: 0) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 84, trailing: 0) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: nil, leading: 84, trailing: 0) == .rail)
    }

    @Test func regularWidthWithTrailingStripUsesRail() {
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 85) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 200) == .rail)
    }

    @Test func regularWidthWithoutTrailingStripKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 0) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 20, trailing: 20) == .bottomBar)
    }

    @Test func compactWithoutTrailingInsetKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 0) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 20) == .bottomBar)
    }

    @Test func equalLeadingAndTrailingKeepsBottomBar() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 47, trailing: 47) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 47, trailing: 47) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 0) == .bottomBar)
    }

    @Test func trailingMustLeadByAtLeast44Points() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 43.9) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 43.9) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 44) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 44) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 10, trailing: 54) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 10, trailing: 54) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 10, trailing: 53.9) == .bottomBar)
    }

    @Test func leadingMustLeadByAtLeast44Points() {
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 43.9, trailing: 0) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 43.9, trailing: 0) == .bottomBar)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 44, trailing: 0) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 44, trailing: 0) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 54, trailing: 10) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .regular, leading: 54, trailing: 10) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: .compact, leading: 53.9, trailing: 10) == .bottomBar)
    }

    @Test func unspecifiedSizeClassUsesTheSameTrailingRule() {
        #expect(TabChromeLayout.resolve(sizeClass: nil, leading: 0, trailing: 100) == .rail)
        #expect(TabChromeLayout.resolve(sizeClass: nil, leading: 0, trailing: 0) == .bottomBar)
    }

    @Test func sizeClassDoesNotChangeTheRailDecision() {
        let compact = TabChromeLayout.resolve(sizeClass: .compact, leading: 0, trailing: 84)
        let regular = TabChromeLayout.resolve(sizeClass: .regular, leading: 0, trailing: 84)
        #expect(compact == .rail)
        #expect(regular == .rail)
        #expect(compact == regular)
        let compactLeading = TabChromeLayout.resolve(sizeClass: .compact, leading: 84, trailing: 0)
        let regularLeading = TabChromeLayout.resolve(sizeClass: .regular, leading: 84, trailing: 0)
        #expect(compactLeading == .rail)
        #expect(regularLeading == .rail)
        #expect(compactLeading == regularLeading)
    }

    @Test func reservedStripFollowsTheLargerSideInset() {
        #expect(TabChromeLayout.reservedStripWidth(leading: 0, trailing: 84) == 84)
        #expect(TabChromeLayout.reservedStripOnTrailing(leading: 0, trailing: 84))
        #expect(TabChromeLayout.reservedStripWidth(leading: 84, trailing: 0) == 84)
        #expect(!TabChromeLayout.reservedStripOnTrailing(leading: 84, trailing: 0))
        #expect(TabChromeLayout.reservedStripWidth(leading: 0, trailing: 0) == 0)
        #expect(TabChromeLayout.reservedStripOnTrailing(leading: 20, trailing: 20))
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
        #expect(abs(TabRailPlacement.stripCenterX(containerWidth: 466, trailing: 84, trailingOnRight: true) - 424) < 0.001)
        #expect(abs(TabRailPlacement.pillMinX(containerWidth: 466, trailing: 84, trailingOnRight: true) - 392) < 0.001)
        #expect(abs(TabRailPlacement.overlayMinX(containerWidth: 466, trailing: 84, trailingOnRight: true) - 382) < 0.001)
    }

    /// Safe-area trailing alignment puts the pill at midX 340. Window alignment is 424.
    @Test func foldedRailUsesTheWindowTrailingEdgeNotTheSafeAreaEdge() {
        let windowMidX = TabRailPlacement.stripCenterX(
            containerWidth: 466,
            trailing: 84,
            trailingOnRight: true
        )
        let safeAreaWidth: CGFloat = 466 - 84
        let misplacedMidX = TabRailPlacement.stripCenterX(
            containerWidth: safeAreaWidth,
            trailing: 84,
            trailingOnRight: true
        )
        #expect(abs(windowMidX - 424) < 0.001)
        #expect(abs(misplacedMidX - 340) < 0.001)
        #expect(abs(windowMidX - misplacedMidX - 84) < 0.001)
        #expect(
            abs(
                TabRailPlacement.windowEdgeOffset(
                    containerWidth: 466,
                    hostMinX: 0,
                    hostMaxX: 382,
                    trailing: 84,
                    trailingOnRight: true
                ) - 84
            ) < 0.001
        )
        #expect(
            TabRailPlacement.windowEdgeOffset(
                containerWidth: 466,
                hostMinX: 0,
                hostMaxX: 466,
                trailing: 84,
                trailingOnRight: true
            ) == 0
        )
        #expect(
            abs(
                TabRailPlacement.windowEdgeOffset(
                    containerWidth: 678,
                    hostMinX: 84,
                    hostMaxX: 678,
                    trailing: 84,
                    trailingOnRight: false
                ) + 84
            ) < 0.001
        )
        #expect(
            TabRailPlacement.windowEdgeOffset(
                containerWidth: 678,
                hostMinX: 0,
                hostMaxX: 678,
                trailing: 84,
                trailingOnRight: false
            ) == 0
        )
        #expect(
            abs(
                TabRailPlacement.windowEdgeOffset(
                    containerWidth: 951,
                    hostMinX: 0,
                    hostMaxX: 867,
                    trailing: 84,
                    trailingOnRight: true
                ) - 84
            ) < 0.001
        )
    }

    @Test func unfoldedDuoWindowCentresTheRailInTheTrailingStrip() {
        let midX = TabRailPlacement.stripCenterX(
            containerWidth: 951,
            trailing: 84,
            trailingOnRight: true
        )
        #expect(abs(midX - 909) < 0.001)
        #expect(abs(TabRailPlacement.pillMinX(containerWidth: 951, trailing: 84, trailingOnRight: true) - 877) < 0.001)
        #expect(abs(TabRailPlacement.overlayMinX(containerWidth: 951, trailing: 84, trailingOnRight: true) - 867) < 0.001)
    }

    /// Folded Duo is 678 pt tall with a 34 pt bottom inset. The pill’s maxY is 628.
    /// A 260 pt pill then runs y 368–628 on Main and on Crane; x stays 392–456.
    @Test func foldedDuoBottomsThePillAboveTheHomeIndicator() {
        let maxY = TabRailPlacement.anchoredMaxY(containerHeight: 678, bottom: 34)
        #expect(abs(maxY - 628) < 0.001)
        let top = TabRailPlacement.anchoredTop(containerHeight: 678, bottom: 34, railHeight: 260)
        #expect(abs(top - 368) < 0.001)
        #expect(abs((top + 260) - maxY) < 0.001)
        let x = 466 - 84 / 2 - TabRailMetrics.width / 2
        #expect(abs(x - 392) < 0.001)
        #expect(abs((x + TabRailMetrics.width) - 456) < 0.001)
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

    /// Folded Duo landscape is 678 pt wide with an 84 pt leading strip.
    /// The pill centre is 42, the same 10 pt margin as the portrait trailing strip.
    @Test func foldedDuoLandscapeCentresTheRailInTheLeadingStrip() {
        let midX = TabRailPlacement.stripCenterX(
            containerWidth: 678,
            trailing: 84,
            trailingOnRight: false
        )
        #expect(abs(midX - 42) < 0.001)
        #expect(abs(TabRailPlacement.pillMinX(containerWidth: 678, trailing: 84, trailingOnRight: false) - 10) < 0.001)
        #expect(abs(TabRailPlacement.overlayMinX(containerWidth: 678, trailing: 84, trailingOnRight: false) - 0) < 0.001)
        let frame = TabRailPlacement.frame(
            containerWidth: 678,
            containerHeight: 466,
            top: 0,
            bottom: 34,
            trailing: 84,
            railHeight: 260,
            trailingOnRight: false
        )
        #expect(abs(frame.x - 10) < 0.001)
        #expect(frame.x + TabRailMetrics.width <= 84)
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

    @Test func frameDimensionsClampNegativeAndNonFiniteValues() {
        #expect((-12 as CGFloat).layoutDimension == 0)
        #expect(CGFloat.nan.layoutDimension == 0)
        #expect(CGFloat.infinity.layoutDimension == 0)
        #expect((16 as CGFloat).layoutDimension == 16)
        let band = TabRailPlacement.band(
            containerWidth: 100,
            containerHeight: 10,
            top: 40,
            bottom: 40,
            trailing: 20,
            trailingOnRight: true
        )
        #expect(band.height >= 0)
        #expect(band.height.isFinite)
        #expect(TabBarClearance.reserved(suppressed: false, measured: -8, fallback: 62) == 62)
        #expect(TabBarClearance.reserved(suppressed: false, measured: .nan, fallback: 62) == 62)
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

    @Test func railHitTargetsStayAtLeast44By54() {
        #expect(TabRailMetrics.minimumHitWidth >= 44)
        #expect(TabRailMetrics.minimumHitHeight >= 54)
        #expect(TabRailMetrics.width == 64)
    }

    @Test func utilityPillStartsBelowTheSystemCluster() {
        #expect(TabUtilityPlacement.top(windowTop: 54) == 190)
        #expect(TabUtilityPlacement.top(windowTop: 200) == 216)
        #expect(TabRailMetrics.systemClusterFloor == 190)
    }

    /// Folded landscape has an empty top on the reserved strip. The 190 pt clock
    /// floor would leave the tab pill about 86 pt, which cuts off three tabs.
    @Test func leadingStripUtilitiesStartBelowTheTopInset() {
        #expect(TabUtilityPlacement.top(windowTop: 0, clearsSystemCluster: false) == 16)
        #expect(TabUtilityPlacement.top(windowTop: 0, clearsSystemCluster: true) == 190)
        #expect(TabUtilityPlacement.top(windowTop: 54, clearsSystemCluster: true) == 190)
    }

    @Test func clockFloorStaysOnlyWhenTheTrailingStripFitsTheTabPill() {
        let railHeight = TabUtilityPlacement.estimatedHeight(itemCount: 4)
        let utilityHeight = TabUtilityPlacement.estimatedHeight(itemCount: 2)
        #expect(
            TabUtilityPlacement.clearsSystemCluster(
                stripOnTrailing: true,
                containerHeight: 678,
                bottom: 34,
                utilityHeight: utilityHeight,
                railHeight: railHeight
            )
        )
        #expect(
            !TabUtilityPlacement.clearsSystemCluster(
                stripOnTrailing: true,
                containerHeight: 466,
                bottom: 34,
                utilityHeight: utilityHeight,
                railHeight: railHeight
            )
        )
        #expect(
            !TabUtilityPlacement.clearsSystemCluster(
                stripOnTrailing: false,
                containerHeight: 466,
                bottom: 34,
                utilityHeight: utilityHeight,
                railHeight: railHeight
            )
        )
        #expect(
            TabUtilityPlacement.clearsSystemCluster(
                stripOnTrailing: true,
                containerHeight: 669,
                bottom: 20,
                utilityHeight: utilityHeight,
                railHeight: railHeight
            )
        )
    }

    @Test func foldedLandscapeRailFitsAllFourTabs() {
        let railHeight = TabUtilityPlacement.estimatedHeight(itemCount: 4)
        let utilityHeight = TabUtilityPlacement.estimatedHeight(itemCount: 2)
        let utilityTop = TabUtilityPlacement.top(windowTop: 0, clearsSystemCluster: false)
        let railMaxY = TabRailPlacement.anchoredMaxY(containerHeight: 466, bottom: 34)
        let railAvailable = railMaxY - (utilityTop + utilityHeight + TabRailMetrics.utilityRailGap)
        #expect(utilityTop == 16)
        #expect(railAvailable >= railHeight)
        let clockFloorAvailable = railMaxY - (
            TabRailMetrics.systemClusterFloor + utilityHeight + TabRailMetrics.utilityRailGap
        )
        #expect(clockFloorAvailable < 90)
        #expect(clockFloorAvailable < railHeight)
    }

    @Test func utilityBandLeavesRoomAboveTheBottomTabRail() {
        let railHeight = TabUtilityPlacement.estimatedHeight(itemCount: 4)
        let available = TabUtilityPlacement.availableHeight(
            containerHeight: 678,
            windowTop: 54,
            bottom: 34,
            railHeight: railHeight
        )
        let railTop = TabRailPlacement.anchoredTop(
            containerHeight: 678,
            bottom: 34,
            railHeight: railHeight
        )
        #expect(available == railTop - TabRailMetrics.utilityRailGap - 190)
        #expect(available > TabUtilityPlacement.estimatedHeight(itemCount: 2))
        #expect(available > 0)
    }

    @Test func unfoldedDuoUtilityBandFitsAddBooksAndSettings() {
        let railHeight = TabUtilityPlacement.estimatedHeight(itemCount: 4)
        let available = TabUtilityPlacement.availableHeight(
            containerHeight: 669,
            windowTop: 24,
            bottom: 20,
            railHeight: railHeight
        )
        #expect(available > 0)
        #expect(TabUtilityPlacement.top(windowTop: 24) == 190)
    }

    @Test func shortUtilityBandStaysNonNegative() {
        let available = TabUtilityPlacement.availableHeight(
            containerHeight: 220,
            windowTop: 47,
            bottom: 21,
            railHeight: 180
        )
        #expect(available >= 0)
        #expect(available.isFinite)
    }
}
