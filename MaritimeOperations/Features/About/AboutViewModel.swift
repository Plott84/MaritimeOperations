import Foundation

/// App name, version line, and which About links are visible.
nonisolated struct AboutViewModel: Equatable, Sendable {
    var appName: String
    var versionString: String
    var links: AboutLinks

    var showsPrivacyLink: Bool { links.privacyURL != nil }
    var showsSupportLink: Bool { links.supportURL != nil }

    init(appName: String, version: String, build: String, links: AboutLinks) {
        self.appName = appName
        self.versionString = Self.versionString(version: version, build: build)
        self.links = links
    }

    init(info: [String: Any], links: AboutLinks = .current) {
        self.init(
            appName: Self.appName(in: info),
            version: Self.text(info, "CFBundleShortVersionString") ?? "—",
            build: Self.text(info, "CFBundleVersion") ?? "—",
            links: links
        )
    }

    init(bundle: Bundle = .main, links: AboutLinks = .current) {
        self.init(info: bundle.infoDictionary ?? [:], links: links)
    }

    static func versionString(version: String, build: String) -> String {
        "Version \(version) (\(build))"
    }

    private static func appName(in info: [String: Any]) -> String {
        if let display = text(info, "CFBundleDisplayName") { return display }
        if let name = text(info, "CFBundleName") { return name }
        return "Maritime Operations"
    }

    private static func text(_ info: [String: Any], _ key: String) -> String? {
        guard let value = info[key] as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
