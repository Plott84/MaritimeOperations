import Foundation

/// Inclusive calendar-day window for an export. Days are interpreted in `calendar`'s time zone,
/// which the Export screen passes as the user's current calendar.
struct ExportPeriod: Equatable {
    /// Inclusive start of the first day. Nil with `to == nil` means all time.
    var from: Date?
    /// Inclusive start of the last day.
    var to: Date?

    /// Seven calendar days, both ends inclusive: From is the start of (today − 6 days), To is today.
    static func lastSevenDays(now: Date = .now, calendar: Calendar = .current) -> ExportPeriod {
        let today = calendar.startOfDay(for: now)
        let from = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        return ExportPeriod(from: from, to: today)
    }

    static func thisYear(
        earliestEntry: Date?,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> ExportPeriod {
        let today = calendar.startOfDay(for: now)
        let jan1 = calendar.date(from: DateComponents(
            year: calendar.component(.year, from: now), month: 1, day: 1
        ))!
        let fromDay = calendar.startOfDay(for: jan1)
        let resolvedFrom: Date
        if let earliest = earliestEntry {
            resolvedFrom = max(fromDay, calendar.startOfDay(for: earliest))
        } else {
            resolvedFrom = fromDay
        }
        // A future-dated first entry must not push From past today.
        return ExportPeriod(from: min(resolvedFrom, today), to: today)
    }

    /// Ninety calendar days, both ends inclusive: From is the start of (today − 89 days), To is today.
    static func last90Days(now: Date = .now, calendar: Calendar = .current) -> ExportPeriod {
        let today = calendar.startOfDay(for: now)
        let from = calendar.date(byAdding: .day, value: -89, to: today) ?? today
        return ExportPeriod(from: from, to: today)
    }

    static let allTime = ExportPeriod(from: nil, to: nil)

    /// From cannot land after `ceiling` (the current To, itself not after today).
    static func clampingFrom(_ date: Date, ceiling: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: date)
        let cap = calendar.startOfDay(for: ceiling)
        return min(day, cap)
    }

    /// To cannot land before `floor` (the current From) or after today.
    static func clampingTo(
        _ date: Date,
        floor: Date,
        today: Date,
        calendar: Calendar = .current
    ) -> Date {
        let day = calendar.startOfDay(for: date)
        let lower = calendar.startOfDay(for: floor)
        let upper = calendar.startOfDay(for: today)
        let cap = max(upper, lower)
        return min(max(day, lower), cap)
    }

    /// Whether `date` falls on a calendar day inside this window.
    ///
    /// An entry belongs to the period of its start date (`date`), counted in full.
    /// A watch that starts on the To day and runs past midnight stays in, hours and all.
    /// A watch that starts the day before From stays out, even when it ends on From.
    func contains(_ date: Date, calendar: Calendar = .current) -> Bool {
        if from == nil && to == nil { return true }
        let day = calendar.startOfDay(for: date)
        if let from, day < calendar.startOfDay(for: from) { return false }
        if let to, day > calendar.startOfDay(for: to) { return false }
        return true
    }

    /// "8 Dec 2026 – 14 Dec 2026", or "All time" when both ends are open.
    func periodLine(calendar: Calendar = .current, locale: Locale = .current) -> String {
        if from == nil && to == nil { return "All time" }
        let style = Self.dayStyle(calendar: calendar, locale: locale)
        let fromText = from.map { $0.formatted(style) } ?? "—"
        let toText = to.map { $0.formatted(style) } ?? "—"
        return "\(fromText) – \(toText)"
    }

    static func dayStyle(calendar: Calendar, locale: Locale) -> Date.FormatStyle {
        var style = Date.FormatStyle(date: .abbreviated, time: .omitted)
        style.locale = locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return style
    }

    static func timeStyle(calendar: Calendar, locale: Locale) -> Date.FormatStyle {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.locale = locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return style
    }
}
