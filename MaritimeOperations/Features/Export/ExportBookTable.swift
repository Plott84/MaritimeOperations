import Foundation

/// QA empty-table wording. One string for every logbook.
enum ExportTableCopy {
    static let empty = "No entries"
}

/// Shared cell text for the entries tables. Hours match the summary (`ExportSnapshot.hoursText`).
enum ExportFieldText {
    static let blank = "—"

    static func day(_ date: Date, calendar: Calendar, locale: Locale) -> String {
        date.formatted(ExportPeriod.dayStyle(calendar: calendar, locale: locale))
    }

    static func startEnd(
        start: Date?,
        end: Date?,
        calendar: Calendar,
        locale: Locale
    ) -> String {
        let style = ExportPeriod.timeStyle(calendar: calendar, locale: locale)
        switch (start, end) {
        case let (start?, end?):
            return "\(start.formatted(style)) – \(end.formatted(style))"
        case let (start?, nil):
            return start.formatted(style)
        case let (nil, end?):
            return end.formatted(style)
        default:
            return blank
        }
    }

    static func orBlank(_ raw: String?) -> String {
        let trimmed = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? blank : trimmed
    }

    /// DP column. Both `mode` and `activityCode` are real; show whichever is set.
    static func modeOrActivity(mode: String?, activityCode: String?) -> String {
        let modeText = (mode ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let activity = ActivityCodeExport.text(for: activityCode)
        let parts = [modeText, activity].filter { !$0.isEmpty }
        return parts.isEmpty ? blank : parts.joined(separator: " · ")
    }

    /// Anchor IDs when the row has them, otherwise the anchor line count. Both are stored.
    static func anchors(ids: String?, lineCount: Int) -> String {
        let trimmed = (ids ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if lineCount > 0 { return String(lineCount) }
        return blank
    }

    static func metres(_ value: Double?) -> String {
        guard let value else { return blank }
        return "\(value.formatted(.number.precision(.fractionLength(0...1)))) m"
    }

    /// Crane stores lift weight (`liftWeightTonnes`), not a separate max-lift figure.
    static func tonnes(_ value: Double?) -> String {
        guard let value else { return blank }
        return "\(value.formatted(.number.precision(.fractionLength(0...1)))) t"
    }

    static func count(_ value: Int?) -> String {
        guard let value else { return blank }
        return String(value)
    }

    /// One grey line under the row. Newlines become spaces; long text is cut.
    static func remarks(_ raw: String?, limit: Int = 160) -> String? {
        let flattened = (raw ?? "")
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !flattened.isEmpty else { return nil }
        guard flattened.count > limit else { return flattened }
        let end = flattened.index(flattened.startIndex, offsetBy: limit)
        let prefix = flattened[..<end].trimmingCharacters(in: .whitespacesAndNewlines)
        return prefix + "…"
    }

    static func hours(_ value: Double) -> String {
        ExportSnapshot.hoursText(value)
    }
}

struct ExportColumn: Equatable, Identifiable {
    var id: String
    var title: String
    var isHours: Bool = false
    var trailing: Bool = false
}

/// Column titles are the fields each model actually stores.
/// Crane has no max-lift property: the tonnes column is Lift weight (`liftWeightTonnes`).
/// ROV and Crane have no separate start field: Start–End uses `date` as the start.
enum ExportColumns {
    static let dp: [ExportColumn] = [
        ExportColumn(id: "date", title: "Date"),
        ExportColumn(id: "span", title: "Start–End"),
        ExportColumn(id: "vessel", title: "Vessel"),
        ExportColumn(id: "class", title: "DP class"),
        ExportColumn(id: "mode", title: "Mode or activity"),
        ExportColumn(id: "hours", title: "Hours", isHours: true, trailing: true)
    ]

    static let anchorHandling: [ExportColumn] = [
        ExportColumn(id: "date", title: "Date"),
        ExportColumn(id: "span", title: "Start–End"),
        ExportColumn(id: "rig", title: "Rig / Vessel"),
        ExportColumn(id: "job", title: "Job type"),
        ExportColumn(id: "anchors", title: "Anchors"),
        ExportColumn(id: "depth", title: "Water depth"),
        ExportColumn(id: "hours", title: "Hours", isHours: true, trailing: true)
    ]

    static let rov: [ExportColumn] = [
        ExportColumn(id: "date", title: "Date"),
        ExportColumn(id: "span", title: "Start–End"),
        ExportColumn(id: "vessel", title: "Vessel / ROV system"),
        ExportColumn(id: "job", title: "Job type"),
        ExportColumn(id: "dives", title: "Dives", trailing: true),
        ExportColumn(id: "hours", title: "Piloting hours", isHours: true, trailing: true)
    ]

    static let crane: [ExportColumn] = [
        ExportColumn(id: "date", title: "Date"),
        ExportColumn(id: "span", title: "Start–End"),
        ExportColumn(id: "vessel", title: "Vessel / Crane"),
        ExportColumn(id: "lift", title: "Lift type"),
        ExportColumn(id: "weight", title: "Lift weight (t)", trailing: true),
        ExportColumn(id: "watch", title: "Day/Night"),
        ExportColumn(id: "hours", title: "Hours", isHours: true, trailing: true)
    ]

    static func columns(for book: LogBook) -> [ExportColumn] {
        switch book {
        case .dp: return dp
        case .anchorHandling: return anchorHandling
        case .rov: return rov
        case .crane: return crane
        }
    }
}

struct ExportTableRow: Equatable, Identifiable {
    var id: UUID
    var cells: [String]
    /// Hours added into the Total row. Nil stored hours contribute 0, matching the summary.
    var hours: Double
    var hoursAreBlank: Bool
    var remarks: String?
}

struct ExportBookTable: Equatable, Identifiable {
    var book: LogBook
    var title: String
    var columns: [ExportColumn]
    var rows: [ExportTableRow]
    var totalHours: Double

    var id: LogBook { book }

    func totalCells() -> [String] {
        columns.enumerated().map { index, column in
            if index == 0 { return "Total" }
            if column.isHours { return ExportFieldText.hours(totalHours) }
            return ""
        }
    }
}

/// Builds one entries table per selected logbook. Filtering and ordering live here, not in the view.
enum ExportBookTables {
    static func make(
        books: ExportBookSelection,
        filter: ExportDateFilter,
        dp: [DPEntry],
        moves: [RigMove],
        rov: [ROVEntry],
        crane: [CraneEntry],
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> [ExportBookTable] {
        books.selectedBooks.map { book in
            switch book {
            case .dp:
                return table(book, columns: ExportColumns.dp, rows: dpRows(dp, filter: filter, calendar: calendar, locale: locale))
            case .anchorHandling:
                return table(book, columns: ExportColumns.anchorHandling, rows: anchorRows(moves, filter: filter, calendar: calendar, locale: locale))
            case .rov:
                return table(book, columns: ExportColumns.rov, rows: rovRows(rov, filter: filter, calendar: calendar, locale: locale))
            case .crane:
                return table(book, columns: ExportColumns.crane, rows: craneRows(crane, filter: filter, calendar: calendar, locale: locale))
            }
        }
    }

    private static func table(_ book: LogBook, columns: [ExportColumn], rows: [ExportTableRow]) -> ExportBookTable {
        ExportBookTable(
            book: book,
            title: "\(book.title) entries",
            columns: columns,
            rows: rows,
            totalHours: rows.reduce(0) { $0 + $1.hours }
        )
    }

    private static func dpRows(
        _ entries: [DPEntry],
        filter: ExportDateFilter,
        calendar: Calendar,
        locale: Locale
    ) -> [ExportTableRow] {
        // Same rule as the summary: membership is `date` (the start day), and `durationHours` counts in full.
        sorted(entries.filter { filter.contains($0.date, calendar: calendar) }, date: \.date, created: \.createdAt, id: \.id)
            .map { entry in
                let hours = entry.durationHours
                return ExportTableRow(
                    id: entry.id,
                    cells: [
                        ExportFieldText.day(entry.date, calendar: calendar, locale: locale),
                        ExportFieldText.startEnd(start: entry.startTime, end: entry.endTime, calendar: calendar, locale: locale),
                        ExportFieldText.orBlank(entry.vessel),
                        ExportFieldText.orBlank(entry.dpClassLabel),
                        ExportFieldText.modeOrActivity(mode: entry.mode, activityCode: entry.activityCode),
                        ExportFieldText.hours(hours)
                    ],
                    hours: hours,
                    hoursAreBlank: false,
                    remarks: ExportFieldText.remarks(entry.notes)
                )
            }
    }

    private static func anchorRows(
        _ moves: [RigMove],
        filter: ExportDateFilter,
        calendar: Calendar,
        locale: Locale
    ) -> [ExportTableRow] {
        sorted(moves.filter { filter.contains($0.date, calendar: calendar) }, date: \.date, created: \.createdAt, id: \.id)
            .map { move in
                let worked = move.workedHours
                return ExportTableRow(
                    id: move.id,
                    cells: [
                        ExportFieldText.day(move.date, calendar: calendar, locale: locale),
                        ExportFieldText.startEnd(start: move.startTime, end: move.endTime, calendar: calendar, locale: locale),
                        ExportFieldText.orBlank(move.rigVesselLine),
                        move.ahJobType.label,
                        ExportFieldText.anchors(ids: move.ahAnchorIDs, lineCount: move.anchorLineCount),
                        ExportFieldText.metres(move.ahWaterDepthM),
                        hoursText(worked)
                    ],
                    hours: worked ?? 0,
                    hoursAreBlank: worked == nil,
                    remarks: ExportFieldText.remarks(move.notes)
                )
            }
    }

    private static func rovRows(
        _ entries: [ROVEntry],
        filter: ExportDateFilter,
        calendar: Calendar,
        locale: Locale
    ) -> [ExportTableRow] {
        sorted(entries.filter { filter.contains($0.date, calendar: calendar) }, date: \.date, created: \.createdAt, id: \.id)
            .map { entry in
                let piloting = entry.pilotingHours
                return ExportTableRow(
                    id: entry.id,
                    cells: [
                        ExportFieldText.day(entry.date, calendar: calendar, locale: locale),
                        ExportFieldText.startEnd(start: entry.date, end: entry.endTime, calendar: calendar, locale: locale),
                        ExportFieldText.orBlank(entry.vesselSystemLine),
                        ExportFieldText.orBlank(entry.jobType?.label),
                        ExportFieldText.count(entry.dives),
                        hoursText(piloting)
                    ],
                    hours: piloting ?? 0,
                    hoursAreBlank: piloting == nil,
                    remarks: ExportFieldText.remarks(entry.remarks)
                )
            }
    }

    private static func craneRows(
        _ entries: [CraneEntry],
        filter: ExportDateFilter,
        calendar: Calendar,
        locale: Locale
    ) -> [ExportTableRow] {
        sorted(entries.filter { filter.contains($0.date, calendar: calendar) }, date: \.date, created: \.createdAt, id: \.id)
            .map { entry in
                let operated = entry.hoursOperated
                let lifts = CraneLiftType.allCases.filter { entry.liftTypes.contains($0) }.map(\.label)
                return ExportTableRow(
                    id: entry.id,
                    cells: [
                        ExportFieldText.day(entry.date, calendar: calendar, locale: locale),
                        ExportFieldText.startEnd(start: entry.date, end: entry.endTime, calendar: calendar, locale: locale),
                        ExportFieldText.orBlank(entry.vesselCraneLine),
                        lifts.isEmpty ? ExportFieldText.blank : lifts.joined(separator: ", "),
                        ExportFieldText.tonnes(entry.liftWeightTonnes),
                        ExportFieldText.orBlank(entry.dayNight?.label),
                        hoursText(operated)
                    ],
                    hours: operated ?? 0,
                    hoursAreBlank: operated == nil,
                    remarks: ExportFieldText.remarks(entry.remarks)
                )
            }
    }

    /// Optional.map would pass `hours` into a nonisolated closure and warn.
    private static func hoursText(_ hours: Double?) -> String {
        guard let hours else { return ExportFieldText.blank }
        return ExportFieldText.hours(hours)
    }

    private static func sorted<T>(
        _ rows: [T],
        date: (T) -> Date,
        created: (T) -> Date,
        id: (T) -> UUID
    ) -> [T] {
        rows.sorted { lhs, rhs in
            let left = date(lhs)
            let right = date(rhs)
            if left != right { return left < right }
            let leftCreated = created(lhs)
            let rightCreated = created(rhs)
            if leftCreated != rightCreated { return leftCreated < rightCreated }
            return id(lhs).uuidString < id(rhs).uuidString
        }
    }
}
