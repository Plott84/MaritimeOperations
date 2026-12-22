import Testing
import Foundation
import PDFKit
import UIKit
@testable import MaritimeOperations

/// The drawn export PDF paginates, and each continued page repeats the column header as real text.
@MainActor
struct PDFExportPaginationTests {
    @Test func longRemarkListProducesMultiplePagesWithRepeatingHeaders() throws {
        let remark = String(repeating: "Watch note. ", count: 20)
        let entries = (0..<45).map { index in
            DPEntry(
                source: .manual,
                date: Date(timeIntervalSince1970: 1_700_000_000 + Double(index) * 3_600),
                durationHours: 1,
                vessel: "Vessel \(index)",
                notes: remark
            )
        }
        let filter = ExportDateFilter(quickRange: .allTime, from: nil, to: nil)
        let books = ExportBookSelection(dp: true, anchorHandling: false, rov: false, crane: false)
        let snapshot = ExportAggregator.snapshot(
            dp: entries, moves: [], rov: [], crane: [], filter: filter
        )
        let data = try ExportDocumentBuilder.pdfData(
            snapshot: snapshot, books: books, filter: filter,
            dp: entries, moves: [], rov: [], crane: []
        )
        let document = PDFDocument(data: data)
        #expect(document != nil)
        let pdf = try #require(document)
        #expect(pdf.pageCount > 1)

        let header = ExportColumns.dp.first { $0.id == "mode" }?.title
        #expect(header == "Mode or activity")
        for index in 0..<pdf.pageCount {
            let text = pdf.page(at: index)?.string ?? ""
            #expect(!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            if index >= 1 {
                #expect(text.contains(header ?? ""))
            }
        }
        #expect(remark.count > 160)
        let table = ExportBookTables.make(
            books: books, filter: filter, dp: entries, moves: [], rov: [], crane: []
        ).first
        #expect(table?.rows.first?.remarks == remark.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    @Test func printUsesAPopoverOnRegularWidthAndPad() {
        #expect(!ExportDocumentBuilder.printUsesPopover(horizontalSizeClass: .compact, idiom: .phone))
        #expect(ExportDocumentBuilder.printUsesPopover(horizontalSizeClass: .regular, idiom: .phone))
        #expect(ExportDocumentBuilder.printUsesPopover(horizontalSizeClass: .compact, idiom: .pad))
    }
}
