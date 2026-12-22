import SwiftUI

/// Trailing-strip overlay: utility pill under the system cluster, tab rail at the bottom.
/// Spacer gaps do not take hits, so toolbar Back / + and content stay reachable.
struct TrailingStripChrome: View {
    @Binding var selection: AppTab
    var snapshot: ChromeInsetSnapshot
    @Bindable var utilities: TabUtilityActions
    var showsChrome: Bool

    @State private var railHeight = TabUtilityPlacement.estimatedHeight(itemCount: AppTab.allCases.count)
    @State private var utilityHeight: CGFloat = 0

    private var stripWidth: CGFloat {
        max(snapshot.trailing.layoutDimension, TabRailMetrics.width)
    }

    /// (trailing inset − rail width) / 2. Centres the 64 pt pills in the strip.
    private var stripMargin: CGFloat {
        ((snapshot.trailing - TabRailMetrics.width) / 2).layoutDimension
    }

    private var utilityItems: [TabUtilityRail.Item] {
        TabUtilityRail.items(
            showsAdd: utilities.add != nil,
            showsMainUtilities: utilities.showsMainUtilities
        )
    }

    private var utilityTop: CGFloat {
        TabUtilityPlacement.top(windowTop: snapshot.top)
    }

    private var utilityAvailable: CGFloat {
        TabUtilityPlacement.availableHeight(
            containerHeight: snapshot.container.height,
            windowTop: snapshot.top,
            bottom: snapshot.bottom,
            railHeight: railHeight
        )
    }

    private var railAvailable: CGFloat {
        let floor = utilityItems.isEmpty
            ? snapshot.top.layoutDimension
            : utilityTop + max(utilityHeight, 1) + TabRailMetrics.utilityRailGap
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
        HStack(spacing: 0) {
            if snapshot.trailingOnRight {
                Spacer(minLength: 0)
                    .allowsHitTesting(false)
            }
            pillColumn
            if !snapshot.trailingOnRight {
                Spacer(minLength: 0)
                    .allowsHitTesting(false)
            }
        }
        .padding(.leading, snapshot.trailingOnRight ? 0 : stripMargin)
        .padding(.trailing, snapshot.trailingOnRight ? stripMargin : 0)
        .frame(width: stripWidth, height: snapshot.container.height.layoutDimension, alignment: .top)
        .background(Color.clear.allowsHitTesting(false))
        .opacity(showsChrome ? 1 : 0)
        .allowsHitTesting(showsChrome)
        .accessibilitySortPriority(0)
    }

    private var pillColumn: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(width: TabRailMetrics.width, height: utilityTop)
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
        .frame(width: TabRailMetrics.width)
    }
}
