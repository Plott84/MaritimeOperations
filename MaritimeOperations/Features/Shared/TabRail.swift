import SwiftUI
import UIKit

/// Marks the rail’s UIKit subtree so the strip probe does not treat tab buttons as toolbar items.
struct RailStripMarker: UIViewRepresentable {
    static let tag = 0x524C_3152

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.tag = Self.tag
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        uiView.tag = Self.tag
    }
}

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

    private var localY: CGFloat { band.y - snapshot.originY }

    /// (trailing inset − rail width) / 2. On a 466 pt window with an 84 pt strip this is 10,
    /// so the pill runs from x 392 to 456 and its centre is at 424.
    private var stripMargin: CGFloat {
        max(0, (snapshot.trailing - TabRailMetrics.width) / 2)
    }

    /// The pill is shorter than the band on a normal phone, so only that pill
    /// takes hits. A full-band frame sat on the trailing nav button.
    private var overflows: Bool { band.height > 1 && railHeight > band.height }

    /// Centred in the band, then dropped so the pill starts at least 8 pt below
    /// every bar button iOS has drawn in the trailing strip.
    private var topGap: CGFloat {
        let spare = overflows ? 0 : max(0, band.height - railHeight)
        let centered = max(localY, 0) + spare / 2
        let clearance = TabRailPlacement.stripClearanceTop(lowestMaxY: snapshot.stripControlsBottom)
        let clearanceLocal = clearance > 0 ? clearance - snapshot.originY : 0
        return TabRailPlacement.pillTop(centeredTop: centered, clearanceTop: clearanceLocal)
    }

    var body: some View {
        // Pill-sized. TabChrome aligns this to the screen’s trailing edge
        // (the overlay ignores only the trailing safe area) and this margin
        // centres the 64 pt pill in the strip: (inset − 64) / 2.
        // The gap above the pill does not take taps, so the toolbar stays reachable.
        VStack(spacing: 0) {
            Color.clear
                .frame(width: TabRailMetrics.width, height: topGap)
                .allowsHitTesting(false)
            rail
                .allowsHitTesting(true)
                .background(RailStripMarker())
        }
        .padding(.trailing, snapshot.trailingOnRight ? stripMargin : 0)
        .padding(.leading, snapshot.trailingOnRight ? 0 : stripMargin)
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
