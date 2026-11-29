import SwiftUI
import UIKit
import CoreImage.CIFilterBuiltins

// MARK: - Catalogo MCC

struct ProMCC: Identifiable {
    var id: String { code }
    let code: String
    let title: String
}

final class ProMCCDB {
    static let shared = ProMCCDB()
    private var items: [ProMCC] = []

    func reset() {
        items = []
    }

    func search(_ query: String) -> [ProMCC] {
        if items.isEmpty { load() }
        let needle = query.lowercased().trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return Array(items.prefix(24)) }
        return items.filter {
            $0.code.contains(needle) || $0.title.lowercased().contains(needle)
        }.prefix(40).map { $0 }
    }

    private func load() {
        guard let url = Bundle.main.url(forResource: "mcc_codes", withExtension: "csv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        var result: [ProMCC] = []
        for line in text.split(separator: "\n").dropFirst() {
            let fields = line.split(separator: ",", maxSplits: 2, omittingEmptySubsequences: false)
            guard fields.count >= 2 else { continue }
            let code = String(fields[0])
            let title = String(fields[1]).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            guard code.count == 4, !title.isEmpty else { continue }
            result.append(ProMCC(code: code, title: title))
        }
        items = result
    }
}

struct ProMCCView: View {
    @State private var query = ""
    @State private var results: [ProMCC] = []
    @State private var copied = ""

    var body: some View {
        LabScreen(title: "Codici MCC", subtitle: "Il catalogo dei Merchant Category Code usato dalle reti di pagamento, consultabile offline.") {
            LabBox(title: "Cerca", icon: "number.square.fill") {
                LabField(title: "Codice o categoria", text: $query, placeholder: "5411 · supermercato")
                LabButton(title: "Cerca", icon: "magnifyingglass") {
                    results = ProMCCDB.shared.search(query)
                    Haptics.tap()
                }
            }
            LabBox(title: "Risultati", icon: "list.number") {
                if results.isEmpty {
                    Text("Cerca un MCC per vedere la descrizione ufficiale.")
                        .font(.pro(10))
                        .foregroundStyle(Palette.textSecondary)
                }
                ForEach(results) { item in
                    HStack(spacing: 10) {
                        Text(item.code)
                            .font(.proMono(11, .bold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 44, alignment: .leading)
                        Text(item.title)
                            .font(.pro(10.5))
                            .foregroundStyle(Palette.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Button {
                            UIPasteboard.general.string = item.code
                            copied = item.code
                        } label: {
                            Image(systemName: copied == item.code ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .onAppear {
            if results.isEmpty { results = ProMCCDB.shared.search("") }
        }
    }
}

// MARK: - Punteggio di sicurezza

struct ProSecurityScoreView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("abt.pro.totp") private var totpStored = ""
    @AppStorage("abt.code.configured") private var codeConfigured = false

    private var checks: [(String, Bool, String)] {
        return [
            ("Codice di sblocco", codeConfigured, "Configura un codice di accesso all'app."),
            ("Face ID", store.faceIDEnabled, "Attiva Face ID per lo sblocco."),
            ("Saldi nascosti", store.hideBalances, "Nascondi i saldi quando mostri lo schermo."),
            ("Avviso screenshot", store.screenshotNotice, "Ricevi un avviso quando viene fatto uno screenshot."),
            ("Autenticatore TOTP", !totpStored.isEmpty, "Configura almeno un account nel 2FA.")
        ]
    }

    private var score: Int {
        let total = checks.count
        let passed = checks.filter { $0.1 }.count
        return Int(Double(passed) / Double(total) * 100)
    }

    var body: some View {
        LabScreen(title: "Punteggio sicurezza", subtitle: "Valutazione locale della configurazione: nessun dato lascia il dispositivo.") {
            LabBox(title: "Punteggio", icon: "shield.checkered") {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(score)")
                        .font(.proMono(44, .bold))
                        .foregroundStyle(score >= 80 ? Palette.positive : (score >= 50 ? Palette.accentBright : Palette.negative))
                    Text("/100")
                        .font(.proMono(13, .medium))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                }
                Text(score >= 80 ? "Configurazione solida." : "Ci sono controlli da attivare.")
                    .font(.pro(10.5))
                    .foregroundStyle(Palette.textSecondary)
            }

            LabBox(title: "Controlli", icon: "checklist") {
                ForEach(Array(checks.enumerated()), id: \.offset) { pair in
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: pair.element.1 ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(pair.element.1 ? Palette.positive : Palette.textTertiary)
                            .font(.system(size: 12, weight: .semibold))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(pair.element.0)
                                .font(.pro(11, .semibold))
                                .foregroundStyle(Palette.text)
                            if !pair.element.1 {
                                Text(pair.element.2)
                                    .font(.pro(9))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }

            LabBox(title: "Consiglio") {
                Text("Il punteggio è calcolato solo dalle impostazioni salvate su questo iPhone: non viene inviato a nessun server.")
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Link di pagamento

struct ProPayLinkView: View {
    @State private var amountText = ""
    @State private var note = ""
    @State private var link = ""
    @State private var copied = false

    private var qr: UIImage? {
        guard !link.isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(link.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 9, y: 9)) else { return nil }
        let context = CIContext()
        guard let cgImage = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    var body: some View {
        LabScreen(title: "Link di pagamento", subtitle: "Crea un link con importo e causale: chi lo apre vede i dati e può pagare con l'app.") {
            LabBox(title: "Dati", icon: "link") {
                LabField(title: "Importo", text: $amountText, placeholder: "25,00", keyboard: .decimalPad)
                LabField(title: "Causale", text: $note, placeholder: "Cena, regalo…")
                LabButton(title: "Genera link", icon: "qrcode", enabled: !amountText.isEmpty) {
                    let amount = amountText.replacingOccurrences(of: ",", with: ".")
                    let safeNote = note.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    link = "abt://pay?amount=\(amount)&note=\(safeNote)&cur=\(Fmt.code.uppercased())"
                    copied = false
                    Haptics.success()
                }
            }

            if let qr {
                LabBox(title: "QR", icon: "qrcode.viewfinder") {
                    Image(uiImage: qr)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 190)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Text(link)
                        .font(.proMono(8.5))
                        .foregroundStyle(Palette.textTertiary)
                        .lineLimit(3)
                    HStack(spacing: 8) {
                        LabButton(title: copied ? "Copiato" : "Copia link", icon: "doc.on.doc") {
                            UIPasteboard.general.string = link
                            copied = true
                        }
                        ShareLink(item: link) {
                            Text("Condividi")
                                .font(.pro(11, .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .foregroundStyle(Palette.accentBright)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Controllo BIN in blocco

struct ProBINBatchView: View {
    private struct Row: Identifiable {
        let id = UUID()
        let bin: String
        let info: ProBIN?
    }

    @State private var draft = ""
    @State private var rows: [Row] = []
    @State private var working = false

    var body: some View {
        LabScreen(title: "BIN in blocco", subtitle: "Incolla più BIN (uno per riga) e verifica circuito, banca e paese in una sola analisi.") {
            LabBox(title: "Lista", icon: "square.stack.3d.up.fill") {
                TextEditor(text: $draft)
                    .font(.proMono(10))
                    .frame(height: 120)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Palette.cardAlt.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Palette.text)
                LabButton(title: working ? "Analisi…" : "Analizza BIN", icon: "shield.lefthalf.filled", enabled: !working && !draft.isEmpty) {
                    analyze()
                }
            }

            LabBox(title: "Risultati", icon: "list.bullet") {
                if rows.isEmpty {
                    Text("I risultati appariranno qui con circuito e banca emittente.")
                        .font(.pro(10))
                        .foregroundStyle(Palette.textSecondary)
                }
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(row.bin)
                                .font(.proMono(10, .bold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            if let info = row.info {
                                Text(info.network?.name ?? info.brand)
                                    .font(.pro(9, .semibold))
                                    .foregroundStyle(Palette.accentBright)
                            } else {
                                Text("Non trovato")
                                    .font(.pro(9))
                                    .foregroundStyle(Palette.negative)
                            }
                        }
                        if let info = row.info {
                            Text("\(info.issuer) · \(info.country)")
                                .font(.pro(9))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    private func analyze() {
        let bins = draft.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        working = true
        rows = []
        DispatchQueue.global(qos: .userInitiated).async {
            var result: [Row] = []
            for bin in bins.prefix(20) {
                result.append(Row(bin: bin, info: ProBINDB.shared.lookup(bin)))
            }
            DispatchQueue.main.async {
                rows = result
                working = false
                Haptics.success()
            }
        }
    }
}
