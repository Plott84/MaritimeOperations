import SwiftUI

/// Name, version, disclaimer, and the Privacy policy and Support links.
struct AboutView: View {
    private let model: AboutViewModel

    /// Available height of the About scroll view. 0 until the first layout.
    @State private var scrollHeight: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Short viewports, including iPhone portrait. Taller layouts keep the roomy spacing.
    private static let compactHeightThreshold: CGFloat = 620
    private static let standardHeaderTop: CGFloat = 8
    private static let tightHeaderTop: CGFloat = 0
    private static let sectionSpacing: CGFloat = 16
    /// Space under the identity card in tight mode. Cards stay 8 pt apart; standard spacing stays 16.
    private static let tightDisclaimerGap: CGFloat = 8
    private static let standardLinksGap: CGFloat = 16
    /// Gap above Links in tight mode. Header 8 + under-header 8 + links 8 = 24 pt trim.
    private static let tightLinksGap: CGFloat = 8

    init(model: AboutViewModel = AboutViewModel()) {
        self.model = model
    }

    /// Accessibility sizes keep the roomy spacing even on a short phone.
    /// Height 0 means the scroll view has not been measured yet, so the roomy layout stays.
    private var usesTightSpacing: Bool {
        !dynamicTypeSize.isAccessibilitySize
            && scrollHeight > 0
            && scrollHeight < Self.compactHeightThreshold
    }

    private var headerTop: CGFloat {
        usesTightSpacing ? Self.tightHeaderTop : Self.standardHeaderTop
    }

    private var disclaimerGap: CGFloat {
        usesTightSpacing ? Self.tightDisclaimerGap : Self.sectionSpacing
    }

    private var linksGap: CGFloat {
        usesTightSpacing ? Self.tightLinksGap : Self.standardLinksGap
    }

    var body: some View {
        ZStack {
            AppCanvas()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    identityCard
                    disclaimerSection
                        .padding(.top, disclaimerGap)
                    yourDataSection
                        .padding(.top, Self.sectionSpacing)
                    if model.showsPrivacyLink || model.showsSupportLink {
                        linksCard
                            .padding(.top, linksGap)
                    }
                    copyrightFooter
                        .padding(.top, Self.sectionSpacing)
                }
                .padding(.horizontal, 16)
                .padding(.top, headerTop)
                .padding(.bottom, 24)
            }
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { scrollHeight = $0 }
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
