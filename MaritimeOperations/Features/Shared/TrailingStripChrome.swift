import SwiftUI

/// Reserved-strip overlay: utility pill under the system cluster, tab rail at the bottom.
///
/// Horizontal: TabChrome aligns this to the reserved edge, then
/// `(inset − 64) / 2` centres the pills in the window strip. Folded portrait
/// is x 392–456, midX 424. Folded landscape is x 10–74, midX 42.
///
/// Vertical: window coordinates minus the hosting origin, so the utility pill
/// starts below the system cluster and the tab rail stays bottom-anchored.
/// Spacer gaps do not take hits, so toolbar Back / + and content stay reachable.
struct TrailingStripChrome: View {
    @Binding var selection: AppTab
    var snapshot: ChromeInsetSnapshot
    @Bindable var utilities: TabUtilityActions
    var showsChrome: Bool

    @State private var railHeight = TabUtilityPlacement.estimatedHeight(itemCount: AppTab.allCases.count)
    @State private var utilityHeight: CGFloat = 0

    /// (reserved strip − rail width) / 2. On an 84 pt strip this is 10.
    private var stripMargin: CGFloat {
        ((snapshot.reservedStripWidth - TabRailMetrics.width) / 2).layoutDimension
    }

    private var utilityItems: [TabUtilityRail.Item] {
        TabUtilityRail.items(
            showsAdd: utilities.add != nil,
            showsMainUtilities: utilities.showsMainUtilities
        )
    }

    /// Keep the clock floor only when the trailing strip still has room for
    /// the full tab pill. Folded landscape drops the floor on both sides.
    private var clearsSystemCluster: Bool {
        TabUtilityPlacement.clearsSystemCluster(
            stripOnTrailing: snapshot.stripOnTrailing,
            containerHeight: snapshot.container.height,
            bottom: snapshot.bottom,
            utilityHeight: max(
                utilityHeight,
                TabUtilityPlacement.estimatedHeight(itemCount: utilityItems.count)
            ),
            railHeight: railHeight
        )
    }

    /// Overlay-local y of the utility pill. Window y is `max(top + 16, 190)`
    /// when the trailing strip can keep the clock floor, otherwise `top + 16`.
    private var utilityTopGap: CGFloat {
        (
            TabUtilityPlacement.top(
                windowTop: snapshot.top,
                clearsSystemCluster: clearsSystemCluster
            ) - snapshot.originY
        ).layoutDimension
    }

    private var overlayHeight: CGFloat {
        (snapshot.container.height - snapshot.originY).layoutDimension
    }

    private var utilityAvailable: CGFloat {
        TabUtilityPlacement.availableHeight(
            containerHeight: snapshot.container.height,
            windowTop: snapshot.top,
            bottom: snapshot.bottom,
            railHeight: railHeight,
            clearsSystemCluster: clearsSystemCluster
        )
    }

    private var railAvailable: CGFloat {
        let floor = utilityItems.isEmpty
            ? snapshot.top.layoutDimension
            : TabUtilityPlacement.top(
                windowTop: snapshot.top,
                clearsSystemCluster: clearsSystemCluster
            ) + max(utilityHeight, 1) + TabRailMetrics.utilityRailGap
        return (
            TabRailPlacement.anchoredMaxY(
                containerHeight: snapshot.container.height,
                bottom: snapshot.bottom
            ) - floor
        ).layoutDimension
    }

    private var utilityOverflows: Bool {
        !utilityItems.isEmpty && utilityAvailable > 1 && utilityHeight > utilityAvailable
    }

    private var railOverflows: Bool {
        railAvailable > 1 && railHeight > railAvailable
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(width: TabRailMetrics.width, height: utilityItems.isEmpty ? 0 : utilityTopGap)
                .allowsHitTesting(false)
            if !utilityItems.isEmpty {
                UtilityRail(items: utilityItems, utilities: utilities)
                    .frame(
                        width: TabRailMetrics.width,
                        height: utilityOverflows ? max(utilityAvailable, 1) : nil,
                        alignment: .top
                    )
                    .fixedSize(horizontal: false, vertical: !utilityOverflows)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { newHeight in
                        guard !utilityOverflows else { return }
                        guard newHeight > 1, newHeight < 800, abs(newHeight - utilityHeight) > 0.5 else { return }
                        utilityHeight = newHeight
                    }
            }
            Color.clear
                .frame(width: TabRailMetrics.width)
                .frame(maxHeight: .infinity)
                .allowsHitTesting(false)
            TabRail(selection: $selection)
                .frame(
                    width: TabRailMetrics.width,
                    height: railOverflows ? max(railAvailable, 1) : nil,
                    alignment: .top
                )
                .fixedSize(horizontal: false, vertical: !railOverflows)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { newHeight in
                    guard !railOverflows else { return }
                    guard newHeight > 1, newHeight < 800, abs(newHeight - railHeight) > 0.5 else { return }
                    railHeight = newHeight
                }
            Color.clear
                .frame(
                    width: TabRailMetrics.width,
                    height: (snapshot.bottom + TabRailMetrics.verticalMargin).layoutDimension
                )
                .allowsHitTesting(false)
        }
        .frame(width: TabRailMetrics.width, height: max(overlayHeight, 1), alignment: .top)
        .padding(.trailing, snapshot.stripOnRight ? stripMargin : 0)
        .padding(.leading, snapshot.stripOnRight ? 0 : stripMargin)
        .opacity(showsChrome ? 1 : 0)
        .allowsHitTesting(showsChrome)
        .accessibilitySortPriority(0)
    }
}
