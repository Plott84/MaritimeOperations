import Foundation
import PDFKit
import SwiftUI
import UIKit

/// Writes PDF / CSV to temporary URLs and presents Share / AirPrint.
@MainActor
enum ExportDocumentBuilder {
    struct Artifacts {
        var pdfURL: URL
        var csvURL: URL
    }

    /// Builds a multi-page A4 PDF plus CSV in the system temp directory.
    /// The CSV includes entry records. The same CSV is appended after the PDF `%%EOF`
    /// so Import can read a PDF from this Share without changing the drawn pages.
    static func makeArtifacts(
        snapshot: ExportSnapshot,
        books: ExportBookSelection,
        filter: ExportDateFilter,
        dp: [DPEntry],
        moves: [RigMove],
        rov: [ROVEntry],
        crane: [CraneEntry]
    ) throws -> Artifacts {
        let stamp = ISO8601DateFormatter().string(from: .now)
            .replacingOccurrences(of: ":", with: "-")
        let base = "MaritimeOperations-Export-\(stamp)"
        let tmp = FileManager.default.temporaryDirectory

        let pdfURL = tmp.appendingPathComponent("\(base).pdf")
        let csvURL = tmp.appendingPathComponent("\(base).csv")

        let csv = try ImportExchange.encodeCSV(
            books: books, filter: filter, dp: dp, moves: moves, rov: rov, crane: crane
        )
        try csv.write(to: csvURL, atomically: true, encoding: .utf8)

        let drawn = try pdfData(
            snapshot: snapshot, books: books, filter: filter,
            dp: dp, moves: moves, rov: rov, crane: crane
        )
        try ImportExchange.embedCSV(csv, in: drawn).write(to: pdfURL, options: .atomic)

        return Artifacts(pdfURL: pdfURL, csvURL: csvURL)
    }

    /// Drawn A4 pages, before the CSV trailer Import reads. Tests parse this with PDFKit.
    static func pdfData(
        snapshot: ExportSnapshot,
        books: ExportBookSelection,
        filter: ExportDateFilter,
        dp: [DPEntry],
        moves: [RigMove],
        rov: [ROVEntry],
        crane: [CraneEntry]
    ) throws -> Data {
        let tables = ExportBookTables.make(
            books: books, filter: filter, dp: dp, moves: moves, rov: rov, crane: crane
        )
        let document = ExportDeskDocument(
            snapshot: snapshot, books: books, filter: filter, tables: tables
        )
        let pages = ExportPagePlan.paginate(books: books, tables: tables)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("MaritimeOperations-Pages-\(UUID().uuidString).pdf")
        try renderPDF(to: url, document: document, pages: pages)
        defer { try? FileManager.default.removeItem(at: url) }
        return try Data(contentsOf: url)
    }

    private static func renderPDF(
        to url: URL,
        document: ExportDeskDocument,
        pages: [ExportPage]
    ) throws {
        let metrics = ExportPageMetrics.a4
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        let merged = PDFDocument()
        var pageURLs: [URL] = []
        defer {
            for pageURL in pageURLs {
                try? FileManager.default.removeItem(at: pageURL)
            }
        }
        // Hold the source documents until the merged file is on disk. insert(_:) can
        // borrow their pages rather than copy the bytes.
        var sources: [PDFDocument] = []
        for (index, page) in pages.enumerated() {
            let pageURL = url.deletingLastPathComponent()
                .appendingPathComponent("\(url.deletingPathExtension().lastPathComponent)-p\(index).pdf")
            try renderPage(page, document: document, metrics: metrics, to: pageURL)
            pageURLs.append(pageURL)
            guard let source = PDFDocument(url: pageURL), let pdfPage = source.page(at: 0) else {
                throw ExportDocumentError.pdfRenderFailed
            }
            sources.append(source)
            merged.insert(pdfPage, at: merged.pageCount)
        }
        guard merged.pageCount == pages.count, merged.write(to: url) else {
            throw ExportDocumentError.pdfRenderFailed
        }
        withExtendedLifetime(sources) {}
    }

    /// One A4 page, same ImageRenderer path the single-page export used.
    private static func renderPage(
        _ page: ExportPage,
        document: ExportDeskDocument,
        metrics: ExportPageMetrics,
        to url: URL
    ) throws {
        let pageView = ExportDeskPageView(document: document, page: page, metrics: metrics)
            .frame(width: metrics.pageWidth, height: metrics.pageHeight)
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: pageView)
        renderer.proposedSize = ProposedViewSize(width: metrics.pageWidth, height: metrics.pageHeight)
        renderer.scale = 2

        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        var written = false
        renderer.render { size, renderInContext in
            var mediaBox = CGRect(origin: .zero, size: size)
            guard let pdf = CGContext(url as CFURL, mediaBox: &mediaBox, nil) else { return }
            pdf.beginPDFPage(nil)
            renderInContext(pdf)
            pdf.endPDFPage()
            pdf.closePDF()
            written = true
        }
        guard written, FileManager.default.fileExists(atPath: url.path) else {
            throw ExportDocumentError.pdfRenderFailed
        }
    }

    static func presentShare(pdfURL: URL, csvURL: URL, from presenter: UIViewController) {
        let items: [Any] = [pdfURL, csvURL]
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let pop = activity.popoverPresentationController {
            pop.sourceView = presenter.view
            pop.sourceRect = CGRect(
                x: presenter.view.bounds.midX,
                y: presenter.view.bounds.maxY - 40,
                width: 1,
                height: 1
            )
            pop.permittedArrowDirections = []
        }
        presenter.present(activity, animated: true)
    }

    static func presentPrint(pdfURL: URL, from presenter: UIViewController) {
        guard UIPrintInteractionController.isPrintingAvailable else { return }
        let printInfo = UIPrintInfo.printInfo()
        printInfo.outputType = .general
        printInfo.jobName = "Maritime Operations Export"
        let controller = UIPrintInteractionController.shared
        controller.printInfo = printInfo
        controller.printingItem = pdfURL
        if printUsesPopover(
            horizontalSizeClass: presenter.traitCollection.horizontalSizeClass,
            idiom: presenter.traitCollection.userInterfaceIdiom
        ) {
            let rect = CGRect(
                x: presenter.view.bounds.midX,
                y: presenter.view.bounds.maxY - 40,
                width: 1,
                height: 1
            )
            controller.present(from: rect, in: presenter.view, animated: true)
        } else {
            controller.present(animated: true)
        }
    }

    /// Regular width and iPad present Print as a popover. Compact phone stays a sheet.
    static func printUsesPopover(
        horizontalSizeClass: UIUserInterfaceSizeClass,
        idiom: UIUserInterfaceIdiom
    ) -> Bool {
        horizontalSizeClass == .regular || idiom == .pad
    }

    /// Top-most presented view controller for Share / Print sheets.
    static func topViewController(base: UIViewController? = nil) -> UIViewController? {
        let root = base ?? keyRootViewController()
        if let nav = root as? UINavigationController {
            return topViewController(base: nav.visibleViewController)
        }
        if let tab = root as? UITabBarController {
            return topViewController(base: tab.selectedViewController)
        }
        if let presented = root?.presentedViewController {
            return topViewController(base: presented)
        }
        return root
    }

    private static func keyRootViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            if let key = scene.windows.first(where: \.isKeyWindow) {
                return key.rootViewController
            }
        }
        return scenes.flatMap(\.windows).first?.rootViewController
    }
}

enum ExportDocumentError: Error {
    case pdfRenderFailed
}
