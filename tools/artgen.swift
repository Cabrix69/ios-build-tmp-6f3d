import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Generatore di sfondi "Pro" per ABT Wallet.
// Renderizza opere astratte ad alta risoluzione con gradienti, bagliori,
// trame sottili e grana fotografica; le salva come JPEG.

struct RNG {
    var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }

    mutating func unit() -> Double {
        return Double(next() % 1_000_000) / 1_000_000.0
    }

    mutating func range(_ low: Double, _ high: Double) -> Double {
        return low + (high - low) * unit()
    }
}

struct Palette {
    let a: (Double, Double, Double)
    let b: (Double, Double, Double)
    let c: (Double, Double, Double)
}

let palettes: [Palette] = [
    Palette(a: (0.05, 0.14, 0.34), b: (0.10, 0.46, 0.98), c: (0.45, 0.86, 1.00)),
    Palette(a: (0.10, 0.04, 0.26), b: (0.55, 0.18, 0.95), c: (0.98, 0.45, 0.82)),
    Palette(a: (0.02, 0.16, 0.14), b: (0.12, 0.72, 0.52), c: (0.65, 0.98, 0.72)),
    Palette(a: (0.22, 0.06, 0.02), b: (0.92, 0.36, 0.12), c: (1.00, 0.78, 0.38)),
    Palette(a: (0.04, 0.08, 0.12), b: (0.32, 0.42, 0.62), c: (0.86, 0.92, 1.00)),
    Palette(a: (0.16, 0.05, 0.10), b: (0.86, 0.18, 0.42), c: (1.00, 0.62, 0.55)),
    Palette(a: (0.03, 0.10, 0.20), b: (0.18, 0.62, 0.86), c: (0.55, 0.95, 0.92)),
    Palette(a: (0.08, 0.09, 0.04), b: (0.55, 0.58, 0.16), c: (0.88, 0.94, 0.52))
]

func color(_ rgb: (Double, Double, Double), _ alpha: Double = 1) -> CGColor {
    return CGColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: alpha)
}

func renderArtwork(index: Int, size: Int, output: URL) {
    var rng = RNG(seed: UInt64(index) &* 7919 &+ 101)
    let palette = palettes[index % palettes.count]
    let space = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return }

    context.setAllowsAntialiasing(true)
    context.interpolationQuality = .high

    // Base: gradiente diagonale deciso.
    let base = CGGradient(
        colorsSpace: space,
        colors: [color(palette.a), color(palette.b), color(palette.a).copy(alpha: 0.92) ?? color(palette.a)] as CFArray,
        locations: [0, 0.55, 1]
    )
    if let base {
        context.drawLinearGradient(
            base,
            start: CGPoint(x: 0, y: 0),
            end: CGPoint(x: Double(size), y: Double(size)),
            options: []
        )
    }

    // Bagliori morbidi in modalità screen.
    context.setBlendMode(.screen)
    for _ in 0..<6 {
        let radius = rng.range(Double(size) * 0.18, Double(size) * 0.55)
        let cx = rng.range(0, Double(size))
        let cy = rng.range(0, Double(size))
        let tint = (rng.unit() > 0.45) ? palette.c : palette.b
        let gradient = CGGradient(
            colorsSpace: space,
            colors: [color(tint, 0.55), color(tint, 0.10), color(tint, 0)] as CFArray,
            locations: [0, 0.55, 1]
        )
        if let gradient {
            context.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: cx, y: cy),
                startRadius: 0,
                endCenter: CGPoint(x: cx, y: cy),
                endRadius: radius,
                options: [.drawsAfterEndLocation]
            )
        }
    }

    // Anelli e archi sottili.
    context.setBlendMode(.plusLighter)
    for _ in 0..<3 {
        let radius = rng.range(Double(size) * 0.25, Double(size) * 0.7)
        let cx = rng.range(Double(size) * 0.2, Double(size) * 0.8)
        let cy = rng.range(Double(size) * 0.2, Double(size) * 0.8)
        context.setStrokeColor(color(palette.c, rng.range(0.05, 0.14)))
        context.setLineWidth(rng.range(0.8, 2.4))
        context.strokeEllipse(in: CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2))
    }

    // Griglia di linee inclinate.
    context.saveGState()
    context.translateBy(x: Double(size) / 2, y: Double(size) / 2)
    context.rotate(by: .pi / 7)
    context.setStrokeColor(color((1, 1, 1), 0.035))
    context.setLineWidth(1)
    var offset = -Double(size)
    while offset < Double(size) {
        context.move(to: CGPoint(x: offset, y: -Double(size)))
        context.addLine(to: CGPoint(x: offset, y: Double(size)))
        offset += 26
    }
    context.strokePath()
    context.restoreGState()

    // Grana: rumore per-pixel sovrapposto in overlay.
    var noise = [UInt8](repeating: 0, count: size * size * 4)
    for pixel in 0..<(size * size) {
        let value = UInt8(truncatingIfNeeded: Int(rng.next() & 0xFF))
        noise[pixel * 4] = value
        noise[pixel * 4 + 1] = value
        noise[pixel * 4 + 2] = value
        noise[pixel * 4 + 3] = 22
    }
    if let provider = CGDataProvider(data: Data(noise) as CFData),
       let noiseImage = CGImage(
           width: size,
           height: size,
           bitsPerComponent: 8,
           bitsPerPixel: 32,
           bytesPerRow: size * 4,
           space: space,
           bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
           provider: provider,
           decode: nil,
           shouldInterpolate: false,
           intent: .defaultIntent
       ) {
        context.setBlendMode(.overlay)
        context.draw(noiseImage, in: CGRect(x: 0, y: 0, width: size, height: size))
    }

    // Vignettatura.
    context.setBlendMode(.multiply)
    let vignette = CGGradient(
        colorsSpace: space,
        colors: [color((1, 1, 1), 1), color((0.55, 0.55, 0.6), 0.85), color((0.08, 0.08, 0.1), 1)] as CFArray,
        locations: [0, 0.72, 1]
    )
    if let vignette {
        context.drawRadialGradient(
            vignette,
            startCenter: CGPoint(x: Double(size) / 2, y: Double(size) / 2),
            startRadius: Double(size) * 0.1,
            endCenter: CGPoint(x: Double(size) / 2, y: Double(size) / 2),
            endRadius: Double(size) * 0.78,
            options: [.drawsAfterEndLocation]
        )
    }

    context.setBlendMode(.normal)
    guard let image = context.makeImage() else { return }
    guard let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.94] as CFDictionary)
    CGImageDestinationFinalize(destination)
}

let arguments = CommandLine.arguments
let outputDirectory = arguments.count > 1 ? arguments[1] : "."
let count = arguments.count > 2 ? (Int(arguments[2]) ?? 16) : 16
let size = arguments.count > 3 ? (Int(arguments[3]) ?? 2048) : 2048

try? FileManager.default.createDirectory(atPath: outputDirectory, withIntermediateDirectories: true)
for index in 1...count {
    let name = String(format: "art%02d.jpg", index)
    let url = URL(fileURLWithPath: outputDirectory).appendingPathComponent(name)
    renderArtwork(index: index, size: size, output: url)
    let bytes = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
    print("\(name) \(bytes) bytes")
}
