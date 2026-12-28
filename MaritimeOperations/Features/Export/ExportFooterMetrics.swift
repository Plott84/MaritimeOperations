import CoreGraphics

/// Spacing for the slim Export footer and the list rows that left it.
/// One place so the sticky row, the fade, and the scroll clearance stay in step.
nonisolated enum ExportFooterMetrics {
    /// Sides of the sticky row. Matches the export list’s horizontal inset.
    static let sidePadding: CGFloat = 16
    /// Space above the Share / Print row, inside the solid bar.
    static let topPadding: CGFloat = 12
    /// Space between the row and the top of the floating tab bar.
    static let bottomGap: CGFloat = 8
    /// Gap between Share and Print, horizontal or stacked.
    static let buttonGap: CGFloat = 8
    /// Design height of each footer button. Grows when a label wraps.
    static let buttonHeight: CGFloat = 50
    /// Hard floor. `buttonHeight` stays at or above this, including accessibility sizes.
    static let minimumHitHeight: CGFloat = 44
    /// Same continuous corner as the previous Share and Print buttons.
    static let cornerRadius: CGFloat = 16
    /// Soft top edge. Rows slide under this; it does not add to the bar height.
    static let fadeHeight: CGFloat = 16
    /// Share takes the flexible share of the row. Print takes the rest.
    static let shareWidthFraction: CGFloat = 0.6
    static let printWidthFraction: CGFloat = 0.4
    /// Share and Print when no book is on.
    static let disabledOpacity: CGFloat = 0.4
    static let buttonHorizontalPadding: CGFloat = 12
    static let buttonVerticalPadding: CGFloat = 8
    static let strokeWidth: CGFloat = 1
    /// Icon above the title when a footer button stacks for accessibility text.
    static let iconTitleGap: CGFloat = 4
    /// Settings-style list row. Same 44 pt hit, no chevron.
    static let rowHeight: CGFloat = minimumHitHeight
    static let rowSpacing: CGFloat = 12
    static let rowTrailingGap: CGFloat = 8
    static let rowDividerHeight: CGFloat = 1
    /// Toast sits this far above the sticky bar.
    static let toastGap: CGFloat = 8
    /// Used only until `floatingTabBarHeight` is measured.
    /// 54 pt rail item + 12 pt vertical padding + 6 pt bottom padding — same floor as the other tabs.
    static let tabBarFallback: CGFloat = 54 + 12 + 6

    /// Top padding + button + gap under the button. About 70 pt before the tab bar.
    static var chromeHeight: CGFloat {
        topPadding + buttonHeight + bottomGap
    }

    static func resolvedTabBarHeight(_ measured: CGFloat) -> CGFloat {
        measured > 0 ? measured : tabBarFallback
    }

    /// Bottom content inset: the sticky chrome plus the tab bar it sits above.
    static func contentInset(tabBarHeight: CGFloat) -> CGFloat {
        chromeHeight + resolvedTabBarHeight(tabBarHeight)
    }

    /// Widths inside a one-row footer. The gap is removed before the 60 / 40 split.
    static func buttonWidths(rowWidth: CGFloat) -> (share: CGFloat, print: CGFloat) {
        let available = max(0, rowWidth - buttonGap)
        let share = available * shareWidthFraction
        return (share, available - share)
    }

    /// Accessibility sizes stack the two buttons. Smaller sizes stay on one row.
    static func stacksButtons(accessibilitySize: Bool) -> Bool {
        accessibilitySize
    }
}
