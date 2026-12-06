import SwiftUI

/// Spoken when Copy summary succeeds. The toast uses the same words.
enum ExportCopyFeedback {
    static let announcement = "Summary copied"
}

/// Copy summary and Import, in the list above the disclaimer.
/// Same row shape as Settings: headline, 44 pt hit, no chevron. Text uses the teal tint.
struct ExportListActionsCard: View {
    var onCopy: () -> Void
    var onImport: () -> Void

    var body: some View {
        ExportSolidCard {
            VStack(spacing: 0) {
                row(title: "Copy summary", action: onCopy)
                    .accessibilityLabel("Copy summary")
                    .accessibilityIdentifier("exportCopySummary")
                Rectangle()
                    .fill(ExportTokens.cardBorder)
                    .frame(height: ExportFooterMetrics.rowDividerHeight)
                    .accessibilityHidden(true)
                row(title: ImportCopy.importButton, action: onImport)
                    .accessibilityLabel("Import")
                    .accessibilityHint("Opens Import for an export PDF or CSV.")
                    .accessibilityIdentifier("exportImport")
            }
        }
    }

    private func row(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: ExportFooterMetrics.rowSpacing) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.teal)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: ExportFooterMetrics.rowTrailingGap)
            }
        }
        .buttonStyle(ExportListRowButtonStyle())
    }
}

/// Hit height lives on the button body. A label-only `minHeight` compresses under AX5.
private struct ExportListRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            Color.clear
                .frame(width: 1, height: ExportFooterMetrics.rowHeight)
                .accessibilityHidden(true)
            configuration.label
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, minHeight: ExportFooterMetrics.rowHeight, alignment: .leading)
        .contentShape(Rectangle())
    }
}
