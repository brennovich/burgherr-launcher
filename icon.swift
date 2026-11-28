import AppKit
import CoreImage

let arguments = CommandLine.arguments
guard arguments.count == 11 else {
    FileHandle.standardError.write("usage: icon.swift <background> <crop-x> <crop-y> <crop-side> <blur-sigma> <border-width> <artwork.png> <artwork-scale> <artwork-center-y> <output.png>\n".data(using: .utf8)!)
    exit(1)
}

func loadImage(_ path: String) -> CGImage {
    NSImage(contentsOfFile: path)!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
}

func blur(_ image: CGImage, sigma: Double) -> CGImage {
    let input = CIImage(cgImage: image)
    let output = input.clampedToExtent().applyingGaussianBlur(sigma: sigma)
    return CIContext().createCGImage(output, from: input.extent)!
}

let background = loadImage(arguments[1])
let cropSide = Double(arguments[4])!
let crop = CGRect(x: Double(arguments[2])!, y: Double(arguments[3])!, width: cropSide, height: cropSide)
let backgroundBlurSigma = Double(arguments[5])!
let borderWidth = CGFloat(Double(arguments[6])!)
let artwork = loadImage(arguments[7])
let artworkScale = CGFloat(Double(arguments[8])!)
let artworkCenterY = CGFloat(Double(arguments[9])!)
let output = URL(fileURLWithPath: arguments[10])

let canvasSize = 1024
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tileCornerRadius: CGFloat = 185

let context = CGContext(
    data: nil, width: canvasSize, height: canvasSize, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
context.interpolationQuality = .high
let tilePath = CGPath(roundedRect: tile, cornerWidth: tileCornerRadius, cornerHeight: tileCornerRadius, transform: nil)
context.addPath(tilePath)
context.clip()
context.draw(blur(background.cropping(to: crop)!, sigma: backgroundBlurSigma), in: tile)

// The stroke is centered on the clipped tile edge, so only the inner half is drawn.
context.saveGState()
context.addPath(tilePath)
context.setLineWidth(borderWidth * 2)
context.replacePathWithStrokedPath()
context.clip()
let borderGradient = CGGradient(
    colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
    colors: [NSColor(white: 0.95, alpha: 1).cgColor, NSColor(white: 0.65, alpha: 1).cgColor] as CFArray,
    locations: [0, 1])!
context.drawLinearGradient(borderGradient, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])
context.restoreGState()

let opening = tile.insetBy(dx: borderWidth, dy: borderWidth)
let openingCornerRadius = tileCornerRadius - borderWidth
let openingPath = CGPath(roundedRect: opening, cornerWidth: openingCornerRadius, cornerHeight: openingCornerRadius, transform: nil)

// The filled ring lies outside the opening clip, so only its shadow is drawn.
context.saveGState()
context.addPath(openingPath)
context.clip()
context.setShadow(offset: CGSize(width: 0, height: -8), blur: 24, color: NSColor.black.withAlphaComponent(0.6).cgColor)
context.addRect(tile.insetBy(dx: -tile.width, dy: -tile.height))
context.addPath(openingPath)
context.fillPath(using: .evenOdd)
context.restoreGState()

context.addPath(openingPath)
context.setLineWidth(6)
context.setStrokeColor(NSColor.black.withAlphaComponent(0.5).cgColor)
context.strokePath()

let artworkSide = tile.width * artworkScale
let artworkRect = CGRect(
    x: tile.midX - artworkSide / 2, y: tile.minY + tile.height * artworkCenterY - artworkSide / 2,
    width: artworkSide, height: artworkSide)
context.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: NSColor.black.withAlphaComponent(0.6).cgColor)
context.draw(artwork, in: artworkRect)

try! NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!.write(to: output)
