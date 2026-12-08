import SwiftUI
import UIKit

/// Vertical tab pill drawn into the trailing unsafe strip.
struct PositionedTabRail: View {
    @Binding var selection: AppTab
    var snapshot: ChromeInsetSnapshot

    /// Centring band in the overlay’s coordinates. The pill is centred inside it
    /// and scrolls when the items are taller than the band.
    private var band: TabRailBand {
        TabRailPlacement.band(
            containerWidth: snapshot.container.width,
            containerHeight: snapshot.container.height,
            top: snapshot.top,
            bottom: snapshot.bottom,
            trailing: snapshot.trailing,
            trailingOnRight: snapshot.trailingOnRight
        )
    }

    private var localX: CGFloat { band.x - snapshot.originX }
    private var localY: CGFloat { band.y - snapshot.originY }

    var body: some View {
        // The overlay fills the scene so hits in the trailing strip land here.
        // `contentShape` keeps every other point on the column underneath.
        ZStack(alignment: .topLeading) {
            TabRail(selection: $selection)
                .frame(width: TabRailMetrics.width, height: band.height, alignment: .center)
                .offset(x: localX, y: localY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(RailHitShape(rect: CGRect(
            x: localX,
            y: localY,
            width: TabRailMetrics.width,
            height: band.height
        )))
        .ignoresSafeArea(edges: .trailing)
        .accessibilitySortPriority(0)
    }
}

struct TabRail: View {
    @Binding var selection: AppTab

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        // The stack is offered first so a short rail stays a hugging pill.
        // The scroll view is only used when that pill is taller than the band.
        ViewThatFits(in: .vertical) {
            chrome(items)
                .fixedSize(horizontal: false, vertical: true)
            chrome(
                ScrollView(.vertical) {
                    items
                }
                .scrollIndicators(.hidden)
            )
        }
    }

    private var items: some View {
        VStack(spacing: TabRailMetrics.itemSpacing) {
            ForEach(AppTab.allCases) { tab in
                TabRailItem(selection: $selection, tab: tab)
            }
        }
    }

    private func chrome<V: View>(_ view: V) -> some View {
        view
            .padding(.horizontal, TabRailMetrics.paddingHorizontal)
            .padding(.vertical, TabRailMetrics.paddingVertical)
            .frame(width: TabRailMetrics.width)
            .background { railBackground }
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isTabBar)
            .accessibilitySortPriority(0)
    }

    private var railBackground: some View {
        let opacity = reduceTransparency ? 1 : TabRailMetrics.fillOpacity
        return RoundedRectangle(cornerRadius: TabRailMetrics.cornerRadius, style: .continuous)
            .fill(AppTheme.card.opacity(opacity))
            .overlay {
                RoundedRectangle(cornerRadius: TabRailMetrics.cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.cardBorder, lineWidth: 1)
            }
    }
}

private struct TabRailItem: View {
    @Binding var selection: AppTab
    let tab: AppTab

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var selected: Bool { selection == tab }

    var body: some View {
        ZStack {
            Button {
                // Re-tap leaves the binding alone so the selection haptic does not fire.
                guard selection != tab else { return }
                selection = tab
            } label: {
                VStack(spacing: TabRailMetrics.iconLabelSpacing) {
                    Image(systemName: tab.systemImage)
                        .font(.system(size: TabRailMetrics.iconFontSize, weight: .semibold))
                        .accessibilityHidden(true)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Text(tab.title)
                            .font(.system(size: TabRailMetrics.labelFontSize, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .foregroundStyle(selected ? AppTheme.teal : AppTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(minWidth: TabRailMetrics.minimumHitWidth, minHeight: TabRailMetrics.minimumHitHeight)
                .contentShape(Rectangle())
                .background {
                    if selected {
                        Capsule().fill(AppTheme.teal.opacity(TabRailMetrics.selectedFillOpacity))
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tab.title)
            .accessibilityIdentifier("tab_\(tab.rawValue)")
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityRemoveTraits(selected ? [] : .isSelected)
            .accessibilityShowsLargeContentViewer {
                Label(tab.title, systemImage: tab.systemImage)
            }

            // Second identifier for the rail. Not a VoiceOver stop: it does not respond.
            RailAccessibilityMarker(identifier: tab.railAccessibilityIdentifier)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
    }
}

/// Hit-tests only the rail rect, including the part that sits in the trailing strip.
private nonisolated struct RailHitShape: Shape {
    var rect: CGRect

    func path(in _: CGRect) -> Path {
        Path(rect)
    }
}

/// Exposes `railTab.*` beside the existing `tab_*` button identifier.
private struct RailAccessibilityMarker: UIViewRepresentable {
    var identifier: String

    func makeUIView(context: Context) -> Marker {
        let view = Marker()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.railID = identifier
        return view
    }

    func updateUIView(_ uiView: Marker, context: Context) {
        uiView.railID = identifier
    }

    final class Marker: UIView {
        var railID = "" {
            didSet { apply() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            apply()
        }

        private func apply() {
            isAccessibilityElement = true
            accessibilityIdentifier = railID
            accessibilityLabel = nil
            accessibilityRespondsToUserInteraction = false
        }
    }
}
