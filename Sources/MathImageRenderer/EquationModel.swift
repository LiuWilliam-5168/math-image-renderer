import AppKit
import UniformTypeIdentifiers

enum Background: String, CaseIterable, Identifiable {
    case white, black, transparent

    var id: Self { self }
    var label: String { rawValue.capitalized }
}

enum TextColor: String, CaseIterable, Identifiable {
    case black, white

    var id: Self { self }
    var label: String { rawValue.capitalized }
}

@MainActor
final class EquationModel: ObservableObject {
    @Published var tex = #"x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}"# {
        didSet { if tex != oldValue { scheduleRender(after: .milliseconds(200)) } }
    }
    @Published var background: Background {
        didSet {
            UserDefaults.standard.set(background.rawValue, forKey: "background")
            scheduleRender()
        }
    }
    /// Only used for transparent images; white and black backgrounds fix the text color.
    @Published var transparentTextColor: TextColor {
        didSet {
            UserDefaults.standard.set(transparentTextColor.rawValue, forKey: "transparentTextColor")
            scheduleRender()
        }
    }

    /// The last equation that rendered. Kept while the input is invalid.
    @Published private(set) var image: EquationImage?
    @Published private(set) var errorMessage: String?
    @Published private(set) var justCopied = false

    var canExport: Bool { image != nil && errorMessage == nil }

    private let renderer: EquationRenderer
    private var renderTask: Task<Void, Never>?
    private var copiedTask: Task<Void, Never>?
    private var hasSaved = false

    init(renderer: EquationRenderer) {
        self.renderer = renderer
        let defaults = UserDefaults.standard
        background = defaults.string(forKey: "background").flatMap(Background.init) ?? .white
        transparentTextColor = defaults.string(forKey: "transparentTextColor")
            .flatMap(TextColor.init) ?? .black
        scheduleRender()
    }

    // MARK: - Rendering

    private var textColor: TextColor {
        switch background {
        case .white: .black
        case .black: .white
        case .transparent: transparentTextColor
        }
    }

    /// Replaces any render still in progress, so an older result never overwrites a newer one.
    private func scheduleRender(after delay: Duration = .zero) {
        renderTask?.cancel()
        renderTask = Task {
            if delay > .zero { try? await Task.sleep(for: delay) }
            guard !Task.isCancelled else { return }
            let outcome: RenderOutcome
            do {
                outcome = try await renderer.render(
                    tex,
                    textColor: textColor.rawValue,
                    background: background == .transparent ? nil : background.rawValue
                )
            } catch {
                outcome = .invalid(error.localizedDescription)
            }
            guard !Task.isCancelled else { return }
            apply(outcome)
        }
    }

    private func apply(_ outcome: RenderOutcome) {
        switch outcome {
        case .image(let newImage):
            image = newImage
            errorMessage = nil
        case .empty:
            image = nil
            errorMessage = nil
        case .invalid(let message):
            errorMessage = message
        }
    }

    /// The image for the current input, waiting for a pending render first.
    private func currentImage() async -> EquationImage? {
        await renderTask?.value
        return canExport ? image : nil
    }

    // MARK: - Export

    func copyImage() {
        Task {
            guard let image = await currentImage() else { return }
            let item = NSPasteboardItem()
            item.setData(image.png, forType: .png)
            item.setData(image.tiff, forType: .tiff) // for apps that do not accept PNG
            NSPasteboard.general.clearContents()
            guard NSPasteboard.general.writeObjects([item]) else { return }
            showCopied()
        }
    }

    private func showCopied() {
        justCopied = true
        copiedTask?.cancel()
        copiedTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { justCopied = false }
        }
    }

    func downloadImage() {
        Task {
            guard let image = await currentImage() else { return }
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.png]
            panel.nameFieldStringValue = "equation.png"
            if !hasSaved { // afterwards the panel remembers the last folder used
                panel.directoryURL = FileManager.default
                    .urls(for: .downloadsDirectory, in: .userDomainMask).first
            }
            guard panel.runModal() == .OK, let url = panel.url else { return }
            do {
                try image.png.write(to: url, options: .atomic)
                hasSaved = true
            } catch {
                NSAlert(error: error).runModal()
            }
        }
    }
}
