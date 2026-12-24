import SwiftUI

/// Tools list title. Default sizes stay one SwiftUI text run.
/// Accessibility sizes lay out one text per word (`ToolTitleWrapping.tokens`)
/// so a narrow Duo column wraps on spaces. A word that is wider than the row
/// scales down on its own line instead of hyphenating.
struct ToolRowTitle: View {
    let title: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            wrapped
        } else {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
        }
    }

    private var wrapped: some View {
        AHFlowLayout(spacing: 0) {
            ForEach(Array(ToolTitleWrapping.tokens(title).enumerated()), id: \.offset) { _, token in
                Text(token)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .allowsTightening(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }
}
