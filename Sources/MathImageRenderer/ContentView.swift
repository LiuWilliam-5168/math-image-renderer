import SwiftUI

struct ContentView: View {
    @ObservedObject var model: EquationModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LatexEditor(text: $model.tex)
                .frame(height: 110)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.separator))

            if let message = model.errorMessage {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .font(.callout)
                    .textSelection(.enabled)
            }

            preview

            controls
        }
        .padding(16)
        .frame(minWidth: 760, minHeight: 420)
    }

    private var preview: some View {
        ZStack {
            Color(nsColor: .underPageBackgroundColor)
            if let image = model.image?.preview {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .background { if model.background == .transparent { Checkerboard() } }
                    .frame(maxWidth: image.size.width, maxHeight: image.size.height)
                    .padding(16)
                    .opacity(model.errorMessage == nil ? 1 : 0.35)
                    .accessibilityLabel("Equation preview")
            } else if model.errorMessage == nil {
                Text("Type an equation above")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var controls: some View {
        HStack(spacing: 16) {
            Picker("Background", selection: $model.background) {
                ForEach(Background.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .fixedSize()

            if model.background == .transparent {
                Picker("Text", selection: $model.transparentTextColor) {
                    ForEach(TextColor.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }

            Spacer(minLength: 0)

            Button(action: model.copyImage) {
                // Both labels take up space, so the button does not change width.
                ZStack {
                    Text("Copy Image").opacity(model.justCopied ? 0 : 1)
                    Text("Copied").opacity(model.justCopied ? 1 : 0)
                }
            }
            .fixedSize()
            .help("Copy the image (⇧⌘C)")
            .disabled(!model.canExport)

            Button("Download…", action: model.downloadImage)
                .fixedSize()
                .help("Save the image as a PNG file (⌘S)")
                .disabled(!model.canExport)
        }
    }
}

/// Mid-gray squares, so both black and white text stay readable on top.
private struct Checkerboard: View {
    var body: some View {
        Canvas { context, size in
            let side: CGFloat = 8
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(white: 0.62)))
            var squares = Path()
            for row in 0...Int(size.height / side) {
                for column in stride(from: row % 2, through: Int(size.width / side), by: 2) {
                    squares.addRect(CGRect(x: CGFloat(column) * side, y: CGFloat(row) * side,
                                           width: side, height: side))
                }
            }
            context.fill(squares, with: .color(Color(white: 0.54)))
        }
    }
}
