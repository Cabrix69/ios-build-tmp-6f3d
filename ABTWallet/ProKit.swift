import SwiftUI
import UIKit
import VisionKit
import Vision

// MARK: - ABT Pro
//
// Motore della suite professionale: tipografia dedicata, archivio BIN offline,
// scansione ricevute con Vision, report PDF e opere grafiche incluse nell'app.

// MARK: Tipografia

extension Font {
    /// Sans di prodotto: Inter, la stessa famiglia usata da Phantom come
    /// fallback ufficiale. Ogni peso punta al file statico giusto, così i
    /// caratteri restano identici su tutte le versioni di iOS.
    static func pro(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        if weight == .bold || weight == .heavy || weight == .black {
            name = "Inter-Bold"
        } else if weight == .semibold {
            name = "Inter-SemiBold"
        } else if weight == .medium {
            name = "Inter-Medium"
        } else {
            name = "Inter-Regular"
        }
        return .custom(name, size: size, relativeTo: .body)
    }

    /// Numeri e codici: JetBrains Mono per allineare importi e BIN.
    static func proMono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        return .custom("JetBrainsMono-Regular", size: size, relativeTo: .body).weight(weight)
    }
}

enum ProArt {
    static let names: [String] = (1...20).map { String(format: "art%02d", $0) }

    static func image(_ name: String) -> UIImage? {
        return UIImage(named: name)
    }

    static func hero(_ index: Int) -> String {
        return names[(index - 1) % names.count]
    }
}

// MARK: BIN offline

struct ProBIN: Identifiable, Hashable {
    var id: String { bin }
    let bin: String
    let brand: String
    let type: String
    let category: String
    let issuer: String
    let phone: String
    let website: String
    let countryCode: String
    let country: String

    var network: CardNetwork? {
        return CardNetwork.detect(bin)
    }

    /// Classificazione leggibile: "Visa · Credito · Italia".
    var summary: String {
        var parts: [String] = []
        if let network { parts.append(network.name) } else if !brand.isEmpty { parts.append(brand.capitalized) }
        if !type.isEmpty { parts.append(type.lowercased().capitalized) }
        if !country.isEmpty { parts.append(country.capitalized) }
        return parts.joined(separator: " · ")
    }
}

/// Ricerca nel dataset BIN incluso nell'app (CC-BY-4.0, bin-list-data).
/// Il file non viene mai caricato interamente: si legge a blocchi e ci si
/// ferma alla prima corrispondenza, così la memoria resta bassa.
final class ProBINDB {
    static let shared = ProBINDB()

    private var cache: [String: ProBIN] = [:]
    private let lock = NSLock()

    func lookup(_ raw: String) -> ProBIN? {
        let digits = raw.filter { $0.isNumber }
        guard digits.count >= 6 else { return nil }
        let prefix = String(digits.prefix(8))

        lock.lock()
        if let cached = cache[prefix] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        guard let url = Bundle.main.url(forResource: "bin-list", withExtension: "csv"),
              let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }

        var buffer = Data()
        var headerSkipped = false
        var found: ProBIN?

        while found == nil {
            guard let chunk = try? handle.read(upToCount: 1 << 19), !chunk.isEmpty else { break }
            buffer.append(chunk)

            while let newline = buffer.firstIndex(of: 10) {
                let lineData = buffer[buffer.startIndex..<newline]
                buffer.removeSubrange(buffer.startIndex...newline)
                guard let line = String(data: lineData, encoding: .utf8) else { continue }
                if !headerSkipped {
                    headerSkipped = true
                    if line.hasPrefix("BIN,") { continue }
                }
                guard let firstComma = line.firstIndex(of: ",") else { continue }
                let bin = String(line[line.startIndex..<firstComma]).trimmingCharacters(in: .whitespaces)
                guard !bin.isEmpty else { continue }
                if bin > prefix && found == nil {
                    // Il file è ordinato per BIN: oltre il prefisso non c'è più nulla.
                    buffer.removeAll()
                    return finish(nil, key: prefix)
                }
                if bin.hasPrefix(prefix) {
                    found = parse(line)
                    break
                }
            }
        }
        return finish(found, key: prefix)
    }

    func reset() {
        lock.lock()
        cache.removeAll()
        lock.unlock()
    }

    private func finish(_ value: ProBIN?, key: String) -> ProBIN? {
        lock.lock()
        if let value { cache[key] = value }
        lock.unlock()
        return value
    }

    private func parse(_ line: String) -> ProBIN? {
        let fields = Self.csv(line)
        guard fields.count >= 10 else { return nil }
        return ProBIN(
            bin: fields[0],
            brand: fields[1],
            type: fields[2],
            category: fields[3],
            issuer: fields[4],
            phone: fields[5],
            website: fields[6],
            countryCode: fields[7],
            country: fields[9]
        )
    }

    static func csv(_ line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        var quoted = false
        var iterator = line.makeIterator()
        while let character = iterator.next() {
            if character == "\"" {
                if quoted {
                    // Doppio apice dentro un campo quotato.
                    if let next = iterator.next() {
                        if next == "\"" {
                            current.append("\"")
                        } else {
                            quoted = false
                            if next == "," {
                                fields.append(current)
                                current = ""
                            } else {
                                current.append(next)
                            }
                        }
                    } else {
                        quoted = false
                    }
                } else {
                    quoted = true
                }
            } else if character == "," && !quoted {
                fields.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        fields.append(current)
        return fields
    }
}

// MARK: Scansione ricevute (VisionKit + Vision)

struct ReceiptScanner: UIViewControllerRepresentable {
    var onText: ([String]) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        return Coordinator(onText: onText)
    }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onText: ([String]) -> Void

        init(onText: @escaping ([String]) -> Void) {
            self.onText = onText
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            var images: [UIImage] = []
            for index in 0..<scan.pageCount {
                images.append(scan.imageOfPage(at: index))
            }
            controller.dismiss(animated: true)
            recognize(images)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            controller.dismiss(animated: true)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            controller.dismiss(animated: true)
        }

        private func recognize(_ images: [UIImage]) {
            DispatchQueue.global(qos: .userInitiated).async {
                var lines: [String] = []
                for image in images {
                    guard let cgImage = image.cgImage else { continue }
                    let request = VNRecognizeTextRequest()
                    request.recognitionLevel = .accurate
                    request.usesLanguageCorrection = true
                    request.recognitionLanguages = ["it-IT", "en-US"]
                    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                    try? handler.perform([request])
                    if let observations = request.results {
                        for observation in observations {
                            if let candidate = observation.topCandidates(1).first {
                                lines.append(candidate.string)
                            }
                        }
                    }
                }
                DispatchQueue.main.async {
                    self.onText(lines)
                }
            }
        }
    }
}

enum ReceiptParser {
    /// Importo più probabile: cerca TOTALE/TOTALE e prende l'ultimo numero della riga.
    static func total(from lines: [String]) -> Double? {
        let keys = ["totale", "total", "importo", "da pagare", "amount due", "sum"]
        var best: Double?
        for line in lines {
            let lower = line.lowercased()
            guard keys.contains(where: { lower.contains($0) }) else { continue }
            if let value = lastNumber(in: line), value > 0 {
                best = max(best ?? 0, value)
            }
        }
        if let best { return best }
        // Ripiego: il numero più grande della ricevuta.
        var largest: Double = 0
        for line in lines {
            for value in numbers(in: line) where value > largest {
                largest = value
            }
        }
        return largest > 0 ? largest : nil
    }

    static func merchant(from lines: [String]) -> String {
        for line in lines.prefix(6) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count >= 3, trimmed.count <= 40 else { continue }
            guard trimmed.rangeOfCharacter(from: .letters) != nil else { continue }
            let lower = trimmed.lowercased()
            if lower.contains("scontrino") || lower.contains("ricevuta") || lower.contains("fattura") { continue }
            return trimmed
        }
        return ""
    }

    /// Articoli riconosciuti: nome seguito dal prezzo a fine riga.
    /// Le righe di totale, IVA, pagamento e le date vengono scartate.
    static func items(from lines: [String]) -> [ReceiptItem] {
        let stop = ["totale", "total", "subtotale", "subtotal", "iva", "vat", "imposta", "tax",
                    "sconto", "discount", "contanti", "cash", "carta", "card", "resto", "change",
                    "grazie", "thank", "mancia", "tip", "servizio", "service", "scontrino", "ricevuta",
                    "data", "date", "ora", "time", "tel", "p.iva", "partita"]
        var result: [ReceiptItem] = []
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count >= 3, trimmed.count <= 60 else { continue }
            let lower = trimmed.lowercased()
            if stop.contains(where: { lower.hasPrefix($0) }) { continue }
            if lower.range(of: #"\d{1,2}[/.]\d{1,2}[/.]\d{2,4}"#, options: .regularExpression) != nil { continue }
            guard let (name, price) = splitTrailingPrice(trimmed) else { continue }
            guard price < 10_000 else { continue }
            guard name.rangeOfCharacter(from: .letters) != nil, name.count >= 2 else { continue }
            let quantity = leadingQuantity(name)
            let clean = trimmingQuantity(name).trimmingCharacters(in: .whitespaces)
            guard clean.count >= 2 else { continue }
            result.append(ReceiptItem(
                name: String(clean.prefix(38)),
                quantity: quantity,
                unitPrice: price / max(1, quantity)
            ))
            if result.count >= 20 { break }
        }
        return result
    }

    private static func splitTrailingPrice(_ line: String) -> (String, Double)? {
        let characters = Array(line)
        var end = characters.count
        while end > 0, characters[end - 1].isWhitespace { end -= 1 }
        var start = end
        while start > 0 {
            let character = characters[start - 1]
            if character.isNumber || character == "." || character == "," {
                start -= 1
            } else {
                break
            }
        }
        guard start < end else { return nil }
        let text = String(characters[start..<end]).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(text), value > 0 else { return nil }
        let name = String(characters[0..<start]).trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return nil }
        return (name, value)
    }

    private static func leadingQuantity(_ name: String) -> Double {
        let pattern = #"^\s*(\d+)\s*[xX×]\s*"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: name, range: NSRange(name.startIndex..., in: name)),
              let range = Range(match.range(at: 1), in: name) else { return 1 }
        return max(1, Double(name[range]) ?? 1)
    }

    private static func trimmingQuantity(_ name: String) -> String {
        return name.replacingOccurrences(of: #"^\s*\d+\s*[xX×]\s*"#, with: "", options: .regularExpression)
    }

    static func numbers(in line: String) -> [Double] {
        var values: [Double] = []
        var current = ""
        var sawDigit = false
        for character in line {
            if character.isNumber || (character == "." && sawDigit) || (character == "," && sawDigit) {
                current.append(character)
                sawDigit = true
            } else {
                if sawDigit, let value = Double(current.replacingOccurrences(of: ",", with: ".")) {
                    values.append(value)
                }
                current = ""
                sawDigit = false
            }
        }
        if sawDigit, let value = Double(current.replacingOccurrences(of: ",", with: ".")) {
            values.append(value)
        }
        return values
    }

    static func lastNumber(in line: String) -> Double? {
        return numbers(in: line).last
    }
}

// MARK: Report PDF

enum ProPDF {
    @MainActor
    static func statement(store: AppStore) -> URL? {
        let pageWidth: CGFloat = 595
        let pageHeight: CGFloat = 842
        let margin: CGFloat = 42
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "ABT Vault - Estratto conto",
            kCGPDFContextAuthor as String: "ABT Vault"
        ]
        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight),
            format: format
        )
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd/MM/yyyy HH:mm"
        let generated = dateFormatter.string(from: Date())

        let data = renderer.pdfData { context in
            context.beginPage()
            var y: CGFloat = margin

            func line(_ text: String, size: CGFloat, weight: UIFont.Weight, color: UIColor = .black, gap: CGFloat = 0) {
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: size, weight: weight),
                    .foregroundColor: color
                ]
                let rect = CGRect(x: margin, y: y, width: pageWidth - margin * 2, height: size * 1.6)
                (text as NSString).draw(in: rect, withAttributes: attributes)
                y += size * 1.6 + gap
            }

            UIColor(red: 0.02, green: 0.04, blue: 0.07, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 0, width: pageWidth, height: 120)).fill()
            y = 36
            line("ABT WALLET", size: 22, weight: .heavy, color: .white)
            line("Estratto conto patrimoniale", size: 11, weight: .medium, color: UIColor(white: 0.85, alpha: 1))
            line("Generato il \(generated)", size: 9, weight: .regular, color: UIColor(white: 0.7, alpha: 1))
            y = 150

            func row(_ left: String, _ right: String, bold: Bool = false) {
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 10, weight: bold ? .semibold : .regular),
                    .foregroundColor: UIColor.black
                ]
                (left as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: attributes)
                let rightAttributes = attributes
                let size = (right as NSString).size(withAttributes: rightAttributes)
                (right as NSString).draw(at: CGPoint(x: pageWidth - margin - size.width, y: y), withAttributes: rightAttributes)
                y += 20
            }

            func separator() {
                UIColor(white: 0.85, alpha: 1).setFill()
                UIBezierPath(rect: CGRect(x: margin, y: y, width: pageWidth - margin * 2, height: 0.6)).fill()
                y += 14
            }

            line("PATRIMONIO", size: 11, weight: .bold, color: UIColor(white: 0.35, alpha: 1), gap: 4)
            row("Portafoglio", Fmt.currency(store.portfolioValue, code: "USD", decimals: 2))
            row("Liquidità", Fmt.currency(store.cashBalance, code: "USD", decimals: 2))
            row("Totale", Fmt.currency(store.totalValue, code: "USD", decimals: 2), bold: true)
            separator()

            line("POSIZIONI", size: 11, weight: .bold, color: UIColor(white: 0.35, alpha: 1), gap: 4)
            if store.positions.isEmpty {
                line("Nessuna posizione registrata.", size: 10, weight: .regular, color: UIColor(white: 0.45, alpha: 1))
            } else {
                for position in store.sortedPositions {
                    row("\(position.symbol) · \(Fmt.amount(position.amount, decimals: position.amount < 1 ? 6 : 3))",
                        Fmt.currency(store.value(of: position), code: "USD", decimals: 2))
                    if y > pageHeight - 120 {
                        context.beginPage()
                        y = margin
                    }
                }
            }
            y += 6
            separator()

            line("ULTIMI PAGAMENTI", size: 11, weight: .bold, color: UIColor(white: 0.35, alpha: 1), gap: 4)
            if store.payments.isEmpty {
                line("Nessun pagamento registrato.", size: 10, weight: .regular, color: UIColor(white: 0.45, alpha: 1))
            } else {
                for payment in store.payments.prefix(30) {
                    let merchant = payment.merchant ?? payment.symbol
                    let date = dateFormatter.string(from: payment.date)
                    row("\(date) · \(merchant.prefix(26))", payment.formatted)
                    if y > pageHeight - 90 {
                        context.beginPage()
                        y = margin
                    }
                }
            }

            line("Documento generato localmente da ABT Vault: nessun dato lascia il dispositivo.",
                 size: 8, weight: .regular, color: UIColor(white: 0.55, alpha: 1))
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ABT-Estratto-\(Int(Date().timeIntervalSince1970)).pdf")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: Rete di pagamento

struct ProNetworkInfo {
    let network: CardNetwork
    let country: String
    let issuer: String

    var accent: Color {
        switch network {
        case .visa: return Color(hex: 0x2D6BFF)
        case .mastercard: return Color(hex: 0xF2542D)
        case .amex: return Color(hex: 0x2FA4D8)
        case .unionPay: return Color(hex: 0xE0433F)
        case .jcb: return Color(hex: 0x1E9E6A)
        case .discover: return Color(hex: 0xF08A24)
        default: return Palette.accent
        }
    }

    var latencyRange: ClosedRange<Double> {
        switch network {
        case .visa, .mastercard: return 0.55...1.1
        case .amex: return 0.7...1.3
        default: return 0.9...1.7
        }
    }
}
