import SwiftUI

/// Share and Print, pinned above the floating tab bar.
/// One row at the default size (Share ~60%, Print ~40%). Accessibility sizes stack them.
struct ExportStickyFooter: View {
    var canShare: Bool
    var onShare: () -> Void
    var onPrint: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.floatingTabBarHeight) private var tabBarHeight
    @Environment(\.floatingTabBarSuppressed) private var tabBarSuppressed

    var body: some View {
        buttons
            .padding(.horizontal, ExportFooterMetrics.sidePadding)
            .padding(.top, ExportFooterMetrics.topPadding)
            .padding(.bottom, ExportFooterMetrics.bottomGap + tabClearance)
            .frame(maxWidth: .infinity)
            .background(AppTheme.background)
            .overlay(alignment: .top) {
                fade
            }
    }

    /// The export screen still draws under the bottom bar, so the bar’s height
    /// is padding under the 8 pt gap. Measured once the bar has laid out.
    /// The right rail suppresses that padding: Share and Print stay on the
    /// bottom of the content column, beside the strip, not under the rail.
    private var tabClearance: CGFloat {
        TabBarClearance.reserved(
            suppressed: tabBarSuppressed,
            measured: tabBarHeight,
            fallback: ExportFooterMetrics.tabBarFallback
        )
    }

    private var buttons: some View {
        let stacked = ExportFooterMetrics.stacksButtons(
            accessibilitySize: dynamicTypeSize.isAccessibilitySize
        )
        let layout = stacked
            ? AnyLayout(VStackLayout(spacing: ExportFooterMetrics.buttonGap))
            : AnyLayout(ExportSharePrintLayout())
        return layout {
            footerButton(
                title: "Share…",
                systemImage: "square.and.arrow.up",
                kind: .primary,
                accessibilityLabel: "Share export",
                accessibilityHint: canShare
                    ? "Shares a PDF and CSV of the selected books."
                    : "Select at least one book to share.",
                accessibilityIdentifier: "exportShare",
                action: onShare
            )
            footerButton(
                title: "Print…",
                systemImage: "printer",
                kind: .secondary,
                accessibilityLabel: "Print export",
                accessibilityHint: "AirPrint the PDF desk card.",
                accessibilityIdentifier: "exportPrint",
                action: onPrint
            )
        }
        .accessibilityElement(children: .contain)
    }

    /// 16 pt fade above the solid bar so list rows slide under it.
    private var fade: some View {
        LinearGradient(
            colors: [AppTheme.background.opacity(0), AppTheme.background],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: ExportFooterMetrics.fadeHeight)
        .offset(y: -ExportFooterMetrics.fadeHeight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func footerButton(
        title: String,
        systemImage: String,
        kind: ExportFooterButtonKind,
        accessibilityLabel: String,
        accessibilityHint: String,
        accessibilityIdentifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ExportFooterButtonLabel(
                title: title,
                systemImage: systemImage,
                stacksIcon: dynamicTypeSize.isAccessibilitySize,
                prominent: kind == .primary
            )
        }
        .buttonStyle(ExportFooterButtonStyle(kind: kind))
        .disabled(!canShare)
        .opacity(canShare ? 1 : ExportFooterMetrics.disabledOpacity)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint)
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

private enum ExportFooterButtonKind {
    case primary
    case secondary
}

/// Visible title stays "Share…" / "Print…". The button’s accessibility label is set by the caller.
private struct ExportFooterButtonLabel: View {
    var title: String
    var systemImage: String
    var stacksIcon: Bool
    var prominent: Bool

    var body: some View {
        let text = Text(title)
            .font(prominent ? .body.weight(.heavy) : .body.weight(.bold))
            .multilineTextAlignment(.center)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
        if stacksIcon {
            VStack(spacing: ExportFooterMetrics.iconTitleGap) {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
                text
            }
        } else {
            Label {
                text
            } icon: {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Minimum height lives on the button body. A label-only `minHeight` compresses under AX5.
private struct ExportFooterButtonStyle: ButtonStyle {
    var kind: ExportFooterButtonKind

    private var minimumHeight: CGFloat {
        max(ExportFooterMetrics.buttonHeight, ExportFooterMetrics.minimumHitHeight)
    }

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            Color.clear
                .frame(width: 1, height: minimumHeight)
                .accessibilityHidden(true)
            configuration.label
                .padding(.horizontal, ExportFooterMetrics.buttonHorizontalPadding)
                .padding(.vertical, ExportFooterMetrics.buttonVerticalPadding)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, minHeight: minimumHeight)
        .foregroundStyle(foreground)
        .background {
            RoundedRectangle(cornerRadius: ExportFooterMetrics.cornerRadius, style: .continuous)
                .fill(fill)
        }
        .overlay {
            if let stroke {
                RoundedRectangle(cornerRadius: ExportFooterMetrics.cornerRadius, style: .continuous)
                    .strokeBorder(stroke, lineWidth: ExportFooterMetrics.strokeWidth)
            }
        }
        .contentShape(
            RoundedRectangle(cornerRadius: ExportFooterMetrics.cornerRadius, style: .continuous)
        )
    }

    private var fill: Color {
        switch kind {
        case .primary: AppTheme.teal
        case .secondary: Color.clear
        }
    }

    private var foreground: Color {
        switch kind {
        case .primary: AppTheme.onTeal
        case .secondary: AppTheme.teal
        }
    }

    private var stroke: Color? {
        switch kind {
        case .primary: nil
        case .secondary: AppTheme.fieldBorder
        }
    }
}

/// One row: Share ~60%, an 8 pt gap, Print the rest. Labels wrap inside those widths.
private nonisolated struct ExportSharePrintLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        guard subviews.count == 2 else {
            let height = subviews.map { $0.sizeThatFits(proposal).height }.max()
                ?? ExportFooterMetrics.buttonHeight
            return CGSize(width: width, height: max(height, ExportFooterMetrics.buttonHeight))
        }
        let widths = ExportFooterMetrics.buttonWidths(rowWidth: width)
        let shareHeight = subviews[0].sizeThatFits(ProposedViewSize(width: widths.share, height: nil)).height
        let printHeight = subviews[1].sizeThatFits(ProposedViewSize(width: widths.print, height: nil)).height
        let height = max(ExportFooterMetrics.buttonHeight, shareHeight, printHeight)
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else {
            var x = bounds.minX
            for subview in subviews {
                let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: bounds.height))
                subview.place(
                    at: CGPoint(x: x, y: bounds.midY),
                    anchor: .leading,
                    proposal: ProposedViewSize(width: size.width, height: bounds.height)
                )
                x += size.width
            }
            return
        }
        let widths = ExportFooterMetrics.buttonWidths(rowWidth: bounds.width)
        let height = max(bounds.height, ExportFooterMetrics.buttonHeight)
        subviews[0].place(
            at: CGPoint(x: bounds.minX, y: bounds.midY),
            anchor: .leading,
            proposal: ProposedViewSize(width: widths.share, height: height)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.minX + widths.share + ExportFooterMetrics.buttonGap, y: bounds.midY),
            anchor: .leading,
            proposal: ProposedViewSize(width: widths.print, height: height)
        )
    }
}
