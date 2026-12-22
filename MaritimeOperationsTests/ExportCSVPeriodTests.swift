import Testing
import Foundation
@testable import MaritimeOperations

/// CSV uses the same `ExportPeriod.contains` rule as the PDF: the start date, counted in full.
@MainActor
struct ExportCSVPeriodTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private let books = ExportBookSelection(dp: true, anchorHandling: false, rov: false, crane: false)

    @Test func sevenDayCSVKeepsTheToDayMidnightCrossingInFull() throws {
        let from = date(2026, 12, 9)
        let to = date(2026, 12, 15)
        let filter = ExportDateFilter(quickRange: nil, from: from, to: to)
        let onTo = DPEntry(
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
        let inside = DPEntry(
            source: .manual,
            date: date(2026, 12, 10, 8, 0),
            durationHours: 2,
            vessel: "Inside"
        )
        let after = DPEntry(
            source: .manual,
            date: date(2026, 12, 16, 12, 0),
            durationHours: 5,
            vessel: "After"
        )
        let entries = [beforeFrom, onTo, after, inside]
        let payload = try csvPayload(entries, filter: filter)

        let kept = entries.filter { filter.period.contains($0.date, calendar: calendar) }
        #expect(Set(payload.dp.map(\.id)) == Set(kept.map(\.id)))
        #expect(payload.dp.map(\.vessel).sorted() == ["Inside", "On To"])
        #expect(payload.dp.first { $0.vessel == "On To" }?.durationHours == 8)
        #expect(payload.exportSnapshot().dpHours == 10)
        #expect(payload.exportSnapshot().dpEntries == 2)
    }

    @Test func emptyRangeCSVExportsNoEntries() throws {
        let filter = ExportDateFilter(quickRange: nil, from: date(2020, 1, 1), to: date(2020, 1, 7))
        let entry = DPEntry(source: .manual, date: date(2026, 12, 15, 23, 0), durationHours: 8, vessel: "Later")
        let payload = try csvPayload([entry], filter: filter)
        #expect(payload.dp.isEmpty)
        #expect(payload.exportSnapshot().dpEntries == 0)
        #expect(payload.exportSnapshot().dpHours == 0)
        #expect(!filter.period.contains(entry.date, calendar: calendar))
    }

    @Test func allTimeCSVExportsEveryEntry() throws {
        let filter = ExportDateFilter.applied(.allTime, earliestEntry: nil, now: date(2026, 12, 15), calendar: calendar)
        let early = DPEntry(source: .manual, date: date(2019, 1, 1, 23, 0), durationHours: 3, vessel: "Old")
        let late = DPEntry(source: .manual, date: date(2026, 12, 15, 23, 0), durationHours: 8, vessel: "New")
        let payload = try csvPayload([early, late], filter: filter)
        #expect(filter.period.contains(early.date, calendar: calendar))
        #expect(filter.period.contains(late.date, calendar: calendar))
        #expect(Set(payload.dp.map(\.id)) == Set([early.id, late.id]))
        #expect(payload.exportSnapshot().dpHours == 11)
    }

    private func csvPayload(_ entries: [DPEntry], filter: ExportDateFilter) throws -> ImportPayload {
        let csv = try ImportExchange.encodeCSV(
            books: books, filter: filter, dp: entries, moves: [], rov: [], crane: [], calendar: calendar
        )
        return try ImportExchange.parse(data: Data(csv.utf8), filename: "export.csv")
    }
}
