import SwiftUI

// MARK: - Batch 9 · Dati ed esplorazione (10 funzioni)

struct LabBatch9Section: View {
    var body: some View {
        LabGroup(title: "9 · Dati ed esplorazione") {
            LabLink(icon: "line.3.horizontal.decrease.circle.fill", title: "Screener crypto", subtitle: "Filtra per prezzo e variazione") { LabScreenerView() }
            LabDivider()
            LabLink(icon: "rectangle.split.2x1.fill", title: "Confronta asset", subtitle: "Due crypto fianco a fianco") { LabCompareView() }
            LabDivider()
            LabLink(icon: "square.grid.3x3.fill", title: "Mappa di calore", subtitle: "Il mercato a colpo d'occhio") { LabHeatmapView() }
            LabDivider()
            LabLink(icon: "calendar.day.timeline.left", title: "Calendario economico", subtitle: "Eventi e impatto atteso") { LabEconomicCalendarView() }
            LabDivider()
            LabLink(icon: "gauge.with.needle.fill", title: "Sentiment di mercato", subtitle: "Quanti asset stanno salendo") { LabSentimentView() }
            LabDivider()
            LabLink(icon: "chart.bar.xaxis", title: "Indice ABT", subtitle: "Un paniere personalizzato") { LabIndexView() }
            LabDivider()
            LabLink(icon: "clock.arrow.circlepath", title: "Statistiche storiche", subtitle: "Giorni migliori e peggiori") { LabHistoryStatsView() }
            LabDivider()
            LabLink(icon: "square.and.arrow.up.fill", title: "Centro esportazione", subtitle: "CSV e JSON pronti da copiare") { LabExportCenterView() }
            LabDivider()
            LabLink(icon: "square.and.arrow.down.fill", title: "Importa dati Lab", subtitle: "Ripristina le chiavi salvate") { LabImportView() }
            LabDivider()
            LabLink(icon: "folder.badge.plus", title: "Archivio documenti", subtitle: "Testi importanti sempre con te") { LabDocumentsView() }
        }
    }
}

// MARK: 81 · Screener

struct LabScreenerView: View {
    @EnvironmentObject private var store: AppStore
    @State private var query = ""
    @State private var onlyGainers = false
    @State private var maxPrice: Double = 0
    @State private var sortMode = 0

    private var results: [Coin] {
        var list = store.coins
        if !query.isEmpty {
            let clean = query.lowercased()
            list = list.filter { $0.name.lowercased().contains(clean) || $0.symbol.lowercased().contains(clean) }
        }
        if onlyGainers {
            list = list.filter { ($0.priceChange24h ?? 0) > 0 }
        }
        if maxPrice > 0 {
            list = list.filter { $0.currentPrice <= maxPrice }
        }
        switch sortMode {
        case 1: list.sort { ($0.priceChange24h ?? 0) > ($1.priceChange24h ?? 0) }
        case 2: list.sort { ($0.marketCap ?? 0) > ($1.marketCap ?? 0) }
        default: list.sort { ($0.marketCapRank ?? 999) < ($1.marketCapRank ?? 999) }
        }
        return Array(list.prefix(30))
    }

    var body: some View {
        LabScreen(title: "Screener crypto", subtitle: "Filtri e ordinamento sui prezzi già in memoria.") {
            LabBox(title: "Filtri", icon: "line.3.horizontal.decrease.circle.fill") {
                LabField(title: "Cerca", text: $query, placeholder: "Bitcoin, ETH…")
                Toggle(isOn: $onlyGainers) {
                    Text("Solo in rialzo nelle 24 ore")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabNumberField(title: "Prezzo massimo (0 = tutti)", value: $maxPrice)
                Picker("Ordina", selection: $sortMode) {
                    Text("Rank").tag(0)
                    Text("Variazione").tag(1)
                    Text("Capitalizzazione").tag(2)
                }
                .pickerStyle(.segmented)
            }

            LabBox(title: "Risultati · \(results.count)", icon: "list.bullet") {
                if results.isEmpty { LabEmpty(text: "Nessun asset corrisponde ai filtri.") }
                ForEach(Array(results.enumerated()), id: \.element.id) { pair in
                    HStack(spacing: 10) {
                        CoinBadge(symbol: pair.element.symbolUpper, imageURL: pair.element.image, size: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(pair.element.symbolUpper)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(pair.element.name)
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(Fmt.price(pair.element.currentPrice))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            ChangePill(percent: pair.element.priceChange24h ?? 0, compact: true)
                        }
                    }
                    .padding(.vertical, 6)
                    if pair.offset < results.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 82 · Confronta asset

struct LabCompareView: View {
    @EnvironmentObject private var store: AppStore
    @State private var first = 0
    @State private var second = 1

    private var coins: [Coin] { Array(store.coins.prefix(20)) }

    private func coin(_ index: Int) -> Coin? {
        guard coins.indices.contains(index) else { return nil }
        return coins[index]
    }

    var body: some View {
        LabScreen(title: "Confronta asset", subtitle: "Mercato, variazione e storico a sette giorni.") {
            LabBox(title: "Selezione", icon: "rectangle.split.2x1.fill") {
                HStack(spacing: 12) {
                    Picker("Primo", selection: $first) {
                        ForEach(Array(coins.enumerated()), id: \.element.id) { pair in
                            Text(pair.element.symbolUpper).tag(pair.offset)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    Picker("Secondo", selection: $second) {
                        ForEach(Array(coins.enumerated()), id: \.element.id) { pair in
                            Text(pair.element.symbolUpper).tag(pair.offset)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    Spacer()
                }
            }

            if let a = coin(first), let b = coin(second) {
                HStack(spacing: 12) {
                    compareCard(a, tint: Palette.accent)
                    compareCard(b, tint: Palette.positive)
                }
                LabBox(title: "Differenze", icon: "arrow.left.arrow.right") {
                    compareRow("Prezzo", left: Fmt.price(a.currentPrice), right: Fmt.price(b.currentPrice))
                    LabDivider()
                    compareRow("24 ore", left: Fmt.percent(a.priceChange24h ?? 0), right: Fmt.percent(b.priceChange24h ?? 0))
                    LabDivider()
                    compareRow("7 giorni", left: Fmt.percent(a.priceChange7d ?? 0), right: Fmt.percent(b.priceChange7d ?? 0))
                    LabDivider()
                    compareRow("Massimo 24h", left: Fmt.price(a.high24h ?? 0), right: Fmt.price(b.high24h ?? 0))
                    LabDivider()
                    compareRow("Volume", left: Fmt.currency(a.totalVolume ?? 0, code: "USD", decimals: 0), right: Fmt.currency(b.totalVolume ?? 0, code: "USD", decimals: 0))
                    LabDivider()
                    compareRow("Rank", left: "#\(a.marketCapRank ?? 0)", right: "#\(b.marketCapRank ?? 0)")
                }
                LabBox(title: "Andamento 7 giorni", icon: "chart.xyaxis.line") {
                    PriceChart(values: a.sparklineValues, accent: Palette.accent)
                        .frame(height: 90)
                    PriceChart(values: b.sparklineValues, accent: Palette.positive)
                        .frame(height: 90)
                }
            } else {
                InlineBanner(kind: .info, message: "Servono almeno due asset nel mercato per confrontare.")
            }
        }
    }

    private func compareCard(_ coin: Coin, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            CoinBadge(symbol: coin.symbolUpper, imageURL: coin.image, size: 30)
            Text(coin.symbolUpper)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Palette.text)
            Text(Fmt.price(coin.currentPrice))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
            ChangePill(percent: coin.priceChange24h ?? 0, compact: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .abtCard(radius: 16)
    }

    private func compareRow(_ label: String, left: String, right: String) -> some View {
        HStack {
            Text(left)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(Palette.textTertiary)
                .frame(width: 80)
            Text(right)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.text)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}

// MARK: 83 · Mappa di calore

struct LabHeatmapView: View {
    @EnvironmentObject private var store: AppStore
    @State private var limit = 24

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 8)]

    private var coins: [Coin] { Array(store.coins.prefix(limit)) }

    private func color(_ change: Double) -> Color {
        if change > 6 { return Color(hex: 0x1FBF6B) }
        if change > 2 { return Color(hex: 0x35D07F).opacity(0.8) }
        if change > 0 { return Color(hex: 0x35D07F).opacity(0.45) }
        if change > -2 { return Palette.negative.opacity(0.4) }
        if change > -6 { return Palette.negative.opacity(0.7) }
        return Color(hex: 0xC0263F)
    }

    var body: some View {
        LabScreen(title: "Mappa di calore", subtitle: "Intensità del colore proporzionale alla variazione giornaliera.") {
            LabBox(title: "Mostra", icon: "square.grid.3x3.fill") {
                Picker("Quantità", selection: $limit) {
                    Text("12").tag(12)
                    Text("24").tag(24)
                    Text("50").tag(50)
                }
                .pickerStyle(.segmented)
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(coins) { coin in
                    VStack(spacing: 4) {
                        Text(coin.symbolUpper)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                        Text(Fmt.percent(coin.priceChange24h ?? 0))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(color(coin.priceChange24h ?? 0), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            if coins.isEmpty {
                InlineBanner(kind: .info, message: "I prezzi non sono ancora disponibili: apri l'app con la rete per aggiornarli.")
            }

            LabBox(title: "Legenda", icon: "paintpalette.fill") {
                HStack(spacing: 6) {
                    ForEach([-8.0, -4.0, 0.0, 2.0, 6.0], id: \.self) { value in
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(color(value))
                            .frame(height: 18)
                    }
                }
                Text("Da forti perdite a forti guadagni")
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
    }
}

// MARK: 84 · Calendario economico

struct LabEconomicCalendarView: View {
    private struct Item: Identifiable {
        let id: String
        let title: String
        let dayOffset: Int
        let impact: String
        let detail: String
    }

    private var items: [Item] {
        return [
            Item(id: "cpi", title: "Inflazione USA", dayOffset: 2, impact: "Alto", detail: "Dato CPI: muove i mercati crypto"),
            Item(id: "fed", title: "Decisione tassi", dayOffset: 9, impact: "Alto", detail: "Riunione della banca centrale"),
            Item(id: "jobs", title: "Occupazione", dayOffset: 4, impact: "Medio", detail: "Nuovi posti di lavoro"),
            Item(id: "gdp", title: "PIL trimestrale", dayOffset: 16, impact: "Medio", detail: "Crescita economica"),
            Item(id: "etf", title: "Flussi ETF", dayOffset: 1, impact: "Medio", detail: "Domanda istituzionale"),
            Item(id: "earnings", title: "Trimestrali tech", dayOffset: 12, impact: "Basso", detail: "Risultati delle big tech")
        ].sorted { $0.dayOffset < $1.dayOffset }
    }

    private func color(_ impact: String) -> Color {
        switch impact {
        case "Alto": return Palette.negative
        case "Medio": return Color(hex: 0xFFB020)
        default: return Palette.textSecondary
        }
    }

    var body: some View {
        LabScreen(title: "Calendario economico", subtitle: "Appuntamenti che possono muovere il mercato, salvati in locale.") {
            ForEach(items) { item in
                LabBox(title: item.title, icon: "calendar.day.timeline.left") {
                    HStack {
                        Text(item.detail)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        LabTag(text: item.impact.uppercased(), color: color(item.impact))
                    }
                    let date = Calendar.current.date(byAdding: .day, value: item.dayOffset, to: Date()) ?? Date()
                    Text((item.dayOffset == 1 ? "Domani" : item.dayOffset == 0 ? "Oggi" : "Tra \(item.dayOffset) giorni") + " · " + LabDate.long(date))
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            InlineBanner(kind: .info, message: "Calendario dimostrativo: le date sono relative a oggi e non arrivano da un server.")
        }
    }
}

// MARK: 85 · Sentiment

struct LabSentimentView: View {
    @EnvironmentObject private var store: AppStore

    private var rising: Int { store.coins.filter { ($0.priceChange24h ?? 0) > 0 }.count }
    private var falling: Int { store.coins.filter { ($0.priceChange24h ?? 0) < 0 }.count }
    private var ratio: Double { store.coins.isEmpty ? 0.5 : Double(rising) / Double(store.coins.count) }

    private var label: String {
        if ratio > 0.7 { return "Euforia" }
        if ratio > 0.55 { return "Ottimismo" }
        if ratio > 0.45 { return "Neutro" }
        if ratio > 0.3 { return "Cautela" }
        return "Paura"
    }

    private var averageChange: Double {
        let values = store.coins.compactMap { $0.priceChange24h }
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    var body: some View {
        LabScreen(title: "Sentiment di mercato", subtitle: "Percentuale di asset in rialzo tra quelli monitorati.") {
            LabBox(title: "Indicatore", icon: "gauge.with.needle.fill") {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(String(format: "%.0f", ratio * 100))
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundStyle(ratio >= 0.5 ? Palette.positive : Palette.negative)
                    Text("/ 100")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    LabTag(text: label.uppercased(), color: ratio >= 0.5 ? Palette.positive : Palette.negative)
                }
                LabBar(ratio: ratio, tint: ratio >= 0.5 ? Palette.positive : Palette.negative, height: 9)
                LabStatRow {
                    LabStat(label: "In rialzo", value: "\(rising)", tint: Palette.positive)
                    LabStat(label: "In calo", value: "\(falling)", tint: Palette.negative)
                    LabStat(label: "Media 24h", value: Fmt.percent(averageChange), tint: averageChange >= 0 ? Palette.positive : Palette.negative)
                }
            }

            LabBox(title: "Migliori e peggiori", icon: "arrow.up.arrow.down") {
                let sorted = store.coins.sorted { ($0.priceChange24h ?? 0) > ($1.priceChange24h ?? 0) }
                ForEach(Array(sorted.prefix(4))) { coin in
                    LabRow(title: coin.symbolUpper, subtitle: coin.name, trailing: Fmt.percent(coin.priceChange24h ?? 0), tint: Palette.positive)
                }
                LabDivider()
                ForEach(Array(sorted.suffix(4))) { coin in
                    LabRow(title: coin.symbolUpper, subtitle: coin.name, trailing: Fmt.percent(coin.priceChange24h ?? 0), tint: Palette.negative)
                }
            }
        }
    }
}

// MARK: 86 · Indice ABT

struct LabIndexView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selected: [String] = Lab.list("indexCoins")

    private var basket: [Coin] {
        let ids = selected.isEmpty ? Array(store.coins.prefix(5).map { $0.id }) : selected
        return ids.compactMap { id in store.coins.first(where: { $0.id == id }) }
    }

    private var indexChange: Double {
        let values = basket.compactMap { $0.priceChange24h }
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    var body: some View {
        LabScreen(title: "Indice ABT", subtitle: "Un paniere a pesi uguali costruito sugli asset che scegli.") {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.accent.opacity(0.14))
                    .frame(height: 120)
                VStack(spacing: 4) {
                    Text("ABT INDEX")
                        .font(.system(size: 10, weight: .black))
                        .tracking(2)
                        .foregroundStyle(Palette.textSecondary)
                    Text(String(format: "%.2f", 1000 * (1 + indexChange / 100)))
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.text)
                    ChangePill(percent: indexChange)
                }
            }

            LabBox(title: "Paniere · \(basket.count)", icon: "chart.bar.xaxis") {
                if store.coins.isEmpty { LabEmpty(text: "Mercato non ancora caricato.") }
                ForEach(Array(store.coins.prefix(12))) { coin in
                    let isOn = selected.contains(coin.id) || (selected.isEmpty && store.coins.prefix(5).contains(where: { $0.id == coin.id }))
                    HStack {
                        CoinBadge(symbol: coin.symbolUpper, imageURL: coin.image, size: 22)
                        Text(coin.symbolUpper)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Text(Fmt.percent(coin.priceChange24h ?? 0))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle((coin.priceChange24h ?? 0) >= 0 ? Palette.positive : Palette.negative)
                        Button {
                            if let index = selected.firstIndex(of: coin.id) {
                                selected.remove(at: index)
                            } else {
                                selected.append(coin.id)
                            }
                            Lab.setList(selected, "indexCoins")
                        } label: {
                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 15))
                                .foregroundStyle(isOn ? Palette.accent : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    .padding(.vertical, 6)
                }
            }
            LabNote(text: "Senza selezioni l'indice usa i primi cinque asset per capitalizzazione. Pesi uguali, variazione media 24 ore.")
        }
    }
}

// MARK: 87 · Statistiche storiche

struct LabHistoryStatsView: View {
    @EnvironmentObject private var store: AppStore

    private struct Day: Identifiable {
        let id = UUID()
        let date: Date
        let value: Double
        let change: Double
    }

    private var days: [Day] {
        guard store.history.count > 1 else { return [] }
        var result: [Day] = []
        for index in 1..<store.history.count {
            let previous = store.history[index - 1].valueUSD
            let current = store.history[index].valueUSD
            let change = previous > 0 ? (current - previous) / previous * 100 : 0
            result.append(Day(date: store.history[index].date, value: current, change: change))
        }
        return result
    }

    private var best: Day? { days.max { $0.change < $1.change } }
    private var worst: Day? { days.min { $0.change < $1.change } }
    private var average: Double {
        guard !days.isEmpty else { return 0 }
        return days.reduce(0) { $0 + $1.change } / Double(days.count)
    }

    var body: some View {
        LabScreen(title: "Statistiche storiche", subtitle: "Come si è mosso il portafoglio nelle fotografie salvate.") {
            LabBox(title: "Sintesi", icon: "clock.arrow.circlepath") {
                LabStatRow {
                    LabStat(label: "Giorni", value: "\(store.history.count)")
                    LabStat(label: "Media", value: Fmt.percent(average), tint: average >= 0 ? Palette.positive : Palette.negative)
                    LabStat(label: "Max drawdown", value: Fmt.percent(store.maxDrawdownPercent), tint: Palette.negative)
                }
            }

            LabBox(title: "Estremi", icon: "arrow.up.arrow.down") {
                if let best {
                    LabRow(title: "Giorno migliore", subtitle: LabDate.long(best.date) + " · " + Fmt.fiat(best.value), trailing: Fmt.percent(best.change), tint: Palette.positive)
                } else {
                    LabEmpty(text: "Servono almeno due giorni di storico.")
                }
                LabDivider()
                if let worst {
                    LabRow(title: "Giorno peggiore", subtitle: LabDate.long(worst.date) + " · " + Fmt.fiat(worst.value), trailing: Fmt.percent(worst.change), tint: Palette.negative)
                }
            }

            if !days.isEmpty {
                LabBox(title: "Ultimi giorni", icon: "list.bullet") {
                    ForEach(Array(days.suffix(10).reversed().enumerated()), id: \.offset) { pair in
                        LabRow(title: LabDate.short(pair.element.date), subtitle: Fmt.fiat(pair.element.value), trailing: Fmt.percent(pair.element.change), tint: pair.element.change >= 0 ? Palette.positive : Palette.negative)
                    }
                }
            }
        }
    }
}

// MARK: 88 · Centro esportazione

struct LabExportCenterView: View {
    @EnvironmentObject private var store: AppStore

    private var paymentsCSV: String {
        var lines = ["data,esercente,categoria,importo,valuta,carta,rimborsato"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        for payment in store.payments {
            lines.append([
                formatter.string(from: payment.date),
                (payment.merchant ?? payment.symbol).replacingOccurrences(of: ",", with: " "),
                PaymentCategory.from(payment.category).label,
                String(format: "%.2f", payment.amount),
                payment.currency,
                payment.last4,
                payment.refunded == true ? "si" : "no"
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    private var positionsCSV: String {
        var lines = ["asset,quantita,costo,prezzo,valore"]
        for position in store.positions {
            lines.append([
                position.symbol,
                String(format: "%.8f", position.amount),
                String(format: "%.2f", position.costBasis),
                String(format: "%.6f", position.lastPrice),
                String(format: "%.2f", store.value(of: position))
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    private var json: String {
        var payload: [String: String] = [:]
        if let data = try? JSONEncoder().encode(store.payments) {
            payload["payments"] = String(data: data, encoding: .utf8) ?? ""
        }
        if let data = try? JSONEncoder().encode(store.positions) {
            payload["positions"] = String(data: data, encoding: .utf8) ?? ""
        }
        if let data = try? JSONEncoder().encode(store.conversions) {
            payload["conversions"] = String(data: data, encoding: .utf8) ?? ""
        }
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]) {
            return String(data: data, encoding: .utf8) ?? "{}"
        }
        return "{}"
    }

    var body: some View {
        LabScreen(title: "Centro esportazione", subtitle: "Tutti i formati per portare i tuoi dati fuori dall'app.") {
            LabBox(title: "Pagamenti", icon: "tablecells.fill") {
                LabStatRow {
                    LabStat(label: "Righe", value: "\(store.payments.count)")
                    LabStat(label: "Formato", value: "CSV")
                }
                HStack(spacing: 8) {
                    LabSmallButton(title: "Copia CSV", icon: "doc.on.doc") { LabClipboard.copy(paymentsCSV) }
                    LabShareRow(text: paymentsCSV, label: "Condividi")
                    Spacer()
                }
            }

            LabBox(title: "Posizioni", icon: "chart.pie.fill") {
                LabStatRow {
                    LabStat(label: "Righe", value: "\(store.positions.count)")
                    LabStat(label: "Formato", value: "CSV")
                }
                HStack(spacing: 8) {
                    LabSmallButton(title: "Copia CSV", icon: "doc.on.doc") { LabClipboard.copy(positionsCSV) }
                    LabShareRow(text: positionsCSV, label: "Condividi")
                    Spacer()
                }
            }

            LabBox(title: "Backup JSON", icon: "curlybraces") {
                Text(String(json.prefix(400)) + (json.count > 400 ? "…" : ""))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 8) {
                    LabSmallButton(title: "Copia JSON", icon: "doc.on.doc") { LabClipboard.copy(json) }
                    LabShareRow(text: json, label: "Condividi backup")
                    Spacer()
                }
            }
            InlineBanner(kind: .info, message: "I file contengono i tuoi dati: condividili solo con chi ti fidi.")
        }
    }
}

// MARK: 89 · Importa dati Lab

struct LabImportView: View {
    @State private var payload = ""
    @State private var message: String?
    @State private var imported = 0

    var body: some View {
        LabScreen(title: "Importa dati Lab", subtitle: "Incolla un oggetto JSON { \"chiave\": \"valore\" } per ripristinare le impostazioni.") {
            LabBox(title: "JSON", icon: "square.and.arrow.down.fill") {
                TextEditor(text: $payload)
                    .font(.system(size: 11, design: .monospaced))
                    .frame(height: 180)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Palette.cardAlt.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Palette.text)
                LabButton(title: "Importa", icon: "arrow.down.circle.fill", enabled: payload.contains("{")) {
                    importPayload()
                }
                if let message {
                    InlineBanner(kind: imported > 0 ? .success : .error, message: message)
                }
            }

            LabBox(title: "Formato di esempio", icon: "info.circle.fill") {
                Text("{\n  \"studioHolder\": \"Luca\",\n  \"badgeTag\": \"OWNER\"\n}")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LabNote(text: "Le chiavi vengono salvate con il prefisso interno del laboratorio. Usa solo dati che riconosci.")
            }
        }
    }

    private func importPayload() {
        guard let data = payload.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            message = "JSON non valido: serve un oggetto con valori testuali."
            imported = 0
            return
        }
        var count = 0
        for (key, value) in object {
            switch value {
            case let text as String:
                Lab.setText(text, key)
                count += 1
            case let number as NSNumber:
                Lab.setNumber(number.doubleValue, key)
                count += 1
            default:
                continue
            }
        }
        imported = count
        message = count > 0 ? "Importate \(count) chiavi." : "Nessun valore testuale o numerico trovato."
        if count > 0 { Haptics.success() }
    }
}

// MARK: 90 · Archivio documenti

struct LabDocumentsView: View {
    @State private var title = ""
    @State private var bodyText = ""
    @State private var documents: [String] = Lab.list("documents")
    @State private var expanded: Int?

    var body: some View {
        LabScreen(title: "Archivio documenti", subtitle: "Testi importanti salvati nell'app e condivisibili.") {
            LabBox(title: "Nuovo documento", icon: "folder.badge.plus") {
                LabField(title: "Titolo", text: $title, placeholder: "Contratto, nota…")
                LabField(title: "Testo", text: $bodyText, placeholder: "Contenuto del documento")
                LabButton(title: "Salva", icon: "checkmark", enabled: !title.isEmpty && !bodyText.isEmpty) {
                    let encoded = bodyText.replacingOccurrences(of: "|", with: "/")
                    documents.insert(title + "|" + encoded + "|" + LabDate.stamp(), at: 0)
                    Lab.setList(Array(documents.prefix(60)), "documents")
                    title = ""
                    bodyText = ""
                    Haptics.success()
                }
            }

            LabBox(title: "Documenti · \(documents.count)", icon: "doc.text.fill") {
                if documents.isEmpty { LabEmpty(text: "Nessun documento archiviato.") }
                ForEach(Array(documents.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            LabSmallButton(title: "", icon: expanded == pair.offset ? "chevron.up" : "chevron.down", tint: Palette.textSecondary) {
                                expanded = expanded == pair.offset ? nil : pair.offset
                            }
                        }
                        Text(parts.count > 2 ? parts[2] : "")
                            .font(.system(size: 9))
                            .foregroundStyle(Palette.textTertiary)
                        if expanded == pair.offset {
                            Text(parts.count > 1 ? parts[1] : "")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            HStack(spacing: 8) {
                                LabSmallButton(title: "Copia", icon: "doc.on.doc") {
                                    LabClipboard.copy(parts.count > 1 ? parts[1] : "")
                                }
                                LabShareRow(text: parts.count > 1 ? parts[1] : "")
                                Spacer()
                            }
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < documents.count - 1 { LabDivider() }
                }
            }
        }
    }
}
