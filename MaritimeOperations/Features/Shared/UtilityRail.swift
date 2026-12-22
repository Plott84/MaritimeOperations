import SwiftUI

/// Upper trailing-strip pill: optional Add, then Books and Settings on Main.
struct UtilityRail: View {
    var items: [TabUtilityRail.Item]
    @Bindable var utilities: TabUtilityActions

    var body: some View {
        RailPill {
            VStack(spacing: TabRailMetrics.itemSpacing) {
                ForEach(items, id: \.self) { item in
                    UtilityRailItem(item: item, utilities: utilities)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(0)
    }
}

private struct UtilityRailItem: View {
    var item: TabUtilityRail.Item
    @Bindable var utilities: TabUtilityActions

    var body: some View {
        Button(action: perform) {
            RailItemLabel(
                title: item.title,
                systemImage: item.systemImage,
                selected: false
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint)
        .accessibilityIdentifier(accessibilityIdentifier)
        .accessibilityAddTraits(.isButton)
        .accessibilityShowsLargeContentViewer {
            Label(item.title, systemImage: item.systemImage)
        }
        .background {
            RailAccessibilityMarker(identifier: item.railAccessibilityIdentifier)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
    }

    private var accessibilityLabel: String {
        switch item {
        case .add:
            utilities.add?.accessibilityLabel ?? item.title
        case .books:
            utilities.booksAccessibilityLabel
        case .settings:
            "Settings"
        }
    }

    private var accessibilityHint: String {
        item == .books ? (utilities.booksAccessibilityHint ?? "") : ""
    }

    private var accessibilityIdentifier: String {
        switch item {
        case .add:
            utilities.add?.identifier ?? "railUtility.add"
        case .books:
            "homeBookStar"
        case .settings:
            "mainSettings"
        }
    }

    private func perform() {
        switch item {
        case .add:
            utilities.add?.perform()
        case .books:
            utilities.onBooks?()
        case .settings:
            utilities.onSettings?()
        }
    }
}
