import Foundation

/// Locked About and Home wording.
nonisolated enum AboutCopy {
    static let settingsTitle = "About Maritime Operations"

    static let whatThisAppIsTitle = "What this app is"

    static let disclaimer = "A personal aid for keeping track of your own DP hours and rig moves. It is not an official IMCA DP Logbook record, and it is not a sign-off or certificate. Always keep your official logbook up to date."

    static let yourDataTitle = "Your data"

    /// First sentence of `yourData`. The welcome card reuses it.
    static let entriesStayOnThisIPhone = "Your entries stay on this iPhone."

    static let yourData = "\(entriesStayOnThisIPhone) Nothing is sent to us, and there are no ads or tracking. The Port map loads Apple Maps."

    static let privacyLinkTitle = "Privacy policy"

    static let supportLinkTitle = "Support"

    static let copyright = "© 2026 Henning Olsen"

    static let homeCaption = "Personal aid, not an official logbook record."
}
