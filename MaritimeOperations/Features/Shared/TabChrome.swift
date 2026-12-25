import SwiftUI
import UIKit

/// Bottom dark pill, or the side rail when a reserved strip is present.
/// The rail sits on the reserved side: trailing in portrait, leading in
/// folded landscape. One selection binding, so a fold keeps the selected tab.
struct TabChrome<Content: View>: View {
    @Binding var selection: AppTab
    @ViewBuilder var content: () -> Content

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var insets = ChromeInsetSnapshot.unknown
    @State private var tabBarHeight: CGFloat = 0
    @State private var utilities = TabUtilityActions()
    /// Chrome’s frame in window coordinates. Used to shift the rail from the
    /// safe-area edge into the window reserved strip.
    @State private var hostFrame: CGRect = .zero
    /// Tools keyboard chrome. Opacity only — never writes `selection`.
    @State private var toolsKeyboardVisible = false
    @State private var toolsKeyboardSheet = false
    @State private var toolsKeyboardAnimation: Animation?

    private var layout: TabChromeLayout {
        TabChromeLayout.resolve(
            sizeClass: horizontalSizeClass,
            leading: insets.leading,
            trailing: insets.trailing
        )
    }

    private var railEdge: Alignment {
        insets.stripOnRight ? .topTrailing : .topLeading
    }

    var body: some View {
        // The NavigationStack stays in the normal safe area. Overlay trailing
        // or leading is the chrome edge, so the rail is shifted by the
        // window-edge gap into the reserved strip.
        chrome
            .environment(\.tabChromeLayout, layout)
            .environment(\.tabUtilityActions, utilities)
            .background {
                ChromeInsetProbe { incoming in
                    guard incoming != insets else { return }
                    insets = incoming
                }
            }
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { frame in
                guard frame.width > 1, frame != hostFrame else { return }
                hostFrame = frame
            }
            .overlay(alignment: railEdge) {
                if layout == .rail {
                    TrailingStripChrome(
                        selection: $selection,
                        snapshot: insets,
                        utilities: utilities,
                        showsChrome: showsTabChrome
                    )
                    .fixedSize(horizontal: true, vertical: false)
                    .offset(x: railWindowOffset)
                    .animation(toolsKeyboardAnimation, value: showsTabChrome)
                }
            }
            .onAppear(perform: syncUtilityVisibility)
            .onChange(of: selection) { _, _ in syncUtilityVisibility() }
            .onChange(of: layout) { _, _ in syncUtilityVisibility() }
            .onChange(of: insets) { _, _ in syncUtilityVisibility() }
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
                        .opacity(showsTabChrome ? 1 : 0)
                        .allowsHitTesting(showsTabChrome)
                        .animation(toolsKeyboardAnimation, value: showsTabChrome)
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

    private func syncUtilityVisibility() {
        utilities.syncMainVisibility(layout: layout, selection: selection)
    }

    /// Overlay edge is the chrome edge. On Duo that edge is the safe area,
    /// the reserved strip short of the window. Shift by that gap so folded
    /// portrait lands at midX 424 and folded landscape at midX 42.
    private var railWindowOffset: CGFloat {
        TabRailPlacement.windowEdgeOffset(
            containerWidth: insets.container.width,
            hostMinX: hostFrame.minX,
            hostMaxX: hostFrame.maxX,
            trailing: insets.reservedStripWidth,
            trailingOnRight: insets.stripOnRight
        )
    }

    /// QA: the bar or rail hides on Tools while the keyboard is up, and returns
    /// after Done on the same tab. Sheets keep the chrome. This does not assign `selection`.
    private var showsTabChrome: Bool {
        ToolsKeyboardPass.showsFloatingTabBar(
            onToolsTab: selection == .tools,
            keyboardVisible: toolsKeyboardVisible,
            sheetPresented: toolsKeyboardSheet
        )
    }

    private var toolsKeyboardClearanceActive: Bool {
        selection == .tools && toolsKeyboardVisible && !toolsKeyboardSheet
    }

    /// Safe column width: the window minus both side insets. Nil until the rail is up.
    private var railColumnWidth: CGFloat? {
        guard layout == .rail, insets.container.width > 0 else { return nil }
        return (insets.container.width - insets.leading - insets.trailing).layoutDimension
    }

    private var railOverlap: CGFloat {
        guard layout == .rail else { return 0 }
        return TabRailPlacement.contentOverlap(trailing: insets.reservedStripWidth)
    }

    private var column: some View {
        content()
            .environment(\.floatingTabBarHeight, tabBarHeight)
            .environment(\.floatingTabBarSuppressed, layout == .rail)
            .environment(\.toolsKeyboardClearanceActive, toolsKeyboardClearanceActive)
            .background {
                ToolsKeyboardVisibilityAnchor { visible, sheet, animation in
                    toolsKeyboardAnimation = animation
                    toolsKeyboardSheet = sheet
                    toolsKeyboardVisible = visible
                }
            }
            .padding(.leading, layout == .rail && !insets.stripOnRight ? railOverlap : 0)
            .padding(.trailing, layout == .rail && insets.stripOnRight ? railOverlap : 0)
            .frame(
                maxWidth: railColumnWidth ?? .infinity,
                maxHeight: .infinity,
                alignment: layout == .rail && !insets.stripOnRight ? .topTrailing : .topLeading
            )
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: layout == .rail && !insets.stripOnRight ? .trailing : .leading
            )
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
                trailingOnRight: trailingOnRight
            )
        }
    }
}
