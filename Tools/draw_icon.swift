// Draws the app icon: root, fifth and octave on three strings.
// usage: swift Tools/draw_icon.swift OUTPUT.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024.0
let columns = [232.0, 512, 792]  // middle of each fret
let rows = [262.0, 512, 762]  // strings, thinnest first
let noteSize = 220.0

let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ red: Double, _ green: Double, _ blue: Double) -> CGColor {
    CGColor(colorSpace: space, components: [red, green, blue, 1])!
}
let orange = color(1, 0.58, 0.16)
let white = color(0.97, 0.97, 0.98)

// App icons must not have an alpha channel.
let context = CGContext(
    data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
context.translateBy(x: 0, y: size)  // y grows downwards, as on screen
context.scaleBy(x: 1, y: -1)

let background = CGGradient(
    colorsSpace: space, colors: [color(0.21, 0.21, 0.24), color(0.08, 0.08, 0.10)] as CFArray,
    locations: nil)!
context.drawLinearGradient(background, start: .zero, end: CGPoint(x: 0, y: size), options: [])

func fill(_ rect: CGRect, _ color: CGColor, radius: Double = 0) {
    context.setFillColor(color)
    context.addPath(
        CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.fillPath()
}

for x in [372.0, 652] {
    fill(CGRect(x: x - 8, y: 0, width: 16, height: size), color(0.36, 0.36, 0.40))
}
for (y, thickness) in zip(rows, [14.0, 22, 30]) {
    fill(CGRect(x: 0, y: y - thickness / 2, width: size, height: thickness), color(0.62, 0.62, 0.66))
}

func note(column: Int, row: Int, isRoot: Bool) {
    let rect = CGRect(
        x: columns[column] - noteSize / 2, y: rows[row] - noteSize / 2,
        width: noteSize, height: noteSize)
    fill(rect, isRoot ? orange : white, radius: isRoot ? noteSize * 0.22 : noteSize / 2)
}
note(column: 0, row: 2, isRoot: true)
note(column: 2, row: 1, isRoot: false)
note(column: 2, row: 0, isRoot: true)

let url = URL(fileURLWithPath: CommandLine.arguments[1])
let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(file, context.makeImage()!, nil)
guard CGImageDestinationFinalize(file) else { fatalError("Could not write \(url.path)") }
