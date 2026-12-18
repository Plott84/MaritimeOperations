import SwiftUI

/// The Export date-range card. One instance, at the top of both layouts.
/// Manual dates clear the quick pick. To cannot be earlier than From, and cannot be after today.
struct ExportDateRangeCard: View {
    @Binding var filter: ExportDateFilter
    var earliestEntry: Date?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var calendar: Calendar { .current }
    private var today: Date { calendar.startOfDay(for: .now) }

    private func endOfDay(_ day: Date) -> Date {
        calendar.date(byAdding: DateComponents(day: 1, second: -1), to: calendar.startOfDay(for: day))
            ?? calendar.startOfDay(for: day)
    }

    var body: some View {
        ExportSolidCard {
            ExportEyebrow(title: "DATE RANGE", systemImage: "calendar")
            dateRow(title: "From", isFrom: true)
            dateRow(title: "To", isFrom: false)
            Text("Quick range")
                .font(.caption.weight(.semibold))
                .foregroundStyle(ExportTokens.secondary)
                .padding(.top, 10)
            chips
            Text("All time clears the date filter.")
                .font(.caption2)
                .foregroundStyle(ExportTokens.secondary)
                .padding(.top, 6)
        }
    }

    /// xxxLarge and the accessibility sizes wrap the pickers and chips onto their own lines.
    private var stacksControls: Bool {
        dynamicTypeSize >= .xxxLarge
    }

    private var chips: some View {
        let layout = stacksControls
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 7))
            : AnyLayout(HStackLayout(spacing: 7))
        return layout {
            ForEach(ExportQuickRange.allCases) { range in
                chip(range)
            }
        }
    }

    private func dateRow(title: String, isFrom: Bool) -> some View {
        let spoken = isFrom ? "Export from date" : "Export to date"
        return dateRowStack(title: title, spoken: spoken, isFrom: isFrom, vertical: stacksControls)
            .padding(.vertical, 6)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(ExportTokens.cardBorder)
                    .frame(height: 1)
            }
    }

    private func dateRowStack(title: String, spoken: String, isFrom: Bool, vertical: Bool) -> some View {
        let label = Text(title)
            .font(.body.weight(.medium))
            .foregroundStyle(ExportTokens.secondary)
            .accessibilityHidden(true)
        let control = dateControl(spoken: spoken, isFrom: isFrom)
        return Group {
            if vertical {
                VStack(alignment: .leading, spacing: 4) {
                    label
                    control
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack {
                    label
                    Spacer(minLength: 8)
                    control
                }
            }
        }
    }

    @ViewBuilder
    private func dateControl(spoken: String, isFrom: Bool) -> some View {
        if filter.isAllTime {
            Text("All")
                .font(.body.weight(.semibold))
                .foregroundStyle(ExportTokens.text)
                .accessibilityLabel(spoken)
                .accessibilityValue("All")
        } else {
            datePicker(spoken: spoken, isFrom: isFrom)
        }
    }

    private func datePicker(spoken: String, isFrom: Bool) -> some View {
        let fromBound = calendar.startOfDay(for: filter.from ?? today)
        let toBound = calendar.startOfDay(for: filter.to ?? today)
        // End of the calendar day, so a date-only picker can still select that day.
        let toEnd = endOfDay(toBound)
        let todayEnd = endOfDay(today)
        let lower = min(fromBound, todayEnd)
        let upper = max(lower, todayEnd)
        return Group {
            if isFrom {
                DatePicker(
                    spoken,
                    selection: Binding(
                        get: { fromBound },
                        set: { filter.setFromManually($0) }
                    ),
                    in: ...toEnd,
                    displayedComponents: .date
                )
            } else {
                DatePicker(
                    spoken,
                    selection: Binding(
                        get: { min(max(toBound, lower), upper) },
                        set: { filter.setToManually($0) }
                    ),
                    in: lower...upper,
                    displayedComponents: .date
                )
            }
        }
        .labelsHidden()
        .datePickerStyle(.compact)
        .colorScheme(.dark)
        .datePickerChrome()
        .accessibilityLabel(spoken)
        .accessibilityIdentifier(isFrom ? "exportFromDate" : "exportToDate")
    }

    private func chip(_ range: ExportQuickRange) -> some View {
        let on = filter.quickRange == range
        return Button {
            filter = ExportDateFilter.applied(range, earliestEntry: earliestEntry)
        } label: {
            Text(range.title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(on ? AppTheme.onTeal : ExportTokens.secondary)
                .background(on ? AppTheme.teal : ExportTokens.chipFill, in: Capsule())
                .overlay(Capsule().stroke(on ? AppTheme.teal : ExportTokens.fieldBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(range.title)
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("exportChip_\(range.rawValue)")
    }
}
