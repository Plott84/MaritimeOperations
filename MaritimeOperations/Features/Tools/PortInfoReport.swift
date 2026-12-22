import Foundation

/// Mail draft for a selected UN/LOCODE port. Opening the draft does not send it.
nonisolated struct PortInfoReport: Equatable, Sendable {
    static let recipient = "maritimeoperations@henningolsen.no"
    static let subjectPrefix = "Maritime Operations: Update port info"

    var portName: String
    var portCode: String
    var updatePortInfo: Bool
    var note: String

    var recipient: String { Self.recipient }

    var subject: String {
        "\(Self.subjectPrefix) \(portCode)"
    }

    /// A ticked checkbox is enough. A note is enough. Both empty does not open a draft.
    var canSend: Bool {
        updatePortInfo || !trimmedNote.isEmpty
    }

    var body: String {
        var lines = [
            "Port: \(portName)",
            "UN/LOCODE: \(portCode)",
            "Update port info: \(updatePortInfo ? "checked" : "not checked")"
        ]
        if !trimmedNote.isEmpty {
            lines.append("")
            lines.append("Note:")
            lines.append(trimmedNote)
        }
        return lines.joined(separator: "\n")
    }

    private var trimmedNote: String {
        note.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// What the report sheet does after Mail finishes with the draft.
nonisolated enum PortInfoMailFinish: Equatable, Sendable {
    case sent
    case failed
    case cancelled
    case saved
}

nonisolated enum PortInfoMailSheetAction: Equatable, Sendable {
    /// Mail accepted the message. Close the report sheet.
    case dismissReport
    /// Mail could not send. Keep the sheet and the user's selections, and show the error.
    case showSendError
    /// The user cancelled or saved a draft. Keep the sheet and the selections.
    case keepReportOpen
}

extension PortInfoReport {
    static func sheetAction(after finish: PortInfoMailFinish) -> PortInfoMailSheetAction {
        switch finish {
        case .sent:
            return .dismissReport
        case .failed:
            return .showSendError
        case .cancelled, .saved:
            return .keepReportOpen
        }
    }
}
