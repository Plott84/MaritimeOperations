import Foundation

/// Hard bound for Import. A DP logbook export is far smaller.
/// Copy keys: `import.error.rejected.lead`, `import.error.tooLarge`, `import.error.tooLarge.justOver`, `import.error.unknownSize`.
enum ImportLimits {
    /// Decimal MB, so the cap matches the "5 MB" alert copy.
    static let maxFileBytes = 5_000_000
}

/// Pure size gate. Nothing is written from here.
/// A nil `byteCount` means the security-scoped URL did not report `.fileSizeKey`.
enum ImportValidator {
    static func validate(byteCount: Int?) -> Result<Void, ImportLimitFailure> {
        guard let byteCount else {
            return .failure(.unknownSize)
        }
        if byteCount > ImportLimits.maxFileBytes {
            return .failure(.tooLarge(byteCount: byteCount))
        }
        return .success(())
    }
}

enum ImportLimitFailure: Error, Equatable, Sendable {
    case tooLarge(byteCount: Int)
    case unknownSize
}

enum ImportLimitFormatting {
    /// Decimal KB/MB, the same units as the "5 MB" limit in the alert.
    /// `ByteCountFormatter` uses the current locale. It has no `locale` property.
    static func byteCountFormatter() -> ByteCountFormatter {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .decimal
        formatter.allowedUnits = [.useKB, .useMB]
        return formatter
    }

    static func fileSize(_ bytes: Int) -> String {
        byteCountFormatter().string(fromByteCount: Int64(bytes))
    }
}

enum ImportLimitCopy {
    static func tooLargeTitle(locale: Locale = .current) -> String {
        String(
            localized: "import.error.tooLarge.title",
            defaultValue: "File too large",
            bundle: ImportErrorCopy.localizedBundle,
            locale: locale
        )
    }

    static func unknownSizeTitle(locale: Locale = .current) -> String {
        String(
            localized: "import.error.unknownSize.title",
            defaultValue: "Can't check this file",
            bundle: ImportErrorCopy.localizedBundle,
            locale: locale
        )
    }

    static func chooseAnotherFile(locale: Locale = .current) -> String {
        String(
            localized: "import.error.chooseAnotherFile",
            defaultValue: "Choose Another File",
            bundle: ImportErrorCopy.localizedBundle,
            locale: locale
        )
    }

    static func cancel(locale: Locale = .current) -> String {
        String(
            localized: "import.error.cancel",
            defaultValue: "Cancel",
            bundle: ImportErrorCopy.localizedBundle,
            locale: locale
        )
    }

    static let tooLargeIdentifier = "importErrorTooLarge"
    static let unknownSizeIdentifier = "importErrorUnknownSize"
}

/// Rejected-import alert copy. The lead, the file name, then the reason.
enum ImportErrorCopy {
    /// `import.error.tooLarge.justOver`
    static let tooLargeJustOverKey = "import.error.tooLarge.justOver"

    static func tooLargeMessage(
        byteCount: Int,
        fileName: String,
        formatter: ByteCountFormatter,
        locale: Locale = .current
    ) -> String {
        let size = formatter.string(fromByteCount: Int64(byteCount))
        let limit = formatter.string(fromByteCount: Int64(ImportLimits.maxFileBytes))
        let reason = size == limit ? justOverReason(locale: locale) : overLimitReason(locale: locale)
        return rejectedMessage(fileName: fileName, reason: reason, locale: locale)
    }

    static func unknownSizeMessage(fileName: String, locale: Locale = .current) -> String {
        rejectedMessage(fileName: fileName, reason: unknownSizeReason(locale: locale), locale: locale)
    }

    static func rejectedMessage(fileName: String, reason: String, locale: Locale = .current) -> String {
        "\(lead(locale: locale))\n\(fileName)\n\(reason)"
    }

    static func lead(locale: Locale = .current) -> String {
        String(
            localized: "import.error.rejected.lead",
            defaultValue: "Not imported. Your entries are unchanged.",
            bundle: localizedBundle,
            locale: locale
        )
    }

    static func overLimitReason(locale: Locale = .current) -> String {
        String(
            localized: "import.error.tooLarge.overLimit",
            defaultValue: "File is over the size limit",
            bundle: localizedBundle,
            locale: locale
        )
    }

    static func justOverReason(locale: Locale = .current) -> String {
        String(
            localized: "import.error.tooLarge.justOver",
            defaultValue: "This file is just over 5 MB.",
            bundle: localizedBundle,
            locale: locale
        )
    }

    static func unknownSizeReason(locale: Locale = .current) -> String {
        String(
            localized: "import.error.unknownSize.reason",
            defaultValue: "Couldn't read this file's size",
            bundle: localizedBundle,
            locale: locale
        )
    }

    static var localizedBundle: Bundle {
        Bundle(identifier: "no.henningolsen.MaritimeOperations") ?? .main
    }
}

enum ImportLimitError: Error, Equatable, Sendable {
    /// `import.error.tooLarge`. The size was read and it is over the cap.
    case tooLarge(byteCount: Int, fileName: String)
    /// `import.error.unknownSize`. `.fileSizeKey` could not be read, so the bytes are not loaded.
    case unknownSize(fileName: String)

    static func make(validating byteCount: Int?, fileName: String) -> ImportLimitError? {
        switch ImportValidator.validate(byteCount: byteCount) {
        case .success:
            return nil
        case .failure(.tooLarge(let count)):
            return .tooLarge(byteCount: count, fileName: fileName)
        case .failure(.unknownSize):
            return .unknownSize(fileName: fileName)
        }
    }

    func title(locale: Locale = .current) -> String {
        switch self {
        case .tooLarge:
            ImportLimitCopy.tooLargeTitle(locale: locale)
        case .unknownSize:
            ImportLimitCopy.unknownSizeTitle(locale: locale)
        }
    }

    var accessibilityIdentifier: String {
        switch self {
        case .tooLarge:
            ImportLimitCopy.tooLargeIdentifier
        case .unknownSize:
            ImportLimitCopy.unknownSizeIdentifier
        }
    }

    func message(locale: Locale = .current) -> String {
        switch self {
        case .tooLarge(let byteCount, let fileName):
            return ImportErrorCopy.tooLargeMessage(
                byteCount: byteCount,
                fileName: fileName,
                formatter: ImportLimitFormatting.byteCountFormatter(),
                locale: locale
            )
        case .unknownSize(let fileName):
            return ImportErrorCopy.unknownSizeMessage(fileName: fileName, locale: locale)
        }
    }
}
