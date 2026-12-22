import Foundation
import Observation

/// Shows the welcome card once. Demo data and `-MOSkipWelcome` hide it without setting the flag.
@MainActor
@Observable
final class WelcomeViewModel {
    static let storageKey = "hasSeenWelcome"

    private let defaults: UserDefaults
    private let demoData: Bool
    private let skipWelcome: Bool

    var hasSeenWelcome: Bool

    var showsCard: Bool {
        !hasSeenWelcome && !demoData && !skipWelcome
    }

    init(
        defaults: UserDefaults = .standard,
        demoData: Bool = LaunchEnvironment.usesDemoData,
        skipWelcome: Bool = LaunchEnvironment.skipsWelcome
    ) {
        self.defaults = defaults
        self.demoData = demoData
        self.skipWelcome = skipWelcome
        hasSeenWelcome = defaults.bool(forKey: Self.storageKey)
    }

    func dismiss() {
        hasSeenWelcome = true
        defaults.set(true, forKey: Self.storageKey)
    }
}
