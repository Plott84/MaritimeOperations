import Foundation
import Testing
@testable import MaritimeOperations

struct AboutViewModelTests {
    @Test func versionStringJoinsMarketingVersionAndBuild() {
        let model = AboutViewModel(
            appName: "Maritime Operations",
            version: "1.0",
            build: "1",
            links: .current
        )
        #expect(model.appName == "Maritime Operations")
        #expect(model.versionString == "Version 1.0 (1)")
        #expect(AboutViewModel.versionString(version: "1.4", build: "12") == "Version 1.4 (12)")
    }

    @Test func versionStringReadsBundleKeys() {
        let model = AboutViewModel(info: [
            "CFBundleDisplayName": "Maritime Operations",
            "CFBundleName": "MaritimeOperations",
            "CFBundleShortVersionString": "1.4",
            "CFBundleVersion": "12"
        ])
        #expect(model.appName == "Maritime Operations")
        #expect(model.versionString == "Version 1.4 (12)")

        let fallback = AboutViewModel(info: [
            "CFBundleName": "MaritimeOperations",
            "CFBundleShortVersionString": " ",
            "CFBundleVersion": ""
        ])
        #expect(fallback.appName == "MaritimeOperations")
        #expect(fallback.versionString == "Version — (—)")

        let unnamed = AboutViewModel(info: [:])
        #expect(unnamed.appName == "Maritime Operations")
        #expect(unnamed.versionString == "Version — (—)")
    }

    @Test func nilURLHidesThatLink() {
        let hidden = AboutViewModel(
            appName: "Maritime Operations",
            version: "1.0",
            build: "1",
            links: AboutLinks(privacyURL: nil, supportURL: nil)
        )
        #expect(!hidden.showsPrivacyLink)
        #expect(!hidden.showsSupportLink)

        let privacyOnly = AboutViewModel(
            appName: "Maritime Operations",
            version: "1.0",
            build: "1",
            links: AboutLinks(
                privacyURL: URL(string: "https://henningolsen.no/maritime-operations-privacy-policy.html"),
                supportURL: nil
            )
        )
        #expect(privacyOnly.showsPrivacyLink)
        #expect(!privacyOnly.showsSupportLink)

        let supportOnly = AboutViewModel(
            appName: "Maritime Operations",
            version: "1.0",
            build: "1",
            links: AboutLinks(
                privacyURL: nil,
                supportURL: URL(string: "https://henningolsen.no/maritime-operations-support.html")
            )
        )
        #expect(!supportOnly.showsPrivacyLink)
        #expect(supportOnly.showsSupportLink)
    }

    @Test func shippedLinksAreVisible() {
        let model = AboutViewModel(
            appName: "Maritime Operations",
            version: "1.0",
            build: "1",
            links: .current
        )
        #expect(model.showsPrivacyLink)
        #expect(model.showsSupportLink)
        #expect(AboutLinks.current.privacyURL?.absoluteString == "https://henningolsen.no/maritime-operations-privacy-policy.html")
        #expect(AboutLinks.current.supportURL?.absoluteString == "https://henningolsen.no/maritime-operations-support.html")
    }

    @Test func lockedCopyIsUnchanged() {
        #expect(AboutCopy.settingsTitle == "About Maritime Operations")
        #expect(AboutCopy.whatThisAppIsTitle == "What this app is")
        #expect(AboutCopy.disclaimer == "A personal aid for keeping track of your own DP hours and rig moves. It is not an official IMCA DP Logbook record, and it is not a sign-off or certificate. Always keep your official logbook up to date.")
        #expect(AboutCopy.yourDataTitle == "Your data")
        #expect(AboutCopy.yourData == "Your entries stay on this iPhone. Nothing is sent to us, and there are no ads or tracking. The Port map loads Apple Maps.")
        #expect(AboutCopy.privacyLinkTitle == "Privacy policy")
        #expect(AboutCopy.supportLinkTitle == "Support")
        #expect(AboutCopy.copyright == "© 2026 Henning Olsen")
        #expect(AboutCopy.homeCaption == "Personal aid, not an official logbook record.")
    }
}
