import SwiftUI

extension CGFloat {
    /// Width or height safe to pass to `.frame`. Negative and non-finite values become 0.
    var layoutDimension: CGFloat {
        isFinite ? Swift.max(0, self) : 0
    }
}

/// Which tab chrome the scene gets. Geometry only: never a device name.
///
/// The rail is used whenever the system keeps a reserved side strip
/// (`|trailing − leading| ≥ 44`), on the Duo outer screen and on the Duo
/// inner screen in landscape. Size class does not decide the chrome. A
/// standard iPhone, and the Duo inner screen in portrait, keep equal or
/// near-equal side insets and stay on the bottom pill.
nonisolated enum TabChromeLayout: Equatable {
    case bottomBar
    case rail

    /// One side inset must lead the other by at least this much.
    /// A matching pair (both zero, or both the home-indicator side) keeps
    /// the bottom pill. Folded landscape leads on the leading edge.
    static let minimumTrailingLead: CGFloat = 44

    static func resolve(
        sizeClass _: UserInterfaceSizeClass? = nil,
        leading: CGFloat,
        trailing: CGFloat
    ) -> TabChromeLayout {
        guard abs(trailing - leading) >= minimumTrailingLead else { return .bottomBar }
        return .rail
    }

    /// Width of the reserved side strip. Zero when both sides match.
    static func reservedStripWidth(leading: CGFloat, trailing: CGFloat) -> CGFloat {
        max(leading.layoutDimension, trailing.layoutDimension)
    }

    /// True when the reserved strip is the trailing edge. Equal insets stay
    /// trailing so a regular iPhone does not invent a leading rail.
    static func reservedStripOnTrailing(leading: CGFloat, trailing: CGFloat) -> Bool {
        trailing.layoutDimension >= leading.layoutDimension
    }
}

/// Window safe area and the hosting view’s origin, in window coordinates.
/// The rail is placed from these numbers so it can sit in the reserved strip
/// while the column beside it keeps the system inset.
nonisolated struct ChromeInsetSnapshot: Equatable, Sendable {
    var container: CGSize
    var top: CGFloat
    var leading: CGFloat
    var bottom: CGFloat
    var trailing: CGFloat
    /// Hosting view origin in the window. Rail offsets are window positions minus this.
    var originX: CGFloat
    var originY: CGFloat
    /// False when layout direction puts the trailing edge on the left.
    var trailingOnRight: Bool

    /// Larger of the two side insets. The rail sits in this strip.
    var reservedStripWidth: CGFloat {
        TabChromeLayout.reservedStripWidth(leading: leading, trailing: trailing)
    }

    /// True when the reserved strip is the trailing edge of the layout.
    var stripOnTrailing: Bool {
        TabChromeLayout.reservedStripOnTrailing(leading: leading, trailing: trailing)
    }

    /// Physical right edge. Layout direction can put trailing on the left.
    var stripOnRight: Bool {
        trailingOnRight ? stripOnTrailing : !stripOnTrailing
    }
    static let unknown = ChromeInsetSnapshot(
        container: .zero,
        top: 0,
        leading: 0,
        bottom: 0,
        trailing: 0,
        originX: 0,
        originY: 0,
        trailingOnRight: true
    )
}

/// Locked rail metrics. Colours come from `AppTheme`; nothing here is a new hex.
nonisolated enum TabRailMetrics {
    static let width: CGFloat = 64
    static let cornerRadius: CGFloat = 32
    /// Gap between the top inset and the rail, and between the rail and the bottom inset.
    static let verticalMargin: CGFloat = 16
    static let paddingVertical: CGFloat = 6
    static let paddingHorizontal: CGFloat = 4
    static let itemSpacing: CGFloat = 8
    static let iconFontSize: CGFloat = 23
    static let iconLabelSpacing: CGFloat = 3
    static let minimumHitWidth: CGFloat = 44
    static let minimumHitHeight: CGFloat = 54
    /// Labels stay inside the 64 pt pill. Dynamic Type stops at AX1.
    static let labelScaleFloor: CGFloat = 0.75
    /// #1B2327 at about 90%. Reduce Transparency uses a solid fill.
    static let fillOpacity: CGFloat = 0.9
    /// Soft fill behind the selected item. Ink stays `#EEF3F7`.
    static let selectedFillOpacity: CGFloat = 0.16
    /// Dynamic Island, clock, and LTE occupy the top of the trailing reserved strip.
    /// Folded landscape puts the strip on the leading edge, where that cluster is absent.
    static let systemClusterFloor: CGFloat = 190
    /// Gap between the utility pill and the tab rail.
    static let utilityRailGap: CGFloat = 12
}

/// The vertical band the rail is centred in, in window coordinates.
nonisolated struct TabRailBand: Equatable {
    /// Leading edge of the 64 pt rail, in window coordinates.
    var x: CGFloat
    /// Top of the band. At least 16 pt below the top inset, and below a toolbar when one is passed.
    var y: CGFloat
    var height: CGFloat
}

/// Where the rail’s own pill sits in window coordinates.
nonisolated struct TabRailFrame: Equatable {
    /// Leading edge of the rail.
    var x: CGFloat
    /// Top of the rail, or of the scroll viewport when the band is shorter than the items.
    var y: CGFloat
    var viewportHeight: CGFloat
    var scrolls: Bool
}

nonisolated enum TabRailPlacement {
    /// Band from (top inset + 16) to (bottom edge − bottom inset − 16).
    /// `minimumTop` drops the band below a toolbar row. The rail is centred in
    /// the band and never starts above the top inset. A band the insets have
    /// consumed falls back to the open span under that top edge.
    static func band(
        containerWidth: CGFloat,
        containerHeight: CGFloat,
        top: CGFloat,
        bottom: CGFloat,
        trailing: CGFloat,
        trailingOnRight: Bool,
        minimumTop: CGFloat? = nil
    ) -> TabRailBand {
        let centerX = trailingOnRight
            ? containerWidth - trailing / 2
            : trailing / 2
        let x = centerX - TabRailMetrics.width / 2
        let bandTop = max(top + TabRailMetrics.verticalMargin, minimumTop ?? 0)
        let bandBottom = containerHeight - bottom - TabRailMetrics.verticalMargin
        let bandHeight = (bandBottom - bandTop).layoutDimension
        if bandHeight > 0 {
            return TabRailBand(x: x, y: max(bandTop, top), height: bandHeight)
        }
        let fallbackTop = max(top, minimumTop ?? top)
        return TabRailBand(
            x: x,
            y: fallbackTop,
            height: (containerHeight - bottom - fallbackTop).layoutDimension
        )
    }

    /// Centre a 64 pt rail in the reported trailing inset and in `band`.
    /// Scroll when the items are taller than that band.
    static func frame(
        containerWidth: CGFloat,
        containerHeight: CGFloat,
        top: CGFloat,
        bottom: CGFloat,
        trailing: CGFloat,
        railHeight: CGFloat,
        trailingOnRight: Bool
    ) -> TabRailFrame {
        let band = band(
            containerWidth: containerWidth,
            containerHeight: containerHeight,
            top: top,
            bottom: bottom,
            trailing: trailing,
            trailingOnRight: trailingOnRight
        )
        let margined = containerHeight - bottom - top - TabRailMetrics.verticalMargin * 2
        if margined > 0, railHeight <= band.height {
            let y = band.y + (band.height - railHeight) / 2
            return TabRailFrame(
                x: band.x,
                y: max(y, top),
                viewportHeight: railHeight.layoutDimension,
                scrolls: false
            )
        }
        return TabRailFrame(
            x: band.x,
            y: max(band.y, top),
            viewportHeight: band.height.layoutDimension,
            scrolls: true
        )
    }

    /// How far the 64 pt rail sticks out of a narrower reserved strip, on the
    /// content side. The column pads by this so the export footer never sits
    /// under the rail. A strip of 64 pt or wider overlaps nothing.
    static func contentOverlap(trailing: CGFloat) -> CGFloat {
        ((TabRailMetrics.width - trailing) / 2).layoutDimension
    }

    /// Bottom of the pill, 16 pt above the bottom inset.
    /// Folded Duo stacks Back and + from the top of the reserved strip, so the
    /// bottom of that strip stays free for the rail on every screen.
    static func anchoredMaxY(containerHeight: CGFloat, bottom: CGFloat) -> CGFloat {
        containerHeight - bottom - TabRailMetrics.verticalMargin
    }

    /// Top of a bottom-anchored pill. Same on Main and Crane: it does not read the toolbar.
    static func anchoredTop(containerHeight: CGFloat, bottom: CGFloat, railHeight: CGFloat) -> CGFloat {
        anchoredMaxY(containerHeight: containerHeight, bottom: bottom) - railHeight
    }

    /// Window x of the trailing-strip centre. Folded Duo is 466 − 42 = 424.
    /// This is the window edge, not the safe-area edge.
    static func stripCenterX(
        containerWidth: CGFloat,
        trailing: CGFloat,
        trailingOnRight: Bool
    ) -> CGFloat {
        trailingOnRight
            ? containerWidth - trailing / 2
            : trailing / 2
    }

    /// Leading edge of the 64 pt pill centred in the window reserved strip.
    static func pillMinX(
        containerWidth: CGFloat,
        trailing: CGFloat,
        trailingOnRight: Bool
    ) -> CGFloat {
        stripCenterX(
            containerWidth: containerWidth,
            trailing: trailing,
            trailingOnRight: trailingOnRight
        ) - TabRailMetrics.width / 2
    }

    /// The trailing-strip overlay occupies the window strip, `x = width − trailing`.
    /// Aligning it to a safe-area-constrained parent shifts it left by `trailing`.
    static func overlayMinX(
        containerWidth: CGFloat,
        trailing: CGFloat,
        trailingOnRight: Bool
    ) -> CGFloat {
        trailingOnRight ? (containerWidth - trailing).layoutDimension : 0
    }

    /// How far to shift a chrome-aligned rail so it sits on the window edge.
    /// A safe-area host on folded Duo yields +84. A full-window host yields 0.
    static func windowEdgeOffset(
        containerWidth: CGFloat,
        hostMinX: CGFloat,
        hostMaxX: CGFloat,
        trailing: CGFloat,
        trailingOnRight: Bool
    ) -> CGFloat {
        guard containerWidth > 1 else {
            return trailingOnRight ? trailing : -trailing
        }
        if hostMaxX <= 1, hostMinX == 0 {
            return trailingOnRight ? trailing : -trailing
        }
        if trailingOnRight {
            return containerWidth - hostMaxX
        }
        return -hostMinX
    }
}

/// Upper utility pill sits below the system cluster in the reserved strip.
nonisolated enum TabUtilityPlacement {
    /// First y the utility pill may occupy. Never above the window top inset.
    /// `clearsSystemCluster` stays true on the trailing strip, where the clock
    /// sits at the top. A leading strip, as on folded landscape, starts 16 pt
    /// below the top inset so the tab pill still fits.
    static func top(windowTop: CGFloat, clearsSystemCluster: Bool = true) -> CGFloat {
        let belowInset = windowTop.layoutDimension + TabRailMetrics.verticalMargin
        guard clearsSystemCluster else { return belowInset }
        return max(belowInset, TabRailMetrics.systemClusterFloor)
    }

    /// Height left for the utility pill above a bottom-anchored tab rail.
    static func availableHeight(
        containerHeight: CGFloat,
        windowTop: CGFloat,
        bottom: CGFloat,
        railHeight: CGFloat,
        clearsSystemCluster: Bool = true
    ) -> CGFloat {
        let railTop = TabRailPlacement.anchoredTop(
            containerHeight: containerHeight,
            bottom: bottom,
            railHeight: railHeight
        )
        return (
            railTop
                - TabRailMetrics.utilityRailGap
                - top(windowTop: windowTop, clearsSystemCluster: clearsSystemCluster)
        ).layoutDimension
    }

    /// Ideal utility pill height for `itemCount` rail items.
    static func estimatedHeight(itemCount: Int) -> CGFloat {
        guard itemCount > 0 else { return 0 }
        let count = CGFloat(itemCount)
        return count * TabRailMetrics.minimumHitHeight
            + max(0, count - 1) * TabRailMetrics.itemSpacing
            + TabRailMetrics.paddingVertical * 2
    }

    /// Keep the 190 pt clock floor only when the trailing strip can still show
    /// the full tab pill below it. Folded landscape is too short on either
    /// side, and that strip top is empty. A taller trailing strip, including
    /// folded portrait and open Duo landscape, keeps the floor.
    static func clearsSystemCluster(
        stripOnTrailing: Bool,
        containerHeight: CGFloat,
        bottom: CGFloat,
        utilityHeight: CGFloat,
        railHeight: CGFloat
    ) -> Bool {
        guard stripOnTrailing else { return false }
        let railMaxY = TabRailPlacement.anchoredMaxY(
            containerHeight: containerHeight,
            bottom: bottom
        )
        let available = railMaxY - (
            TabRailMetrics.systemClusterFloor
                + utilityHeight.layoutDimension
                + TabRailMetrics.utilityRailGap
        )
        return available >= railHeight.layoutDimension
    }
}
