import SwiftUI
import SwiftData

/// Crane book entry form (one entry = one shift on one crane). Start is the only required value;
/// every other field starts empty, except Vessel, which prefills from the newest
/// DP / AH / ROV / Crane entry. Position starts "Not set".
/// Save is disabled only while crane type "Other" has blank text.
struct AddCraneEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Query private var dpLines: [DPEntry]
    @Query private var ahEntries: [RigMove]
    @Query private var rovEntries: [ROVEntry]
    @Query private var craneEntries: [CraneEntry]

    private let existing: CraneEntry?

    @State private var start: Date
    @State private var end: Date
    @State private var vessel: String
    @State private var rank: String
    @State private var underTraining: Bool
    @State private var craneName: String
    @State private var craneType: CraneType?
    @State private var craneTypeOther: String
    @State private var fieldArea: String
    @State private var hoursText: String
    @State private var liftTypes: Set<CraneLiftType>
    @State private var liftWeightTonnes: Double?
    @State private var liftWeightIsOther: Bool
    @State private var liftWeightOtherText: String
    @State private var wireOutText: String
    @State private var showLiftWeights: Bool
    @State private var craneMode: CraneMode?
    @State private var dayNight: CraneDayNight?
    @State private var windText: String
    @State private var waveHeightText: String
    @State private var remarks: String

    @State private var didPrefill = false
    @State private var fieldError: String?
    @State private var showDiscardConfirm = false
    @State private var openedDraft: CraneEntryDraft?
    /// One case per text field so the scroll view can bring the focused one above the keyboard.
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case vessel
        case craneName
        case craneTypeOther
        case fieldArea
        case hours
        case wireOut
        case wind
        case wave
        case remarks
    }

    init(existing: CraneEntry? = nil) {
        self.existing = existing
        let now = Date()
        _start = State(initialValue: existing?.date ?? now)
        _end = State(initialValue: existing?.endTime ?? existing?.date ?? now)
        _vessel = State(initialValue: existing?.vessel ?? "")
        _rank = State(initialValue: existing?.rank ?? "")
        _underTraining = State(initialValue: existing?.underTraining ?? false)
        _craneName = State(initialValue: existing?.craneName ?? "")
        _craneType = State(initialValue: existing?.craneType)
        _craneTypeOther = State(initialValue: existing?.craneTypeOther ?? "")
        _fieldArea = State(initialValue: existing?.fieldArea ?? "")
        _hoursText = State(initialValue: LogNumber.text(existing?.hoursOperated))
        _liftTypes = State(initialValue: existing?.liftTypes ?? [])
        let weight = CraneLiftWeight.editing(storedTonnes: existing?.liftWeightTonnes)
        _liftWeightTonnes = State(initialValue: weight.preset)
        _liftWeightIsOther = State(initialValue: weight.isOther)
        _liftWeightOtherText = State(initialValue: weight.otherText)
        _wireOutText = State(initialValue: existing?.wireOutMetres.map {
            CraneLiftWeight.amount($0, fractionDigits: 2)
        } ?? "")
        _showLiftWeights = State(initialValue: false)
        _craneMode = State(initialValue: existing?.craneMode)
        _dayNight = State(initialValue: existing?.dayNight)
        _windText = State(initialValue: LogNumber.text(existing?.windMS))
        _waveHeightText = State(initialValue: LogNumber.text(existing?.waveHeightM))
        _remarks = State(initialValue: existing?.remarks ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        LogFormBookHeader(book: .crane)
                        if let fieldError {
                            Text(fieldError)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(AppTheme.danger)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("craneFieldError")
                        }
                        LogWhenCard(start: $start, end: $end, idPrefix: "crane")
                        jobCard
                        liftsCard
                        conditionsCard
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                    .scrollTargetLayout()
                }
                .scrollDismissesKeyboard(.interactively)
                .scrollToFocusedField(focusedField, proxy: proxy)
            }
            .background { AppCanvas() }
            .navigationTitle(existing == nil ? "New crane entry" : "Edit crane entry")
            .navigationBarTitleDisplayMode(.inline)
            .pinnedEntrySheetNavigation()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { attemptDismiss() }
                        .accessibilityIdentifier("craneCancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .glassProminentSave()
                        .disabled(missingOther != nil)
                        .accessibilityIdentifier("craneSave")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                        .accessibilityIdentifier("craneKeyboardDone")
                }
            }
            .entryDiscardPrompt(isDirty: isDirty, isPresented: $showDiscardConfirm) { dismiss() }
            .onAppear(perform: openDraft)
            .navigationDestination(isPresented: $showLiftWeights) {
                CraneLiftWeightList(
                    tonnes: $liftWeightTonnes,
                    isOther: $liftWeightIsOther,
                    otherText: $liftWeightOtherText
                )
            }
        }
        .accessibilityIdentifier("craneEntrySheet")
    }

    // MARK: Job

    private var jobCard: some View {
        AHSectionCard(title: "Job", systemImage: "ferry") {
            LogVesselRow(vessel: $vessel, shipNames: shipNames, idPrefix: "crane", focus: $focusedField, field: .vessel)
                .id(Field.vessel)
            LogPositionRow(raw: $rank, options: BookPositions.crane, idPrefix: "crane")
            AHFieldRow(title: "Under training") {
                Toggle("Under training", isOn: $underTraining)
                    .labelsHidden()
                    .tint(AppTheme.teal)
                    .accessibilityIdentifier("craneUnderTraining")
            }
            AHFieldRow(title: "Crane") {
                LogInlineTextField(title: "Crane", text: $craneName, identifier: "craneName", focus: $focusedField, field: .craneName)
                    .id(Field.craneName)
            }
            AHFieldRow(title: "Crane type") {
                LogMenuPicker(
                    title: "Crane type",
                    options: CraneType.allCases,
                    selection: $craneType,
                    label: \.label,
                    spokenLabel: { $0.spokenLabel },
                    identifier: "craneTypePicker"
                )
            }
            if craneType?.isOther == true {
                LogOtherTextRow(title: "Other crane type", text: $craneTypeOther, identifier: "craneTypeOther", focus: $focusedField, field: .craneTypeOther)
                    .id(Field.craneTypeOther)
            }
            if let missingOther {
                LogFieldNote(text: LogOtherText.message(for: missingOther))
                    .accessibilityIdentifier("craneOtherNeeded")
            }
            AHFieldRow(title: "Field or area", showsDivider: false) {
                LogInlineTextField(title: "Field or area", text: $fieldArea, identifier: "craneFieldArea", focus: $focusedField, field: .fieldArea)
                    .id(Field.fieldArea)
            }
            LogFieldNote(text: "Name only. No coordinates.")
        }
    }

    // MARK: Lifts

    private var liftsCard: some View {
        AHSectionCard(title: "Lifts", systemImage: "checklist") {
            AHValueTile(title: "Hours operated") {
                AHNumberField(title: "Hours operated", unit: "h", spokenUnit: "hours", text: $hoursText, identifier: "craneHoursOperated")
                    .focused($focusedField, equals: .hours)
            }
            .id(Field.hours)
            LogFieldNote(text: "Your own time at the controls, not the shift length.")
                .padding(.top, 2)

            LogFieldCaption(title: "Lift type")
                .padding(.top, 10)
            LogChipSet(
                options: CraneLiftType.allCases,
                selection: $liftTypes,
                label: \.label,
                spokenLabel: { $0.spokenLabel },
                identifier: { "craneLift_\($0.rawValue)" }
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Lift type")

            liftWeightRow
            LogFieldNote(text: CraneLiftWeight.weightCaption)
                .padding(.top, 6)
                .accessibilityIdentifier("craneLiftWeightCaption")

            AHValueTile(title: "Wire out") {
                AHNumberField(
                    title: "Wire out",
                    unit: "m",
                    spokenUnit: "metres",
                    text: $wireOutText,
                    identifier: "craneWireOut",
                    spokenValue: CraneLiftWeight.spokenWireField(wireOutText)
                )
                .focused($focusedField, equals: .wireOut)
            }
            .id(Field.wireOut)
            .padding(.top, 12)
            LogFieldNote(text: CraneLiftWeight.wireCaption)
                .padding(.top, 2)
                .accessibilityIdentifier("craneWireOutCaption")

            LogFieldCaption(title: "Crane mode")
                .padding(.top, 12)
            LogChoiceFlow(
                options: CraneMode.allCases,
                selection: $craneMode,
                label: \.label,
                spokenLabel: { $0.spokenLabel },
                identifier: { "craneMode_\($0.rawValue)" }
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Crane mode")
        }
    }

    private var liftWeightRow: some View {
        VStack(spacing: 0) {
            Button {
                showLiftWeights = true
            } label: {
                CraneLiftWeightLinkLabel(value: CraneLiftWeight.formLabel(
                    preset: liftWeightTonnes,
                    isOther: liftWeightIsOther,
                    otherText: liftWeightOtherText
                ))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Lift weight")
            .accessibilityValue(CraneLiftWeight.formSpoken(
                preset: liftWeightTonnes,
                isOther: liftWeightIsOther,
                otherText: liftWeightOtherText
            ))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("craneLiftWeight")
            Rectangle()
                .fill(AppTheme.border)
                .frame(height: 1)
        }
        .padding(.top, 12)
    }

    // MARK: Conditions

    private var conditionsCard: some View {
        AHSectionCard(title: "Conditions", systemImage: "water.waves") {
            LogFieldCaption(title: "Day / Night")
            AHSegmented(
                options: CraneDayNight.allCases,
                selection: $dayNight,
                allowsClear: true,
                label: \.label,
                spokenLabel: { $0.spokenLabel },
                identifier: { "craneDayNight_\($0.rawValue)" }
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Day or night")
            .padding(.bottom, 10)

            weatherTiles
            LogFieldNote(text: "Your own observation.")
                .padding(.top, 2)

            LogRemarksField(text: $remarks, identifier: "craneRemarks", focus: $focusedField, field: .remarks)
                .id(Field.remarks)
        }
    }

    /// Accessibility sizes use one column. Regular width keeps the phone pair.
    private var stackFormTiles: Bool {
        DuoToolDetail.stacksFormTiles(
            split: DuoSizeClass.usesSplit(
                horizontal: DuoAxisClass(horizontalSizeClass),
                vertical: DuoAxisClass(verticalSizeClass)
            ),
            accessibilitySize: dynamicTypeSize.isAccessibilitySize
        )
    }

    // Plain Grid/VStack, not LazyVGrid: both tiles stay in the view tree for VoiceOver and UI tests.
    @ViewBuilder
    private var weatherTiles: some View {
        if stackFormTiles {
            VStack(spacing: 8) {
                windTile
                waveTile
            }
            .scrollTargetLayout()
        } else {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    windTile
                    waveTile
                }
            }
            .scrollTargetLayout()
        }
    }

    private var windTile: some View {
        AHValueTile(title: "Wind") {
            AHNumberField(title: "Wind", unit: "m/s", spokenUnit: "metres per second", text: $windText, identifier: "craneWind")
                .focused($focusedField, equals: .wind)
        }
        .id(Field.wind)
    }

    private var waveTile: some View {
        AHValueTile(title: "Wave height (Hs)") {
            AHNumberField(title: "Wave height", unit: "m", spokenUnit: "metres", text: $waveHeightText, identifier: "craneWaveHeight")
                .focused($focusedField, equals: .wave)
        }
        .id(Field.wave)
    }

    // MARK: Prefill and save

    /// Label of an "Other" pick whose text is still blank; Save is disabled while set.
    private var missingOther: String? {
        LogOtherText.firstMissing([(label: "Crane type", choice: craneType, text: craneTypeOther)])
    }

    private var shipNames: [String] {
        BookVesselPrefill.loggedShipNames(dpLines: dpLines, ahEntries: ahEntries, rovEntries: rovEntries, craneEntries: craneEntries)
    }

    /// A new entry starts with the ship of the newest entry in any book. Position stays "Not set".
    private func prefillVessel() {
        guard existing == nil, !didPrefill else { return }
        didPrefill = true
        vessel = BookVesselPrefill.vessel(dpLines: dpLines, ahEntries: ahEntries, rovEntries: rovEntries, craneEntries: craneEntries)
    }

    /// Capture after prefill. The prefilled ship and the default times are the opened draft.
    private func openDraft() {
        prefillVessel()
        var gate = EntryFormBaseline(opened: openedDraft)
        gate.capture(currentDraft)
        openedDraft = gate.opened
    }

    private var isDirty: Bool {
        EntryFormBaseline(opened: openedDraft).isDirty(currentDraft)
    }

    private var currentDraft: CraneEntryDraft {
        CraneEntryDraft(
            start: start,
            end: end,
            vessel: vessel,
            rank: rank,
            underTraining: underTraining,
            craneName: craneName,
            craneTypeRaw: craneType?.rawValue,
            craneTypeOther: craneTypeOther,
            fieldArea: fieldArea,
            hoursText: hoursText,
            liftTypeRaws: Set(liftTypes.map(\.rawValue)),
            liftWeightTonnes: liftWeightTonnes,
            liftWeightIsOther: liftWeightIsOther,
            liftWeightOtherText: liftWeightOtherText,
            wireOutText: wireOutText,
            craneModeRaw: craneMode?.rawValue,
            dayNightRaw: dayNight?.rawValue,
            windText: windText,
            waveHeightText: waveHeightText,
            remarks: remarks
        )
    }

    private func attemptDismiss() {
        if isDirty {
            showDiscardConfirm = true
        } else {
            dismiss()
        }
    }

    private func save() {
        if let block = LogEntryCheck.block(start: start, end: end) {
            fieldError = block
            return
        }
        if let missingOther {
            fieldError = LogOtherText.message(for: missingOther)
            return
        }
        let numbers = CraneNumberInput(
            hoursOperated: hoursText,
            wind: windText,
            waveHeight: waveHeightText,
            wireOut: wireOutText,
            liftWeightOther: liftWeightOtherText,
            liftWeightIsOther: liftWeightIsOther,
            liftWeightPreset: liftWeightTonnes
        )
        if let problem = numbers.firstProblem {
            fieldError = problem
            return
        }

        let target = existing ?? CraneEntry(date: start)
        if existing == nil {
            modelContext.insert(target)
        }
        target.date = start
        target.endTime = end
        target.vessel = LogEntryCheck.optionalText(vessel)
        target.rank = rank.isEmpty ? nil : rank
        target.underTraining = LogEntryCheck.underTraining(isOn: underTraining, previous: target.underTraining)
        target.craneName = LogEntryCheck.optionalText(craneName)
        target.craneType = craneType
        target.craneTypeOther = LogOtherText.stored(craneType, text: craneTypeOther)
        target.fieldArea = LogEntryCheck.optionalText(fieldArea)
        target.hoursOperated = numbers.hoursOperatedValue
        target.liftWeightTonnes = numbers.liftWeightValue
        target.wireOutMetres = numbers.wireOutValue
        target.liftTypes = liftTypes
        target.craneMode = craneMode
        target.dayNight = dayNight
        target.windMS = numbers.windValue
        target.waveHeightM = numbers.waveHeightValue
        target.remarks = LogEntryCheck.optionalText(remarks)
        target.updatedAt = .now

        do {
            try modelContext.save()
            dismiss()
        } catch {
            if existing == nil {
                modelContext.delete(target)
            }
            fieldError = "Couldn’t save this entry. Try again."
        }
    }
}
