import SwiftUI

/// One row of an entries table. Column titles and cells come from the logbook's column list.
struct ExportEntriesTable: View {
    let columns: [ExportColumn]
    let cells: [String]
    var fontSize: CGFloat = 8
    var weight: Font.Weight = .regular
    var color: Color = ExportDeskInk.primary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            ForEach(Array(columns.enumerated()), id: \.element.id) { index, column in
                Text(index < cells.count ? cells[index] : "")
                    .font(.system(size: fontSize, weight: weight))
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity, alignment: column.trailing ? .trailing : .leading)
            }
        }
    }
}

enum ExportDeskInk {
    static let primary = Color(red: 0.051, green: 0.086, blue: 0.114)
    static let body = Color(red: 0.10, green: 0.12, blue: 0.14)
    static let muted = Color(red: 0.29, green: 0.33, blue: 0.38)
    static let remark = Color(red: 0.42, green: 0.46, blue: 0.50)
    static let rule = Color(red: 0.60, green: 0.64, blue: 0.67)
    static let hairline = Color(red: 0.78, green: 0.80, blue: 0.82)
    static let paper = Color(red: 0.957, green: 0.945, blue: 0.918)
}
