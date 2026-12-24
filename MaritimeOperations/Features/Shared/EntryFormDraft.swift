import Foundation

/// Whether a Crane, ROV, or rig-move sheet differs from the draft it opened with.
///
/// A new sheet prefills Vessel and sets start/end to now. Those values are the
/// opened draft, so leaving without a further edit is not dirty. Dates are kept
/// to the minute because the pickers edit hour and minute; seconds on `Date()`
/// or on a stored row are not an edit.
struct EntryFormBaseline<Draft: Equatable> {
    private(set) var opened: Draft?

    init(opened: Draft? = nil) {
        self.opened = opened
    }

    /// First call wins. `openDraft()` captures once, after vessel prefill.
    mutating func capture(_ draft: Draft) {
        guard opened == nil else { return }
        opened = draft
    }

    /// No opened draft yet (before `onAppear`) is not dirty, so the sheet can still close.
    func isDirty(_ draft: Draft) -> Bool {
        guard let opened else { return false }
        return draft != opened
    }
}

enum EntryFormTime {
    static func minute(_ date: Date, calendar: Calendar = .current) -> Date {
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return calendar.date(from: parts) ?? date
    }
}

/// Fields a crane sheet can save. Lift-weight navigation is not a field;
/// choosing a weight changes `liftWeightTonnes` or `liftWeightOtherText`.
struct CraneEntryDraft: Equatable {
    var start: Date
    var end: Date
    var vessel: String
    var rank: String
    var underTraining: Bool
    var craneName: String
    var craneTypeRaw: String?
    var craneTypeOther: String
    var fieldArea: String
    var hoursText: String
    var liftTypeRaws: Set<String>
    var liftWeightTonnes: Double?
    var liftWeightIsOther: Bool
    var liftWeightOtherText: String
    var wireOutText: String
    var craneModeRaw: String?
    var dayNightRaw: String?
    var windText: String
    var waveHeightText: String
    var remarks: String

    init(
        start: Date,
        end: Date,
        vessel: String,
        rank: String,
        underTraining: Bool,
        craneName: String,
        craneTypeRaw: String?,
        craneTypeOther: String,
        fieldArea: String,
        hoursText: String,
        liftTypeRaws: Set<String>,
        liftWeightTonnes: Double?,
        liftWeightIsOther: Bool,
        liftWeightOtherText: String,
        wireOutText: String,
        craneModeRaw: String?,
        dayNightRaw: String?,
        windText: String,
        waveHeightText: String,
        remarks: String,
        calendar: Calendar = .current
    ) {
        self.start = EntryFormTime.minute(start, calendar: calendar)
        self.end = EntryFormTime.minute(end, calendar: calendar)
        self.vessel = vessel
        self.rank = rank
        self.underTraining = underTraining
        self.craneName = craneName
        self.craneTypeRaw = craneTypeRaw
        self.craneTypeOther = craneTypeOther
        self.fieldArea = fieldArea
        self.hoursText = hoursText
        self.liftTypeRaws = liftTypeRaws
        self.liftWeightTonnes = liftWeightTonnes
        self.liftWeightIsOther = liftWeightIsOther
        self.liftWeightOtherText = liftWeightOtherText
        self.wireOutText = wireOutText
        self.craneModeRaw = craneModeRaw
        self.dayNightRaw = dayNightRaw
        self.windText = windText
        self.waveHeightText = waveHeightText
        self.remarks = remarks
    }

    /// New crane sheet after vessel prefill, before any tap. Position stays unset.
    static func newEntry(now: Date, vessel: String, calendar: Calendar = .current) -> CraneEntryDraft {
        CraneEntryDraft(
            start: now,
            end: now,
            vessel: vessel,
            rank: "",
            underTraining: false,
            craneName: "",
            craneTypeRaw: nil,
            craneTypeOther: "",
            fieldArea: "",
            hoursText: "",
            liftTypeRaws: [],
            liftWeightTonnes: nil,
            liftWeightIsOther: false,
            liftWeightOtherText: "",
            wireOutText: "",
            craneModeRaw: nil,
            dayNightRaw: nil,
            windText: "",
            waveHeightText: "",
            remarks: "",
            calendar: calendar
        )
    }
}

/// Fields an ROV sheet can save. Position and support site start unset.
struct ROVEntryDraft: Equatable {
    var start: Date
    var end: Date
    var vessel: String
    var gradeRaw: String
    var gradeOther: String
    var underTraining: Bool
    var rovSystem: String
    var rovClassRaw: String?
    var fieldArea: String
    var jobTypeRaw: String?
    var taskRaws: Set<String>
    var pilotingHoursText: String
    var divesText: String
    var supportSiteRaw: String?
    var supportSiteOther: String
    var remarks: String

    init(
        start: Date,
        end: Date,
        vessel: String,
        gradeRaw: String,
        gradeOther: String,
        underTraining: Bool,
        rovSystem: String,
        rovClassRaw: String?,
        fieldArea: String,
        jobTypeRaw: String?,
        taskRaws: Set<String>,
        pilotingHoursText: String,
        divesText: String,
        supportSiteRaw: String?,
        supportSiteOther: String,
        remarks: String,
        calendar: Calendar = .current
    ) {
        self.start = EntryFormTime.minute(start, calendar: calendar)
        self.end = EntryFormTime.minute(end, calendar: calendar)
        self.vessel = vessel
        self.gradeRaw = gradeRaw
        self.gradeOther = gradeOther
        self.underTraining = underTraining
        self.rovSystem = rovSystem
        self.rovClassRaw = rovClassRaw
        self.fieldArea = fieldArea
        self.jobTypeRaw = jobTypeRaw
        self.taskRaws = taskRaws
        self.pilotingHoursText = pilotingHoursText
        self.divesText = divesText
        self.supportSiteRaw = supportSiteRaw
        self.supportSiteOther = supportSiteOther
        self.remarks = remarks
    }

    static func newEntry(now: Date, vessel: String, calendar: Calendar = .current) -> ROVEntryDraft {
        ROVEntryDraft(
            start: now,
            end: now,
            vessel: vessel,
            gradeRaw: "",
            gradeOther: "",
            underTraining: false,
            rovSystem: "",
            rovClassRaw: nil,
            fieldArea: "",
            jobTypeRaw: nil,
            taskRaws: [],
            pilotingHoursText: "",
            divesText: "",
            supportSiteRaw: nil,
            supportSiteOther: "",
            remarks: "",
            calendar: calendar
        )
    }
}

/// Fields a rig-move sheet can save. Expanding More details is not a field;
/// typing inside it changes the text or toggles below.
struct RigMoveDraft: Equatable {
    /// New sheets select Rig move. Raw value of `AHJobType.default`.
    static let newJobTypeRaw = "rigMove"

    var start: Date
    var finish: Date
    var vessel: String
    var rank: String
    var underTraining: Bool
    var rigName: String
    var unitTypeRaw: String?
    var fieldArea: String
    var jobTypeRaw: String?
    var taskRaws: Set<String>
    var controlModeRaw: String?
    var notes: String
    var supervisedRaw: String?
    var anchorCountText: String
    var anchorIDs: String
    var waterDepthText: String
    var paidOutText: String
    var tensionText: String
    var waveHeightText: String
    var windText: String
    var windDirection: String
    var client: String
    var fromLocation: String
    var toLocation: String
    var hasChain: Bool
    var hasWire: Bool
    var hasFiber: Bool
    var hasSubBuoys: Bool
    var hasOther: Bool
    var otherEquipment: String
    var photoData: Data?
    var isDone: Bool

    init(
        start: Date,
        finish: Date,
        vessel: String,
        rank: String,
        underTraining: Bool,
        rigName: String,
        unitTypeRaw: String?,
        fieldArea: String,
        jobTypeRaw: String?,
        taskRaws: Set<String>,
        controlModeRaw: String?,
        notes: String,
        supervisedRaw: String?,
        anchorCountText: String,
        anchorIDs: String,
        waterDepthText: String,
        paidOutText: String,
        tensionText: String,
        waveHeightText: String,
        windText: String,
        windDirection: String,
        client: String,
        fromLocation: String,
        toLocation: String,
        hasChain: Bool,
        hasWire: Bool,
        hasFiber: Bool,
        hasSubBuoys: Bool,
        hasOther: Bool,
        otherEquipment: String,
        photoData: Data?,
        isDone: Bool,
        calendar: Calendar = .current
    ) {
        self.start = EntryFormTime.minute(start, calendar: calendar)
        self.finish = EntryFormTime.minute(finish, calendar: calendar)
        self.vessel = vessel
        self.rank = rank
        self.underTraining = underTraining
        self.rigName = rigName
        self.unitTypeRaw = unitTypeRaw
        self.fieldArea = fieldArea
        self.jobTypeRaw = jobTypeRaw
        self.taskRaws = taskRaws
        self.controlModeRaw = controlModeRaw
        self.notes = notes
        self.supervisedRaw = supervisedRaw
        self.anchorCountText = anchorCountText
        self.anchorIDs = anchorIDs
        self.waterDepthText = waterDepthText
        self.paidOutText = paidOutText
        self.tensionText = tensionText
        self.waveHeightText = waveHeightText
        self.windText = windText
        self.windDirection = windDirection
        self.client = client
        self.fromLocation = fromLocation
        self.toLocation = toLocation
        self.hasChain = hasChain
        self.hasWire = hasWire
        self.hasFiber = hasFiber
        self.hasSubBuoys = hasSubBuoys
        self.hasOther = hasOther
        self.otherEquipment = otherEquipment
        self.photoData = photoData
        self.isDone = isDone
    }

    static func newEntry(now: Date, vessel: String, calendar: Calendar = .current) -> RigMoveDraft {
        RigMoveDraft(
            start: now,
            finish: now,
            vessel: vessel,
            rank: "",
            underTraining: false,
            rigName: "",
            unitTypeRaw: nil,
            fieldArea: "",
            jobTypeRaw: newJobTypeRaw,
            taskRaws: [],
            controlModeRaw: nil,
            notes: "",
            supervisedRaw: nil,
            anchorCountText: "",
            anchorIDs: "",
            waterDepthText: "",
            paidOutText: "",
            tensionText: "",
            waveHeightText: "",
            windText: "",
            windDirection: "",
            client: "",
            fromLocation: "",
            toLocation: "",
            hasChain: false,
            hasWire: false,
            hasFiber: false,
            hasSubBuoys: false,
            hasOther: false,
            otherEquipment: "",
            photoData: nil,
            isDone: false,
            calendar: calendar
        )
    }
}
