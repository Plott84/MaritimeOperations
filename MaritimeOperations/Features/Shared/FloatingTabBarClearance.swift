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
    /// Lets this scroll view move its last row above the floating tab bar.
    ///
    /// The root `safeAreaInset` is not scroll margin inside a navigation stack.
    /// Writing `additionalSafeAreaInsets` on navigation controllers also left
    /// the Depth value at y=788 (Mac, 0b08089, both content sizes). This margin
    /// is applied on the scroll view and is the bar’s measured height, added
    /// on top of the safe area the keyboard already grows. Until that height
    /// is stored, a layout floor keeps the last row clear on the first frame.
    func scrollsAboveFloatingTabBar() -> some View {
        modifier(FloatingTabBarScrollMargin())
    }
}

private struct FloatingTabBarScrollMargin: ViewModifier {
    /// Floor used only while `floatingTabBarHeight` is still 0.
    /// 44 pt row + 6 pt vertical padding on each side + 6 pt bottom padding.
    /// Not a device tab-bar height; the measured value replaces it.
    static let minimumClearance: CGFloat = 44 + 12 + 6

    @Environment(\.floatingTabBarHeight) private var barHeight

    private var clearance: CGFloat {
        barHeight > 0 ? barHeight : Self.minimumClearance
    }

    func body(content: Content) -> some View {
        content.contentMargins(.bottom, clearance, for: .scrollContent)
    }
}
