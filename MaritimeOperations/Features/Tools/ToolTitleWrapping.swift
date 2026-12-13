import Foundation

/// Port subtitle length, and how many lines the Tools list gives it.
enum ToolsRowLayout {
    /// Port keeps the count line after a search. Before that, the "no searches yet" tail needs a second line.
    static func portStatusText(countLine: String, searched: Bool) -> String {
        searched ? countLine : "\(countLine) · no searches yet"
    }

    /// Other rows stay one line at the default size and two at accessibility sizes.
    /// Port is two lines at every size so the offline count is not cut off.
    static func statusLineLimit(isPortUnlocode: Bool, accessibilitySize: Bool) -> Int {
        if isPortUnlocode { return 2 }
        return accessibilitySize ? 2 : 1
    }
}

/// Splits a Tools row title into whole words for the accessibility-size layout.
/// Each token is one word. Every token except the last keeps a trailing space
/// so the line still reads as a sentence. A token never contains a space, so
/// the row cannot break "Compass" or "Catenary" in the middle.
enum ToolTitleWrapping {
    static func tokens(_ title: String) -> [String] {
        let words = title.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        return words.enumerated().map { index, word in
            index == words.count - 1 ? word : word + " "
        }
    }
}
