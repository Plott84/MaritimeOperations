import SwiftUI

/// Solid navy tokens for Export. Same colors as `AppTheme` — no glass on this screen.
enum ExportTokens {
    static let card = AppTheme.card
    static let cardBorder = AppTheme.cardBorder
    static let text = AppTheme.textPrimary
    static let secondary = AppTheme.textSecondary
    static let fieldBorder = AppTheme.fieldBorder
    static let chipFill = AppTheme.surface
    static var goldBorder: Color { AppTheme.gold.opacity(0.35) }
}

struct ExportSolidCard<Content: View>: View {
    var border: Color = ExportTokens.cardBorder
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ExportTokens.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(border, lineWidth: 1)
            )
    }
}

struct ExportEyebrow: View {
    let title: String
    let systemImage: String
    var tint: Color = AppTheme.teal

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.bold))
            .tracking(1.4)
            .foregroundStyle(tint)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isHeader)
    }
}
