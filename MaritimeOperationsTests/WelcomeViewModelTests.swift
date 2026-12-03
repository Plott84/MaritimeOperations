import Foundation
import Testing
@testable import MaritimeOperations

@MainActor
struct WelcomeViewModelTests {
    @Test func showsOnFirstLaunch() {
        let model = WelcomeViewModel(defaults: isolatedDefaults(), demoData: false, skipWelcome: false)
        #expect(model.showsCard)
        #expect(!model.hasSeenWelcome)
    }

    @Test func hiddenAfterItHasBeenSeen() {
        let defaults = isolatedDefaults()
        let model = WelcomeViewModel(defaults: defaults, demoData: false, skipWelcome: false)
        model.dismiss()
        #expect(!model.showsCard)
        #expect(defaults.bool(forKey: WelcomeViewModel.storageKey))

        let again = WelcomeViewModel(defaults: defaults, demoData: false, skipWelcome: false)
        #expect(!again.showsCard)
    }

    @Test func hiddenWhenTheFlagIsAlreadySet() {
        let defaults = isolatedDefaults()
        defaults.set(true, forKey: WelcomeViewModel.storageKey)
        let model = WelcomeViewModel(defaults: defaults, demoData: false, skipWelcome: false)
        #expect(!model.showsCard)
    }

    @Test func hiddenInDemoModeWithoutSettingTheFlag() {
        let defaults = isolatedDefaults()
        let model = WelcomeViewModel(defaults: defaults, demoData: true, skipWelcome: false)
        #expect(!model.showsCard)
        #expect(!defaults.bool(forKey: WelcomeViewModel.storageKey))
    }

    @Test func hiddenWhenSkipWelcomeIsPassed() {
        let defaults = isolatedDefaults()
        let model = WelcomeViewModel(defaults: defaults, demoData: false, skipWelcome: true)
        #expect(!model.showsCard)
        #expect(!defaults.bool(forKey: WelcomeViewModel.storageKey))
        #expect(LaunchEnvironment.skipWelcomeArgument == "-MOSkipWelcome")
    }

    @Test func copyMatchesTheWelcomeCard() {
        #expect(WelcomeCopy.title == "Welcome aboard")
        #expect(WelcomeCopy.gotIt == "Got it")
        #expect(WelcomeCopy.dismissLabel == "Dismiss welcome")
        #expect(WelcomeCopy.cardID == "welcome.card")
        #expect(WelcomeCopy.gotItID == "welcome.gotIt")
        #expect(WelcomeCopy.dismissID == "welcome.dismiss")
        #expect(
            WelcomeCopy.body
                == "Log your DP hours and rig moves here. This is a personal aid, not an official logbook record. Your entries stay on this iPhone."
        )
        #expect(WelcomeCopy.body.hasSuffix(AboutCopy.entriesStayOnThisIPhone))
        #expect(AboutCopy.yourData.hasPrefix(AboutCopy.entriesStayOnThisIPhone))
        #expect(WelcomeViewModel.storageKey == "hasSeenWelcome")
    }

    private func isolatedDefaults() -> UserDefaults {
        let name = "welcome-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
