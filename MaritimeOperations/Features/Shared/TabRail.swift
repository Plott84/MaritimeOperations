import SwiftUI

/// Vertical tab pill drawn into the reserved unsafe strip.
///
/// Horizontal: centred in the reserved safe-area strip, `(inset − 64) / 2` from the screen edge.
/// On a 466 pt window with an 84 pt trailing strip that is x 392–456.
/// Folded landscape with an 84 pt leading strip is x 10–74.
///
/// Vertical: bottom-anchored. `maxY` is 16 pt above the bottom inset
/// (`windowHeight − bottomInset − 16`). The utility pill sits above this rail,
/// below the system cluster. Pushed-screen Back and + stay in the toolbar.
struct TabRail: View {
    @Binding var selection: AppTab

    var body: some View {
        RailPill {
            VStack(spacing: TabRailMetrics.itemSpacing) {
                ForEach(AppTab.allCases) { tab in
                    TabRailItem(selection: $selection, tab: tab)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
        .accessibilitySortPriority(0)
    }
}

private struct TabRailItem: View {
    @Binding var selection: AppTab
    let tab: AppTab

    private var selected: Bool { selection == tab }

    var body: some View {
        ZStack {
            Button {
                // Re-tap leaves the binding alone so the selection haptic does not fire.
                guard selection != tab else { return }
                selection = tab
            } label: {
                RailItemLabel(
                    title: tab.title,
                    systemImage: tab.systemImage,
                    selected: selected
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tab.title)
            .accessibilityIdentifier("tab_\(tab.rawValue)")
            .accessibilityAddTraits(.isButton)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityRemoveTraits(selected ? [] : .isSelected)
            .accessibilityShowsLargeContentViewer {
                Label(tab.title, systemImage: tab.systemImage)
            }

            RailAccessibilityMarker(identifier: tab.railAccessibilityIdentifier)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
    }
}
