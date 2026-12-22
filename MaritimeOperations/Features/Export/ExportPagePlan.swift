import Foundation
import CoreGraphics

/// Point sizes for one A4 portrait page. The desk page view uses the same frames,
/// so a row that fits here is not split across a page break.
struct ExportPageMetrics: Equatable {
    var pageWidth: CGFloat = 595
    var pageHeight: CGFloat = 842
    var inset: CGFloat = 28
    var contentHeightOverride: CGFloat? = nil
    var documentHeader: CGFloat = 112
    var continuationHeader: CGFloat = 40
    var summaryHeader: CGFloat = 22
    var summaryRow: CGFloat = 24
    var summaryDPHours: CGFloat = 26
    var summaryBottomGap: CGFloat = 14
    var sectionTitle: CGFloat = 30
    var columnHeader: CGFloat = 22
    var entryRow: CGFloat = 18
    var remarksRow: CGFloat = 14
    var totalRow: CGFloat = 22
    var emptyLine: CGFloat = 20
    var disclaimer: CGFloat = 72

    var contentHeight: CGFloat {
        contentHeightOverride ?? (pageHeight - inset * 2)
    }

    static let a4 = ExportPageMetrics()

    func summaryHeight(bookCount: Int, showsDPHours: Bool) -> CGFloat {
        summaryHeader
            + CGFloat(bookCount) * summaryRow
            + (showsDPHours ? summaryDPHours : 0)
            + summaryBottomGap
    }

    func rowHeight(_ row: ExportTableRow) -> CGFloat {
        entryRow + ((row.remarks?.isEmpty == false) ? remarksRow : 0)
    }
}

struct ExportPageItem: Equatable, Identifiable {
    enum Kind: Equatable {
        case documentHeader
        case continuationHeader
        case summary
        case sectionTitle(LogBook)
        case columnHeader(LogBook)
        case row(LogBook, UUID)
        case total(LogBook)
        case empty(LogBook)
        case emptyDocument
        case disclaimer
    }

    var id = UUID()
    var kind: Kind
}

struct ExportPage: Equatable, Identifiable {
    var id = UUID()
    var items: [ExportPageItem]

    var rowIDs: [UUID] {
        items.compactMap { item in
            if case .row(_, let id) = item.kind { return id }
            return nil
        }
    }
}

/// Packs summary, per-book tables, and the disclaimer onto A4 pages.
/// A data row and its remarks are one item. A table that continues repeats its column header.
enum ExportPagePlan {
    static func paginate(
        books: ExportBookSelection,
        tables: [ExportBookTable],
        metrics: ExportPageMetrics = .a4
    ) -> [ExportPage] {
        var builder = Builder(metrics: metrics)
        return builder.paginate(books: books, tables: tables)
    }
}

private struct Builder {
    var metrics: ExportPageMetrics
    private var pages: [ExportPage] = []
    private var items: [ExportPageItem] = []
    private var used: CGFloat = 0
    private var headers: Set<LogBook> = []

    mutating func paginate(books: ExportBookSelection, tables: [ExportBookTable]) -> [ExportPage] {
        add(.documentHeader, metrics.documentHeader)

        if books.hasAnyBook {
            let summaryH = metrics.summaryHeight(
                bookCount: books.selectedBooks.count,
                showsDPHours: books.dp
            )
            ensure(summaryH)
            add(.summary, summaryH)
            for table in tables {
                appendTable(table)
            }
        } else {
            ensure(metrics.emptyLine)
            add(.emptyDocument, metrics.emptyLine)
        }

        ensure(metrics.disclaimer)
        add(.disclaimer, metrics.disclaimer)
        flush()
        return pages
    }

    private mutating func appendTable(_ table: ExportBookTable) {
        let book = table.book
        if table.rows.isEmpty {
            let headerH = ExportTextLayout.headerHeight(columns: table.columns, metrics: metrics)
            let block = metrics.sectionTitle + headerH + metrics.emptyLine + metrics.totalRow
            ensure(block)
            add(.sectionTitle(book), metrics.sectionTitle)
            add(.columnHeader(book), headerH)
            headers.insert(book)
            add(.empty(book), metrics.emptyLine)
            add(.total(book), metrics.totalRow)
            return
        }

        placeRow(table, table.rows[0], opening: true)
        for row in table.rows.dropFirst() {
            placeRow(table, row, opening: false)
        }
        placeTotal(table)
    }

    private mutating func placeRow(_ table: ExportBookTable, _ row: ExportTableRow, opening: Bool) {
        let rowH = ExportTextLayout.rowHeight(row: row, columns: table.columns, metrics: metrics)
        let headerH = ExportTextLayout.headerHeight(columns: table.columns, metrics: metrics)
        if opening {
            ensure(metrics.sectionTitle + headerH + rowH)
            add(.sectionTitle(table.book), metrics.sectionTitle)
            add(.columnHeader(table.book), headerH)
            headers.insert(table.book)
            add(.row(table.book, row.id), rowH)
            return
        }
        let neededHeader = headers.contains(table.book) ? CGFloat(0) : headerH
        ensure(neededHeader + rowH)
        if !headers.contains(table.book) {
            add(.columnHeader(table.book), headerH)
            headers.insert(table.book)
        }
        add(.row(table.book, row.id), rowH)
    }

    private mutating func placeTotal(_ table: ExportBookTable) {
        let headerH = ExportTextLayout.headerHeight(columns: table.columns, metrics: metrics)
        let neededHeader = headers.contains(table.book) ? CGFloat(0) : headerH
        ensure(neededHeader + metrics.totalRow)
        if !headers.contains(table.book) {
            add(.columnHeader(table.book), headerH)
            headers.insert(table.book)
        }
        add(.total(table.book), metrics.totalRow)
    }

    private mutating func ensure(_ height: CGFloat) {
        if used + height > metrics.contentHeight + 0.01 {
            breakPage()
        }
    }

    private mutating func breakPage() {
        flush()
        add(.continuationHeader, metrics.continuationHeader)
    }

    private mutating func add(_ kind: ExportPageItem.Kind, _ height: CGFloat) {
        items.append(ExportPageItem(kind: kind))
        used += height
    }

    private mutating func flush() {
        guard !items.isEmpty else { return }
        pages.append(ExportPage(items: items))
        items = []
        used = 0
        headers = []
    }
}
