import SwiftUI
import UIKit

/// Bottom floating bar, or the right rail when the trailing strip is reserved.
/// One selection binding, so a fold keeps the selected tab.
struct TabChrome<Content: View>: View {
    @Binding var selection: AppTab
    @ViewBuilder var content: () -> Content

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var insets = ChromeInsetSnapshot.unknown
    @State private var tabBarHeight: CGFloat = 0

    private var layout: TabChromeLayout {
        TabChromeLayout.resolve(
            sizeClass: horizontalSizeClass,
            leading: insets.leading,
            trailing: insets.trailing
        )
    }

    private var railEdge: Alignment {
        insets.trailingOnRight ? .topTrailing : .topLeading
    }

    var body: some View {
        // The NavigationStack stays in the normal safe area. The rail is a
        // sibling overlay: only that layer ignores the trailing inset, and
        // only the pill is in the overlay (no full-size hit target).
        chrome
            .background {
                ChromeInsetProbe { incoming in
                    guard incoming != insets else { return }
                    insets = incoming
                }
            }
            .overlay(alignment: railEdge) {
                if layout == .rail {
                    PositionedTabRail(selection: $selection, snapshot: insets)
                        .fixedSize()
                        .ignoresSafeArea(edges: .trailing)
                }
            }
            #if DEBUG
            .overlay(alignment: .topLeading) {
                if LaunchEnvironment.showsInsetOverlay, insets.container.width > 0 {
                    InsetDebugOverlay(text: insetReadout)
                        .padding(.top, insets.top)
                        .padding(.leading, insets.leading)
                }
            }
            .task(id: insetReadout) {
                guard insets.container.width > 0 else { return }
                ChromeInsetLog.note(insetReadout)
            }
            #endif
            .sensoryFeedback(.selection, trigger: selection)
    }

    private var chrome: some View {
        Group {
            if layout == .bottomBar {
                column.safeAreaInset(edge: .bottom) {
                    FloatingTabBar(selection: $selection)
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { newHeight in
                            guard newHeight > 0, abs(tabBarHeight - newHeight) > 0.5 else { return }
                            tabBarHeight = newHeight
                        }
                }
            } else {
                column
            }
        }
        .accessibilitySortPriority(1)
    }

    /// Safe column width: the window minus the trailing strip. Nil until the rail is up.
    private var railColumnWidth: CGFloat? {
        guard layout == .rail, insets.container.width > 0 else { return nil }
        return max(0, insets.container.width - insets.leading - insets.trailing)
    }

    private var column: some View {
        content()
            .environment(\.floatingTabBarHeight, tabBarHeight)
            .environment(\.floatingTabBarSuppressed, layout == .rail)
            .padding(
                .trailing,
                layout == .rail ? TabRailPlacement.contentOverlap(trailing: insets.trailing) : 0
            )
            .frame(maxWidth: railColumnWidth ?? .infinity, maxHeight: .infinity, alignment: .topLeading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    #if DEBUG
    private var insetReadout: String {
        ChromeInsetReadout.line(
            snapshot: insets,
            sizeClass: horizontalSizeClass,
            layout: layout
        )
    }
    #endif
}

/// Reads the window’s safe area. That is the strip the system reserved,
/// not a safe-area inset this view added for the bottom bar.
private struct ChromeInsetProbe: UIViewRepresentable {
    var onChange: (ChromeInsetSnapshot) -> Void

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.isAccessibilityElement = false
        view.onChange = onChange
        return view
    }

    func updateUIView(_ uiView: ProbeView, context: Context) {
        uiView.onChange = onChange
        uiView.publishIfNeeded()
    }

    final class ProbeView: UIView {
        var onChange: ((ChromeInsetSnapshot) -> Void)?
        private var last: ChromeInsetSnapshot?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            publishIfNeeded()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            publishIfNeeded()
        }

        override func safeAreaInsetsDidChange() {
            super.safeAreaInsetsDidChange()
            publishIfNeeded()
        }

        func publishIfNeeded() {
            guard let window else { return }
            guard window.bounds.width > 0, window.bounds.height > 0 else { return }
            guard bounds.width > 0, bounds.height > 0 else { return }
            let snapshot = Self.snapshot(from: self, window: window)
            guard snapshot != last else { return }
            last = snapshot
            let callback = onChange
            Task { @MainActor in
                callback?(snapshot)
            }
        }

        private static func snapshot(from view: UIView, window: UIWindow) -> ChromeInsetSnapshot {
            let raw = window.safeAreaInsets
            let direction = UIView.userInterfaceLayoutDirection(for: view.semanticContentAttribute)
            let trailingOnRight = direction != .rightToLeft
            let frame = view.convert(view.bounds, to: window)
            return ChromeInsetSnapshot(
                container: window.bounds.size,
                top: raw.top,
                leading: trailingOnRight ? raw.left : raw.right,
                bottom: raw.bottom,
                trailing: trailingOnRight ? raw.right : raw.left,
                originX: frame.origin.x,
                originY: frame.origin.y,
                trailingOnRight: trailingOnRight,
                toolbarBottom: toolbarBottom(in: window)
            )
        }

        /// Bottom of the top navigation bar, in window coordinates. The rail’s
        /// band starts 16 pt below this so a trailing toolbar button stays clear.
        private static func toolbarBottom(in window: UIWindow) -> CGFloat {
            let bars = navigationBars(in: window).compactMap { bar -> CGRect? in
                guard !bar.isHidden, bar.alpha > 0.01, bar.bounds.height > 20 else { return nil }
                let frame = bar.convert(bar.bounds, to: window)
                guard frame.maxY > 0, frame.minY < window.bounds.height * 0.5 else { return nil }
                return frame
            }
            guard let frame = bars.min(by: { $0.minY < $1.minY }) else { return 0 }
            return (frame.maxY * 2).rounded() / 2
        }

        private static func navigationBars(in view: UIView) -> [UINavigationBar] {
            var bars: [UINavigationBar] = []
            if let bar = view as? UINavigationBar {
                bars.append(bar)
            }
            for child in view.subviews {
                bars.append(contentsOf: navigationBars(in: child))
            }
            return bars
        }
    }
}
