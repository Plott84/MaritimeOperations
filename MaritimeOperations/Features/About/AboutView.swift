import SwiftUI

/// Name, version, disclaimer, and the Privacy policy and Support links.
struct AboutView: View {
    private let model: AboutViewModel

    init(model: AboutViewModel = AboutViewModel()) {
        self.model = model
    }

    var body: some View {
        ZStack {
            AppCanvas()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    identityCard
                    disclaimerSection
                    yourDataSection
                    if model.showsPrivacyLink || model.showsSupportLink {
                        linksCard
                    }
                    copyrightFooter
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollsAboveFloatingTabBar()
            .safeAreaPadding(.bottom, 24)
            .scrollEdgeEffectStyle(.hard, for: .top)
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .systemGlassNavigation()
        .tint(AppTheme.teal)
        .accessibilityIdentifier("about.screen")
    }

    private var identityCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.appName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("about.appName")
                Text(model.versionString)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("about.version")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var disclaimerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AboutCopy.whatThisAppIsTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("about.whatThisAppIs")
            GlassCard {
                Text(AboutCopy.disclaimer)
                    .font(.body)
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("about.disclaimer")
            }
        }
    }

    private var yourDataSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AboutCopy.yourDataTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("about.yourDataHeading")
            GlassCard {
                Text(AboutCopy.yourData)
                    .font(.body)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("about.yourData")
            }
        }
    }

    private var linksCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                if model.showsPrivacyLink, let url = model.links.privacyURL {
                    linkRow(
                        AboutCopy.privacyLinkTitle,
                        systemImage: "hand.raised",
                        url: url,
                        identifier: "about.privacy"
                    )
                }
                if model.showsPrivacyLink && model.showsSupportLink {
                    Rectangle()
                        .fill(AppTheme.border)
                        .frame(height: 1)
                        .padding(.vertical, 8)
                        .accessibilityHidden(true)
                }
                if model.showsSupportLink, let url = model.links.supportURL {
                    linkRow(
                        AboutCopy.supportLinkTitle,
                        systemImage: "questionmark.circle",
                        url: url,
                        identifier: "about.support"
                    )
                }
            }
        }
    }

    private var copyrightFooter: some View {
        Text(AboutCopy.copyright)
            .font(.footnote)
            .foregroundStyle(AppTheme.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("about.copyright")
    }

    private func linkRow(_ title: String, systemImage: String, url: URL, identifier: String) -> some View {
        Link(destination: url) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.teal)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.teal)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.teal)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier(identifier)
        .accessibilityHint("Opens in Safari.")
    }
}
