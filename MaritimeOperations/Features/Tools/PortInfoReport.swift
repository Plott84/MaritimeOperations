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
