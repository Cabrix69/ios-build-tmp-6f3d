import SwiftUI
import UIKit
import CryptoKit

// MARK: - Modello ricevuta

struct ReceiptItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var quantity: Double = 1
    var unitPrice: Double

    var total: Double { quantity * unitPrice }
}

/// Tutti i dati di una ricevuta professionale, con impaginazione condivisa tra
/// anteprima, testo da condividere e PDF.
struct ReceiptData: Identifiable, Hashable {
    var id = UUID()
    var number: String
    var merchant: String
    var category: String
    var address: String
    var phone: String
    var vat: String
    var date: Date
    var items: [ReceiptItem]
    var subtotal: Double
    var discount: Double
    var service: Double
    var serviceRate: Double
    var taxRate: Double
    var tax: Double
    var tip: Double
    var total: Double
    var currency: String
    var cardBrand: String
    var last4: String
    var holder: String
    var network: String
    var authCode: String
    var transactionID: String
    var status: String
    var note: String

    init(
        number: String = "",
        merchant: String,
        category: String,
        address: String = "",
        phone: String = "",
        vat: String = "",
        date: Date = Date(),
        items: [ReceiptItem] = [],
        total: Double,
        discount: Double = 0,
        serviceRate: Double = 0,
        taxRate: Double = 0,
        tip: Double = 0,
        currency: String = "USD",
        cardBrand: String = "ABT Pay",
        last4: String = "",
        holder: String = "",
        network: String = "ABT Mainnet",
        authCode: String = "",
        status: String = "Completato",
        note: String = ""
    ) {
        let itemsTotal = items.reduce(0) { $0 + $1.total }
        let base = itemsTotal > 0 ? itemsTotal : max(0, total)
        let safeDiscount = max(0, discount)
        let safeServiceRate = max(0, serviceRate)
        let safeTip = max(0, tip)
        let safeTaxRate = max(0, taxRate)
        let serviceValue = base * safeServiceRate / 100
        let gross = max(0, base - safeDiscount + serviceValue + safeTip)

        self.merchant = merchant
        self.category = category
        self.address = address
        self.phone = phone
        self.vat = vat
        self.date = date
        self.items = items
        self.subtotal = base
        self.discount = safeDiscount
        self.serviceRate = safeServiceRate
        self.service = serviceValue
        self.taxRate = safeTaxRate
        self.tax = safeTaxRate > 0 ? gross * safeTaxRate / (100 + safeTaxRate) : 0
        self.tip = safeTip
        self.total = gross
        self.currency = currency.uppercased()
        self.cardBrand = cardBrand
        self.last4 = last4
        self.holder = holder
        self.network = network
        self.status = status
        self.note = note

        let seed = merchant + "|" + String(format: "%.2f", gross) + "|" + String(date.timeIntervalSince1970) + "|" + currency
        let digest = SHA256.hash(data: Data(seed.utf8)).map { String(format: "%02x", $0) }.joined()
        self.number = number.isEmpty ? ReceiptData.makeNumber(date: date, digest: digest) : number
        self.authCode = authCode.isEmpty ? String(digest.prefix(6)).uppercased() : authCode
        self.transactionID = "0x" + String(digest.dropFirst(6).prefix(40))
    }

    private static func makeNumber(date: Date, digest: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        return "ABT-" + formatter.string(from: date) + "-" + String(digest.prefix(4)).uppercased()
    }

    // MARK: Formattazione

    static func money(_ value: Double, code: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: L10n.code == "it" ? "it_IT" : "en_US")
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        let number = formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
        return number + " " + code.uppercased()
    }

    static func quantity(_ value: Double) -> String {
        if value == value.rounded() { return String(format: "%.0f", value) }
        return String(format: "%.2f", value)
    }

    var dateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: L10n.code == "it" ? "it_IT" : "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: date)
    }

    var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    var longDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: L10n.code)
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var qrPayload: String {
        return "ABT|" + number + "|" + merchant + "|" + ReceiptData.money(total, code: currency) + "|" + dateText + " " + timeText + "|" + transactionID
    }

    // MARK: Testo professionale

    private func center(_ text: String, _ width: Int) -> String {
        guard text.count < width else { return text }
        let pad = (width - text.count) / 2
        return String(repeating: " ", count: pad) + text
    }

    private func columns(_ left: String, _ right: String, _ width: Int = 46) -> String {
        let available = max(1, width - right.count - 1)
        let trimmed = left.count > available ? String(left.prefix(available)) : left
        let spaces = max(1, width - trimmed.count - right.count)
        return trimmed + String(repeating: " ", count: spaces) + right
    }

    private func label(_ title: String, _ value: String, _ width: Int = 46) -> String {
        let key = title.uppercased()
        let prefix = key.count < 18 ? key + String(repeating: " ", count: 18 - key.count) : key + " "
        return columns(prefix + value, "", width)
    }

    func plainText() -> String {
        let width = 46
        let thin = String(repeating: "-", count: width)
        let thick = String(repeating: "=", count: width)
        var lines: [String] = []

        lines.append(thick)
        lines.append(center("ABT WALLET", width))
        lines.append(center(L10n.t("Ricevuta di pagamento").uppercased(), width))
        lines.append(center(L10n.t("Documento non fiscale"), width))
        lines.append(thick)
        lines.append(label(L10n.t("Numero ricevuta"), number, width))
        lines.append(label(L10n.t("Data"), dateText, width))
        lines.append(label(L10n.t("Ora"), timeText, width))
        lines.append(label(L10n.t("Esercente"), merchant, width))
        lines.append(label(L10n.t("Categoria"), category, width))
        if !address.isEmpty { lines.append(label(L10n.t("Indirizzo"), address, width)) }
        if !phone.isEmpty { lines.append(label(L10n.t("Telefono"), phone, width)) }
        if !vat.isEmpty { lines.append(label(L10n.t("P. IVA"), vat, width)) }
        lines.append(thin)
        lines.append(columns(L10n.t("Articolo").uppercased(), L10n.t("Totale").uppercased(), width))
        lines.append(thin)

        let shownItems = items.isEmpty
            ? [ReceiptItem(name: category, quantity: 1, unitPrice: subtotal)]
            : items
        for item in shownItems.prefix(24) {
            lines.append(columns(item.name, ReceiptData.money(item.total, code: currency), width))
            if item.quantity != 1 {
                let detail = "  " + ReceiptData.quantity(item.quantity) + " × " + ReceiptData.money(item.unitPrice, code: currency)
                lines.append(columns(detail, "", width))
            }
        }
        if shownItems.count > 24 {
            lines.append(columns("… +\(shownItems.count - 24)", "", width))
        }

        lines.append(thin)
        lines.append(columns(L10n.t("Subtotale"), ReceiptData.money(subtotal, code: currency), width))
        if discount > 0 {
            lines.append(columns(L10n.t("Sconto"), "-" + ReceiptData.money(discount, code: currency), width))
        }
        if service > 0 {
            let title = L10n.t("Servizio") + " (" + String(format: "%.0f%%", serviceRate) + ")"
            lines.append(columns(title, ReceiptData.money(service, code: currency), width))
        }
        if tax > 0 {
            lines.append(columns(L10n.t("Imponibile"), ReceiptData.money(subtotal - discount + service + tip - tax, code: currency), width))
            let title = L10n.t("IVA") + " " + String(format: "%.0f%%", taxRate)
            lines.append(columns(title, ReceiptData.money(tax, code: currency), width))
        }
        if tip > 0 {
            lines.append(columns(L10n.t("Mancia"), ReceiptData.money(tip, code: currency), width))
        }
        lines.append(thick)
        lines.append(columns(L10n.t("Totale").uppercased(), ReceiptData.money(total, code: currency), width))
        lines.append(thick)
        lines.append(L10n.t("Pagato con").uppercased())
        lines.append(label(L10n.t("Metodo"), cardBrand, width))
        if !last4.isEmpty { lines.append(label(L10n.t("Carta"), "•••• " + last4, width)) }
        if !holder.isEmpty { lines.append(label(L10n.t("Titolare"), holder, width)) }
        lines.append(label(L10n.t("Rete"), network, width))
        lines.append(label(L10n.t("Autorizzazione"), authCode, width))
        lines.append(label(L10n.t("Stato"), L10n.t(status), width))
        lines.append(label(L10n.t("ID transazione"), String(transactionID.prefix(24)), width))
        if !note.isEmpty { lines.append(label(L10n.t("Nota"), note, width)) }
        lines.append(thin)
        lines.append(center(L10n.t("Documento generato localmente da ABT Wallet"), width))
        lines.append(center(L10n.t("Nessun dato lascia il dispositivo"), width))
        lines.append(center(L10n.t("Grazie"), width))
        lines.append(thick)
        return lines.joined(separator: "\n")
    }

    // MARK: PDF

    func pdfData() -> Data {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "ABT Wallet · " + L10n.t("Ricevuta") + " " + number,
            kCGPDFContextAuthor as String: "ABT Wallet"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: page, format: format)
        let ink = UIColor(red: 0.06, green: 0.08, blue: 0.11, alpha: 1)
        let muted = UIColor(red: 0.42, green: 0.46, blue: 0.52, alpha: 1)
        let hair = UIColor(red: 0.85, green: 0.86, blue: 0.89, alpha: 1)
        let band = UIColor(red: 0.04, green: 0.06, blue: 0.10, alpha: 1)

        return renderer.pdfData { context in
            context.beginPage()
            let margin: CGFloat = 44
            let contentWidth = page.width - margin * 2
            var y: CGFloat = 0

            func draw(_ text: String, _ x: CGFloat, _ atY: CGFloat, _ size: CGFloat, _ weight: UIFont.Weight, _ color: UIColor, align: NSTextAlignment = .left, width: CGFloat = 0) {
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = align
                paragraph.lineBreakMode = .byTruncatingTail
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: size, weight: weight),
                    .foregroundColor: color,
                    .paragraphStyle: paragraph
                ]
                if width > 0 {
                    (text as NSString).draw(in: CGRect(x: x, y: atY, width: width, height: size * 1.7), withAttributes: attributes)
                } else {
                    (text as NSString).draw(at: CGPoint(x: x, y: atY), withAttributes: attributes)
                }
            }

            func rule(_ atY: CGFloat, _ color: UIColor? = nil, _ height: CGFloat = 0.7) {
                (color ?? hair).setFill()
                UIBezierPath(rect: CGRect(x: margin, y: atY, width: contentWidth, height: height)).fill()
            }

            // Intestazione
            band.setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 0, width: page.width, height: 128)).fill()
            draw("ABT WALLET", margin, 30, 24, .heavy, .white)
            draw(L10n.t("Ricevuta di pagamento").uppercased(), margin, 62, 10, .semibold, UIColor(white: 0.82, alpha: 1))
            draw(L10n.t("Documento non fiscale"), margin, 80, 9, .regular, UIColor(white: 0.62, alpha: 1))
            draw(number, page.width - margin - 200, 34, 12, .bold, .white, align: .right, width: 200)
            draw(dateText + " · " + timeText, page.width - margin - 200, 54, 10, .regular, UIColor(white: 0.78, alpha: 1), align: .right, width: 200)
            draw(L10n.t("Stato") + ": " + L10n.t(status), page.width - margin - 200, 72, 10, .semibold, UIColor(white: 0.88, alpha: 1), align: .right, width: 200)

            y = 154
            draw(merchant, margin, y, 18, .bold, ink, width: contentWidth - 150)
            draw(category.uppercased(), page.width - margin - 150, y + 3, 9, .semibold, muted, align: .right, width: 150)
            y += 26
            if !address.isEmpty {
                draw(address, margin, y, 10, .regular, muted, width: contentWidth)
                y += 15
            }
            var contact: [String] = []
            if !phone.isEmpty { contact.append(L10n.t("Telefono") + ": " + phone) }
            if !vat.isEmpty { contact.append(L10n.t("P. IVA") + ": " + vat) }
            if !contact.isEmpty {
                draw(contact.joined(separator: "   ·   "), margin, y, 10, .regular, muted, width: contentWidth)
                y += 15
            }

            y += 12
            rule(y)
            y += 18

            // Metadati su due colonne
            let metaRows: [(String, String)] = [
                (L10n.t("Numero ricevuta"), number),
                (L10n.t("Data"), dateText + " · " + timeText),
                (L10n.t("Metodo"), cardBrand),
                (L10n.t("Carta"), last4.isEmpty ? "—" : "•••• " + last4),
                (L10n.t("Titolare"), holder.isEmpty ? "—" : holder),
                (L10n.t("Rete"), network),
                (L10n.t("Autorizzazione"), authCode),
                (L10n.t("ID transazione"), String(transactionID.prefix(22)))
            ]
            let columnWidth = contentWidth / 2
            for (index, pair) in metaRows.enumerated() {
                let column = index % 2
                let row = index / 2
                let x = margin + CGFloat(column) * columnWidth
                let rowY = y + CGFloat(row) * 20
                draw(pair.0.uppercased(), x, rowY, 8, .semibold, muted, width: columnWidth - 10)
                draw(pair.1, x, rowY + 9, 10, .medium, ink, width: columnWidth - 10)
            }
            y += CGFloat((metaRows.count + 1) / 2) * 20 + 12
            rule(y)
            y += 18

            // Tabella articoli
            draw(L10n.t("Articolo").uppercased(), margin, y, 8, .bold, muted)
            draw(L10n.t("Quantità").uppercased(), margin + contentWidth - 210, y, 8, .bold, muted, align: .right, width: 50)
            draw(L10n.t("Prezzo").uppercased(), margin + contentWidth - 150, y, 8, .bold, muted, align: .right, width: 60)
            draw(L10n.t("Totale").uppercased(), margin + contentWidth - 80, y, 8, .bold, muted, align: .right, width: 80)
            y += 16
            rule(y)
            y += 10

            let rows = items.isEmpty
                ? [ReceiptItem(name: category, quantity: 1, unitPrice: subtotal)]
                : items
            for (index, item) in rows.prefix(28).enumerated() {
                if y > page.height - 230 {
                    context.beginPage()
                    y = margin
                }
                if index % 2 == 0 {
                    UIColor(white: 0.965, alpha: 1).setFill()
                    UIBezierPath(rect: CGRect(x: margin - 6, y: y - 4, width: contentWidth + 12, height: 20)).fill()
                }
                draw(item.name, margin, y, 10, .medium, ink, width: contentWidth - 230)
                draw(ReceiptData.quantity(item.quantity), margin + contentWidth - 210, y, 10, .regular, muted, align: .right, width: 50)
                draw(ReceiptData.money(item.unitPrice, code: currency), margin + contentWidth - 150, y, 10, .regular, muted, align: .right, width: 60)
                draw(ReceiptData.money(item.total, code: currency), margin + contentWidth - 80, y, 10, .semibold, ink, align: .right, width: 80)
                y += 20
                rule(y - 4, UIColor(white: 0.93, alpha: 1), 0.5)
            }
            if rows.count > 28 {
                draw("… +\(rows.count - 28)", margin, y, 9, .regular, muted)
                y += 18
            }

            y += 14
            // Totali
            let totalsX = margin + contentWidth * 0.48
            let totalsWidth = contentWidth * 0.52
            func totalRow(_ title: String, _ value: String, bold: Bool = false) {
                draw(title, totalsX, y, 10, bold ? .semibold : .regular, bold ? ink : muted, width: totalsWidth - 100)
                draw(value, page.width - margin - 100, y, 10, bold ? .bold : .semibold, ink, align: .right, width: 100)
                y += 19
            }
            totalRow(L10n.t("Subtotale"), ReceiptData.money(subtotal, code: currency))
            if discount > 0 { totalRow(L10n.t("Sconto"), "-" + ReceiptData.money(discount, code: currency)) }
            if service > 0 {
                totalRow(L10n.t("Servizio") + " " + String(format: "%.0f%%", serviceRate), ReceiptData.money(service, code: currency))
            }
            if tax > 0 {
                totalRow(L10n.t("Imponibile"), ReceiptData.money(subtotal - discount + service + tip - tax, code: currency))
                totalRow(L10n.t("IVA") + " " + String(format: "%.0f%%", taxRate), ReceiptData.money(tax, code: currency))
            }
            if tip > 0 { totalRow(L10n.t("Mancia"), ReceiptData.money(tip, code: currency)) }

            y += 4
            band.setFill()
            UIBezierPath(roundedRect: CGRect(x: totalsX - 10, y: y, width: page.width - margin - totalsX + 10, height: 40), cornerRadius: 6).fill()
            draw(L10n.t("Totale").uppercased(), totalsX, y + 12, 11, .bold, UIColor(white: 0.75, alpha: 1))
            draw(ReceiptData.money(total, code: currency), page.width - margin - 10, y + 9, 15, .heavy, .white, align: .right, width: 190)
            y += 58

            // Blocco pagamento
            draw(L10n.t("Pagato con").uppercased(), margin, y, 8, .bold, muted)
            y += 14
            let paymentRows: [(String, String)] = [
                (L10n.t("Metodo"), cardBrand),
                (L10n.t("Carta"), last4.isEmpty ? "—" : "•••• " + last4),
                (L10n.t("Autorizzazione"), authCode),
                (L10n.t("Stato"), L10n.t(status))
            ]
            for pair in paymentRows {
                draw(pair.0, margin, y, 9, .regular, muted, width: 120)
                draw(pair.1, margin + 120, y, 10, .medium, ink, width: contentWidth - 120)
                y += 16
            }

            if !note.isEmpty {
                y += 8
                draw(L10n.t("Nota"), margin, y, 9, .semibold, muted)
                y += 14
                draw(note, margin, y, 9, .regular, ink, width: contentWidth)
                y += 18
            }

            // Piede
            let footerY = page.height - 86
            rule(footerY)
            draw(L10n.t("Documento generato localmente da ABT Wallet · nessun dato lascia il dispositivo"), margin, footerY + 12, 9, .regular, muted, width: contentWidth)
            draw(L10n.t("Documento non fiscale") + " · " + L10n.t("Grazie"), margin, footerY + 28, 9, .medium, ink, width: contentWidth)
            draw(number, page.width - margin - 160, footerY + 12, 8, .regular, muted, align: .right, width: 160)
            draw("ABT / " + authCode, page.width - margin - 160, footerY + 28, 8, .semibold, muted, align: .right, width: 160)
        }
    }

    func pdfURL() -> URL? {
        let safeNumber = number.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ABT-Ricevuta-\(safeNumber).pdf")
        do {
            try pdfData().write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - Anteprima

struct ReceiptDocumentView: View {
    let receipt: ReceiptData

    @Environment(\.dismiss) private var dismiss
    @State private var pdfURL: URL?
    @State private var copied = false

    private let paper = Color(hex: 0xFBFAF7)
    private let ink = Color(hex: 0x12161D)
    private let muted = Color(hex: 0x6C7480)
    private let hair = Color(hex: 0xE2E1DC)

    var body: some View {
        SheetShell(title: L10n.t("Ricevuta"), subtitle: L10n.t("Anteprima ricevuta")) {
            ScrollView {
                VStack(spacing: 14) {
                    paperCard
                    actions
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 30)
            }
        }
        .onAppear { if pdfURL == nil { pdfURL = receipt.pdfURL() } }
    }

    private var paperCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            dashed
            merchantBlock
            dashed
            metaGrid
            itemsTable
            totals
            dashed
            paymentBlock
            if !receipt.note.isEmpty {
                Text(receipt.note)
                    .font(.system(size: 10))
                    .foregroundStyle(muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            footer
        }
        .padding(18)
        .background(paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.25), radius: 18, y: 10)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("ABT WALLET")
                    .font(.system(size: 15, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(ink)
                Text(L10n.t("Ricevuta di pagamento").uppercased())
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(muted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(receipt.number)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(ink)
                Text(receipt.dateText + " · " + receipt.timeText)
                    .font(.system(size: 8, design: .monospaced))
                    .foregroundStyle(muted)
                Text(L10n.t(receipt.status))
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color(hex: 0x0E9F6E))
            }
        }
    }

    private var merchantBlock: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: MerchantCategory.detect(receipt.merchant).icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(ink, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(receipt.merchant)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                Text(receipt.category.uppercased())
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(muted)
                if !receipt.address.isEmpty {
                    Text(receipt.address)
                        .font(.system(size: 9))
                        .foregroundStyle(muted)
                        .lineLimit(1)
                }
                if !receipt.phone.isEmpty || !receipt.vat.isEmpty {
                    Text([receipt.phone, receipt.vat.isEmpty ? "" : L10n.t("P. IVA") + " " + receipt.vat]
                        .filter { !$0.isEmpty }
                        .joined(separator: " · "))
                        .font(.system(size: 9))
                        .foregroundStyle(muted)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var metaGrid: some View {
        VStack(spacing: 0) {
            metaRow(L10n.t("Numero ricevuta"), receipt.number)
            metaRow(L10n.t("Data"), receipt.longDateText)
            metaRow(L10n.t("Metodo"), receipt.cardBrand)
            metaRow(L10n.t("Carta"), receipt.last4.isEmpty ? "—" : "•••• " + receipt.last4)
            if !receipt.holder.isEmpty { metaRow(L10n.t("Titolare"), receipt.holder) }
            metaRow(L10n.t("Rete"), receipt.network)
            metaRow(L10n.t("Autorizzazione"), receipt.authCode)
            metaRow(L10n.t("ID transazione"), receipt.transactionID)
        }
    }

    private func metaRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 8, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(muted)
                .frame(width: 104, alignment: .leading)
            Text(value)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(ink)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 3)
    }

    private var itemsTable: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text(L10n.t("Articolo").uppercased())
                Spacer()
                Text(L10n.t("Quantità").uppercased()).frame(width: 30, alignment: .trailing)
                Text(L10n.t("Prezzo").uppercased()).frame(width: 58, alignment: .trailing)
                Text(L10n.t("Totale").uppercased()).frame(width: 58, alignment: .trailing)
            }
            .font(.system(size: 7, weight: .bold))
            .tracking(0.6)
            .foregroundStyle(muted)
            .padding(.bottom, 6)

            Rectangle().fill(hair).frame(height: 1)

            ForEach(rows) { item in
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(ink)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    Text(ReceiptData.quantity(item.quantity))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(muted)
                        .frame(width: 30, alignment: .trailing)
                    Text(ReceiptData.money(item.unitPrice, code: receipt.currency))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(muted)
                        .frame(width: 58, alignment: .trailing)
                    Text(ReceiptData.money(item.total, code: receipt.currency))
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ink)
                        .frame(width: 58, alignment: .trailing)
                }
                .padding(.vertical, 6)
                Rectangle().fill(hair.opacity(0.7)).frame(height: 0.5)
            }
        }
    }

    private var rows: [ReceiptItem] {
        receipt.items.isEmpty
            ? [ReceiptItem(name: receipt.category, quantity: 1, unitPrice: receipt.subtotal)]
            : receipt.items
    }

    private var totals: some View {
        VStack(spacing: 5) {
            totalRow(L10n.t("Subtotale"), receipt.subtotal)
            if receipt.discount > 0 { totalRow(L10n.t("Sconto"), -receipt.discount) }
            if receipt.service > 0 {
                totalRow(L10n.t("Servizio") + " " + String(format: "%.0f%%", receipt.serviceRate), receipt.service)
            }
            if receipt.tax > 0 {
                totalRow(L10n.t("Imponibile"), receipt.subtotal - receipt.discount + receipt.service + receipt.tip - receipt.tax)
                totalRow(L10n.t("IVA") + " " + String(format: "%.0f%%", receipt.taxRate), receipt.tax)
            }
            if receipt.tip > 0 { totalRow(L10n.t("Mancia"), receipt.tip) }

            HStack {
                Text(L10n.t("Totale").uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white)
                Spacer()
                Text(ReceiptData.money(receipt.total, code: receipt.currency))
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(ink, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .padding(.top, 4)
        }
    }

    private func totalRow(_ title: String, _ value: Double) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(muted)
            Spacer()
            Text(ReceiptData.money(value, code: receipt.currency))
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(ink)
        }
    }

    private var paymentBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("Pagato con").uppercased())
                .font(.system(size: 8, weight: .bold))
                .tracking(0.9)
                .foregroundStyle(muted)

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(receipt.cardBrand)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ink)
                    Text(receipt.last4.isEmpty ? "••••" : "•••• " + receipt.last4)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(muted)
                }
                Spacer()
                if let image = LabQR.image(receipt.qrPayload, scale: 5) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 62, height: 62)
                }
            }

            barcode
        }
    }

    private var barcode: some View {
        let seed = LabGen.stableSeed(receipt.number + receipt.authCode)
        return HStack(spacing: 1.5) {
            ForEach(0..<46, id: \.self) { index in
                let bit = (seed >> UInt64(index % 64)) & 1
                Rectangle()
                    .fill(ink)
                    .frame(width: bit == 1 ? 2 : 1, height: 26)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.top, 2)
    }

    private var footer: some View {
        VStack(spacing: 3) {
            dashed
            Text(L10n.t("Documento generato localmente da ABT Wallet · nessun dato lascia il dispositivo"))
                .font(.system(size: 8))
                .foregroundStyle(muted)
                .multilineTextAlignment(.center)
            Text(L10n.t("Documento non fiscale") + " · " + L10n.t("Grazie"))
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private var dashed: some View {
        Rectangle()
            .fill(hair)
            .frame(height: 1)
            .mask(
                HStack(spacing: 4) {
                    ForEach(0..<30, id: \.self) { _ in Rectangle().frame(height: 1) }
                }
            )
    }

    private var actions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ShareLink(item: receipt.plainText()) {
                    actionLabel(L10n.t("Condividi"), icon: "square.and.arrow.up", filled: false)
                }
                if let pdfURL {
                    ShareLink(item: pdfURL) {
                        actionLabel(L10n.t("Esporta PDF"), icon: "doc.richtext", filled: true)
                    }
                } else {
                    actionLabel(L10n.t("Esporta PDF"), icon: "doc.richtext", filled: true)
                        .opacity(0.5)
                }
            }

            Button {
                UIPasteboard.general.string = receipt.plainText()
                Haptics.success()
                withAnimation(.easeOut(duration: 0.2)) { copied = true }
                Task {
                    try? await Task.sleep(nanoseconds: 1_400_000_000)
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.2)) { copied = false }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    Text(copied ? L10n.t("Copiato") : L10n.t("Copia testo"))
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(copied ? Palette.positive : Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
        }
    }

    private func actionLabel(_ title: String, icon: String, filled: Bool) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(filled ? .white : Palette.text)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(filled ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.cardAlt), in: Capsule())
    }
}
