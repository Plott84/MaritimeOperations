import SwiftUI
import UIKit

// Shared pieces for the ROV and Crane books and forms. Built from the AH components
// (AHSectionCard, AHFieldRow, AHValueText, AHChip, AHFlowLayout, AHTag) and copied from the
// AH form/book so all books look and behave the same. Identifiers use the book's prefix
// ("rov", "crane") in the AH style: rovVessel, rovPositionPicker, craneSave, …

// MARK: - When

/// Start, End and the calculated Duration well. Same layout as the AH form's "When" card.
struct LogWhenCard: View {
    @Binding var start: Date
    @Binding var end: Date
    /// Identifier prefix, e.g. "rov" → rovStart, rovEnd, rovDuration.
    let idPrefix: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        AHSectionCard(title: "When", systemImage: "calendar") {
            AHFieldRow(title: "Start") {
                DatePicker("Start", selection: $start, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .datePickerChrome()
                    .accessibilityLabel("Start")
                    .accessibilityIdentifier("\(idPrefix)Start")
            }
            AHFieldRow(title: "End") {
                DatePicker("End", selection: $end, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .datePickerChrome()
                    .accessibilityLabel("End")
                    .accessibilityIdentifier("\(idPrefix)End")
            }
            durationLayout {
                Label {
                    Text("Duration")
                } icon: {
                    Image(systemName: "clock")
                        .accessibilityHidden(true)
                }
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 8)
                }
                HStack(spacing: 8) {
                    Text(durationCopy)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("\(idPrefix)Duration")
                    AHTag(title: "auto")
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(AppTheme.fieldBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
            .padding(.top, 8)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Duration, \(durationCopy), calculated")
        }
    }

    private var durationLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 8))
    }

    private var durationCopy: String {
        AHFormat.duration(start: start, end: end) ?? "End is before start"
    }
}

extension View {
    /// Folded Duo's keyboard covers the lower form tiles. Scroll the focused field to the centre.
    /// The field's `.id` must be the same value as its focus case.
    /// Scrolls again after the keyboard height settles, because the first scroll can run
    /// before the keyboard (and its Done bar) has taken its final frame.
    func scrollToFocusedField<Field: Hashable>(_ field: Field?, proxy: ScrollViewProxy) -> some View {
        modifier(ScrollFocusedFieldModifier(field: field, proxy: proxy))
    }
}

/// Keeps the focused field above the software keyboard on a short screen.
private struct ScrollFocusedFieldModifier<Field: Hashable>: ViewModifier {
    var field: Field?
    var proxy: ScrollViewProxy
    /// Extra scroll room so a field near the bottom of the form can rise above the keyboard.
    @State private var keyboardOverlap: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, keyboardOverlap, for: .scrollContent)
            .onChange(of: field) { _, _ in
                revealFocusedField()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
                keyboardOverlap = Self.overlap(from: note)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { note in
                keyboardOverlap = Self.overlap(from: note)
                revealFocusedField()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidChangeFrameNotification)) { note in
                keyboardOverlap = Self.overlap(from: note)
                revealFocusedField()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardOverlap = 0
            }
    }

    /// Centre the field now, and again on the next turn once the keyboard inset has laid out.
    private func revealFocusedField() {
        guard let field else { return }
        let proxy = proxy
        withAnimation {
            proxy.scrollTo(field, anchor: .center)
        }
        DispatchQueue.main.async {
            withAnimation {
                proxy.scrollTo(field, anchor: .center)
            }
        }
    }

    /// How far the keyboard, including its Done bar, reaches up the key window.
    private static func overlap(from notification: Notification) -> CGFloat {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              frame.minY.isFinite, frame.height.isFinite else { return 0 }
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
        let windowHeight = windows.first(where: \.isKeyWindow)?.bounds.height
            ?? windows.first?.bounds.height
            ?? frame.maxY
        guard windowHeight.isFinite else { return 0 }
        return (windowHeight - frame.minY).layoutDimension
    }
}

// MARK: - Job rows

/// Inline text field on the right of an AHFieldRow (left-aligned at Accessibility sizes).
/// `Field` is the focus value. A shared `Bool` still works: pass `field: true`.
struct LogInlineTextField<Field: Hashable>: View {
    let title: String
    @Binding var text: String
    var prompt = "Not set"
    let identifier: String
    var focus: FocusState<Field?>.Binding
    var field: Field
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        TextField(title, text: $text, prompt: Text(prompt).foregroundStyle(AppTheme.textSecondary))
            .textFieldStyle(.plain)
            .textInputAutocapitalization(.words)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.textPrimary)
            .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
            .focused(focus, equals: field)
            .accessibilityIdentifier(identifier)
    }
}

extension LogInlineTextField where Field == Bool {
    init(title: String, text: Binding<String>, prompt: String = "Not set", identifier: String, focus: FocusState<Bool?>.Binding) {
        self.init(title: title, text: text, prompt: prompt, identifier: identifier, focus: focus, field: true)
    }
}

/// Vessel row: text field plus "Pick a logged ship" (ships from all four books).
struct LogVesselRow<Field: Hashable>: View {
    @Binding var vessel: String
    let shipNames: [String]
    let idPrefix: String
    var focus: FocusState<Field?>.Binding
    var field: Field
    @State private var showShipPicker = false

    var body: some View {
        AHFieldRow(title: "Vessel") {
            HStack(spacing: 8) {
                LogInlineTextField(title: "Vessel", text: $vessel, identifier: "\(idPrefix)Vessel", focus: focus, field: field)
                if !shipNames.isEmpty {
                    Button {
                        showShipPicker = true
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Pick a logged ship")
                    .accessibilityIdentifier("\(idPrefix)PickLoggedShip")
                }
            }
        }
        .sheet(isPresented: $showShipPicker) {
            ShipPickerSheet(names: shipNames) { name in
                vessel = name
            }
        }
    }
}

extension LogVesselRow where Field == Bool {
    init(vessel: Binding<String>, shipNames: [String], idPrefix: String, focus: FocusState<Bool?>.Binding) {
        self.init(vessel: vessel, shipNames: shipNames, idPrefix: idPrefix, focus: focus, field: true)
    }
}

/// Position menu for any LogPositionChoice list (CrewRank for Crane, ROVGrade for ROV), stored
/// as its raw value ("" = grey "Not set"). A value not in the list (older data) still shows.
struct LogPositionRow<Choice: LogPositionChoice>: View {
    @Binding var raw: String
    let options: [Choice]
    let idPrefix: String

    private var selected: Choice? { options.first { $0.rawValue == raw } }

    var body: some View {
        AHFieldRow(title: "Position") {
            Menu {
                Picker("Position", selection: $raw) {
                    Text("Not set").tag("")
                    if !raw.isEmpty, selected == nil {
                        Text(raw).tag(raw)
                    }
                    ForEach(options) { value in
                        Text(value.pickerLabel).tag(value.rawValue)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    AHValueText(value: selected?.pickerLabel ?? raw)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .accessibilityLabel("Position")
            .accessibilityValue(raw.isEmpty ? "Not set" : (selected?.spokenName ?? raw))
            .accessibilityIdentifier("\(idPrefix)PositionPicker")
        }
    }
}

/// Text row shown under a picker while "Other" is picked. Save stays disabled while it's blank.
struct LogOtherTextRow<Field: Hashable>: View {
    let title: String
    @Binding var text: String
    let identifier: String
    var focus: FocusState<Field?>.Binding
    var field: Field

    var body: some View {
        AHFieldRow(title: title) {
            LogInlineTextField(title: title, text: $text, prompt: "Required", identifier: identifier, focus: focus, field: field)
                .accessibilityHint("Required while Other is picked.")
        }
    }
}

extension LogOtherTextRow where Field == Bool {
    init(title: String, text: Binding<String>, identifier: String, focus: FocusState<Bool?>.Binding) {
        self.init(title: title, text: text, identifier: identifier, focus: focus, field: true)
    }
}

/// Menu picker for an optional enum (e.g. Crane type). Grey "Not set" when nil.
struct LogMenuPicker<Option: Identifiable & Hashable>: View {
    let title: String
    let options: [Option]
    @Binding var selection: Option?
    let label: (Option) -> String
    var spokenLabel: ((Option) -> String)? = nil
    let identifier: String

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                Text("Not set").tag(Option?.none)
                ForEach(options) { option in
                    Text(label(option)).tag(Option?.some(option))
                }
            }
        } label: {
            HStack(spacing: 4) {
                AHValueText(value: selection.map(label))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .accessibilityLabel(title)
        .accessibilityValue(selection.map { spokenLabel?($0) ?? label($0) } ?? "Not set")
        .accessibilityIdentifier(identifier)
    }
}

/// Small grey caption label above a control ("Job type", "Lift type").
struct LogFieldCaption: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Small grey note under a field ("Name only. No coordinates.").
struct LogFieldNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(AppTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Choices

/// Single choice that wraps onto more lines (ROV job type, Crane mode). Selected = teal fill,
/// a second tap clears it back to "not set". Full-width stacked list at Accessibility sizes.
struct LogChoiceFlow<Option: Identifiable & Hashable>: View {
    let options: [Option]
    @Binding var selection: Option?
    let label: (Option) -> String
    var spokenLabel: ((Option) -> String)? = nil
    let identifier: (Option) -> String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 4) {
                    ForEach(options) { option in
                        button(option, fullWidth: true)
                    }
                }
            } else {
                AHFlowLayout(spacing: 4) {
                    ForEach(options) { option in
                        button(option, fullWidth: false)
                    }
                }
            }
        }
        .padding(3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppTheme.fieldBorder, lineWidth: 1)
        }
    }

    private func button(_ option: Option, fullWidth: Bool) -> some View {
        let selected = selection == option
        return Button {
            selection = selected ? nil : option
        } label: {
            Text(label(option))
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 36)
                .padding(.horizontal, 12)
                .padding(.vertical, 2)
                .foregroundStyle(selected ? AppTheme.onTeal : AppTheme.textSecondary)
                .background(
                    selected ? AppTheme.teal : Color.clear,
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenLabel?(option) ?? label(option))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(selected ? "Double-tap to clear." : "")
        .accessibilityIdentifier(identifier(option))
    }
}

/// Multi-select chips (ROV tasks, Crane lift types), wrapping. Uses AHChip.
struct LogChipSet<Option: Identifiable & Hashable>: View {
    let options: [Option]
    @Binding var selection: Set<Option>
    let label: (Option) -> String
    var spokenLabel: ((Option) -> String)? = nil
    let identifier: (Option) -> String

    var body: some View {
        AHFlowLayout(spacing: 8) {
            ForEach(options) { option in
                AHChip(
                    title: label(option),
                    spokenTitle: spokenLabel?(option),
                    isOn: selection.contains(option),
                    identifier: identifier(option)
                ) {
                    if selection.contains(option) {
                        selection.remove(option)
                    } else {
                        selection.insert(option)
                    }
                }
            }
        }
    }
}

// MARK: - Remarks

struct LogRemarksField<Field: Hashable>: View {
    @Binding var text: String
    let identifier: String
    var focus: FocusState<Field?>.Binding
    var field: Field

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LogFieldCaption(title: "Remarks")
            TextField("Remarks", text: $text, prompt: Text("Own notes, in your own words").foregroundStyle(AppTheme.textSecondary), axis: .vertical)
                .textFieldStyle(.plain)
                .textInputAutocapitalization(.sentences)
                .lineLimit(3...8)
                .focused(focus, equals: field)
                .padding(12)
                .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AppTheme.fieldBorder, lineWidth: 1)
                }
                .accessibilityIdentifier(identifier)
        }
        .padding(.top, 6)
    }
}

extension LogRemarksField where Field == Bool {
    init(text: Binding<String>, identifier: String, focus: FocusState<Bool?>.Binding) {
        self.init(text: text, identifier: identifier, focus: focus, field: true)
    }
}

// MARK: - Form header

/// Small book line under the form title ("ROV" with its icon).
struct LogFormBookHeader: View {
    let book: LogBook

    var body: some View {
        Label {
            Text(book.title)
        } icon: {
            LogBookIcon(book: book, scale: 0.8)
                .foregroundStyle(AppTheme.teal)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(AppTheme.textPrimary.opacity(0.85))
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(book.spokenTitle) book")
    }
}

// MARK: - Book screen pieces

/// Soft B empty book: icon, exact title and body, one teal CTA at least 44 pt tall.
struct BookEmptyCard: View {
    let book: LogBook
    var onAction: () -> Void

    private var copy: BookEmptyCopy { .of(book) }

    var body: some View {
        GlassCard {
            VStack(spacing: 14) {
                LogBookIcon(book: book, scale: 1.35)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(AppTheme.teal)
                    .frame(width: 64, height: 64)
                    .background(AppTheme.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .accessibilityHidden(true)

                Text(copy.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("bookEmptyTitle_\(book.rawValue)")

                Text(copy.message)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: onAction) {
                    HStack(spacing: 8) {
                        Image(systemName: copy.opensMainTimer ? "play.fill" : "plus")
                            .accessibilityHidden(true)
                        Text(copy.cta)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.headline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppTheme.onTeal)
                .background(AppTheme.teal, in: Capsule())
                .accessibilityIdentifier(copy.accessibilityIdentifier)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }
}

/// Header card at the top of a book: caps eyebrow, title, row count, "New entry" pill.
struct LogBookHeaderCard: View {
    let book: LogBook
    let heading: String
    let count: Int
    let idPrefix: String
    let addLabel: String
    var onAdd: () -> Void

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label {
                    Text(book.title.uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.1)
                } icon: {
                    LogBookIcon(book: book, scale: 0.75)
                }
                .foregroundStyle(AppTheme.teal)
                .accessibilityAddTraits(.isHeader)

                HStack(alignment: .firstTextBaseline) {
                    Text(heading)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    Text(LogBookStats.entriesText(count))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.3), in: Capsule())
                        .overlay(Capsule().stroke(AppTheme.fieldBorder, lineWidth: 1))
                        .accessibilityIdentifier("\(idPrefix)RowCount")
                }
                Text("Newest first.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)

                Button(action: onAdd) {
                    Label("New entry", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppTheme.textPrimary)
                .background(AppTheme.surfaceElevated, in: Capsule())
                .overlay(Capsule().strokeBorder(AppTheme.fieldBorder, lineWidth: 1))
                .accessibilityLabel(addLabel)
                .accessibilityIdentifier("\(idPrefix)AddEntryPill")
            }
        }
    }
}

/// One row in a book list. Badge hidden at Accessibility sizes; lines stack instead of truncating.
struct LogBookRow: View {
    let book: LogBook
    let title: String
    let date: Date
    /// "Vessel B · ROV System A", or empty for grey "Not set".
    let detail: String
    /// "3.5 h piloting"; nil hides it.
    let hoursText: String?
    /// Line under the hours, e.g. "10 t · 85 m out". Nil hides it.
    var underHours: String? = nil
    let spokenLabel: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        HStack(alignment: .center, spacing: 12) {
            LogBookBadge(book: book)

            VStack(alignment: .leading, spacing: 4) {
                layout {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !stacked { Spacer(minLength: 8) }
                    Text(date.formatted(.dateTime.day().month(.abbreviated).year()))
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                layout {
                    Text(detail.isEmpty ? "Not set" : detail)
                        .font(.subheadline)
                        .foregroundStyle(detail.isEmpty ? AppTheme.textSecondary : AppTheme.teal)
                        .fixedSize(horizontal: false, vertical: true)
                    if !stacked { Spacer(minLength: 8) }
                    if hoursText != nil || underHours != nil {
                        VStack(alignment: stacked ? .leading : .trailing, spacing: 2) {
                            if let hoursText {
                                Label(hoursText, systemImage: "clock")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if let underHours {
                                Text(underHours)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .multilineTextAlignment(stacked ? .leading : .trailing)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppTheme.cardBorder, lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityHint("Opens the entry.")
    }
}

/// Per-book export row. Soft B does not mount this — the Export tab owns export.
struct LogBookExportRow: View {
    let book: LogBook
    let idPrefix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: "doc.text")
                    .accessibilityHidden(true)
                Text("Export \(book.title)")
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(AppTheme.textSecondary)
            .padding(14)
            .frame(minHeight: 44)
            .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppTheme.fieldBorder, lineWidth: 1)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Export \(book.spokenTitle)")
            .accessibilityValue("Not available yet")
            .accessibilityIdentifier("\(idPrefix)ExportBook")
            Text("Exports this book only. Export comes in a later build.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Spoken hours for a row: "3.5 h" → "3.5 hours".
enum LogSpoken {
    static func hours(_ hours: Double) -> String {
        AppFormatters.hoursString(hours).replacingOccurrences(of: " h", with: " hours")
    }
}

// MARK: - Delete confirmation

extension View {
    /// Swipe-delete confirmation, same copy and behaviour as DP and Anchor handling:
    /// Delete removes the row, Cancel keeps it. Identifiers: confirmDelete<Suffix>, cancelDelete<Suffix>.
    func logDeleteConfirmation<Item>(
        pending: Binding<Item?>,
        idSuffix: String,
        onDelete: @escaping (Item) -> Void
    ) -> some View {
        alert(
            DeleteEntryPrompt.confirm,
            isPresented: Binding(
                get: { pending.wrappedValue != nil },
                set: { if !$0 { pending.wrappedValue = nil } }
            )
        ) {
            Button("Delete", role: .destructive) {
                guard let item = pending.wrappedValue else { return }
                onDelete(item)
                pending.wrappedValue = nil
            }
            .accessibilityIdentifier("confirmDelete\(idSuffix)")
            Button("Cancel", role: .cancel) {
                pending.wrappedValue = nil
            }
            .accessibilityIdentifier("cancelDelete\(idSuffix)")
        }
    }
}
