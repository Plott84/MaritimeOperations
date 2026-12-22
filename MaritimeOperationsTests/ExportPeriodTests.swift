import Testing
import Foundation
import CoreGraphics
@testable import MaritimeOperations

/// Export period, per-logbook rows, and page breaks that keep a row with its remarks.
@MainActor
struct ExportPeriodTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private let locale = Locale(identifier: "en_GB")

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    // MARK: - Period

    @Test func defaultIsLastSevenDaysAndIgnoresEarliestEntry() {
        let now = date(2026, 12, 15, 18, 0)
        let filter = ExportDateFilter.defaults(
            earliestEntry: date(2026, 12, 14),
            now: now,
            calendar: calendar
        )
        #expect(filter.quickRange == nil)
        #expect(calendar.isDate(filter.from!, inSameDayAs: date(2026, 12, 9)))
        #expect(calendar.isDate(filter.to!, inSameDayAs: date(2026, 12, 15)))
        #expect(filter.contains(date(2026, 12, 9, 23, 59), calendar: calendar))
        #expect(filter.contains(date(2026, 12, 15, 0, 1), calendar: calendar))
        #expect(!filter.contains(date(2026, 12, 8, 23, 0), calendar: calendar))
        #expect(!filter.contains(date(2026, 12, 16, 0, 1), calendar: calendar))
    }

    /// A watch belongs to the period of its start day (`date`) and keeps every hour.
    /// Starting on the To day and running past midnight stays in. Starting the day before From stays out.
    @Test func midnightCrossingFollowsTheStartDateAndMatchesTheSummary() {
        let filter = ExportDateFilter(
            quickRange: nil,
            from: date(2026, 12, 9),
            to: date(2026, 12, 15)
        )
        let onToDay = DPEntry(
            source: .manual,
            date: date(2026, 12, 15, 23, 0),
            startTime: date(2026, 12, 15, 23, 0),
            endTime: date(2026, 12, 16, 7, 0),
            durationHours: 8,
            vessel: "On To"
        )
        let beforeFrom = DPEntry(
            source: .manual,
            date: date(2026, 12, 8, 23, 0),
            startTime: date(2026, 12, 8, 23, 0),
            endTime: date(2026, 12, 9, 7, 0),
            durationHours: 8,
            vessel: "Before From"
        )
        let books = ExportBookSelection(dp: true, anchorHandling: false, rov: false, crane: false)
        let entries = [beforeFrom, onToDay]
        let table = ExportBookTables.make(
            books: books, filter: filter,
            dp: entries, moves: [], rov: [], crane: [],
            calendar: calendar, locale: locale
        ).first!
        let snapshot = ExportAggregator.snapshot(
            dp: entries, moves: [], rov: [], crane: [],
            filter: filter, calendar: calendar
        )

        #expect(table.rows.map { $0.cells[2] } == ["On To"])
        #expect(table.rows[0].hours == 8)
        #expect(table.totalHours == 8)
        #expect(snapshot.dpEntries == 1)
        #expect(snapshot.dpHours == 8)
        #expect(table.totalHours == snapshot.dpHours)
        #expect(table.rows.map(\.hours).reduce(0, +) == snapshot.dpHours)
    }

    @Test func periodLineUsesTheChosenDays() {
        let from = date(2026, 12, 8)
        let to = date(2026, 12, 14)
        let filter = ExportDateFilter(quickRange: nil, from: from, to: to)
        let line = filter.periodText(calendar: calendar, locale: locale)
        let style = ExportPeriod.dayStyle(calendar: calendar, locale: locale)
        #expect(line == "\(from.formatted(style)) – \(to.formatted(style))")

        var moved = filter
        moved.to = date(2026, 12, 15)
        #expect(moved.periodText(calendar: calendar, locale: locale) != line)
        #expect(ExportDateFilter.applied(.allTime, earliestEntry: nil, now: from, calendar: calendar).periodText() == "All time")
    }

    @Test func toBeforeFromIsClampedAndManualEditClearsQuickPick() {
        let now = date(2026, 12, 15, 12, 0)
        var filter = ExportDateFilter.applied(.last90Days, earliestEntry: nil, now: now, calendar: calendar)
        let from = filter.from!
        filter.setToManually(calendar.date(byAdding: .day, value: -3, to: from)!, now: now, calendar: calendar)
        #expect(filter.quickRange == nil)
        #expect(calendar.isDate(filter.to!, inSameDayAs: from))

        filter = ExportDateFilter.lastSevenDays(now: now, calendar: calendar)
        filter.setFromManually(date(2026, 12, 20), now: now, calendar: calendar)
        #expect(calendar.isDate(filter.from!, inSameDayAs: filter.to!))
        #expect(calendar.isDate(filter.to!, inSameDayAs: date(2026, 12, 15)))

        filter = ExportDateFilter.lastSevenDays(now: now, calendar: calendar)
        filter.setToManually(date(2026, 12, 31), now: now, calendar: calendar)
        #expect(calendar.isDate(filter.to!, inSameDayAs: date(2026, 12, 15)))
    }

    @Test func quickPicksCoverThisYearLast90DaysAndAllTime() {
        let now = date(2026, 12, 15, 9, 0)
        let year = ExportDateFilter.applied(.thisYear, earliestEntry: nil, now: now, calendar: calendar)
        #expect(calendar.isDate(year.from!, inSameDayAs: date(2026, 1, 1)))
        #expect(year.contains(date(2026, 1, 1, 0, 5), calendar: calendar))
        #expect(!year.contains(date(2025, 12, 31, 23, 0), calendar: calendar))
        #expect(year.contains(now, calendar: calendar))

        let later = date(2026, 3, 2, 8, 0)
        let bumped = ExportDateFilter.applied(.thisYear, earliestEntry: later, now: now, calendar: calendar)
        #expect(calendar.isDate(bumped.from!, inSameDayAs: later))

        let recent = ExportDateFilter.applied(.last90Days, earliestEntry: nil, now: now, calendar: calendar)
        let from = calendar.date(byAdding: .day, value: -89, to: calendar.startOfDay(for: now))!
        #expect(calendar.isDate(recent.from!, inSameDayAs: from))
        #expect(recent.contains(from, calendar: calendar))
        #expect(!recent.contains(calendar.date(byAdding: .day, value: -1, to: from)!, calendar: calendar))
        #expect(recent.contains(now, calendar: calendar))
        let nights = calendar.dateComponents([.day], from: from, to: calendar.startOfDay(for: now)).day
        #expect((nights ?? 0) + 1 == 90)

        let future = date(2027, 1, 5)
        let clampedYear = ExportDateFilter.applied(.thisYear, earliestEntry: future, now: now, calendar: calendar)
        #expect(calendar.isDate(clampedYear.from!, inSameDayAs: now))
        #expect(clampedYear.from! <= clampedYear.to!)

        let all = ExportDateFilter.applied(.allTime, earliestEntry: nil, now: now, calendar: calendar)
        #expect(all.isAllTime)
        #expect(all.from == nil)
        #expect(all.to == nil)
        #expect(all.contains(date(2010, 5, 1), calendar: calendar))
    }

    // MARK: - Rows

    @Test func dpRowsKeepInclusiveDaysInOldestFirstOrder() {
        let from = date(2026, 12, 8)
        let to = date(2026, 12, 14)
        let filter = ExportDateFilter(quickRange: nil, from: from, to: to)
        let dawnStart = date(2026, 12, 8, 6, 0)
        let dawnEnd = date(2026, 12, 8, 8, 0)
        let earlyStart = date(2026, 12, 8, 18, 0)
        let earlyEnd = date(2026, 12, 8, 22, 0)
        let longNote = String(repeating: "n", count: 200)

        let late = DPEntry(
            source: .manual,
            date: date(2026, 12, 14, 9, 0),
            durationHours: 6,
            vessel: "Late",
            dpClass: "Class 1",
            activityCode: "PSV"
        )
        let early = DPEntry(
            source: .manual,
            date: date(2026, 12, 8, 23, 15),
            startTime: earlyStart,
            endTime: earlyEnd,
            durationHours: 4,
            vessel: "Early",
            mode: "Active",
            activityCode: "WK",
            notes: longNote,
            dpClassLevel: 2
        )
        let dawn = DPEntry(
            source: .manual,
            date: dawnStart,
            startTime: dawnStart,
            endTime: dawnEnd,
            durationHours: 1,
            vessel: "Dawn"
        )
        let after = DPEntry(
            source: .manual,
            date: date(2026, 12, 15, 0, 1),
            durationHours: 9,
            vessel: "After"
        )
        let before = DPEntry(
            source: .manual,
            date: date(2026, 12, 7, 22, 0),
            durationHours: 8,
            vessel: "Before"
        )

        let books = ExportBookSelection(dp: true, anchorHandling: false, rov: false, crane: false)
        let table = ExportBookTables.make(
            books: books, filter: filter,
            dp: [late, early, after, before, dawn],
            moves: [], rov: [], crane: [],
            calendar: calendar, locale: locale
        ).first!

        #expect(table.title == "DP entries")
        #expect(table.columns.map(\.title) == ["Date", "Start–End", "Vessel", "DP class", "Mode or activity", "Hours"])
        #expect(table.rows.map { $0.cells[2] } == ["Dawn", "Early", "Late"])
        #expect(table.rows[1].cells[1] == ExportFieldText.startEnd(start: earlyStart, end: earlyEnd, calendar: calendar, locale: locale))
        #expect(table.rows[1].cells[1].contains("–"))
        #expect(table.rows[1].cells[3] == "Class 2")
        #expect(table.rows[1].cells[4] == "Active · WK")
        #expect(table.rows[0].cells[4] == ExportFieldText.blank)
        #expect(table.rows[2].cells[4] == "PSV")
        #expect(table.rows[1].cells[5] == ExportFieldText.hours(4))
        #expect(table.rows[1].remarks == longNote)
        #expect(table.rows[1].remarks?.contains("…") == false)
        #expect(table.rows[0].remarks == nil)
        #expect(table.totalHours == 11)
        #expect(table.totalCells().last == ExportFieldText.hours(11))

        let snapshot = ExportAggregator.snapshot(
            dp: [late, early, after, before, dawn], moves: [], rov: [], crane: [],
            filter: filter, calendar: calendar
        )
        #expect(table.totalHours == snapshot.dpHours)
    }

    @Test func anchorRowsUseStoredFieldsAndMatchSummaryHours() {
        let filter = ExportDateFilter(quickRange: nil, from: date(2026, 12, 1), to: date(2026, 12, 15))
        let inside = date(2026, 12, 10, 8, 0)
        let later = date(2026, 12, 12, 8, 0)
        let start = date(2026, 12, 10, 8, 0)
        let finish = date(2026, 12, 10, 10, 30)

        let second = RigMove(rigName: "Rig B", date: later, operation: .anchorHandling)
        second.vessel = "North"
        second.anchorLineCount = 4

        let first = RigMove(rigName: "Rig A", date: inside, startTime: start, endTime: finish, operation: .anchorHandling)
        first.vessel = "South"
        first.ahJobType = .preLay
        first.ahAnchorIDs = "A1, A2"
        first.ahWaterDepthM = 85.5
        first.notes = "line one\nline two"

        let outside = RigMove(
            rigName: "Outside",
            date: date(2026, 12, 16, 1, 0),
            startTime: date(2026, 12, 16, 1, 0),
            endTime: date(2026, 12, 16, 9, 0)
        )

        let books = ExportBookSelection(dp: false, anchorHandling: true, rov: false, crane: false)
        let table = ExportBookTables.make(
            books: books, filter: filter,
            dp: [], moves: [second, outside, first], rov: [], crane: [],
            calendar: calendar, locale: locale
        ).first!

        #expect(table.title == "Anchor handling entries")
        #expect(table.columns.map(\.title) == [
            "Date", "Start–End", "Rig / Vessel", "Job type", "Anchors", "Water depth", "Hours"
        ])
        #expect(table.rows.map { $0.cells[2] } == ["Rig A · South", "Rig B · North"])
        #expect(table.rows[0].cells[3] == "Pre-lay")
        #expect(table.rows[0].cells[4] == "A1, A2")
        #expect(table.rows[1].cells[4] == "4")
        #expect(table.rows[0].cells[5] == ExportFieldText.metres(85.5))
        #expect(table.rows[0].cells[5].hasSuffix(" m"))
        #expect(table.rows[0].remarks == "line one\nline two")
        #expect(table.rows[1].hoursAreBlank)
        #expect(table.rows[1].cells[6] == ExportFieldText.blank)
        #expect(table.rows.map(\.hours).reduce(0, +) == table.totalHours)

        let snapshot = ExportAggregator.snapshot(
            dp: [], moves: [second, outside, first], rov: [], crane: [],
            filter: filter, calendar: calendar
        )
        #expect(table.totalHours == snapshot.anchorHours)
        #expect(first.workedHours == 2.5)
        #expect(table.totalHours == 2.5)
    }

    @Test func rovAndCraneRowsMatchEachBooksSummaryHours() {
        let filter = ExportDateFilter(quickRange: nil, from: date(2026, 6, 1), to: date(2026, 6, 30))
        let early = date(2026, 6, 2, 7, 0)
        let late = date(2026, 6, 4, 7, 0)

        let rovLate = ROVEntry(date: late, endTime: late.addingTimeInterval(8 * 3600), vessel: "Vessel B")
        rovLate.rovSystem = "System B"
        rovLate.jobType = .survey
        rovLate.dives = 1
        rovLate.pilotingHours = 2

        let rovEarly = ROVEntry(date: early, endTime: early.addingTimeInterval(8 * 3600), vessel: "Vessel A")
        rovEarly.rovSystem = "System A"
        rovEarly.jobType = .inspection
        rovEarly.dives = 3
        rovEarly.pilotingHours = 5.5
        rovEarly.remarks = "Clear water"

        let craneLate = CraneEntry(date: late, endTime: late.addingTimeInterval(10 * 3600), vessel: "Crane Vessel")
        craneLate.craneName = "G5"
        craneLate.liftTypes = [.subsea]
        craneLate.liftWeightTonnes = 12.5
        craneLate.dayNight = .night
        craneLate.hoursOperated = 1

        let craneEarly = CraneEntry(date: early, vessel: "Crane Vessel")
        craneEarly.craneName = "G3"
        craneEarly.liftTypes = [.deck, .subsea]
        craneEarly.dayNight = .day
        craneEarly.hoursOperated = 2.25
        craneEarly.remarks = "Hold"

        let outside = ROVEntry(date: date(2026, 7, 1, 0, 1), vessel: "Later")
        outside.pilotingHours = 20

        let books = ExportBookSelection(dp: false, anchorHandling: false, rov: true, crane: true)
        let tables = ExportBookTables.make(
            books: books, filter: filter,
            dp: [], moves: [],
            rov: [rovLate, outside, rovEarly],
            crane: [craneLate, craneEarly],
            calendar: calendar, locale: locale
        )
        let rovTable = tables.first { $0.book == .rov }!
        let craneTable = tables.first { $0.book == .crane }!

        #expect(tables.map(\.book) == [.rov, .crane])
        #expect(rovTable.columns.map(\.title) == [
            "Date", "Start–End", "Vessel / ROV system", "Job type", "Dives", "Piloting hours"
        ])
        #expect(rovTable.rows.map { $0.cells[2] } == ["Vessel A · System A", "Vessel B · System B"])
        #expect(rovTable.rows[0].cells[3] == "Inspection")
        #expect(rovTable.rows[0].cells[4] == "3")
        #expect(rovTable.rows[0].cells[5] == ExportFieldText.hours(5.5))
        #expect(rovTable.rows[0].remarks == "Clear water")
        #expect(rovTable.totalHours == 7.5)

        #expect(!craneTable.columns.map(\.title).contains("Max lift (t)"))
        #expect(craneTable.columns.map(\.title) == [
            "Date", "Start–End", "Vessel / Crane", "Lift type", "Lift weight (t)", "Day/Night", "Hours"
        ])
        #expect(craneTable.rows.map { $0.cells[2] } == ["Crane Vessel · G3", "Crane Vessel · G5"])
        #expect(craneTable.rows[0].cells[3] == "Deck, Subsea")
        #expect(craneTable.rows[0].cells[4] == ExportFieldText.blank)
        #expect(craneTable.rows[1].cells[4] == ExportFieldText.tonnes(12.5))
        #expect(craneTable.rows[1].cells[4].hasSuffix(" t"))
        #expect(craneTable.rows[1].cells[5] == "Night")
        #expect(craneTable.rows[0].cells[6] == ExportFieldText.hours(2.25))
        #expect(craneTable.totalHours == 3.25)

        let snapshot = ExportAggregator.snapshot(
            dp: [], moves: [],
            rov: [rovLate, outside, rovEarly],
            crane: [craneLate, craneEarly],
            filter: filter, calendar: calendar
        )
        #expect(rovTable.totalHours == snapshot.rovHours)
        #expect(craneTable.totalHours == snapshot.craneHours)
        #expect(rovTable.rows.map(\.hours).reduce(0, +) == rovTable.totalHours)
        #expect(craneTable.rows.map(\.hours).reduce(0, +) == craneTable.totalHours)
    }

    @Test func emptyPeriodSaysNoEntriesAndStillTotalsZero() {
        let filter = ExportDateFilter(quickRange: nil, from: date(2020, 1, 1), to: date(2020, 1, 7))
        let dp = DPEntry(source: .manual, date: date(2026, 6, 1), durationHours: 4, vessel: "Now")
        let books = ExportBookSelection()
        let tables = ExportBookTables.make(
            books: books, filter: filter,
            dp: [dp], moves: [], rov: [], crane: [],
            calendar: calendar, locale: locale
        )
        #expect(tables.map(\.title) == [
            "DP entries", "Anchor handling entries", "ROV entries", "Crane entries"
        ])
        #expect(tables.allSatisfy { $0.rows.isEmpty && $0.totalHours == 0 })
        #expect(ExportTableCopy.empty == "No entries")

        let pages = ExportPagePlan.paginate(books: books, tables: tables, metrics: .a4)
        let kinds = pages.flatMap(\.items).map(\.kind)
        #expect(kinds.contains(.empty(.dp)))
        #expect(kinds.contains(.empty(.anchorHandling)))
        #expect(kinds.contains(.empty(.rov)))
        #expect(kinds.contains(.empty(.crane)))
        #expect(kinds.last == .disclaimer)
    }

    @Test func unselectedBooksAreOmitted() {
        let filter = ExportDateFilter(quickRange: .allTime, from: nil, to: nil)
        let books = ExportBookSelection(dp: true, anchorHandling: false, rov: false, crane: false)
        let tables = ExportBookTables.make(
            books: books, filter: filter,
            dp: [], moves: [RigMove(rigName: "R", date: date(2026, 1, 1))],
            rov: [ROVEntry(date: date(2026, 1, 1))],
            crane: [CraneEntry(date: date(2026, 1, 1))],
            calendar: calendar
        )
        #expect(tables.map(\.book) == [.dp])
    }

    // MARK: - Pagination

    @Test func rowHeightKeepsRemarksWithTheRow() {
        let metrics = ExportPageMetrics.a4
        let columns = ExportColumns.dp
        let cells = Array(repeating: "A", count: columns.count)
        let plain = ExportTableRow(id: UUID(), cells: cells, hours: 1, hoursAreBlank: false, remarks: nil)
        let short = ExportTableRow(id: UUID(), cells: cells, hours: 1, hoursAreBlank: false, remarks: "Swell")
        let long = ExportTableRow(
            id: UUID(),
            cells: cells,
            hours: 1,
            hoursAreBlank: false,
            remarks: String(repeating: "Full remark text that wraps across the page. ", count: 12)
        )
        let plainHeight = ExportTextLayout.rowHeight(row: plain, columns: columns, metrics: metrics)
        let shortHeight = ExportTextLayout.rowHeight(row: short, columns: columns, metrics: metrics)
        let longHeight = ExportTextLayout.rowHeight(row: long, columns: columns, metrics: metrics)
        #expect(shortHeight > plainHeight)
        #expect(longHeight > shortHeight)
        #expect(long.remarks?.contains("…") == false)
    }

    @Test func paginationKeepsRemarksRowWholeAndRepeatsTheColumnHeader() {
        var metrics = ExportPageMetrics.a4
        metrics.contentHeightOverride = 250
        metrics.documentHeader = 40
        metrics.continuationHeader = 20
        metrics.summaryHeader = 20
        metrics.summaryRow = 20
        metrics.summaryDPHours = 0
        metrics.summaryBottomGap = 0
        metrics.sectionTitle = 20
        metrics.columnHeader = 20
        metrics.entryRow = 40
        metrics.remarksRow = 14
        metrics.totalRow = 20
        metrics.disclaimer = 30

        let cells = Array(repeating: "A", count: ExportColumns.dp.count)
        let row1 = ExportTableRow(id: UUID(), cells: cells, hours: 1, hoursAreBlank: false, remarks: nil)
        let row2 = ExportTableRow(
            id: UUID(),
            cells: cells,
            hours: 1,
            hoursAreBlank: false,
            remarks: String(repeating: "Wrapped remark. ", count: 40)
        )
        let row3 = ExportTableRow(id: UUID(), cells: cells, hours: 1, hoursAreBlank: false, remarks: nil)
        let table = ExportBookTable(
            book: .dp,
            title: "DP entries",
            columns: ExportColumns.dp,
            rows: [row1, row2, row3],
            totalHours: 3
        )
        var books = ExportBookSelection(dp: false, anchorHandling: false, rov: false, crane: false)
        books.dp = true

        let pages = ExportPagePlan.paginate(books: books, tables: [table], metrics: metrics)
        let placed = pages.flatMap(\.rowIDs)
        #expect(placed == [row1.id, row2.id, row3.id])
        #expect(pages.contains { $0.rowIDs.contains(row2.id) })
        #expect(pages.filter { $0.rowIDs.contains(row2.id) }.count == 1)
        let tall = ExportTextLayout.rowHeight(row: row2, columns: ExportColumns.dp, metrics: metrics)
        let short = ExportTextLayout.rowHeight(row: row1, columns: ExportColumns.dp, metrics: metrics)
        #expect(tall > short)

        for page in pages {
            var seenHeader = false
            for item in page.items {
                switch item.kind {
                case .columnHeader(.dp):
                    seenHeader = true
                case .row(.dp, _):
                    #expect(seenHeader)
                default:
                    break
                }
            }
        }

        #expect(pages.first?.items.first?.kind == .documentHeader)
        #expect(pages.last?.items.last?.kind == .disclaimer)
        let continued = pages[1].items.map(\.kind)
        #expect(continued.first == .continuationHeader)
        #expect(continued.contains(.columnHeader(.dp)))
        #expect(!continued.contains(.sectionTitle(.dp)))
    }
}
