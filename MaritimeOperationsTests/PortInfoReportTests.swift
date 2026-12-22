import Foundation
import Testing
@testable import MaritimeOperations

struct PortInfoReportTests {
    @Test func subjectAppendsThePortCodeToTheFixedTitle() {
        let stavanger = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: true,
            note: ""
        )
        #expect(stavanger.subject == "Maritime Operations: Update port info NOSVG")

        let bergen = PortInfoReport(
            portName: "Bergen",
            portCode: "NOBGO",
            updatePortInfo: false,
            note: "Quay name"
        )
        #expect(bergen.subject == "Maritime Operations: Update port info NOBGO")
        #expect(!bergen.subject.contains("Bergen"))
    }

    @Test func recipientIsTheMaritimeOperationsInbox() {
        let report = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: false,
            note: ""
        )
        #expect(PortInfoReport.recipient == "maritimeoperations@henningolsen.no")
        #expect(report.recipient == "maritimeoperations@henningolsen.no")
    }

    @Test func bodyIncludesNameCodeCheckboxAndNoteWhenPresent() {
        let withNote = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: true,
            note: "  Berth 5 is closed.\nUse the east quay.  "
        )
        #expect(withNote.body == """
        Port: Stavanger
        UN/LOCODE: NOSVG
        Update port info: checked

        Note:
        Berth 5 is closed.
        Use the east quay.
        """)

        let checkboxOnly = PortInfoReport(
            portName: "Brønnøysund",
            portCode: "NOBNN",
            updatePortInfo: true,
            note: " \n\t "
        )
        #expect(checkboxOnly.body == """
        Port: Brønnøysund
        UN/LOCODE: NOBNN
        Update port info: checked
        """)
        #expect(!checkboxOnly.body.contains("Note"))

        let noteOnly = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: false,
            note: "Wrong name"
        )
        #expect(noteOnly.body == """
        Port: Stavanger
        UN/LOCODE: NOSVG
        Update port info: not checked

        Note:
        Wrong name
        """)
    }

    @Test func sendIsAllowedWhenTheCheckboxIsTickedOrANoteIsPresent() {
        let checkboxOnly = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: true,
            note: ""
        )
        #expect(checkboxOnly.canSend)

        let checkboxWithBlankNote = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: true,
            note: "   \n"
        )
        #expect(checkboxWithBlankNote.canSend)

        let noteOnly = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: false,
            note: "Coordinates look wrong"
        )
        #expect(noteOnly.canSend)

        let neither = PortInfoReport(
            portName: "Stavanger",
            portCode: "NOSVG",
            updatePortInfo: false,
            note: " \n\t "
        )
        #expect(!neither.canSend)
    }

    @Test func sentMailDismissesTheReportSheet() {
        #expect(PortInfoReport.sheetAction(after: .sent) == .dismissReport)
    }

    @Test func failedMailKeepsTheSheetAndShowsAnError() {
        #expect(PortInfoReport.sheetAction(after: .failed) == .showSendError)
    }

    @Test func cancelledOrSavedMailKeepsTheSheetOpen() {
        #expect(PortInfoReport.sheetAction(after: .cancelled) == .keepReportOpen)
        #expect(PortInfoReport.sheetAction(after: .saved) == .keepReportOpen)
    }
}
