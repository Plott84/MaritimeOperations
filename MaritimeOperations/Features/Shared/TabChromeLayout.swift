import SwiftUI

extension CGFloat {
    /// Width or height safe to pass to `.frame`. Negative and non-finite values become 0.
    var layoutDimension: CGFloat {
        isFinite ? Swift.max(0, self) : 0
    }
}

/// Which tab chrome the scene gets. Geometry only: never a device name.
///
/// The rail is the folded outer screen, where the system keeps a trailing
/// strip for the clock and Wi-Fi. Open Duo and every other iPhone stay on
/// the bottom bar.
nonisolated enum TabChromeLayout: Equatable {
    case bottomBar
    case rail

    /// Trailing inset must lead the leading inset by at least this much.
    /// A matching pair (both zero, or both the home-indicator side in landscape)
    /// keeps the bottom bar.
    static let minimumTrailingLead: CGFloat = 44

    static func resolve(
        sizeClass: UserInterfaceSizeClass?,
        leading: CGFloat,
        trailing: CGFloat
    ) -> TabChromeLayout {
        guard sizeClass == .compact else { return .bottomBar }
        guard trailing - leading >= minimumTrailingLead else { return .bottomBar }
        return .rail
    }
}

/// Window safe area and the hosting view’s origin, in window coordinates.
/// The rail is placed from these numbers so it can sit in the trailing strip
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
    static let labelFontSize: CGFloat = 11
    static let iconLabelSpacing: CGFloat = 3
    static let minimumHitWidth: CGFloat = 44
    static let minimumHitHeight: CGFloat = 56
    /// #1B2327 at about 90%. Reduce Transparency uses a solid fill.
    static let fillOpacity: CGFloat = 0.9
    /// Teal pill behind the selected item.
    static let selectedFillOpacity: CGFloat = 0.22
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

    /// How far the 64 pt rail sticks out of a narrower trailing strip, on the
    /// content side. The column pads by this so the export footer never sits
    /// under the rail. A strip of 64 pt or wider overlaps nothing.
    static func contentOverlap(trailing: CGFloat) -> CGFloat {
        ((TabRailMetrics.width - trailing) / 2).layoutDimension
    }

    /// Bottom of the pill, 16 pt above the bottom inset.
    /// Folded Duo stacks Back and + from the top of the trailing strip, so the
    /// bottom of that strip stays free for the rail on every screen.
    static func anchoredMaxY(containerHeight: CGFloat, bottom: CGFloat) -> CGFloat {
        containerHeight - bottom - TabRailMetrics.verticalMargin
    }

    /// Top of a bottom-anchored pill. Same on Main and Crane: it does not read the toolbar.
    static func anchoredTop(containerHeight: CGFloat, bottom: CGFloat, railHeight: CGFloat) -> CGFloat {
        anchoredMaxY(containerHeight: containerHeight, bottom: bottom) - railHeight
    }
}
