import Foundation
import SwiftData

#if DEBUG

/// Made-up rows for App Store screenshots. `make` only builds models. `seed` inserts them
/// into the caller's context, which the app passes as a fresh in-memory container.
enum DemoDataSeeder {
    static let portCode = "NOOSL"
    static let company = "Example Offshore AS"
    static let vesselExplorer = "MV Sample Explorer"
    static let vesselSurveyor = "MV Example Surveyor"
    static let vesselMariner = "MV Demo Mariner"
    static let rigOne = "Rig Demo-1"
    static let rigTwo = "Rig Demo-2"
    static let rigThree = "Rig Demo-3"
    static let field = "Sample Field"
    static let anchorage = "Demo Anchorage"
    static let rovOne = "Demo ROV-1"
    static let rovTwo = "Demo ROV-2"
    static let craneOne = "Demo Crane 1"
    static let craneTwo = "Demo Crane 2"

    struct Sample {
        var dpEntries: [DPEntry]
        var rigMoves: [RigMove]
        var rovEntries: [ROVEntry]
        var craneEntries: [CraneEntry]
    }

    static func make(now: Date = .now, calendar: Calendar = .current) -> Sample {
        Sample(
            dpEntries: dpWatches.map { watch in
                let start = date(daysAgo: watch.daysAgo, hour: 6, now: now, calendar: calendar)
                let end = start.addingTimeInterval(watch.hours * 3600)
                return DPEntry(
                    source: .timed,
                    date: start,
                    startTime: start,
                    endTime: end,
                    durationHours: watch.hours,
                    vessel: watch.vessel,
                    rig: watch.rig,
                    vesselType: "PSV",
                    dpClass: "Class \(watch.classLevel)",
                    activityCode: "WK",
                    locationName: watch.locationName,
                    client: company,
                    dpClassLevel: watch.classLevel,
                    rank: CrewRank.dpo.rawValue,
                    createdAt: end,
                    updatedAt: end
                )
            },
            rigMoves: rigJobs.map { job in
                let start = date(daysAgo: job.daysAgo, hour: 7, now: now, calendar: calendar)
                let end = start.addingTimeInterval(job.hours * 3600)
                let move = RigMove(
                    rigName: job.rig,
                    date: start,
                    startTime: start,
                    endTime: end,
                    operation: job.operation,
                    isDone: true,
                    createdAt: end,
                    client: company,
                    fromLocation: field,
                    toLocation: anchorage,
                    vessel: job.vessel,
                    rank: CrewRank.dpo.rawValue
                )
                move.ahJobType = job.jobType
                move.ahFieldArea = field
                return move
            },
            rovEntries: rovJobs.map { job in
                let start = date(daysAgo: job.daysAgo, hour: 8, now: now, calendar: calendar)
                let end = start.addingTimeInterval(job.hours * 3600)
                let entry = ROVEntry(date: start, endTime: end, vessel: job.vessel, createdAt: end)
                entry.rovSystem = job.system
                entry.jobType = job.job
                entry.grade = .pilotTechnicianGradeII
                entry.pilotingHours = job.hours
                entry.dives = job.dives
                entry.fieldArea = field
                entry.updatedAt = end
                return entry
            },
            craneEntries: craneJobs.map { job in
                let start = date(daysAgo: job.daysAgo, hour: 8, now: now, calendar: calendar)
                let end = start.addingTimeInterval(job.hours * 3600)
                let entry = CraneEntry(date: start, endTime: end, vessel: job.vessel, createdAt: end)
                entry.craneName = job.crane
                entry.craneType = job.type
                entry.rank = CrewRank.craneOperator.rawValue
                entry.hoursOperated = job.hours
                entry.liftWeightTonnes = job.tonnes
                entry.wireOutMetres = job.wireMetres
                entry.liftTypes = [job.lift]
                entry.fieldArea = field
                entry.updatedAt = end
                return entry
            }
        )
    }

    /// Inserts `make` once. A second call on a container that already has rows does nothing.
    static func seed(_ context: ModelContext, now: Date = .now, calendar: Calendar = .current) throws {
        guard try !hasRows(context) else { return }
        let sample = make(now: now, calendar: calendar)
        for entry in sample.dpEntries { context.insert(entry) }
        for move in sample.rigMoves { context.insert(move) }
        for entry in sample.rovEntries { context.insert(entry) }
        for entry in sample.craneEntries { context.insert(entry) }
        try context.save()
    }

    private static func hasRows(_ context: ModelContext) throws -> Bool {
        if try context.fetchCount(FetchDescriptor<DPEntry>()) > 0 { return true }
        if try context.fetchCount(FetchDescriptor<RigMove>()) > 0 { return true }
        if try context.fetchCount(FetchDescriptor<ROVEntry>()) > 0 { return true }
        if try context.fetchCount(FetchDescriptor<CraneEntry>()) > 0 { return true }
        return false
    }

    private static func date(daysAgo: Int, hour: Int, now: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: now)
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: start) ?? start
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }

    /// Eight finished watches across the last three weeks. Newest is MV Sample Explorer, Class 2, at NOOSL.
    private static let dpWatches: [DPWatch] = [
        DPWatch(daysAgo: 20, hours: 12, vessel: vesselSurveyor, classLevel: 3, rig: rigTwo),
        DPWatch(daysAgo: 18, hours: 6, vessel: vesselMariner, classLevel: 2, rig: rigOne),
        DPWatch(daysAgo: 15, hours: 8, vessel: vesselExplorer, classLevel: 3, rig: rigOne),
        DPWatch(daysAgo: 13, hours: 10, vessel: vesselSurveyor, classLevel: 2, rig: rigTwo),
        DPWatch(daysAgo: 10, hours: 12, vessel: vesselMariner, classLevel: 3, rig: rigThree),
        DPWatch(daysAgo: 7, hours: 6, vessel: vesselExplorer, classLevel: 2, rig: rigOne),
        DPWatch(daysAgo: 4, hours: 8, vessel: vesselSurveyor, classLevel: 3, rig: rigTwo),
        DPWatch(daysAgo: 1, hours: 4, vessel: vesselExplorer, classLevel: 2, rig: rigOne, locationName: portCode)
    ]

    private static let rigJobs: [RigJob] = [
        RigJob(daysAgo: 16, hours: 8, rig: rigOne, vessel: vesselExplorer, operation: .anchorHandling, jobType: .rigMove),
        RigJob(daysAgo: 9, hours: 10, rig: rigTwo, vessel: vesselSurveyor, operation: .towing, jobType: .rigTow),
        RigJob(daysAgo: 2, hours: 6, rig: rigThree, vessel: vesselMariner, operation: .prelay, jobType: .preLay)
    ]

    private static let rovJobs: [ROVJob] = [
        ROVJob(daysAgo: 12, hours: 6, vessel: vesselExplorer, system: rovOne, job: .survey, dives: 3),
        ROVJob(daysAgo: 5, hours: 4, vessel: vesselSurveyor, system: rovTwo, job: .inspection, dives: 2)
    ]

    private static let craneJobs: [CraneJob] = [
        CraneJob(daysAgo: 11, hours: 5, vessel: vesselExplorer, crane: craneOne, type: .offshore, tonnes: 12.5, wireMetres: 18, lift: .deck),
        CraneJob(daysAgo: 3, hours: 3, vessel: vesselMariner, crane: craneTwo, type: .deck, tonnes: 4, wireMetres: 8, lift: .supplyVessel)
    ]

    private struct DPWatch {
        var daysAgo: Int
        var hours: Double
        var vessel: String
        var classLevel: Int
        var rig: String
        var locationName: String = ""
    }

    private struct RigJob {
        var daysAgo: Int
        var hours: Double
        var rig: String
        var vessel: String
        var operation: RigMoveOperation
        var jobType: AHJobType
    }

    private struct ROVJob {
        var daysAgo: Int
        var hours: Double
        var vessel: String
        var system: String
        var job: ROVJobType
        var dives: Int
    }

    private struct CraneJob {
        var daysAgo: Int
        var hours: Double
        var vessel: String
        var crane: String
        var type: CraneType
        var tonnes: Double
        var wireMetres: Double
        var lift: CraneLiftType
    }
}

#endif
