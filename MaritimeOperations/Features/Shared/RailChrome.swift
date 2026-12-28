import SwiftUI
import UIKit

/// Shared pill chrome for the tab rail, the utility rail, and the bottom pill.
struct RailPillBackground: View {
    var capsule: Bool = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let opacity = reduceTransparency ? 1 : TabRailMetrics.fillOpacity
        if capsule {
            Capsule()
                .fill(AppTheme.card.opacity(opacity))
                .overlay {
                    Capsule()
                        .strokeBorder(AppTheme.cardBorder, lineWidth: 1)
                }
        } else {
            RoundedRectangle(cornerRadius: TabRailMetrics.cornerRadius, style: .continuous)
                .fill(AppTheme.card.opacity(opacity))
                .overlay {
                    RoundedRectangle(cornerRadius: TabRailMetrics.cornerRadius, style: .continuous)
                        .strokeBorder(AppTheme.cardBorder, lineWidth: 1)
                }
        }
    }
}

/// Icon plus a 1-word caption. Type is capped at AX1 so the 64 pt rail never clips.
struct RailItemLabel: View {
    var title: String
    var systemImage: String
    var selected: Bool
    /// Bottom tabs share the pill width. Corner utilities hug their labels.
    var expands: Bool = true

    var body: some View {
        VStack(spacing: TabRailMetrics.iconLabelSpacing) {
            Image(systemName: systemImage)
                .font(.system(size: TabRailMetrics.iconFontSize, weight: .semibold))
                .frame(width: 36, height: 36)
                .background {
                    if selected {
                        Circle()
                            .fill(AppTheme.textPrimary.opacity(TabRailMetrics.selectedFillOpacity))
                            .frame(width: 44, height: 44)
                    }
                }
                .accessibilityHidden(true)
            Text(title)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(TabRailMetrics.labelScaleFloor)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .foregroundStyle(selected ? AppTheme.textPrimary : AppTheme.textSecondary)
        .frame(maxWidth: expands ? .infinity : nil)
        .frame(
            minWidth: TabRailMetrics.minimumHitWidth,
            minHeight: TabRailMetrics.minimumHitHeight
        )
        .contentShape(Rectangle())
    }
}

/// Hugging pill, or a vertical scroll when the band is shorter than the items.
struct RailPill<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content()
                .fixedSize(horizontal: false, vertical: true)
                .railPillSurface()
            ScrollView(.vertical) {
                content()
            }
            .scrollIndicators(.hidden)
            .railPillSurface()
        }
    }
}

private extension View {
    func railPillSurface() -> some View {
        padding(.horizontal, TabRailMetrics.paddingHorizontal)
            .padding(.vertical, TabRailMetrics.paddingVertical)
            .frame(width: TabRailMetrics.width)
            .background { RailPillBackground() }
    }
}

/// Exposes `railTab.*` / `railUtility.*` beside the existing button identifier.
struct RailAccessibilityMarker: UIViewRepresentable {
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
