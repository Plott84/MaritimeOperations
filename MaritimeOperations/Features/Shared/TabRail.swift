import SwiftUI
import UIKit

/// Vertical tab pill drawn into the trailing unsafe strip.
struct PositionedTabRail: View {
    @Binding var selection: AppTab
    var snapshot: ChromeInsetSnapshot

    /// Ideal pill height. The first layout replaces the 56 pt estimate.
    @State private var railHeight = PositionedTabRail.estimatedHeight

    /// Centring band in window coordinates. The pill is centred inside it
    /// and scrolls when the items are taller than the band. The top of the
    /// band is 16 pt below the navigation bar when one is showing.
    private var band: TabRailBand {
        let belowToolbar = snapshot.toolbarBottom > snapshot.top
            ? snapshot.toolbarBottom + TabRailMetrics.verticalMargin
            : nil
        return TabRailPlacement.band(
            containerWidth: snapshot.container.width,
            containerHeight: snapshot.container.height,
            top: snapshot.top,
            bottom: snapshot.bottom,
            trailing: snapshot.trailing,
            trailingOnRight: snapshot.trailingOnRight,
            minimumTop: belowToolbar
        )
    }

    private var localX: CGFloat { band.x - snapshot.originX }
    private var localY: CGFloat { band.y - snapshot.originY }

    /// The pill is shorter than the band on a normal phone, so only that pill
    /// takes hits. A full-band frame sat on the trailing nav button.
    private var overflows: Bool { band.height > 1 && railHeight > band.height }

    private var topGap: CGFloat {
        let spare = overflows ? 0 : max(0, band.height - railHeight)
        return max(localY, 0) + spare / 2
    }

    var body: some View {
        // Full-window coordinates. Without ignoring the trailing safe area the
        // row is proposed only the safe width, the 392 pt spacer overflows, and
        // the centred stack shifts the pill left by about half that overflow.
        // Clear gaps take no hits, so toolbar buttons and scroll gestures pass through.
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: topGap)
                .frame(maxWidth: .infinity, alignment: .leading)
                .allowsHitTesting(false)
            HStack(spacing: 0) {
                Color.clear
                    .frame(width: max(localX, 0))
                    .allowsHitTesting(false)
                rail
                    .layoutPriority(1)
                Color.clear
                    .frame(maxWidth: .infinity)
                    .allowsHitTesting(false)
            }
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea(edges: .trailing)
        .accessibilitySortPriority(0)
    }

    private var rail: some View {
        TabRail(selection: $selection)
            .frame(width: TabRailMetrics.width, height: overflows ? max(band.height, 1) : nil, alignment: .top)
            .fixedSize(horizontal: false, vertical: !overflows)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { newHeight in
                // Ignore the clamped scrollport, or a proposal that is the whole window.
                guard !overflows else { return }
                guard newHeight > 1, newHeight < 800, abs(newHeight - railHeight) > 0.5 else { return }
                railHeight = newHeight
            }
    }

    /// Four items at the 56 pt floor, 8 pt gaps, plus the pill’s vertical padding.
    private static var estimatedHeight: CGFloat {
        let count = CGFloat(AppTab.allCases.count)
        return count * TabRailMetrics.minimumHitHeight
            + max(0, count - 1) * TabRailMetrics.itemSpacing
            + TabRailMetrics.paddingVertical * 2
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
