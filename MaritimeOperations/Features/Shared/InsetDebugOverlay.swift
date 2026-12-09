#if DEBUG
import os
import SwiftUI

/// Tiny inset readout. Compiled only in DEBUG, and only visible with `-MOShowInsets YES`.
struct InsetDebugOverlay: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .medium, design: .monospaced))
            .foregroundStyle(AppTheme.textPrimary)
            .padding(4)
            .background(AppTheme.card.opacity(0.92), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .padding(6)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

enum ChromeInsetReadout {
    static func line(
        snapshot: ChromeInsetSnapshot,
        sizeClass: UserInterfaceSizeClass?,
        layout: TabChromeLayout
    ) -> String {
        let sizeName: String
        switch sizeClass {
        case .compact: sizeName = "compact"
        case .regular: sizeName = "regular"
        default: sizeName = "unspecified"
        }
        let chrome = layout == .rail ? "rail" : "bar"
        return String(
            format: "top %.1f  leading %.1f\nbottom %.1f  trailing %.1f\n%.0f×%.0f  %@  %@",
            snapshot.top,
            snapshot.leading,
            snapshot.bottom,
            snapshot.trailing,
            snapshot.container.width,
            snapshot.container.height,
            sizeName,
            chrome
        )
    }
}

enum ChromeInsetLog {
    static let logger = Logger(
        subsystem: "no.henningolsen.MaritimeOperations",
        category: "chrome"
    )
    private static var last: String?

    /// Logs once per distinct readout. Same text on the next layout is skipped.
    static func note(_ message: String) {
        guard message != last else { return }
        last = message
        logger.log("\(message, privacy: .public)")
    }
}
#endif
