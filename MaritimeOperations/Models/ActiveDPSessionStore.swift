import Foundation
import Observation

/// Persists `startedAt` so elapsed time survives backgrounding and kill/relaunch.
@Observable
@MainActor
final class ActiveDPSessionStore {
    static let startedAtKey = "activeDPSession.startedAt"
    private static let vesselKey = "activeDPSession.vessel"
    private static let rigKey = "activeDPSession.rig"
    private static let vesselTypeKey = "activeDPSession.vesselType"
    private static let dpClassKey = "activeDPSession.dpClass"
    private static let dpClassLevelKey = "activeDPSession.dpClassLevel"

    var startedAt: Date? {
        didSet { persist() }
    }

    var vessel: String = "" {
        didSet { UserDefaults.standard.set(vessel, forKey: Self.vesselKey) }
    }

    var rig: String = "" {
        didSet { UserDefaults.standard.set(rig, forKey: Self.rigKey) }
    }

    var vesselType: String = "" {
        didSet { UserDefaults.standard.set(vesselType, forKey: Self.vesselTypeKey) }
    }

    var dpClass: String = "" {
        didSet { UserDefaults.standard.set(dpClass, forKey: Self.dpClassKey) }
    }

    /// Class 1, 2 or 3 for the watch that is running. Nil when the new watch has no class.
    var dpClassLevel: Int? = nil {
        didSet {
            if let dpClassLevel, (1...3).contains(dpClassLevel) {
                UserDefaults.standard.set(dpClassLevel, forKey: Self.dpClassLevelKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.dpClassLevelKey)
            }
        }
    }

    var isRunning: Bool { startedAt != nil }

    /// `loadRunningTimer` is false for `-MODemoData`, so a screenshot launch shows 00:00 Ready
    /// and leaves the saved timer key untouched for the next normal launch.
    init(defaults: UserDefaults = .standard, loadRunningTimer: Bool = !LaunchEnvironment.usesDemoData) {
        if loadRunningTimer, let interval = defaults.object(forKey: Self.startedAtKey) as? Double {
            startedAt = Date(timeIntervalSince1970: interval)
        }
        vessel = defaults.string(forKey: Self.vesselKey) ?? ""
        rig = defaults.string(forKey: Self.rigKey) ?? ""
        vesselType = defaults.string(forKey: Self.vesselTypeKey) ?? ""
        dpClass = defaults.string(forKey: Self.dpClassKey) ?? ""
        if let stored = defaults.object(forKey: Self.dpClassLevelKey) as? Int, (1...3).contains(stored) {
            dpClassLevel = stored
        }
    }

    func start(at date: Date = .now) {
        startedAt = date
    }

    func clear() {
        startedAt = nil
        UserDefaults.standard.removeObject(forKey: Self.startedAtKey)
    }

    func elapsed(at now: Date = .now) -> TimeInterval {
        guard let startedAt else { return 0 }
        return max(0, now.timeIntervalSince(startedAt))
    }

    private func persist() {
        if let startedAt {
            UserDefaults.standard.set(startedAt.timeIntervalSince1970, forKey: Self.startedAtKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.startedAtKey)
        }
    }
}
