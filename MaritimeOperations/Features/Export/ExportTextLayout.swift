import UIKit

/// Heights for wrapped PDF table text. The page plan and the desk page use the same measure,
/// so a row that wraps stays on one page.
enum ExportTextLayout {
    static let cellFontSize: CGFloat = 8
    static let columnSpacing: CGFloat = 3
    /// Extra point so a wrap that lands on the line edge is not clipped.
    static let slack: CGFloat = 2

    static func contentWidth(metrics: ExportPageMetrics) -> CGFloat {
        metrics.pageWidth - metrics.inset * 2
    }

    static func columnWidth(columnCount: Int, contentWidth: CGFloat) -> CGFloat {
        let gaps = CGFloat(max(columnCount - 1, 0)) * columnSpacing
        let count = CGFloat(max(columnCount, 1))
        return max((contentWidth - gaps) / count, 1)
    }

    static func textHeight(_ text: String, font: UIFont, width: CGFloat) -> CGFloat {
        let sample = text.isEmpty ? " " : text
        let rect = (sample as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        return ceil(rect.height)
    }

    static func headerHeight(columns: [ExportColumn], metrics: ExportPageMetrics) -> CGFloat {
        let width = columnWidth(columnCount: columns.count, contentWidth: contentWidth(metrics: metrics))
        let font = UIFont.systemFont(ofSize: cellFontSize, weight: .bold)
        let measured = columns.map { textHeight($0.title, font: font, width: width) }.max() ?? 0
        return max(measured + slack, metrics.columnHeader)
    }

    static func rowHeight(
        row: ExportTableRow,
        columns: [ExportColumn],
        metrics: ExportPageMetrics
    ) -> CGFloat {
        let width = contentWidth(metrics: metrics)
        let colWidth = columnWidth(columnCount: columns.count, contentWidth: width)
        let font = UIFont.systemFont(ofSize: cellFontSize)
        let measuredCells = columns.enumerated().map { index, _ -> CGFloat in
            let text = index < row.cells.count ? row.cells[index] : ""
            return textHeight(text, font: font, width: colWidth)
        }.max() ?? 0
        var height = max(measuredCells + slack, metrics.entryRow)
        if let remarks = row.remarks, !remarks.isEmpty {
            let remarkFont = UIFont.systemFont(ofSize: cellFontSize)
            let remarkHeight = textHeight(remarks, font: remarkFont, width: width)
            height += max(remarkHeight + slack, metrics.remarksRow)
        }
        return height
    }
}
