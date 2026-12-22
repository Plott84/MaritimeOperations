import SwiftUI

private struct FloatingTabBarHeightEnvironmentKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var floatingTabBarHeight: CGFloat {
        get { self[FloatingTabBarHeightEnvironmentKey.self] }
        set { self[FloatingTabBarHeightEnvironmentKey.self] = newValue }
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
    /// a layout floor keeps the last row clear on the first frame.
    func scrollsAboveFloatingTabBar() -> some View {
        modifier(FloatingTabBarScrollMargin())
    }
}

/// Shrinks the scroll view’s frame to end above the floating bar.
private struct FloatingTabBarScrollMargin: ViewModifier {
    /// Floor used only while `floatingTabBarHeight` is still 0.
    /// 44 pt row + 6 pt vertical padding on each side + 6 pt bottom padding.
    /// Not a device tab-bar height; the measured value replaces it.
    static let minimumClearance: CGFloat = 44 + 12 + 6

    @Environment(\.floatingTabBarHeight) private var barHeight

    private var clearance: CGFloat {
        barHeight > 0 ? barHeight : Self.minimumClearance
    }

    /// Padding, not `contentMargins`: the viewport ends at the glass, so rows
    /// are clipped there instead of drawn underneath it.
    func body(content: Content) -> some View {
        content.padding(.bottom, clearance)
    }
}
