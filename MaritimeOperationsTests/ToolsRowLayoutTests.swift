import Foundation
import Testing
@testable import MaritimeOperations

/// Tools rows: titles wrap on whole words, and the port subtitle may use two lines.
struct ToolsRowLayoutTests {
    @Test func everyToolTitleWrapsOnWholeWords() {
        let titles = ToolsHomeView.toolTitles()
        #expect(titles == [
            "Gyro & Compass",
            "Catenary",
            "Winch capacity",
            "Chain locker",
            "Crane heel",
            "Slinging & Rigging",
            "Port UN/LOCODE",
        ])
        for title in titles {
            let tokens = ToolTitleWrapping.tokens(title)
            #expect(tokens.joined() == title)
            #expect(!tokens.isEmpty)
            for token in tokens {
                let word = token.trimmingCharacters(in: .whitespaces)
                #expect(!word.isEmpty)
                #expect(!word.contains(" "))
                #expect(!word.contains("-"))
            }
        }
        #expect(ToolTitleWrapping.tokens("Catenary") == ["Catenary"])
        #expect(ToolTitleWrapping.tokens("Gyro & Compass") == ["Gyro ", "& ", "Compass"])
    }

    @Test func portSubtitleUsesTwoLinesSoTheCountFits() {
        #expect(ToolsHomeView.statusLineLimit(isPortUnlocode: true, accessibilitySize: false) == 2)
        #expect(ToolsHomeView.statusLineLimit(isPortUnlocode: true, accessibilitySize: true) == 2)
        #expect(ToolsHomeView.statusLineLimit(isPortUnlocode: false, accessibilitySize: false) == 1)
        #expect(ToolsHomeView.statusLineLimit(isPortUnlocode: false, accessibilitySize: true) == 2)

        let count = ToolsHomeView.portCountLine(17_612)
        #expect(count == "17.6k ports offline")
        #expect(ToolsHomeView.portStatusText(countLine: count, searched: false) == "17.6k ports offline · no searches yet")
        #expect(ToolsHomeView.portStatusText(countLine: count, searched: true) == count)
    }
}
