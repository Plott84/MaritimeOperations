import Foundation
import SwiftData

/// UI-test and screenshot launch switches. Only honoured in DEBUG builds, so a normal
/// launch and any Release build use the real on-disk store, the real saved timer, and the
/// real welcome flag.
///
/// - `-UITestResetState`: in-memory SwiftData store + clear this app's saved UserDefaults
///   (running DP timer, session fields, eligibility rule). Every UI test launches with this.
/// - `-UITestInMemoryStore`: in-memory store only, keeps UserDefaults. Used when a test
///   relaunches the app to check that a running timer survives.
/// - `-MODemoData`: in-memory store seeded with made-up sample rows. Never opens the on-disk
///   store. The DP timer is left idle. Pass `YES` after the flag so it does not swallow the
///   next argument.
/// - `-MOSkipWelcome`: hides the first-launch welcome card without setting `hasSeenWelcome`.
///   UI tests pass this. Demo data hides the card on its own.
/// - `-MOShowInsets YES`: DEBUG overlay of the live safe-area insets, container
///   size, size class, and which tab chrome resolved. Off unless the value is YES.
enum LaunchEnvironment {
    static let resetStateArgument = "-UITestResetState"
    static let inMemoryStoreArgument = "-UITestInMemoryStore"
    static let demoDataArgument = "-MODemoData"
    static let skipWelcomeArgument = "-MOSkipWelcome"
    static let showInsetsArgument = "-MOShowInsets"

    static var resetsState: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains(resetStateArgument)
        #else
        false
        #endif
    }

    static var usesDemoData: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains(demoDataArgument)
        #else
        false
        #endif
    }

    static var skipsWelcome: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains(skipWelcomeArgument)
        #else
        false
        #endif
    }

    /// True only when the launch arguments contain `-MOShowInsets` followed by `YES`.
    static func insetOverlayRequested(arguments: [String]) -> Bool {
        guard let index = arguments.firstIndex(of: showInsetsArgument) else { return false }
        let value = arguments.index(after: index)
        guard value < arguments.endIndex else { return false }
        return arguments[value] == "YES"
    }

    static var showsInsetOverlay: Bool {
        #if DEBUG
        insetOverlayRequested(arguments: ProcessInfo.processInfo.arguments)
        #else
        false
        #endif
    }

    /// True when any debug launch flag asks for an in-memory store.
    static func requestsMemoryStore(arguments: [String]) -> Bool {
        arguments.contains(demoDataArgument)
            || arguments.contains(resetStateArgument)
            || arguments.contains(inMemoryStoreArgument)
    }

    static var usesInMemoryStore: Bool {
        #if DEBUG
        requestsMemoryStore(arguments: ProcessInfo.processInfo.arguments)
        #else
        false
        #endif
    }

    /// Call once at startup, before any store reads UserDefaults.
    static func applyResetIfRequested() {
        guard resetsState, let domain = Bundle.main.bundleIdentifier else { return }
        UserDefaults.standard.removePersistentDomain(forName: domain)
    }

    /// Every SwiftData model in the app. ROVEntry and CraneEntry are new tables: SwiftData's
    /// lightweight migration adds them to an existing store and keeps every DP line and rig move.
    static var models: [any PersistentModel.Type] {
        [DPEntry.self, RigMove.self, ROVEntry.self, CraneEntry.self]
    }

    static func makeModelContainer() -> ModelContainer {
        let schema = Schema(models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: usesInMemoryStore)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }
}
