import SwiftUI

/// Actions the trailing utility pill can show. Root tabs publish into this
/// store; pushed book screens keep Add in the toolbar instead.
@Observable
final class TabUtilityActions {
    var showsMainUtilities = false
    var booksAccessibilityLabel = "Books"
    var booksAccessibilityHint: String?
    var onBooks: (() -> Void)?
    var onSettings: (() -> Void)?
    var add: TabUtilityAdd?

    func publishMain(
        booksLabel: String,
        booksHint: String?,
        onBooks: @escaping () -> Void,
        onSettings: @escaping () -> Void
    ) {
        booksAccessibilityLabel = booksLabel
        booksAccessibilityHint = booksHint
        self.onBooks = onBooks
        self.onSettings = onSettings
    }

    func clearMain() {
        onBooks = nil
        onSettings = nil
        booksAccessibilityHint = nil
    }

    /// Main owns Books and Settings. Visibility follows the selected tab so a
    /// NavigationStack disappear cannot hide the utility pill.
    func syncMainVisibility(layout: TabChromeLayout, selection: AppTab) {
        showsMainUtilities = layout == .rail && selection == .main
    }

    func publishAdd(_ add: TabUtilityAdd) {
        self.add = add
    }

    func clearAdd(identifier: String) {
        guard add?.identifier == identifier else { return }
        add = nil
    }
}

/// Contextual Add on the utility pill. The identifier matches the toolbar button
/// so UI tests still find `navAddEntry` and the book-specific add ids.
struct TabUtilityAdd {
    var identifier: String
    var accessibilityLabel: String
    var perform: () -> Void
}

/// Which utility items the pill shows. Add sits above Books and Settings.
nonisolated enum TabUtilityRail: Equatable {
    enum Item: String, Equatable, Hashable, CaseIterable {
        case add
        case books
        case settings

        var title: String {
            switch self {
            case .add: "Add"
            case .books: "Books"
            case .settings: "Settings"
            }
        }

        var systemImage: String {
            switch self {
            case .add: "plus"
            case .books: "star.fill"
            case .settings: "gearshape"
            }
        }

        var railAccessibilityIdentifier: String {
            "railUtility.\(rawValue)"
        }
    }

    static func items(showsAdd: Bool, showsMainUtilities: Bool) -> [Item] {
        var items: [Item] = []
        if showsAdd { items.append(.add) }
        if showsMainUtilities {
            items.append(.books)
            items.append(.settings)
        }
        return items
    }

    /// Split detail on Duo publishes Add to the rail. Compact pushed books keep
    /// Back and + in the toolbar.
    static func publishesAddToRail(layout: TabChromeLayout, split: Bool) -> Bool {
        layout == .rail && split
    }
}

private struct TabChromeLayoutKey: EnvironmentKey {
    static let defaultValue: TabChromeLayout = .bottomBar
}

private struct TabUtilityActionsKey: EnvironmentKey {
    static let defaultValue = TabUtilityActions()
}

extension EnvironmentValues {
    var tabChromeLayout: TabChromeLayout {
        get { self[TabChromeLayoutKey.self] }
        set { self[TabChromeLayoutKey.self] = newValue }
    }

    var tabUtilityActions: TabUtilityActions {
        get { self[TabUtilityActionsKey.self] }
        set { self[TabUtilityActionsKey.self] = newValue }
    }
}

extension TabUtilityRail {
    /// Main rail always shows Books and Settings. Add is independent.
    static func showsMainUtilities(layout: TabChromeLayout, selection: AppTab) -> Bool {
        layout == .rail && selection == .main
    }
}

extension View {
    /// Root-tab Add. On a Duo split this moves to the utility pill; otherwise
    /// the existing toolbar button stays.
    func railUtilityAdd(
        identifier: String,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        modifier(RailUtilityAddModifier(
            identifier: identifier,
            accessibilityLabel: accessibilityLabel,
            action: action
        ))
    }
}

private struct RailUtilityAddModifier: ViewModifier {
    var identifier: String
    var accessibilityLabel: String
    var action: () -> Void

    @Environment(\.tabChromeLayout) private var layout
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.tabUtilityActions) private var utilities

    private var split: Bool {
        DuoSizeClass.usesSplit(
            horizontal: DuoAxisClass(horizontalSizeClass),
            vertical: DuoAxisClass(verticalSizeClass)
        )
    }

    private var publishesToRail: Bool {
        TabUtilityRail.publishesAddToRail(layout: layout, split: split)
    }

    func body(content: Content) -> some View {
        content
            .toolbar {
                if !publishesToRail {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: action) {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel(accessibilityLabel)
                        .accessibilityIdentifier(identifier)
                    }
                }
            }
            .onAppear(perform: sync)
            .onDisappear { utilities.clearAdd(identifier: identifier) }
            .onChange(of: publishesToRail) { _, _ in sync() }
    }

    private func sync() {
        if publishesToRail {
            utilities.publishAdd(
                TabUtilityAdd(
                    identifier: identifier,
                    accessibilityLabel: accessibilityLabel,
                    perform: action
                )
            )
        } else {
            utilities.clearAdd(identifier: identifier)
        }
    }
}
