import SwiftUI

private struct FloatingTabBarHeightEnvironmentKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct FloatingTabBarSuppressedKey: EnvironmentKey {
    static let defaultValue = false
}

private struct ToolsKeyboardClearanceActiveKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var floatingTabBarHeight: CGFloat {
        get { self[FloatingTabBarHeightEnvironmentKey.self] }
        set { self[FloatingTabBarHeightEnvironmentKey.self] = newValue }
    }

    /// The side rail replaced the bottom pill, so scroll views and the export
    /// footer do not reserve bottom-bar clearance.
    var floatingTabBarSuppressed: Bool {
        get { self[FloatingTabBarSuppressedKey.self] }
        set { self[FloatingTabBarSuppressedKey.self] = newValue }
    }

    /// True only while a Tools screen — not a sheet, not another tab — has the keyboard up.
    var toolsKeyboardClearanceActive: Bool {
        get { self[ToolsKeyboardClearanceActiveKey.self] }
        set { self[ToolsKeyboardClearanceActiveKey.self] = newValue }
    }
}

/// Bottom padding reserved for the floating bar. Zero while the right rail is up,
/// so content runs to the home-indicator inset.
nonisolated enum TabBarClearance {
    static func reserved(suppressed: Bool, measured: CGFloat, fallback: CGFloat) -> CGFloat {
        if suppressed { return 0 }
        let height = measured > 0 ? measured : fallback
        return height.layoutDimension
    }
}

extension View {
    /// Shrinks this scroll view’s frame so it ends above the floating tab bar.
    ///
    /// Rows are clipped at the bar instead of drawn under the glass. A root
    /// `safeAreaInset` does not reach scroll content inside a NavigationStack.
    /// `contentMargins` left long content resting under the glass on Duo About,
    /// so a midpoint tap on the last row could hit the tab bar. Padding shortens
    /// the viewport by the bar’s measured height. Until that height is stored,
    /// a layout floor keeps the last row clear on the first frame. The right
    /// rail sets `floatingTabBarSuppressed` and this padding drops to zero.
    ///
    /// While the Tools keyboard is up, the same padding also adds
    /// `ToolsKeyboardPass.aboveRaisedBar` so the focused box can scroll clear.
    func scrollsAboveFloatingTabBar() -> some View {
        modifier(FloatingTabBarScrollMargin())
    }
}

/// Shrinks the scroll view’s frame to end above the floating bar.
private struct FloatingTabBarScrollMargin: ViewModifier {
    /// Floor used only while `floatingTabBarHeight` is still 0.
    /// 54 pt rail item + 6 pt vertical padding on each side + 6 pt bottom padding.
    /// Not a device tab-bar height; the measured value replaces it.
    static let minimumClearance: CGFloat = 54 + 12 + 6

    @Environment(\.floatingTabBarHeight) private var barHeight
    @Environment(\.floatingTabBarSuppressed) private var suppressed
    @Environment(\.toolsKeyboardClearanceActive) private var keyboardClearance

    private var clearance: CGFloat {
        TabBarClearance.reserved(
            suppressed: suppressed,
            measured: barHeight,
            fallback: Self.minimumClearance
        )
    }

    /// Padding, not `contentMargins`: the viewport ends at the glass, so rows
    /// are clipped there instead of drawn underneath it.
    func body(content: Content) -> some View {
        let extra = keyboardClearance ? ToolsKeyboardPass.aboveRaisedBar : 0
        content.padding(.bottom, clearance + extra)
    }
}
