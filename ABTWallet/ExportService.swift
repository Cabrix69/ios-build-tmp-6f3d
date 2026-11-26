import Foundation
import SwiftUI
import UIKit

@MainActor
enum ExportService {

    static func csv(store: AppStore) -> String {
        var lines: [String] = ["tipo,data,simbolo,quantita,costo_usd,note"]
        let formatter = ISO8601DateFormatter()
        for position in store.positions {
            let note = position.note.replacingOccurrences(of: "\"", with: "'")
            lines.append("posizione,\(formatter.string(from: position.date)),\(position.symbol),\(position.amount),\(position.costBasis),\"\(note)\"")
        }
        for entry in store.cashEntries {
            let note = entry.note.replacingOccurrences(of: "\"", with: "'")
            lines.append("contanti,\(formatter.string(from: entry.date)),,\(entry.amount),,\"\(note)\"")
        }
        for alert in store.priceAlerts {
            lines.append("avviso,\(formatter.string(from: alert.createdAt)),\(alert.symbol),,\(alert.targetUSD),\"\(alert.above ? "sopra" : "sotto")\"")
        }
        return lines.joined(separator: "\n")
    }

    static func csvFile(store: AppStore) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ABTWallet-portafoglio.csv")
        do {
            try csv(store: store).write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    static func pdfFile(store: AppStore) -> URL? {
        // Il report esportato riporta sempre gli importi reali, anche con i saldi nascosti.
        let previousMask = Fmt.maskBalances
        Fmt.maskBalances = false
        defer { Fmt.maskBalances = previousMask }
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 20),
            .foregroundColor: UIColor.black
        ]
        let bodyAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11),
            .foregroundColor: UIColor.darkGray
        ]
        let rowAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular),
            .foregroundColor: UIColor.black
        ]

        let data = renderer.pdfData { context in
            context.beginPage()
            var y: CGFloat = 44
            ("ABT Wallet · Report portafoglio" as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: titleAttributes)
            y += 30
            let date = DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .short)
            ("Generato il \(date)" as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: bodyAttributes)
            y += 22
            ("Totale portafoglio: \(Fmt.fiat(store.portfolioValue))" as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: rowAttributes)
            y += 18
            ("Liquidità: \(Fmt.fiat(store.cashBalance))" as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: rowAttributes)
            y += 30
            ("Posizioni" as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: titleAttributes)
            y += 26

            if store.positions.isEmpty {
                ("Nessuna posizione registrata." as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: bodyAttributes)
            }

            for position in store.positions {
                if y > 780 {
                    context.beginPage()
                    y = 44
                }
                let line = "\(position.symbol)   \(Fmt.amount(position.amount))   \(Fmt.fiat(store.value(of: position)))   \(Fmt.percent(position.profitPercent))"
                (line as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: rowAttributes)
                y += 18
            }

            y += 18
            ("Movimenti di liquidità" as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: titleAttributes)
            y += 26
            for entry in store.cashEntries.prefix(24) {
                if y > 790 {
                    context.beginPage()
                    y = 44
                }
                let sign = entry.amount >= 0 ? "+" : ""
                let line = "\(Fmt.dateGroup(entry.date))   \(sign)\(Fmt.fiat(abs(entry.amount)))   \(entry.note)"
                (line as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: bodyAttributes)
                y += 16
            }

            let footer = "Documento generato localmente da ABT Wallet. Prezzi indicativi, non è un documento fiscale."
            (footer as NSString).draw(at: CGPoint(x: 40, y: 800), withAttributes: bodyAttributes)
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ABTWallet-report.pdf")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        return UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
