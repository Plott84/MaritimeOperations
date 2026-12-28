import Foundation
import SwiftData
import Testing
@testable import MaritimeOperations

#if DEBUG

@MainActor
struct DemoDataSeederTests {
    private let now = Date(timeIntervalSince1970: 1_767_225_600)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    @Test func eachModelIsNonEmpty() {
        let sample = DemoDataSeeder.make(now: now, calendar: calendar)
        #expect(sample.dpEntries.count == 8)
        #expect(sample.rigMoves.count == 3)
        #expect(sample.rovEntries.count == 2)
        #expect(sample.craneEntries.count == 2)
        #expect(sample.dpEntries.allSatisfy { $0.endTime != nil && $0.durationHours > 0 })
        #expect(sample.rigMoves.allSatisfy { ($0.workedHours ?? 0) > 0 })
    }

    @Test func dpSessionsSpanThreeWeeksAndFillMixedActivityRows() throws {
        let sample = DemoDataSeeder.make(now: now, calendar: calendar)
        #expect(sample.dpEntries.contains { $0.dpClassLevel == 2 })
        #expect(sample.dpEntries.contains { $0.dpClassLevel == 3 })
        #expect(sample.dpEntries.allSatisfy { $0.dpClassLevel == 2 || $0.dpClassLevel == 3 })
        #expect(sample.dpEntries.allSatisfy { (4.0...12.0).contains($0.durationHours) })
        #expect(sample.dpEntries.allSatisfy { ($0.endTime ?? .distantFuture) <= now })

        let starts = sample.dpEntries.compactMap(\.startTime)
        let span = try #require(starts.max()).timeIntervalSince(try #require(starts.min()))
        #expect(span >= 14 * 24 * 3600)
        #expect(span <= 21 * 24 * 3600)
        for start in starts {
            #expect(start < now)
            #expect(now.timeIntervalSince(start) <= 21 * 24 * 3600)
        }

        let compact = HomeActivity.latest(
            dpEntries: sample.dpEntries,
            rigMoves: sample.rigMoves,
            rovEntries: sample.rovEntries,
            craneEntries: sample.craneEntries,
            limit: HomeActivity.compactLimit
        )
        #expect(compact.count == 5)
        #expect(Set(compact.map(\.book)) == Set([.dp, .anchorHandling, .rov, .crane]))

        let regular = HomeActivity.latest(
            dpEntries: sample.dpEntries,
            rigMoves: sample.rigMoves,
            rovEntries: sample.rovEntries,
            craneEntries: sample.craneEntries,
            limit: HomeActivity.regularLimit
        )
        #expect(regular.count == 15)
        #expect(Set(regular.map(\.book)) == Set([.dp, .anchorHandling, .rov, .crane]))

        let newest = sample.dpEntries.max { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.createdAt < rhs.createdAt
        }
        #expect(newest?.vessel == "MV Sample Explorer")
        #expect(newest?.dpClassLevel == 2)
        #expect(newest?.locationName == "NOOSL")
        #expect(sample.dpEntries.filter { $0.locationName == "NOOSL" }.count == 1)
    }

    @Test func namesAreMadeUpAndThePortCodeIsNOOSL() throws {
        let sample = DemoDataSeeder.make(now: now, calendar: calendar)
        #expect(DemoDataSeeder.portCode == "NOOSL")
        #expect(DemoDataSeeder.company == "Example Offshore AS")
        #expect(DemoDataSeeder.vesselExplorer == "MV Sample Explorer")

        let names = sample.dpEntries.map(\.vessel)
            + sample.dpEntries.map(\.rig)
            + sample.dpEntries.map(\.client)
            + sample.rigMoves.map(\.rigName)
            + sample.rigMoves.map(\.vessel)
            + sample.rigMoves.map(\.client)
            + sample.rigMoves.map(\.fromLocation)
            + sample.rigMoves.map(\.toLocation)
            + sample.rovEntries.map { $0.vessel ?? "" }
            + sample.rovEntries.map { $0.rovSystem ?? "" }
            + sample.craneEntries.map { $0.vessel ?? "" }
            + sample.craneEntries.map { $0.craneName ?? "" }
        #expect(names.allSatisfy { isObviouslySample($0) })
        #expect(sample.dpEntries.allSatisfy { ($0.masterInitials ?? "").isEmpty })

        let banned = ["Seven Falcon", "Island Constructor", "Maersk", "Solstad", "Bourbon", "Olympic", "Havila"]
        let blob = names.joined(separator: "\n")
        for name in banned {
            #expect(!blob.localizedCaseInsensitiveContains(name))
        }

        let ports = try PortUnlocodeCatalog.loadBundled()
        let port = try #require(ports.first { $0.code == DemoDataSeeder.portCode })
        let latitude = try #require(port.latitude)
        let longitude = try #require(port.longitude)
        #expect(PortUnlocodeCatalog.mapState(for: port) == .pin(latitude: latitude, longitude: longitude))
    }

    @Test func seedIsIdempotentOnAFreshMemoryContainer() throws {
        let context = try makeMemoryContext()
        try DemoDataSeeder.seed(context, now: now, calendar: calendar)
        let first = try counts(context)
        try DemoDataSeeder.seed(context, now: now, calendar: calendar)
        let second = try counts(context)
        #expect(first == Counts(dp: 8, rigMoves: 3, rov: 2, crane: 2))
        #expect(second == first)
    }

    @Test func demoLaunchUsesAMemoryStoreAndDoesNotStartTheTimer() {
        #expect(LaunchEnvironment.demoDataArgument == "-MODemoData")
        #expect(LaunchEnvironment.requestsMemoryStore(arguments: ["-MODemoData"]))
        #expect(LaunchEnvironment.requestsMemoryStore(arguments: ["-MODemoData", "YES"]))
        #expect(!LaunchEnvironment.requestsMemoryStore(arguments: []))

        let name = "demo-timer-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let started = now.timeIntervalSince1970
        defaults.set(started, forKey: ActiveDPSessionStore.startedAtKey)

        let idle = ActiveDPSessionStore(defaults: defaults, loadRunningTimer: false)
        #expect(idle.startedAt == nil)
        #expect(!idle.isRunning)
        #expect(defaults.object(forKey: ActiveDPSessionStore.startedAtKey) as? Double == started)

        let restored = ActiveDPSessionStore(defaults: defaults, loadRunningTimer: true)
        #expect(restored.startedAt == Date(timeIntervalSince1970: started))
        #expect(restored.isRunning)
    }

    private func isObviouslySample(_ name: String) -> Bool {
        name.contains("Sample") || name.contains("Example") || name.contains("Demo")
    }

    private func makeMemoryContext() throws -> ModelContext {
        let schema = Schema(LaunchEnvironment.models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return ModelContext(container)
    }

    private func counts(_ context: ModelContext) throws -> Counts {
        Counts(
            dp: try context.fetchCount(FetchDescriptor<DPEntry>()),
            rigMoves: try context.fetchCount(FetchDescriptor<RigMove>()),
            rov: try context.fetchCount(FetchDescriptor<ROVEntry>()),
            crane: try context.fetchCount(FetchDescriptor<CraneEntry>())
        )
    }

    private struct Counts: Equatable {
        var dp: Int
        var rigMoves: Int
        var rov: Int
        var crane: Int
    }
}

#endif
