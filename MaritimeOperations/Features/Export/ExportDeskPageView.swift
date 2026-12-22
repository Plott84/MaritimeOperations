import SwiftUI

/// One A4 page of the personal log aid. Item frames match `ExportPageMetrics`,
/// so the page plan's row breaks are the breaks that get drawn.
struct ExportDeskDocument {
    var snapshot: ExportSnapshot
    var books: ExportBookSelection
    var filter: ExportDateFilter
    var tables: [ExportBookTable]
}

struct ExportDeskPageView: View {
    let document: ExportDeskDocument
    let page: ExportPage
    var metrics: ExportPageMetrics = .a4

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(page.items) { item in
                itemView(item)
            }
            Spacer(minLength: 0)
        }
        .padding(metrics.inset)
        .frame(width: metrics.pageWidth, height: metrics.pageHeight, alignment: .topLeading)
        .background(ExportDeskInk.paper)
    }

    @ViewBuilder
    private func itemView(_ item: ExportPageItem) -> some View {
        switch item.kind {
        case .documentHeader:
            documentHeader
        case .continuationHeader:
            continuationHeader
        case .summary:
            summaryBlock
        case .sectionTitle(let book):
            Text(table(book)?.title ?? "\(book.title) entries")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(ExportDeskInk.primary)
                .frame(maxWidth: .infinity, alignment: .bottomLeading)
                .frame(height: metrics.sectionTitle)
        case .columnHeader(let book):
            columnHeader(book)
        case .row(let book, let id):
            if let row = row(book, id) {
                entryRow(book, row)
            }
        case .total(let book):
            totalRow(book)
        case .empty:
            Text(ExportTableCopy.empty)
                .font(.system(size: 11).italic())
                .foregroundStyle(ExportDeskInk.remark)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: metrics.emptyLine)
        case .emptyDocument:
            Text(ExportDisclaimer.emptyPreview)
                .font(.system(size: 13).italic())
                .foregroundStyle(ExportDeskInk.remark)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: metrics.emptyLine)
        case .disclaimer:
            disclaimer
        }
    }

    private var documentHeader: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Maritime Operations — personal log aid")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(ExportDeskInk.primary)
            Text("Personal DPO sea-time aid. Not a certification artifact. Not an NI letter.")
                .font(.system(size: 11).italic())
                .foregroundStyle(ExportDeskInk.muted)
                .padding(.top, 4)
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(ExportDeskInk.primary)
                        .frame(height: 1.5)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text("PERIOD")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(ExportDeskInk.remark)
                Text(document.filter.periodText())
                    .font(.system(size: 13))
                    .foregroundStyle(ExportDeskInk.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(ExportDeskInk.rule)
                            .frame(height: 1)
                    }
            }
            .padding(.top, 12)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: metrics.documentHeader, alignment: .top)
    }

    private var continuationHeader: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Maritime Operations — personal log aid")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ExportDeskInk.primary)
            Text(document.filter.periodText())
                .font(.system(size: 10))
                .foregroundStyle(ExportDeskInk.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: metrics.continuationHeader, alignment: .center)
    }

    private var summaryBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            summaryHeader
                .frame(height: metrics.summaryHeader, alignment: .bottom)
            ForEach(document.books.selectedBooks, id: \.self) { book in
                summaryRow(book)
                    .frame(height: metrics.summaryRow, alignment: .center)
            }
            if document.books.dp {
                dpHoursLine
                    .frame(height: metrics.summaryDPHours, alignment: .center)
            }
            Color.clear.frame(height: metrics.summaryBottomGap)
        }
        .frame(
            height: metrics.summaryHeight(
                bookCount: document.books.selectedBooks.count,
                showsDPHours: document.books.dp
            ),
            alignment: .top
        )
    }

    private var summaryHeader: some View {
        HStack {
            Text("BOOK")
            Spacer()
            Text("COUNT")
                .frame(width: 70, alignment: .trailing)
            Text("HOURS")
                .frame(width: 70, alignment: .trailing)
        }
        .font(.system(size: 10, weight: .bold))
        .tracking(0.7)
        .foregroundStyle(ExportDeskInk.muted)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ExportDeskInk.primary)
                .frame(height: 1.5)
        }
    }

    private func summaryRow(_ book: LogBook) -> some View {
        HStack {
            Text(book.title)
                .font(.system(size: 13))
            Spacer()
            Text(countLabel(book))
                .font(.system(size: 13).monospacedDigit())
                .frame(width: 70, alignment: .trailing)
            Text(hoursLabel(book))
                .font(.system(size: 13).monospacedDigit())
                .frame(width: 70, alignment: .trailing)
        }
        .foregroundStyle(ExportDeskInk.body)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ExportDeskInk.hairline)
                .frame(height: 1)
        }
    }

    private var dpHoursLine: some View {
        HStack {
            Text("DP hours (DP book only)")
                .font(.system(size: 13, weight: .bold))
            Spacer()
            Text(ExportSnapshot.hoursText(document.snapshot.dpHours))
                .font(.system(size: 13, weight: .bold).monospacedDigit())
        }
        .foregroundStyle(ExportDeskInk.primary)
    }

    private func columnHeader(_ book: LogBook) -> some View {
        ExportEntriesTable(
            columns: columns(book),
            cells: columns(book).map(\.title),
            fontSize: 8,
            weight: .bold,
            color: ExportDeskInk.muted
        )
        .frame(height: ExportTextLayout.headerHeight(columns: columns(book), metrics: metrics), alignment: .bottom)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ExportDeskInk.primary)
                .frame(height: 1)
        }
    }

    private func entryRow(_ book: LogBook, _ row: ExportTableRow) -> some View {
        let rowColumns = columns(book)
        let rowHeight = ExportTextLayout.rowHeight(row: row, columns: rowColumns, metrics: metrics)
        return VStack(alignment: .leading, spacing: 0) {
            ExportEntriesTable(
                columns: rowColumns,
                cells: row.cells,
                fontSize: 8,
                weight: .regular,
                color: ExportDeskInk.body
            )
            if let remarks = row.remarks, !remarks.isEmpty {
                Text(remarks)
                    .font(.system(size: 8))
                    .foregroundStyle(ExportDeskInk.remark)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(height: rowHeight, alignment: .top)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ExportDeskInk.hairline)
                .frame(height: 1)
        }
    }

    private func totalRow(_ book: LogBook) -> some View {
        ExportEntriesTable(
            columns: columns(book),
            cells: table(book)?.totalCells() ?? [],
            fontSize: 8,
            weight: .bold,
            color: ExportDeskInk.primary
        )
        .frame(height: metrics.totalRow, alignment: .center)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(ExportDeskInk.primary)
                .frame(height: 1)
        }
    }

    private var disclaimer: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ExportDisclaimer.text)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(ExportDeskInk.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text(ExportDisclaimer.previewFooter)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(ExportDeskInk.primary)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: metrics.disclaimer, alignment: .top)
        .overlay(alignment: .top) {
            Rectangle()
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .foregroundStyle(ExportDeskInk.rule)
                .frame(height: 1)
        }
    }

    private func table(_ book: LogBook) -> ExportBookTable? {
        document.tables.first { $0.book == book }
    }

    private func columns(_ book: LogBook) -> [ExportColumn] {
        table(book)?.columns ?? ExportColumns.columns(for: book)
    }

    private func row(_ book: LogBook, _ id: UUID) -> ExportTableRow? {
        table(book)?.rows.first { $0.id == id }
    }

    private func countLabel(_ book: LogBook) -> String {
        let n = document.snapshot.count(for: book)
        if book == .anchorHandling {
            return n == 1 ? "1 move" : "\(n) moves"
        }
        return "\(n)"
    }

    private func hoursLabel(_ book: LogBook) -> String {
        switch book {
        case .anchorHandling:
            return ExportSnapshot.hoursText(document.snapshot.anchorHours)
        case .dp:
            return ExportSnapshot.hoursText(document.snapshot.dpHours)
        case .rov:
            return ExportSnapshot.hoursText(document.snapshot.rovHours)
        case .crane:
            return ExportSnapshot.hoursText(document.snapshot.craneHours)
        }
    }
}
