import Foundation

/// First-launch card. The on-device sentence is the same one About uses.
nonisolated enum WelcomeCopy {
    static let title = "Welcome aboard"
    static let lead = "Log your DP hours and rig moves here. This is a personal aid, not an official logbook record."
    static let body = "\(lead) \(AboutCopy.entriesStayOnThisIPhone)"
    static let gotIt = "Got it"
    static let dismissLabel = "Dismiss welcome"

    static let cardID = "welcome.card"
    static let gotItID = "welcome.gotIt"
    static let dismissID = "welcome.dismiss"
}
