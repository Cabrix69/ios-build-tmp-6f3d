import SwiftUI
import UIKit

// MARK: - Numero carta

enum AssetCardNumber {
    /// Numero stabile per carta: dipende solo dall'id della posizione, quindi non cambia tra un avvio e l'altro.
    static func number(for id: UUID) -> String {
        var state = id.uuidString.utf8.reduce(UInt64(0x9E37_79B9_7F4A_7C15)) { hash, byte in
            (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        var digits = ""
        for index in 0..<16 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let digit = Int((state >> 33) % 10)
            digits.append(String(index == 0 ? max(digit, 1) : digit))
        }
        var grouped: [String] = []
        var cursor = digits.startIndex
        while cursor < digits.endIndex {
            let next = digits.index(cursor, offsetBy: 4, limitedBy: digits.endIndex) ?? digits.endIndex
            grouped.append(String(digits[cursor..<next]))
            cursor = next
        }
        return grouped.joined(separator: " ")
    }

    static func masked(_ number: String) -> String {
        guard let last = number.split(separator: " ").last else { return number }
        return "•••• •••• •••• \(last)"
    }
}

// MARK: - Indirizzo wallet della carta

enum AssetCardAddress {
    /// Indirizzo casuale ma stabile per carta, usato quando non c'è un wallet collegato.
    static func random(for id: UUID) -> String {
        var state = id.uuidString.utf8.reduce(UInt64(0x243F_6A88_85A3_08D3)) { hash, byte in
            (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        let alphabet = Array("0123456789abcdef")
        var chars = ""
        for _ in 0..<40 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            chars.append(alphabet[Int((state >> 33) % 16)])
        }
        return "0x" + chars
    }
}

// MARK: - Logo e colore principale dell'asset

@MainActor
final class AssetLogoStore: ObservableObject {
    static let shared = AssetLogoStore()

    @Published private(set) var images: [String: UIImage] = [:]
    @Published private(set) var colors: [String: Color] = [:]
    private var pending: Set<String> = []

    func image(for url: String) -> UIImage? { images[url] }
    func color(for url: String) -> Color? { colors[url] }

    func load(_ url: String) {
        guard !url.isEmpty, images[url] == nil, !pending.contains(url), let link = URL(string: url) else { return }
        pending.insert(url)
        Task {
            defer { pending.remove(url) }
            var request = URLRequest(url: link)
            request.cachePolicy = .returnCacheDataElseLoad
            var image: UIImage?
            if let cached = URLCache.shared.cachedResponse(for: request) {
                image = UIImage(data: cached.data)
            }
            if image == nil, let (data, _) = try? await URLSession.shared.data(for: request) {
                image = UIImage(data: data)
            }
            guard let image else { return }
            images[url] = image
            if let color = BrandColor.dominant(in: image) {
                colors[url] = color
            }
        }
    }
}

enum BrandColor {
    /// Colore medio pesato sulla saturazione: il logo dell'asset diventa il fondo della carta.
    static func dominant(in image: UIImage) -> Color? {
        guard let cgImage = image.cgImage else { return nil }
        let side = 28
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: &pixels,
                width: side,
                height: side,
                bitsPerComponent: 8,
                bytesPerRow: side * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }
        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))

        var red = 0.0, green = 0.0, blue = 0.0, total = 0.0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let alpha = Double(pixels[index + 3]) / 255
            guard alpha > 0.6 else { continue }
            let r = Double(pixels[index]) / 255 / alpha
            let g = Double(pixels[index + 1]) / 255 / alpha
            let b = Double(pixels[index + 2]) / 255 / alpha
            let maximum = max(r, g, b)
            let minimum = min(r, g, b)
            let saturation = maximum <= 0 ? 0 : (maximum - minimum) / maximum
            let weight = 0.12 + saturation * saturation
            red += r * weight
            green += g * weight
            blue += b * weight
            total += weight
        }
        guard total > 0 else { return nil }
        return normalized(Color(red: red / total, green: green / total, blue: blue / total))
    }

    /// Alza saturazione e luminosità minime perché il colore regga come fondo carta.
    static func normalized(_ color: Color) -> Color {
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        guard UIColor(color).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) else {
            return color
        }
        if saturation < 0.22 {
            // Loghi bianchi, neri o grigi: fondo neutro invece di un grigio slavato.
            return Color(hue: 0.58, saturation: 0.34, brightness: 0.60)
        }
        return Color(
            hue: Double(hue),
            saturation: Double(min(max(saturation, 0.55), 0.95)),
            brightness: Double(min(max(brightness, 0.58), 0.96))
        )
    }

    /// Tinta stabile per asset quando il logo non è ancora stato scaricato.
    static func fallback(for symbol: String) -> Color {
        var hash: UInt64 = 5381
        for scalar in symbol.lowercased().unicodeScalars {
            hash = (hash &* 33) &+ UInt64(scalar.value)
        }
        return Color(hue: Double(hash % 360) / 360, saturation: 0.72, brightness: 0.82)
    }
}

// MARK: - Tema grafico della carta

struct AssetCardTheme {
    enum Pattern {
        case diagonal, glow, arcs, orbit

        static func forSeed(_ seed: String) -> Pattern {
            var hash = 0
            for scalar in seed.unicodeScalars { hash = (hash &* 31 &+ Int(scalar.value)) % 9973 }
            switch hash % 4 {
            case 0: return .diagonal
            case 1: return .glow
            case 2: return .arcs
            default: return .orbit
            }
        }
    }

    let base: Color
    let top: Color
    let bottom: Color
    let ink: Color
    let pattern: Pattern

    init(base: Color, seed: String) {
        let tint = BrandColor.normalized(base)
        self.base = tint
        self.top = tint.lightened(0.34)
        self.bottom = tint.darkened(0.30)
        self.pattern = Pattern.forSeed(seed)

        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        UIColor(tint).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        self.ink = brightness > 0.74 ? Color(hex: 0x14100A) : Color.white
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [top, base, bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
