import Foundation
import Testing
@testable import MaritimeOperations

/// Crane, ROV, and rig-move sheets compare against the draft they opened with.
/// A prefilled vessel and the default start/end are not edits. A later change is.
struct EntryFormDiscardTests {
    private let now = Date(timeIntervalSince1970: 1_781_000_000)

    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    @Test func beforeCaptureTheSheetCanClose() {
        let gate = EntryFormBaseline<CraneEntryDraft>()
        let draft = CraneEntryDraft.newEntry(now: now, vessel: "Island Constructor")
        #expect(!gate.isDirty(draft))
    }

    @Test func captureKeepsTheFirstDraft() {
        var gate = EntryFormBaseline<String>()
        gate.capture("opened")
        gate.capture("ignored")
        #expect(!gate.isDirty("opened"))
        #expect(gate.isDirty("ignored"))
    }

    @Test func prefilledCraneSheetIsCleanUntilEdited() {
        let blank = CraneEntryDraft.newEntry(now: now, vessel: "")
        let shown = CraneEntryDraft.newEntry(now: now, vessel: "Island Constructor")
        var tooEarly = EntryFormBaseline<CraneEntryDraft>()
        tooEarly.capture(blank)
        #expect(tooEarly.isDirty(shown))

        var opened = EntryFormBaseline<CraneEntryDraft>()
        opened.capture(shown)
        #expect(!opened.isDirty(shown))

        var typed = shown
        typed.vessel = "Other Ship"
        #expect(opened.isDirty(typed))
        typed.vessel = "Island Constructor"
        #expect(!opened.isDirty(typed))

        var spaced = shown
        spaced.vessel = "Island Constructor "
        #expect(opened.isDirty(spaced))
    }

    @Test func savedCraneEntryIsCleanUntilAFieldChanges() {
        var saved = CraneEntryDraft.newEntry(now: now, vessel: "Saved Ship")
        saved.craneName = "Main crane"
        saved.remarks = "night lift"
        var opened = EntryFormBaseline<CraneEntryDraft>()
        opened.capture(saved)
        #expect(!opened.isDirty(saved))

        var renamed = saved
        renamed.craneName = "Whip"
        #expect(opened.isDirty(renamed))
        renamed.craneName = "Main crane"
        #expect(!opened.isDirty(renamed))

        var lifts = saved
        lifts.liftTypeRaws.insert(CraneLiftType.deck.rawValue)
        #expect(opened.isDirty(lifts))

        var training = saved
        training.underTraining = true
        #expect(opened.isDirty(training))
    }

    @Test func prefilledROVSheetIsCleanUntilEdited() {
        let shown = ROVEntryDraft.newEntry(now: now, vessel: "North Sea")
        var opened = EntryFormBaseline<ROVEntryDraft>()
        opened.capture(shown)
        #expect(!opened.isDirty(shown))

        var typed = shown
        typed.rovSystem = "Millenium"
        #expect(opened.isDirty(typed))
        typed.rovSystem = ""
        #expect(!opened.isDirty(typed))

        var tasks = shown
        tasks.taskRaws.insert(ROVTask.inspection.rawValue)
        #expect(opened.isDirty(tasks))
    }

    @Test func prefilledRigMoveSheetIsCleanUntilEdited() {
        #expect(RigMoveDraft.newJobTypeRaw == AHJobType.default.rawValue)
        let shown = RigMoveDraft.newEntry(now: now, vessel: "Anchor Handler")
        #expect(shown.jobTypeRaw == AHJobType.default.rawValue)
        #expect(shown.rigName.isEmpty)
        #expect(shown.photoData == nil)
        #expect(!shown.isDone)

        var opened = EntryFormBaseline<RigMoveDraft>()
        opened.capture(shown)
        #expect(!opened.isDirty(shown))

        var named = shown
        named.rigName = "West Phoenix"
        #expect(opened.isDirty(named))
        named.rigName = ""
        #expect(!opened.isDirty(named))

        var photo = shown
        photo.photoData = Data([0x01, 0x02])
        #expect(opened.isDirty(photo))

        var done = shown
        done.isDone = true
        #expect(opened.isDirty(done))

        var job = shown
        job.jobTypeRaw = AHJobType.preLay.rawValue
        #expect(opened.isDirty(job))
        job.jobTypeRaw = AHJobType.default.rawValue
        #expect(!opened.isDirty(job))
    }

    @Test func savedRigMoveKeepsItsOwnVessel() {
        var saved = RigMoveDraft.newEntry(now: now, vessel: "Saved Handler")
        saved.rigName = "Bideford Dolphin"
        var opened = EntryFormBaseline<RigMoveDraft>()
        opened.capture(saved)
        #expect(!opened.isDirty(saved))
        var vessel = saved
        vessel.vessel = "Newest Ship"
        #expect(opened.isDirty(vessel))
    }

    @Test func secondsInsideTheOpenedMinuteAreNotAnEdit() {
        let calendar = utc
        let withSeconds = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 2, minute: 14, second: 37))!
        let stripped = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 2, minute: 14, second: 0))!
        let nextMinute = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 2, minute: 15, second: 0))!

        let crane = CraneEntryDraft.newEntry(now: withSeconds, vessel: "Ship", calendar: calendar)
        #expect(crane == CraneEntryDraft.newEntry(now: stripped, vessel: "Ship", calendar: calendar))
        var craneEnd = crane
        craneEnd.end = EntryFormTime.minute(nextMinute, calendar: calendar)
        #expect(craneEnd != crane)

        let rov = ROVEntryDraft.newEntry(now: withSeconds, vessel: "Ship", calendar: calendar)
        #expect(rov == ROVEntryDraft.newEntry(now: stripped, vessel: "Ship", calendar: calendar))
        var rovStart = rov
        rovStart.start = EntryFormTime.minute(nextMinute, calendar: calendar)
        #expect(rovStart != rov)

        let rig = RigMoveDraft.newEntry(now: withSeconds, vessel: "Ship", calendar: calendar)
        #expect(rig == RigMoveDraft.newEntry(now: stripped, vessel: "Ship", calendar: calendar))
        var rigFinish = rig
        rigFinish.finish = EntryFormTime.minute(nextMinute, calendar: calendar)
        #expect(rigFinish != rig)
    }
}
