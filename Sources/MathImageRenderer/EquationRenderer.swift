import AppKit
import WebKit

/// A finished equation. `png` is exactly what gets copied and saved.
struct EquationImage {
    let png: Data
    let tiff: Data
    let preview: NSImage
}

enum RenderOutcome {
    case image(EquationImage)
    case empty
    /// The LaTeX is invalid; the message comes from MathJax.
    case invalid(String)
}

/// Turns LaTeX into a PNG using MathJax in a web view that is never shown.
@MainActor
final class EquationRenderer: NSObject, WKNavigationDelegate {
    private let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
    private let resources: URL
    private var loading: Task<Void, Error>?
    private var loadContinuation: CheckedContinuation<Void, Error>?

    /// - Parameter resources: folder holding `renderer.html` and `mathjax/`.
    init(resources: URL) {
        self.resources = resources
        super.init()
        webView.navigationDelegate = self
    }

    /// - Parameter background: a CSS color, or nil for a transparent image.
    func render(_ tex: String, textColor: String, background: String?) async throws -> RenderOutcome {
        try await loadPage()
        let value = try await webView.callAsyncJavaScript(
            "return await renderEquation(tex, textColor, background)",
            arguments: ["tex": tex, "textColor": textColor, "background": background ?? NSNull()],
            contentWorld: .page
        )
        guard let result = value as? [String: Any] else { throw RenderError.badResult }
        if let message = result["error"] as? String { return .invalid(message) }
        if result["empty"] != nil { return .empty }
        guard let base64 = result["png"] as? String,
              let scale = result["scale"] as? Double,
              let data = Data(base64Encoded: base64),
              let image = Self.makeImage(from: data, scale: scale)
        else { throw RenderError.badResult }
        return .image(image)
    }

    /// Records the resolution in the file, so the image pastes at its point size rather than 4x too big.
    private static func makeImage(from data: Data, scale: Double) -> EquationImage? {
        guard let bitmap = NSBitmapImageRep(data: data) else { return nil }
        bitmap.size = NSSize(width: Double(bitmap.pixelsWide) / scale,
                             height: Double(bitmap.pixelsHigh) / scale)
        guard let png = bitmap.representation(using: .png, properties: [:]),
              let tiff = bitmap.tiffRepresentation(using: .lzw, factor: 0)
        else { return nil }
        let preview = NSImage(size: bitmap.size)
        preview.addRepresentation(bitmap)
        return EquationImage(png: png, tiff: tiff, preview: preview)
    }

    // MARK: - Page loading

    private func loadPage() async throws {
        if loading == nil {
            loading = Task {
                try await withCheckedThrowingContinuation { continuation in
                    loadContinuation = continuation
                    webView.loadFileURL(resources.appendingPathComponent("renderer.html"),
                                        allowingReadAccessTo: resources)
                }
            }
        }
        do {
            try await loading?.value
        } catch {
            loading = nil
            throw error
        }
    }

    private func finishLoading(_ result: Result<Void, Error>) {
        loadContinuation?.resume(with: result)
        loadContinuation = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishLoading(.success(()))
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finishLoading(.failure(error))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
        finishLoading(.failure(error))
    }

    /// macOS may kill the web process to free memory; the next render reloads the page.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        finishLoading(.failure(RenderError.badResult))
        loading = nil
    }
}

enum RenderError: LocalizedError {
    case badResult

    var errorDescription: String? { "The equation could not be drawn. Edit it to try again." }
}
