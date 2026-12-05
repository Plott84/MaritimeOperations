import SwiftUI

/// Inline card at the top of Main. Got it and the close button both set the welcome flag.
struct WelcomeCard: View {
    var onDismiss: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                header
                Text(WelcomeCopy.body)
                    .font(.body)
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onDismiss) {
                    Text(WelcomeCopy.gotIt)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(WelcomePrimaryButtonStyle())
                .accessibilityIdentifier(WelcomeCopy.gotItID)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(WelcomeCopy.cardID)
    }

    @ViewBuilder private var header: some View {
        let title = Text(WelcomeCopy.title)
            .font(.title2.weight(.semibold))
            .foregroundStyle(AppTheme.textPrimary)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Spacer(minLength: 0)
                    dismissButton
                }
                title
            }
        } else {
            HStack(alignment: .top, spacing: 8) {
                title
                dismissButton
            }
        }
    }

    private var dismissButton: some View {
        Button(action: onDismiss) {
            ZStack {
                Color.clear
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(WelcomeCopy.dismissLabel)
        .accessibilityIdentifier(WelcomeCopy.dismissID)
    }
}

/// Teal primary hit target. The clear strut keeps the button at least 50 pt tall at AX5.
private struct WelcomePrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            Color.clear
                .frame(width: 1, height: 50)
                .accessibilityHidden(true)
            configuration.label
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, minHeight: 50)
        .foregroundStyle(AppTheme.onTeal)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.teal)
        }
        .contentShape(Rectangle())
    }
}
