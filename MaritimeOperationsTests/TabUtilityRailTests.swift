import Testing
@testable import MaritimeOperations

@MainActor
struct TabUtilityRailTests {
    @Test func mainRailShowsBooksThenSettings() {
        #expect(TabUtilityRail.items(showsAdd: false, showsMainUtilities: true) == [.books, .settings])
    }

    @Test func addSitsAboveBooksAndSettings() {
        #expect(
            TabUtilityRail.items(showsAdd: true, showsMainUtilities: true) == [.add, .books, .settings]
        )
    }

    @Test func splitBookShowsAddAlone() {
        #expect(TabUtilityRail.items(showsAdd: true, showsMainUtilities: false) == [.add])
    }

    @Test func emptyWhenTheTabHasNoUtilityActions() {
        #expect(TabUtilityRail.items(showsAdd: false, showsMainUtilities: false).isEmpty)
    }

    @Test func utilityLabelsAreSingleWords() {
        #expect(TabUtilityRail.Item.add.title == "Add")
        #expect(TabUtilityRail.Item.books.title == "Books")
        #expect(TabUtilityRail.Item.settings.title == "Settings")
        #expect(AppTab.main.title == "Main")
        #expect(AppTab.log.title == "Entries")
        #expect(AppTab.tools.title == "Tools")
        #expect(AppTab.export.title == "Export")
    }

    @Test func addMovesToTheRailOnlyOnADuoSplit() {
        #expect(TabUtilityRail.publishesAddToRail(layout: .rail, split: true))
        #expect(!TabUtilityRail.publishesAddToRail(layout: .rail, split: false))
        #expect(!TabUtilityRail.publishesAddToRail(layout: .bottomBar, split: true))
        #expect(!TabUtilityRail.publishesAddToRail(layout: .bottomBar, split: false))
    }

    @Test func utilityIdentifiersStayBesideTheToolbarButtons() {
        #expect(TabUtilityRail.Item.add.railAccessibilityIdentifier == "railUtility.add")
        #expect(TabUtilityRail.Item.books.railAccessibilityIdentifier == "railUtility.books")
        #expect(TabUtilityRail.Item.settings.railAccessibilityIdentifier == "railUtility.settings")
    }

    @Test func toolsKeyboardHidesTheRailTheSameWayAsTheBar() {
        #expect(!ToolsKeyboardPass.showsFloatingTabBar(onToolsTab: true, keyboardVisible: true, sheetPresented: false))
        #expect(ToolsKeyboardPass.showsFloatingTabBar(onToolsTab: true, keyboardVisible: false, sheetPresented: false))
        #expect(ToolsKeyboardPass.showsFloatingTabBar(onToolsTab: false, keyboardVisible: true, sheetPresented: false))
    }
}
