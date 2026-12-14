// Draws the app icon: a square root sign over a checkerboard tile.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit
import SwiftUI

let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Draws on a 1024-point canvas with y pointing down.
func drawIcon(in context: CGContext) {
    // Apple's icon grid: an 824-point rounded square, centered.
    let plate = RoundedRectangle(cornerRadius: 185, style: .continuous)
        .path(in: CGRect(x: 100, y: 100, width: 824, height: 824)).cgPath
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x000000, 0.3))
    context.addPath(plate)
    context.setFillColor(color(0x1B1D2A))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(plate)
    context.clip()
    let gradient = CGGradient(colorsSpace: sRGB,
                              colors: [color(0x343850), color(0x14151F)] as CFArray,
                              locations: [0, 1])!
    context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 100),
                               end: CGPoint(x: 512, y: 924), options: [])
    context.restoreGState()

    // Square root sign, as one even stroke.
    context.setStrokeColor(color(0xF7F4EC))
    context.setLineJoin(.round)
    context.setLineCap(.round)
    context.setLineWidth(46)
    context.move(to: CGPoint(x: 244, y: 548))
    context.addLine(to: CGPoint(x: 318, y: 548))
    context.addLine(to: CGPoint(x: 396, y: 704))
    context.addLine(to: CGPoint(x: 492, y: 324))
    context.addLine(to: CGPoint(x: 780, y: 324))
    context.strokePath()

    // The image: a 2 x 2 checkerboard, the usual sign for transparency.
    let tile = CGRect(x: 550, y: 454, width: 230, height: 230)
    context.addPath(RoundedRectangle(cornerRadius: 44, style: .continuous).path(in: tile).cgPath)
    context.clip()
    context.setFillColor(color(0xFFB454))
    context.fill(tile)
    context.setFillColor(color(0xF7F4EC))
    context.fill(CGRect(x: tile.midX, y: tile.minY, width: 115, height: 115))
    context.fill(CGRect(x: tile.minX, y: tile.midY, width: 115, height: 115))
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                bytesPerRow: 0, space: sRGB,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: CGFloat(pixels))
        context.scaleBy(x: CGFloat(pixels) / 1024, y: -CGFloat(pixels) / 1024)
        drawIcon(in: context)
        let png = NSBitmapImageRep(cgImage: context.makeImage()!)
            .representation(using: .png, properties: [:])!
        let suffix = scale == 2 ? "@2x" : ""
        try png.write(to: output.appendingPathComponent("icon_\(points)x\(points)\(suffix).png"))
    }
}
