import SwiftUI

/// Name, version, disclaimer, and the Privacy and Support links.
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
                    disclaimerCard
                    yourDataSection
                    if model.showsPrivacyLink || model.showsSupportLink {
                        linksCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollsAboveFloatingTabBar()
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

    private var disclaimerCard: some View {
        GlassCard {
            Text(AboutCopy.disclaimer)
                .font(.body)
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("about.disclaimer")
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
                    linkRow("Privacy", url: url, identifier: "about.privacy")
                }
                if model.showsPrivacyLink && model.showsSupportLink {
                    Rectangle()
                        .fill(AppTheme.border)
                        .frame(height: 1)
                        .accessibilityHidden(true)
                }
                if model.showsSupportLink, let url = model.links.supportURL {
                    linkRow("Support", url: url, identifier: "about.support")
                }
            }
        }
    }

    private func linkRow(_ title: String, url: URL, identifier: String) -> some View {
        Link(destination: url) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.teal)
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.teal)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier(identifier)
        .accessibilityHint("Opens in Safari.")
    }
}
