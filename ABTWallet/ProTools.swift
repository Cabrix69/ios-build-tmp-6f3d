import SwiftUI
import UIKit
import Charts

// MARK: - Terminale di pagamento

struct ProCheckoutView: View {
    @EnvironmentObject private var store: AppStore

    @State private var merchant = ""
    @State private var amountText = ""
    @State private var network: CardNetwork = .visa
    @State private var step = 0
    @State private var running = false
    @State private var done = false
    @State private var issuerLine = ""

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private let phases = ["Terminale", "Circuito", "Emittente", "Autorizzazione"]

    var body: some View {
        LabScreen(title: "Terminale Pro", subtitle: "Simulazione completa di autorizzazione: il pagamento viene registrato nel portafoglio solo alla fine.") {
            LabBox(title: "Operazione", icon: "creditcard.fill") {
                LabField(title: "Esercente", text: $merchant, placeholder: "Apple Store")
                LabNumberField(title: "Importo (\(Fmt.code.uppercased()))", value: Binding(
                    get: { amount },
                    set: { amountText = $0 > 0 ? String(format: "%.2f", $0) : "" }
                ))
                HStack {
                    Text("Circuito")
                        .font(.pro(10, .semibold))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                    Picker("Circuito", selection: $network) {
                        ForEach(CardNetwork.allCases, id: \.self) { item in
                            Text(item.name).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                }
                if !issuerLine.isEmpty {
                    Text(issuerLine)
                        .font(.proMono(9))
                        .foregroundStyle(Palette.textTertiary)
                }
                LabButton(title: running ? "Autorizzazione in corso…" : "Avvia pagamento", icon: "bolt.fill", enabled: amount > 0 && !running) {
                    authorize()
                }
            }

            LabBox(title: "Flusso", icon: "point.3.connected.trianglepath.dotted") {
                ForEach(0..<4, id: \.self) { index in
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(step > index ? networkColor.opacity(0.2) : Palette.cardAlt)
                            if step > index {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(networkColor)
                            } else if running && step == index {
                                ProgressView()
                                    .controlSize(.mini)
                            } else {
                                Text("\(index + 1)")
                                    .font(.proMono(9, .bold))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .frame(width: 24, height: 24)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(phases[index])
                                .font(.pro(12, .semibold))
                                .foregroundStyle(step > index ? Palette.text : Palette.textSecondary)
                            Text(phaseDetail(index))
                                .font(.proMono(8.5))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 5)
                }
                if done {
                    Text("Pagamento approvato e registrato. Il saldo è stato aggiornato.")
                        .font(.pro(10, .medium))
                        .foregroundStyle(Palette.positive)
                }
            }

            LabBox(title: "Circuiti supportati") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                    ForEach(CardNetwork.allCases, id: \.self) { item in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(item == network ? Palette.accentBright : Palette.textTertiary.opacity(0.4))
                                .frame(width: 5, height: 5)
                            Text(item.name)
                                .font(.pro(9.5, .medium))
                                .foregroundStyle(item == network ? Palette.text : Palette.textSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 7)
                        .background(Palette.cardAlt.opacity(0.55), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
            }
        }
        .onAppear {
            network = store.activeCardNetwork ?? .visa
            loadIssuer()
        }
    }

    private var networkColor: Color {
        switch network {
        case .visa: return Color(hex: 0x2D6BFF)
        case .mastercard: return Color(hex: 0xF2542D)
        case .amex: return Color(hex: 0x2FA4D8)
        default: return Palette.accentBright
        }
    }

    private func phaseDetail(_ index: Int) -> String {
        switch index {
        case 0: return "Lettura carta · contactless"
        case 1: return "\(network.name) · routing internazionale"
        case 2: return issuerLine.isEmpty ? "Verifica disponibilità" : issuerLine
        default: return step > 3 ? "Approvato · codice 00" : "In attesa di risposta"
        }
    }

    private func loadIssuer() {
        let bin = store.activeCardBIN
        guard bin.count >= 6 else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let found = ProBINDB.shared.lookup(bin)
            DispatchQueue.main.async {
                if let found {
                    issuerLine = "\(found.issuer) · \(found.country)"
                }
            }
        }
    }

    private func authorize() {
        let value = amount
        guard value > 0 else { return }
        running = true
        done = false
        step = 0
        Task {
            for index in 0..<4 {
                try? await Task.sleep(for: .milliseconds(520))
                await MainActor.run { step = index + 1 }
            }
            await MainActor.run {
                store.recordPayment(
                    symbol: "CARD",
                    image: "",
                    amount: value,
                    currency: Fmt.code.uppercased(),
                    last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
                    merchant: merchant,
                    debitUSD: store.toUSD(value)
                )
                Haptics.success()
                running = false
                done = true
            }
        }
    }
}

// MARK: - BIN Intelligence

struct ProBINView: View {
    @EnvironmentObject private var store: AppStore

    @State private var bin = ""
    @State private var result: ProBIN?
    @State private var searching = false
    @State private var message: String?

    var body: some View {
        LabScreen(title: "BIN Intelligence", subtitle: "Il database BIN completo è dentro l'app: banca emittente, paese, tipo e categoria, senza rete.") {
            LabBox(title: "Ricerca", icon: "magnifyingglass") {
                LabField(title: "Prime 6-8 cifre della carta", text: $bin, placeholder: "424242", keyboard: .numberPad)
                LabButton(title: searching ? "Ricerca nel database…" : "Analizza BIN", icon: "shield.lefthalf.filled", enabled: bin.filter { $0.isNumber }.count >= 6 && !searching) {
                    search(bin)
                }
                if let message {
                    Text(message)
                        .font(.pro(10))
                        .foregroundStyle(Palette.negative)
                }
            }

            if let result {
                LabBox(title: "Risultato", icon: "checkmark.seal.fill") {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Palette.accent.opacity(0.16))
                            Image(systemName: "creditcard.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        .frame(width: 46, height: 46)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.network?.name ?? result.brand.capitalized)
                                .font(.pro(16, .bold))
                                .foregroundStyle(Palette.text)
                            Text(result.summary)
                                .font(.pro(10.5))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        Spacer()
                    }
                    LabStatRow {
                        LabStat(label: "BIN", value: result.bin)
                        LabStat(label: "Tipo", value: result.type.isEmpty ? "—" : result.type)
                        LabStat(label: "Categoria", value: result.category.isEmpty ? "—" : result.category)
                    }
                    ProInfoRow(label: "Emittente", value: result.issuer)
                    ProInfoRow(label: "Paese", value: "\(result.country) · \(result.countryCode)")
                    if !result.website.isEmpty {
                        ProInfoRow(label: "Sito", value: result.website)
                    }
                    if !result.phone.isEmpty {
                        ProInfoRow(label: "Telefono", value: result.phone)
                    }
                }
            }

            LabBox(title: "Carta salvata", icon: "person.crop.rectangle") {
                if store.savedCardLast4.isEmpty {
                    Text("Nessuna carta memorizzata: aggiungine una dal portafoglio per vedere qui il circuito reale.")
                        .font(.pro(10.5))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ProInfoRow(label: "Carta", value: "•••• \(store.savedCardLast4)")
                    ProInfoRow(label: "Circuito", value: store.activeCardNetwork?.name ?? "Non riconosciuto")
                    ProInfoRow(label: "BIN", value: store.activeCardBIN.isEmpty ? "—" : store.activeCardBIN)
                    LabButton(title: "Analizza il BIN della carta", icon: "magnifyingglass", tint: Palette.accentBright) {
                        bin = store.activeCardBIN
                        search(store.activeCardBIN)
                    }
                }
            }

            LabBox(title: "Copertura") {
                Text("Dataset BIN con oltre 400.000 intervalli di emissione, aggiornato dalla community (CC-BY-4.0). La ricerca avviene sul dispositivo e non invia nulla in rete.")
                    .font(.pro(10))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func search(_ query: String) {
        let target = query.trimmingCharacters(in: .whitespaces)
        searching = true
        message = nil
        result = nil
        DispatchQueue.global(qos: .userInitiated).async {
            let found = ProBINDB.shared.lookup(target)
            DispatchQueue.main.async {
                searching = false
                result = found
                if found == nil {
                    message = "Nessun intervallo trovato per questo BIN. Controlla le cifre."
                } else {
                    Haptics.tap()
                }
            }
        }
    }
}

struct ProInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label)
                .font(.pro(10, .medium))
                .foregroundStyle(Palette.textTertiary)
                .frame(width: 78, alignment: .leading)
            Text(value)
                .font(.proMono(10))
                .foregroundStyle(Palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Ricevute

struct ProReceiptView: View {
    @EnvironmentObject private var store: AppStore

    @State private var showScanner = false
    @State private var lines: [String] = []
    @State private var merchant = ""
    @State private var amountText = ""
    @State private var saved = false
    @State private var category: MerchantCategory = .other
    @State private var taxRate: Double = 22
    @State private var items: [ReceiptItem] = []
    @State private var showReceipt = false

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    var body: some View {
        LabScreen(title: "Ricevuta OCR", subtitle: "Fotografa lo scontrino: testo, importo ed esercente vengono letti sul dispositivo con Vision.") {
            LabBox(title: "Acquisizione", icon: "doc.text.viewfinder") {
                LabButton(title: lines.isEmpty ? "Scansiona ricevuta" : "Scansiona di nuovo", icon: "camera.viewfinder", tint: Palette.positive) {
                    showScanner = true
                }
                if !lines.isEmpty {
                    Text("\(lines.count) righe riconosciute")
                        .font(.proMono(9))
                        .foregroundStyle(Palette.textTertiary)
                }
            }

            if !lines.isEmpty {
                LabBox(title: "Dati estratti", icon: "sparkles") {
                    LabField(title: L10n.t("Esercente"), text: $merchant, placeholder: category.example)
                    LabField(title: L10n.t("Importo"), text: $amountText, placeholder: "0,00", keyboard: .decimalPad)
                    HStack {
                        Text(L10n.t("Categoria esercente"))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Spacer()
                        Menu {
                            ForEach(MerchantCategory.allCases) { item in
                                Button {
                                    category = item
                                    if merchant.isEmpty { merchant = item.example }
                                } label: {
                                    Label(item.label, systemImage: item.icon)
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: category.icon)
                                    .font(.system(size: 10, weight: .semibold))
                                Text(category.label)
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(Palette.accentBright)
                        }
                    }
                    HStack {
                        Text(L10n.t("IVA") + " %")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Slider(value: $taxRate, in: 0...30, step: 1)
                            .tint(Palette.accent)
                        Text(String(format: "%.0f%%", taxRate))
                            .font(.proMono(9, .bold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 36)
                    }
                    if !items.isEmpty {
                        Text(L10n.t("Articolo") + ": \(items.count)")
                            .font(.proMono(9))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    LabButton(title: saved ? "Pagamento registrato" : "Registra pagamento", icon: "checkmark.circle.fill", enabled: amount > 0 && !saved) {
                        store.recordPayment(
                            symbol: "CARD",
                            image: "",
                            amount: amount,
                            currency: Fmt.code.uppercased(),
                            last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
                            merchant: merchant,
                            category: category.spending.rawValue,
                            debitUSD: store.toUSD(amount)
                        )
                        Haptics.success()
                        saved = true
                    }
                    LabButton(title: L10n.t("Anteprima ricevuta"), icon: "doc.text.magnifyingglass", tint: Palette.positive, enabled: amount > 0) {
                        showReceipt = true
                    }
                    if saved {
                        Text("Spesa aggiunta allo storico e sottratta dalla liquidità.")
                            .font(.pro(10))
                            .foregroundStyle(Palette.positive)
                    }
                }

                LabBox(title: "Testo riconosciuto", icon: "text.alignleft") {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(lines.enumerated()), id: \.offset) { item in
                                Text(item.element)
                                    .font(.proMono(9))
                                    .foregroundStyle(Palette.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .frame(maxHeight: 180)
                }
            }

            LabBox(title: "Privacy") {
                Text("La scansione usa Vision di Apple: le immagini restano nella memoria dell'app e non vengono caricate altrove.")
                    .font(.pro(10))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .fullScreenCover(isPresented: $showScanner) {
            ReceiptScanner { text in
                lines = text
                merchant = ReceiptParser.merchant(from: text)
                category = MerchantCategory.detect(merchant)
                items = ReceiptParser.items(from: text)
                if let total = ReceiptParser.total(from: text) {
                    amountText = String(format: "%.2f", total)
                }
                saved = false
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showReceipt) {
            ReceiptDocumentView(receipt: receipt)
        }
    }

    private var receipt: ReceiptData {
        let name = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        return ReceiptData(
            merchant: name.isEmpty ? category.example : name,
            category: category.label,
            items: items,
            total: amount,
            taxRate: taxRate,
            currency: Fmt.code.uppercased(),
            cardBrand: "ABT Pay · " + category.label,
            last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
            holder: store.activeCardHolder.isEmpty ? store.profile.username : store.activeCardHolder,
            note: lines.isEmpty ? "" : L10n.t("Ricevuta OCR")
        )
    }
}

// MARK: - Analytics

struct ProAnalyticsView: View {
    @EnvironmentObject private var store: AppStore

    private struct Point: Identifiable {
        let id = UUID()
        let date: Date
        let value: Double
    }

    private struct Slice: Identifiable {
        let id = UUID()
        let label: String
        let value: Double
    }

    private var points: [Point] {
        if store.history.count >= 2 {
            return store.history.suffix(40).map { Point(date: $0.date, value: $0.valueUSD) }
        }
        let base = max(store.totalValue, 100)
        return (0..<20).map { index in
            let wobble = sin(Double(index) * 0.7) * base * 0.06 + Double(index) * base * 0.004
            return Point(date: Date().addingTimeInterval(Double(index - 19) * 86400), value: max(0, base * 0.82 + wobble))
        }
    }

    private var allocation: [Slice] {
        let items = store.sortedPositions.prefix(6)
        let slices = items.map { Slice(label: $0.symbol, value: store.value(of: $0)) }
        if !slices.isEmpty { return Array(slices) }
        return [Slice(label: "Liquidità", value: max(store.cashBalance, 0))]
    }

    private var spending: [Slice] {
        var totals: [String: Double] = [:]
        for payment in store.payments where payment.refunded != true {
            let key = payment.category ?? "Altro"
            totals[key, default: 0] += payment.debitUSD ?? payment.amount
        }
        return totals.sorted { $0.value > $1.value }.prefix(6).map { Slice(label: $0.key, value: $0.value) }
    }

    var body: some View {
        LabScreen(title: "Analytics Pro", subtitle: "Grafici nativi Swift Charts sui tuoi dati, senza servizi esterni.") {
            LabBox(title: "Andamento", icon: "chart.xyaxis.line") {
                Chart(points) { point in
                    AreaMark(
                        x: .value("Data", point.date),
                        y: .value("Valore", point.value)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Palette.accentBright.opacity(0.35), Palette.accentBright.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    LineMark(
                        x: .value("Data", point.date),
                        y: .value("Valore", point.value)
                    )
                    .foregroundStyle(Palette.accentBright)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine().foregroundStyle(Palette.stroke.opacity(0.3))
                        AxisValueLabel()
                            .font(.proMono(8))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.day().month())
                            .font(.proMono(8))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
                .frame(height: 190)
            }

            LabBox(title: "Allocazione", icon: "chart.bar.fill") {
                if allocation.allSatisfy({ $0.value <= 0 }) {
                    Text("Aggiungi posizioni per vedere l'allocazione.")
                        .font(.pro(10.5))
                        .foregroundStyle(Palette.textSecondary)
                } else {
                    Chart(allocation) { slice in
                        BarMark(
                            x: .value("Valore", slice.value),
                            y: .value("Asset", slice.label)
                        )
                        .foregroundStyle(Palette.accentBright.gradient)
                        .cornerRadius(4)
                    }
                    .chartXAxis(.hidden)
                    .chartYAxis {
                        AxisMarks(position: .leading) { _ in
                            AxisValueLabel()
                                .font(.proMono(9, .bold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                    }
                    .frame(height: CGFloat(allocation.count) * 30 + 16)
                }
            }

            LabBox(title: "Spese per categoria", icon: "bag.fill") {
                if spending.isEmpty {
                    Text("Nessun pagamento registrato: usa il terminale o la ricevuta OCR.")
                        .font(.pro(10.5))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Chart(spending) { slice in
                        BarMark(
                            x: .value("Categoria", slice.label),
                            y: .value("Totale", slice.value)
                        )
                        .foregroundStyle(Palette.positive.gradient)
                        .cornerRadius(5)
                    }
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .font(.pro(8.5))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .chartYAxis(.hidden)
                    .frame(height: 150)
                }
            }

            LabBox(title: "Sintesi") {
                LabStatRow {
                    LabStat(label: "Posizioni", value: "\(store.positions.count)")
                    LabStat(label: "Costo", value: Fmt.fiat(store.costBasis))
                    LabStat(label: "P/L", value: Fmt.fiat(store.profit), tint: store.profit >= 0 ? Palette.positive : Palette.negative)
                }
            }
        }
    }
}

// MARK: - Estratto conto PDF

struct ProStatementView: View {
    @EnvironmentObject private var store: AppStore

    @State private var url: URL?
    @State private var working = false

    var body: some View {
        LabScreen(title: "Estratto conto", subtitle: "Un PDF impaginato con patrimonio, posizioni e ultimi pagamenti, generato sul dispositivo.") {
            LabBox(title: "Documento", icon: "doc.richtext") {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Palette.accent.opacity(0.15))
                        Image(systemName: "doc.text")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                    }
                    .frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ABT · Estratto conto")
                            .font(.pro(13, .semibold))
                            .foregroundStyle(Palette.text)
                        Text("A4 · \(store.positions.count) posizioni · \(min(store.payments.count, 30)) movimenti")
                            .font(.proMono(8.5))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                }
                LabButton(title: working ? "Generazione…" : "Genera PDF", icon: "arrow.down.doc.fill", enabled: !working) {
                    working = true
                    Task { @MainActor in
                        url = ProPDF.statement(store: store)
                        working = false
                        if url != nil { Haptics.success() }
                    }
                }
                if let url {
                    ShareLink(item: url) {
                        HStack(spacing: 7) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Condividi o salva su File")
                        }
                        .font(.pro(12, .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Palette.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .foregroundStyle(Palette.accentBright)
                    }
                    Text(url.lastPathComponent)
                        .font(.proMono(8.5))
                        .foregroundStyle(Palette.textTertiary)
                }
            }

            LabBox(title: "Contenuto") {
                Text("Il report include saldi, valore delle posizioni e ultimi 30 pagamenti. Non viene firmato digitalmente: è un documento di consultazione personale.")
                    .font(.pro(10))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Cambio valuta

struct ProFXView: View {
    @EnvironmentObject private var store: AppStore

    private struct CurrencyOption: Identifiable {
        var id: String { code }
        let code: String
        let flag: String
        let name: String
    }

    private let options: [CurrencyOption] = [
        CurrencyOption(code: "USD", flag: "us", name: "Dollaro USA"),
        CurrencyOption(code: "EUR", flag: "eu", name: "Euro"),
        CurrencyOption(code: "GBP", flag: "gb", name: "Sterlina"),
        CurrencyOption(code: "CHF", flag: "ch", name: "Franco svizzero"),
        CurrencyOption(code: "JPY", flag: "jp", name: "Yen"),
        CurrencyOption(code: "CAD", flag: "ca", name: "Dollaro canadese"),
        CurrencyOption(code: "AUD", flag: "au", name: "Dollaro australiano"),
        CurrencyOption(code: "CNY", flag: "cn", name: "Yuan"),
        CurrencyOption(code: "HKD", flag: "hk", name: "Dollaro HK"),
        CurrencyOption(code: "SGD", flag: "sg", name: "Dollaro Singapore"),
        CurrencyOption(code: "BRL", flag: "br", name: "Real"),
        CurrencyOption(code: "INR", flag: "in", name: "Rupia"),
        CurrencyOption(code: "KRW", flag: "kr", name: "Won"),
        CurrencyOption(code: "MXN", flag: "mx", name: "Peso messicano"),
        CurrencyOption(code: "SEK", flag: "se", name: "Corona svedese"),
        CurrencyOption(code: "NOK", flag: "no", name: "Corona norvegese"),
        CurrencyOption(code: "PLN", flag: "pl", name: "Zloty"),
        CurrencyOption(code: "TRY", flag: "tr", name: "Lira turca"),
        CurrencyOption(code: "ZAR", flag: "za", name: "Rand"),
        CurrencyOption(code: "AED", flag: "ae", name: "Dirham")
    ]

    @State private var from = "USD"
    @State private var to = "EUR"
    @State private var amountText = "100"
    @State private var message: String?
    @State private var error: String?

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var converted: Double {
        let source = CurrencyService.shared.rate(for: from.lowercased())
        let target = CurrencyService.shared.rate(for: to.lowercased())
        guard source > 0 else { return 0 }
        return amount / source * target
    }

    private var fromOption: CurrencyOption {
        options.first { $0.code == from } ?? options[0]
    }

    private var toOption: CurrencyOption {
        options.first { $0.code == to } ?? options[1]
    }

    var body: some View {
        LabScreen(title: "Cambio Pro", subtitle: "Tassi aggiornati dall'app e conversione reale della liquidità multi-valuta.") {
            LabBox(title: "Converti", icon: "arrow.left.arrow.right") {
                HStack(spacing: 10) {
                    currencyColumn(title: "Da", option: fromOption, selected: $from)
                    Button {
                        let oldFrom = from
                        from = to
                        to = oldFrom
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Palette.accentBright)
                            .padding(8)
                            .background(Palette.accent.opacity(0.14), in: Circle())
                    }
                    .buttonStyle(.plain)
                    currencyColumn(title: "A", option: toOption, selected: $to)
                }
                LabField(title: "Importo", text: $amountText, placeholder: "100", keyboard: .decimalPad)
                HStack {
                    Text("Risultato")
                        .font(.pro(10, .semibold))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                    Text(Fmt.currency(converted, code: to, decimals: 2))
                        .font(.proMono(16, .bold))
                        .foregroundStyle(Palette.text)
                }
                LabButton(title: "Converti liquidità", icon: "arrow.triangle.2.circlepath", enabled: amount > 0) {
                    do {
                        let result = try store.convertCurrency(from: "fiat:\(from)", to: "fiat:\(to)", amount: amount)
                        message = result
                        error = nil
                        Haptics.success()
                    } catch {
                        self.error = error.localizedDescription
                        message = nil
                    }
                }
                if let message {
                    Text(message)
                        .font(.pro(10))
                        .foregroundStyle(Palette.positive)
                }
                if let error {
                    Text(error)
                        .font(.pro(10))
                        .foregroundStyle(Palette.negative)
                }
            }

            LabBox(title: "Liquidità disponibile") {
                LabStatRow {
                    LabStat(label: "Saldo", value: Fmt.fiat(store.cashBalance))
                    LabStat(label: "Valuta", value: Fmt.code.uppercased(), tint: Palette.accentBright)
                    LabStat(label: "Tassi", value: store.fxUpdated == nil ? "live" : "ok")
                }
                Text("La conversione sposta davvero il controvalore tra le valute e applica il costo conversione impostato nelle preferenze.")
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func currencyColumn(title: String, option: CurrencyOption, selected: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.proMono(8, .bold))
                .foregroundStyle(Palette.textTertiary)
            Menu {
                ForEach(options) { item in
                    Button {
                        selected.wrappedValue = item.code
                    } label: {
                        Text("\(item.code) · \(item.name)")
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    ProFlag(code: option.flag)
                    Text(option.code)
                        .font(.proMono(13, .bold))
                        .foregroundStyle(Palette.text)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 8)
                .background(Palette.cardAlt.opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ProFlag: View {
    let code: String

    var body: some View {
        Group {
            if let image = UIImage(named: "flag_\(code)") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "globe")
                    .resizable()
                    .scaledToFit()
                    .padding(3)
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .frame(width: 24, height: 17)
        .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 0.5)
        )
    }
}

// MARK: - Studio grafico

struct ProArtView: View {
    @EnvironmentObject private var store: AppStore

    @State private var selected = ProArt.names[0]
    @State private var mode = 0
    @State private var applied = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        LabScreen(title: "Studio grafico", subtitle: "Venti opere originali incluse nell'app, pensate per sfondi e carte Pro.") {
            LabBox(title: "Anteprima", icon: "eye.fill") {
                Picker("Modalità", selection: $mode) {
                    Text("Sfondo").tag(0)
                    Text("Carta").tag(1)
                }
                .pickerStyle(.segmented)

                ZStack(alignment: .bottomLeading) {
                    Image(selected)
                        .resizable()
                        .scaledToFill()
                        .frame(height: mode == 0 ? 210 : 200)
                        .clipped()
                    LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                    if mode == 1 {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("ABT PRO")
                                    .font(.proMono(8, .bold))
                                    .tracking(1.6)
                                    .foregroundStyle(.white.opacity(0.85))
                                Spacer()
                                Text(store.activeCardNetwork?.badge ?? "CARD")
                                    .font(.proMono(9, .bold))
                                    .foregroundStyle(.white)
                            }
                            Text("•••• •••• •••• \(store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4)")
                                .font(.proMono(12, .semibold))
                                .foregroundStyle(.white)
                            HStack {
                                Text((store.profile.username.isEmpty ? "ABT WALLET" : store.profile.username).uppercased())
                                    .font(.proMono(7.5, .medium))
                                    .foregroundStyle(.white.opacity(0.8))
                                Spacer()
                                Text(store.activeCardExpiry.isEmpty ? "12/29" : store.activeCardExpiry)
                                    .font(.proMono(8, .medium))
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        }
                        .padding(14)
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sfondo selezionato")
                                .font(.pro(11, .semibold))
                                .foregroundStyle(.white)
                            Text(selected)
                                .font(.proMono(8))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .padding(14)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                LabButton(title: applied ? "Sfondo applicato" : "Applica come sfondo", icon: "photo.fill", enabled: mode == 0) {
                    store.setBackgroundImage(UIImage(named: selected))
                    applied = true
                    Haptics.success()
                }
                LabButton(title: "Casuale", icon: "shuffle", tint: Palette.textSecondary) {
                    selected = ProArt.names.randomElement() ?? selected
                    applied = false
                }
            }

            LabBox(title: "Collezione", icon: "square.grid.2x2.fill") {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(ProArt.names, id: \.self) { name in
                        Button {
                            selected = name
                            applied = false
                        } label: {
                            Image(name)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 92)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(selected == name ? Palette.accentBright : .white.opacity(0.08), lineWidth: selected == name ? 2 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
