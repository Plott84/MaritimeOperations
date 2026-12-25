import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case main
    /// Book list. Title is Entries; raw value stays `log` so UI tests keep `tab_log`.
    case log
    case tools
    case export

    var id: String { rawValue }

    var title: String {
        switch self {
        case .main: return "Main"
        case .log: return "Entries"
        case .tools: return "Tools"
        case .export: return "Export"
        }
    }

    var systemImage: String {
        switch self {
        case .main: return "house.fill"
        case .log: return "book.closed"
        case .tools: return "wrench.and.screwdriver"
        case .export: return "doc.text"
        }
    }

    /// Right-rail identifier. The button keeps `tab_*` so existing UI tests still find it.
    var railAccessibilityIdentifier: String {
        switch self {
        case .main: "railTab.main"
        case .log: "railTab.entries"
        case .tools: "railTab.tools"
        case .export: "railTab.export"
        }
    }
}

/// Horizontal version of the liked dark pill. Used on a regular iPhone and on
/// the Duo inner screen in portrait. Same icons, labels, and selected fill as the rail.
struct FloatingTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let selected = selection == tab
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
                .accessibilityShowsLargeContentViewer {
                    Label(tab.title, systemImage: tab.systemImage)
                }
                .accessibilityIdentifier("tab_\(tab.rawValue)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.horizontal, TabRailMetrics.paddingHorizontal)
        .padding(.vertical, TabRailMetrics.paddingVertical)
        .background { RailPillBackground(capsule: true) }
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
        .background(FloatingTabBarMarker())
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}
