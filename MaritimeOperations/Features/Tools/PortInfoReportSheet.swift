import MessageUI
import SwiftUI
import UIKit

/// Sheet for one selected port. Name and UN/LOCODE are filled in and not editable.
struct PortInfoReportSheet: View {
    let portName: String
    let portCode: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var updatePortInfo = false
    @State private var note = ""
    @State private var outgoing: OutgoingPortReport?
    @State private var showAddress = false
    @State private var didCopy = false
    @State private var sendFailed = false

    private var report: PortInfoReport {
        PortInfoReport(
            portName: portName,
            portCode: portCode,
            updatePortInfo: updatePortInfo,
            note: note
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppCanvas()
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            identity
                            updateToggle
                            noteField
                            sendButton
                            if sendFailed {
                                sendError
                                    .id(sendErrorID)
                            }
                            if showAddress {
                                addressFallback
                                    .id(addressBlockID)
                            }
                        }
                        .padding(16)
                        .padding(.bottom, 24)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: showAddress) { _, shown in
                        guard shown else { return }
                        scroll(proxy, to: addressBlockID)
                    }
                    .onChange(of: sendFailed) { _, failed in
                        guard failed else { return }
                        scroll(proxy, to: sendErrorID)
                    }
                }
            }
            .navigationTitle("Report port info")
            .navigationBarTitleDisplayMode(.inline)
            .pinnedEntrySheetNavigation()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityLabel("Cancel")
                        .accessibilityIdentifier("portUnlocode.report.cancel")
                }
            }
            .toolsKeyboardDone()
            .fullScreenCover(item: $outgoing) { outgoing in
                PortInfoMailDraft(report: outgoing.report) { finish in
                    self.outgoing = nil
                    apply(finish)
                }
                .ignoresSafeArea()
            }
        }
        .accessibilityIdentifier("portUnlocode.report.sheet")
    }

    private var identity: some View {
        GlassCard(padding: 14) {
            VStack(spacing: 0) {
                filledRow(
                    "Port",
                    portName,
                    valueColor: AppTheme.textPrimary,
                    accessibilityLabel: "Port name",
                    identifier: "portUnlocode.report.name"
                )
                filledRow(
                    "UN/LOCODE",
                    portCode,
                    valueColor: AppTheme.teal,
                    accessibilityLabel: "UN/LOCODE",
                    identifier: "portUnlocode.report.code"
                )
            }
        }
    }

    private func filledRow(
        _ label: String,
        _ value: String,
        valueColor: Color,
        accessibilityLabel: String,
        identifier: String
    ) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(label)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer(minLength: 12)
                Text(value)
                    .fontWeight(.semibold)
                    .foregroundStyle(valueColor)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.subheadline)
            .padding(.vertical, 11)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(value)
            .accessibilityIdentifier(identifier)
            Rectangle()
                .fill(AppTheme.cardBorder)
                .frame(height: 1)
        }
    }

    private var updateToggle: some View {
        Toggle(isOn: $updatePortInfo) {
            Text("Update port info")
                .fixedSize(horizontal: false, vertical: true)
        }
        .toggleStyle(PortReportCheckboxStyle())
        .accessibilityLabel("Update port info")
        .accessibilityValue(updatePortInfo ? "Checked" : "Not checked")
        .accessibilityAddTraits(.isToggle)
        .accessibilityIdentifier("portUnlocode.report.update")
    }

    private var noteField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Note")
                .font(.caption.weight(.semibold))
                .tracking(0.6)
                .foregroundStyle(AppTheme.textSecondary)
                .accessibilityHidden(true)
            TextField(
                "",
                text: $note,
                prompt: Text("Optional note").foregroundStyle(AppTheme.textSecondary),
                axis: .vertical
            )
            .lineLimit(1...8)
            .textFieldStyle(.plain)
            .foregroundStyle(AppTheme.textPrimary)
            .padding(12)
            .fieldChrome()
            .accessibilityLabel("Optional note")
            .accessibilityIdentifier("portUnlocode.report.note")
        }
    }

    private var sendButton: some View {
        Button(action: send) {
            Text("Send")
        }
        .buttonStyle(PortReportHitButtonStyle(
            foreground: report.canSend ? AppTheme.onTeal : AppTheme.textSecondary,
            fill: report.canSend ? AppTheme.teal : AppTheme.pickerFill,
            alignment: .center
        ))
        .disabled(!report.canSend)
        .accessibilityLabel("Send")
        .accessibilityIdentifier("portUnlocode.report.send")
    }

    private var sendError: some View {
        Text("Could not send this report. Your selections are still here.")
            .font(.subheadline)
            .foregroundStyle(AppTheme.danger)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("portUnlocode.report.sendError")
    }

    private var addressFallback: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Mail is not set up on this iPhone.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(PortInfoReport.recipient)
                .font(.body.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Email address")
                .accessibilityValue(PortInfoReport.recipient)
                .accessibilityIdentifier("portUnlocode.report.address")
            Button(action: copyAddress) {
                Text(didCopy ? "Copied" : "Copy")
            }
            .buttonStyle(PortReportHitButtonStyle(
                foreground: AppTheme.teal,
                fill: AppTheme.pickerFill,
                alignment: .center,
                stroke: AppTheme.fieldBorder
            ))
            .accessibilityLabel(didCopy ? "Copied" : "Copy")
            .accessibilityIdentifier("portUnlocode.report.copy")
        }
        .accessibilityIdentifier("portUnlocode.report.mailUnavailable")
    }

    private func send() {
        let draft = report
        guard draft.canSend else { return }
        sendFailed = false
        if MFMailComposeViewController.canSendMail() {
            outgoing = OutgoingPortReport(report: draft)
        } else {
            showAddress = true
        }
    }

    private func apply(_ finish: PortInfoMailFinish) {
        switch PortInfoReport.sheetAction(after: finish) {
        case .dismissReport:
            sendFailed = false
            dismiss()
        case .showSendError:
            sendFailed = true
        case .keepReportOpen:
            sendFailed = false
        }
    }

    private func copyAddress() {
        UIPasteboard.general.string = PortInfoReport.recipient
        didCopy = true
        AccessibilityNotification.Announcement("Copied").post()
    }

    private var addressBlockID: String { "portUnlocode.report.addressBlock" }
    private var sendErrorID: String { "portUnlocode.report.sendErrorBlock" }

    private func scroll(_ proxy: ScrollViewProxy, to id: String) {
        if reduceMotion {
            proxy.scrollTo(id, anchor: .bottom)
        } else {
            withAnimation {
                proxy.scrollTo(id, anchor: .bottom)
            }
        }
    }
}

private struct OutgoingPortReport: Identifiable {
    let id = UUID()
    let report: PortInfoReport
}

/// 44 pt floor. A label-only minHeight compresses under the largest accessibility sizes.
struct PortReportHitButtonStyle: ButtonStyle {
    var foreground: Color
    var fill: Color?
    var alignment: Alignment = .leading
    var stroke: Color?

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            Color.clear
                .frame(width: 1, height: 44)
                .accessibilityHidden(true)
            configuration.label
                .font(.body.weight(.semibold))
                .multilineTextAlignment(alignment == .leading ? .leading : .center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, fill == nil ? 0 : 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: alignment)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: alignment)
        .foregroundStyle(foreground)
        .background {
            if let fill {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(fill)
            }
        }
        .overlay {
            if let stroke {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(stroke, lineWidth: 1)
            }
        }
        .contentShape(Rectangle())
        .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Checkbox row. The clear strut keeps a 44 pt target at large Dynamic Type.
private struct PortReportCheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .center, spacing: 4) {
                ZStack {
                    Color.clear
                        .frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                    Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                        .font(.title3)
                        .foregroundStyle(configuration.isOn ? AppTheme.teal : AppTheme.textSecondary)
                        .accessibilityHidden(true)
                }
                configuration.label
                    .font(.body)
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Mail compose screen. Fields are filled in here. Mail sends only after the user taps Send.
private struct PortInfoMailDraft: UIViewControllerRepresentable {
    var report: PortInfoReport
    var onFinish: (PortInfoMailFinish) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let mail = MFMailComposeViewController()
        mail.mailComposeDelegate = context.coordinator
        mail.setToRecipients([report.recipient])
        mail.setSubject(report.subject)
        mail.setMessageBody(report.body, isHTML: false)
        return mail
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {
        context.coordinator.onFinish = onFinish
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        var onFinish: (PortInfoMailFinish) -> Void

        init(onFinish: @escaping (PortInfoMailFinish) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            onFinish(Self.finish(for: result))
        }

        private static func finish(for result: MFMailComposeResult) -> PortInfoMailFinish {
            switch result {
            case .sent:
                return .sent
            case .failed:
                return .failed
            case .cancelled:
                return .cancelled
            case .saved:
                return .saved
            @unknown default:
                return .failed
            }
        }
    }
}
