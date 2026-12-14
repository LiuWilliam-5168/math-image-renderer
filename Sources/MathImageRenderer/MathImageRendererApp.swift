import SwiftUI

@main
struct MathImageRendererApp: App {
    @StateObject private var model = EquationModel(
        renderer: EquationRenderer(resources: Bundle.main.resourceURL!)
    )

    var body: some Scene {
        Window("Math Image Renderer", id: "main") {
            ContentView(model: model)
        }
        .defaultSize(width: 760, height: 520)
        .commands {
            CommandGroup(replacing: .saveItem) {
                Button("Download Image…", action: model.downloadImage)
                    .keyboardShortcut("s")
                    .disabled(!model.canExport)
            }
            CommandGroup(after: .pasteboard) {
                Button("Copy Image", action: model.copyImage)
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                    .disabled(!model.canExport)
            }
        }
    }
}
