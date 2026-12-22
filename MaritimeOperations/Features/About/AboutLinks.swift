import Foundation

/// Privacy and Support URLs. A nil URL hides that row.
nonisolated struct AboutLinks: Equatable, Sendable {
    var privacyURL: URL?
    var supportURL: URL?

    static let current = AboutLinks(
        privacyURL: URL(string: "https://henningolsen.no/maritime-operations-privacy-policy.html"),
        supportURL: URL(string: "https://henningolsen.no/maritime-operations-support.html")
    )
}
