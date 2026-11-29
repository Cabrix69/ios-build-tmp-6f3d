import SwiftUI

// MARK: - Batch 4 · Portafoglio e analisi (10 funzioni)

struct LabBatch4Section: View {
    var body: some View {
        LabGroup(title: "4 · Portafoglio e analisi") {
            LabLink(icon: "scale.3d", title: "Ribilanciamento", subtitle: "Quanto comprare o vendere per ogni asset") { LabRebalanceView() }
            LabDivider()
            LabLink(icon: "calendar.badge.plus", title: "Piano di accumulo", subtitle: "DCA programmato con esecuzione") { LabDCAView() }
            LabDivider()
            LabLink(icon: "chart.xyaxis.line", title: "Simulazione Monte Carlo", subtitle: "Scenari a 1, 3 e 5 anni") { LabMonteCarloView() }
            LabDivider()
            LabLink(icon: "doc.text.fill", title: "Report fiscale", subtitle: "Plusvalenze realizzate e imposta") { LabTaxReportView() }
            LabDivider()
            LabLink(icon: "chart.pie.fill", title: "Attribuzione performance", subtitle: "Chi ha prodotto il guadagno") { LabAttributionView() }
            LabDivider()
            LabLink(icon: "waveform.path.ecg", title: "Punteggio di rischio", subtitle: "Volatilità, concentrazione, liquidità") { LabRiskScoreView() }
            LabDivider()
            LabLink(icon: "circles.hexagonpath", title: "Correlazione asset", subtitle: "Quanto si muovono insieme") { LabCorrelationView() }
            LabDivider()
            LabLink(icon: "eye.fill", title: "Whale watch", subtitle: "Pagamenti sopra la soglia") { LabWhaleWatchView() }
            LabDivider()
            LabLink(icon: "target", title: "Obiettivi watchlist", subtitle: "Prezzi target sui mercati seguiti") { LabWatchTargetsView() }
            LabDivider()
            LabLink(icon: "square.stack.3d.up.fill", title: "Profili di portafoglio", subtitle: "Fotografie nel tempo a confronto") { LabProfilesView() }
        }
    }
}

// MARK: 31 · Ribilanciamento

struct LabRebalanceView: View {
    @EnvironmentObject private var store: AppStore
    @State private var weights: [String: Double] = [:]

    private var assets: [Position] { Array(store.sortedPositions.prefix(6)) }
    private var total: Double { store.portfolioValue }

    private var targets: [String: Double] {
        let raw = assets.map { asset in (asset.coinID, weights[asset.coinID] ?? 0) }
        let sum = raw.reduce(0) { $0 + $1.1 }
        guard sum > 0 else { return [:] }
        var result: [String: Double] = [:]
        for pair in raw { result[pair.0] = pair.1 / sum }
        return result
    }

    var body: some View {
        LabScreen(title: "Ribilanciamento", subtitle: "Imposta i pesi desiderati: l'app calcola gli spostamenti in denaro.") {
            if assets.isEmpty {
                InlineBanner(kind: .info, message: "Aggiungi almeno un asset al portafoglio per usare il ribilanciamento.")
            }

            LabBox(title: "Pesi target", icon: "scale.3d") {
                ForEach(assets) { asset in
                    HStack(spacing: 10) {
                        CoinBadge(symbol: asset.symbol, imageURL: asset.image, size: 26)
                        Text(asset.symbol)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Text(String(format: "%.0f%%", (targets[asset.coinID] ?? 0) * 100))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.accentBright)
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { weights[asset.coinID] ?? 0 },
                            set: { value in
                                weights[asset.coinID] = value
                                Lab.setNumber(value, "rebalance." + asset.coinID)
                            }
                        ),
                        in: 0...100,
                        step: 1
                    )
                    .tint(Palette.accent)
                }
                LabNote(text: "I pesi vengono normalizzati automaticamente: non devono sommare a 100.")
            }

            LabBox(title: "Movimenti", icon: "arrow.left.arrow.right") {
                if total <= 0 {
                    LabEmpty(text: "Il portafoglio non ha ancora un valore.")
                }
                ForEach(assets) { asset in
                    let current = store.value(of: asset) / max(total, 1)
                    let target = targets[asset.coinID] ?? 0
                    let deltaUSD = (target - current) * total
                    LabRow(
                        title: asset.symbol,
                        subtitle: String(format: "Ora %.1f%% → target %.1f%%", current * 100, target * 100),
                        trailing: (deltaUSD >= 0 ? "Compra " : "Vendi ") + Fmt.currency(abs(deltaUSD), code: "USD", decimals: 2),
                        tint: deltaUSD >= 0 ? Palette.positive : Palette.negative
                    )
                }
            }

            LabBox(title: "Riepilogo", icon: "sum") {
                let buys = assets.reduce(0.0) { sum, asset in
                    let delta = (targets[asset.coinID] ?? 0) * total - store.value(of: asset)
                    return sum + max(0, delta)
                }
                LabStatRow {
                    LabStat(label: "Da comprare", value: Fmt.currency(buys, code: "USD", decimals: 2), tint: Palette.positive)
                    LabStat(label: "Valore totale", value: Fmt.currency(total, code: "USD", decimals: 2))
                }
            }
        }
        .onAppear {
            for asset in assets where weights[asset.coinID] == nil {
                weights[asset.coinID] = Lab.number("rebalance." + asset.coinID)
            }
        }
    }
}

// MARK: 32 · Piano di accumulo

struct LabDCAView: View {
    @EnvironmentObject private var store: AppStore
    @State private var symbol = "BTC"
    @State private var amount: Double = 50
    @State private var frequency = "Settimanale"
    @State private var plans: [String] = Lab.list("dcaPlans")
    @State private var message: String?

    private let frequencies = ["Giornaliero", "Settimanale", "Mensile"]

    private func coin(for symbol: String) -> Coin? {
        let clean = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if let found = store.coins.first(where: { $0.symbolUpper == clean }) { return found }
        if let position = store.positions.first(where: { $0.symbol.uppercased() == clean }) {
            return Coin.placeholder(id: position.coinID, symbol: position.symbol, name: position.name, price: position.lastPrice)
        }
        return nil
    }

    var body: some View {
        LabScreen(title: "Piano di accumulo", subtitle: "Accantona una cifra fissa a intervalli regolari: l'app registra ogni acquisto.") {
            LabBox(title: "Nuovo piano", icon: "calendar.badge.plus") {
                LabField(title: "Asset", text: $symbol, placeholder: "BTC")
                LabNumberField(title: "Importo per acquisto", value: $amount)
                Picker("Frequenza", selection: $frequency) {
                    ForEach(frequencies, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                LabButton(title: "Crea piano", icon: "plus", enabled: amount > 0 && !symbol.isEmpty) {
                    plans.insert(symbol.uppercased() + "|" + String(format: "%.2f", amount) + "|" + frequency, at: 0)
                    Lab.setList(plans, "dcaPlans")
                    message = "Piano creato per " + symbol.uppercased() + "."
                }
            }

            LabBox(title: "Piani attivi · \(plans.count)", icon: "repeat") {
                if plans.isEmpty { LabEmpty(text: "Nessun piano di accumulo.") }
                ForEach(Array(plans.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text((parts.count > 2 ? parts[2] : "") + " · " + (parts.count > 1 ? Fmt.currency(Double(parts[1]) ?? 0, code: "USD", decimals: 2) : ""))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        LabSmallButton(title: "Esegui", icon: "play.fill", tint: Palette.positive) {
                            execute(parts: parts)
                        }
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = plans
                            copy.remove(at: pair.offset)
                            plans = copy
                            Lab.setList(copy, "dcaPlans")
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < plans.count - 1 { LabDivider() }
                }
            }

            if let message {
                InlineBanner(kind: .success, message: message)
            }
            LabNoteBlock()
        }
    }

    private func execute(parts: [String]) {
        guard parts.count > 1, let target = coin(for: parts[0]), let value = Double(parts[1]) else {
            message = "Asset non disponibile: aggiungilo prima al portafoglio."
            return
        }
        let price = target.currentPrice > 0 ? target.currentPrice : max(target.currentPrice, 1)
        let quantity = value / price
        store.addPosition(coin: target, amount: quantity, costBasis: value, date: Date(), note: "Piano di accumulo")
        message = "Acquistati " + Fmt.amount(quantity, decimals: quantity < 1 ? 8 : 4) + " " + target.symbolUpper + " per " + Fmt.currency(value, code: "USD", decimals: 2) + "."
        Haptics.success()
    }
}

private struct LabNoteBlock: View {
    var body: some View {
        InlineBanner(kind: .info, message: "Gli acquisti vengono registrati nel portafoglio: il prezzo usato è quello di mercato disponibile nella cache locale.")
    }
}

// MARK: 33 · Monte Carlo

struct LabMonteCarloView: View {
    @EnvironmentObject private var store: AppStore
    @State private var years: Double = 3
    @State private var volatility: Double = 45
    @State private var contribution: Double = 100
    @State private var result: (Double, Double, Double)?

    private func simulate() -> (Double, Double, Double) {
        var random = LabRandom(seed: LabGen.stableSeed(store.profile.username + String(years)))
        let start = max(store.portfolioValue, 100)
        let monthlyRate = max(store.projectionRatePercent, 0) / 100 / 12
        let sigma = max(volatility, 1) / 100 / sqrt(12.0)
        let months = Int(years * 12)
        var finals: [Double] = []
        for _ in 0..<200 {
            var value = start
            for _ in 0..<months {
                let shock = random.gaussian() * sigma
                value = value * (1 + monthlyRate + shock) + contribution
                if value < 0 { value = 0 }
            }
            finals.append(value)
        }
        finals.sort()
        let low = finals[max(0, finals.count / 10)]
        let mid = finals[finals.count / 2]
        let high = finals[min(finals.count - 1, finals.count * 9 / 10)]
        return (low, mid, high)
    }

    var body: some View {
        LabScreen(title: "Simulazione Monte Carlo", subtitle: "200 scenari casuali sul tuo portafoglio attuale, senza rete.") {
            LabBox(title: "Parametri", icon: "slider.horizontal.3") {
                HStack {
                    Text("Orizzonte")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $years, in: 1...10, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(years)) anni")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 54)
                }
                HStack {
                    Text("Volatilità")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $volatility, in: 10...100, step: 5)
                        .tint(Palette.accent)
                    Text("\(Int(volatility))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 46)
                }
                LabNumberField(title: "Versamento mensile", value: $contribution)
                LabButton(title: "Simula", icon: "chart.xyaxis.line") {
                    result = simulate()
                    Haptics.tap()
                }
            }

            if let result {
                LabBox(title: "Risultato", icon: "percent") {
                    LabStatRow {
                        LabStat(label: "Sfortunato (10%)", value: Fmt.currency(result.0, code: "USD", decimals: 0), tint: Palette.negative)
                        LabStat(label: "Mediano", value: Fmt.currency(result.1, code: "USD", decimals: 0), tint: Palette.accentBright)
                        LabStat(label: "Fortunato (90%)", value: Fmt.currency(result.2, code: "USD", decimals: 0), tint: Palette.positive)
                    }
                    InlineBanner(kind: .info, message: "Partendo da " + Fmt.fiat(store.portfolioValue) + " e versando " + Fmt.fiat(contribution) + " al mese per \(Int(years)) anni.")
                }
            }

            LabBox(title: "Ipotesi", icon: "info.circle.fill") {
                LabRow(title: "Capitale iniziale", trailing: Fmt.fiat(store.portfolioValue))
                LabDivider()
                LabRow(title: "Rendimento annuo", trailing: String(format: "%.1f%%", store.projectionRatePercent))
                LabDivider()
                LabRow(title: "Versamenti", trailing: Fmt.fiat(contribution) + " / mese")
                LabDivider()
                LabRow(title: "Scenari", trailing: "200")
            }
        }
    }
}

private struct LabRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 88172645463325252 : seed
    }

    mutating func uniform() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000.0
    }

    mutating func gaussian() -> Double {
        let sum = (0..<6).reduce(0.0) { value, _ in value + uniform() }
        return sum - 3
    }
}

// MARK: 34 · Report fiscale

struct LabTaxReportView: View {
    @EnvironmentObject private var store: AppStore
    @State private var taxRate: Double = Lab.number("taxRate") == 0 ? 26 : Lab.number("taxRate")

    private var totalGain: Double { store.realizedGains.reduce(0) { $0 + $1.gainUSD } }
    private var taxable: Double { max(0, totalGain) }
    private var tax: Double { taxable * taxRate / 100 }

    private var csv: String {
        var lines = ["data,asset,quantita,ricavato,costo,guadagno,metodo"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        for gain in store.realizedGains {
            lines.append([
                formatter.string(from: gain.date),
                gain.symbol,
                String(format: "%.8f", gain.amount),
                String(format: "%.2f", gain.proceedsUSD),
                String(format: "%.2f", gain.costUSD),
                String(format: "%.2f", gain.gainUSD),
                gain.method
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Report fiscale", subtitle: "Plusvalenze e minusvalenze realizzate, con imposta stimata.") {
            LabBox(title: "Imposta", icon: "percent") {
                HStack {
                    Text("Aliquota")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $taxRate, in: 0...45, step: 1)
                        .tint(Palette.accent)
                        .onChange(of: taxRate) { _, value in
                            Lab.setNumber(value, "taxRate")
                        }
                    Text("\(Int(taxRate))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 42)
                }
                LabStatRow {
                    LabStat(label: "Risultato", value: Fmt.currency(totalGain, code: "USD", decimals: 2), tint: totalGain >= 0 ? Palette.positive : Palette.negative)
                    LabStat(label: "Imponibile", value: Fmt.currency(taxable, code: "USD", decimals: 2))
                    LabStat(label: "Imposta", value: Fmt.currency(tax, code: "USD", decimals: 2), tint: Palette.negative)
                }
            }

            LabBox(title: "Movimenti chiusi · \(store.realizedGains.count)", icon: "doc.text.fill") {
                if store.realizedGains.isEmpty {
                    LabEmpty(text: "Nessuna vendita registrata. Il report si compila dalle chiusure.")
                }
                ForEach(Array(store.realizedGains.prefix(20))) { gain in
                    LabRow(
                        title: gain.symbol,
                        subtitle: LabDate.long(gain.date) + " · " + gain.method,
                        trailing: Fmt.currency(gain.gainUSD, code: "USD", decimals: 2),
                        tint: gain.gainUSD >= 0 ? Palette.positive : Palette.negative
                    )
                }
            }

            if !store.realizedGains.isEmpty {
                LabShareRow(text: csv, label: "Esporta CSV")
                LabNote(text: "CSV con data, asset, quantità, ricavato, costo, guadagno e metodo di costo.")
            }
            InlineBanner(kind: .info, message: "Stima locale, non sostituisce un consulente fiscale.")
        }
    }
}

// MARK: 35 · Attribuzione

struct LabAttributionView: View {
    @EnvironmentObject private var store: AppStore

    private var rows: [(String, Double, Double)] {
        return store.positions.map { position in
            let profit = store.value(of: position) - position.costBasis
            return (position.symbol, profit, position.costBasis)
        }.sorted { abs($0.1) > abs($1.1) }
    }

    private var totalProfit: Double {
        return rows.reduce(0) { $0 + $1.1 }
    }

    private var maxAbs: Double {
        return max(rows.map { abs($0.1) }.max() ?? 1, 1)
    }

    var body: some View {
        LabScreen(title: "Attribuzione performance", subtitle: "Chi ha davvero prodotto il guadagno o la perdita del portafoglio.") {
            LabBox(title: "Totale", icon: "chart.pie.fill") {
                LabStatRow {
                    LabStat(label: "P&L", value: Fmt.currency(totalProfit, code: "USD", decimals: 2), tint: totalProfit >= 0 ? Palette.positive : Palette.negative)
                    LabStat(label: "Costo carico", value: Fmt.currency(store.costBasis, code: "USD", decimals: 2))
                    LabStat(label: "Asset", value: "\(rows.count)")
                }
            }

            LabBox(title: "Contributo per asset", icon: "chart.bar.fill") {
                if rows.isEmpty { LabEmpty(text: "Nessuna posizione aperta.") }
                ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(pair.element.0)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(pair.element.1, code: "USD", decimals: 2))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(pair.element.1 >= 0 ? Palette.positive : Palette.negative)
                            Text(String(format: "%.1f%%", totalProfit != 0 ? pair.element.1 / abs(totalProfit) * 100 : 0))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                                .frame(width: 48, alignment: .trailing)
                        }
                        LabBar(ratio: abs(pair.element.1) / maxAbs, tint: pair.element.1 >= 0 ? Palette.positive : Palette.negative, height: 5)
                    }
                    .padding(.vertical, 5)
                }
            }

            LabBox(title: "Lettura", icon: "text.magnifyingglass") {
                if let best = rows.max(by: { $0.1 < $1.1 }), let worst = rows.min(by: { $0.1 < $1.1 }) {
                    LabRow(title: "Migliore", subtitle: best.0, trailing: Fmt.currency(best.1, code: "USD", decimals: 2), tint: Palette.positive)
                    LabDivider()
                    LabRow(title: "Peggiore", subtitle: worst.0, trailing: Fmt.currency(worst.1, code: "USD", decimals: 2), tint: Palette.negative)
                }
            }
        }
    }
}

// MARK: 36 · Punteggio di rischio

struct LabRiskScoreView: View {
    @EnvironmentObject private var store: AppStore

    private func volatility(_ position: Position) -> Double {
        let values = store.coins.first(where: { $0.id == position.coinID })?.sparklineValues ?? []
        guard values.count > 2 else { return 0.5 }
        var returns: [Double] = []
        for index in 1..<values.count {
            let previous = values[index - 1]
            guard previous > 0 else { continue }
            returns.append((values[index] - previous) / previous)
        }
        guard !returns.isEmpty else { return 0.5 }
        let mean = returns.reduce(0, +) / Double(returns.count)
        let variance = returns.reduce(0) { $0 + pow($1 - mean, 2) } / Double(returns.count)
        return sqrt(variance) * 100
    }

    private var concentration: Double {
        let total = max(store.portfolioValue, 1)
        let largest = store.positions.map { store.value(of: $0) }.max() ?? 0
        return largest / total
    }

    private var liquidityRatio: Double {
        let total = max(store.totalValue, 1)
        return store.cashBalance / total
    }

    private var score: Int {
        let volatilityPenalty = min(45, store.positions.map { volatility($0) }.max() ?? 0 * 1.2)
        let concentrationPenalty = concentration * 40
        let liquidityBonus = min(20, liquidityRatio * 60)
        return Int(max(0, min(100, 100 - volatilityPenalty - concentrationPenalty + liquidityBonus)))
    }

    var body: some View {
        LabScreen(title: "Punteggio di rischio", subtitle: "Una lettura sintetica costruita su volatilità reale e concentrazione.") {
            LabBox(title: "Punteggio", icon: "waveform.path.ecg") {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(score)")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundStyle(score >= 70 ? Palette.positive : (score >= 40 ? Color(hex: 0xFFB020) : Palette.negative))
                    Text("/ 100")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    LabTag(text: score >= 70 ? "EQUILIBRATO" : (score >= 40 ? "MEDIO" : "AGGRESSIVO"), color: score >= 70 ? Palette.positive : (score >= 40 ? Color(hex: 0xFFB020) : Palette.negative))
                }
                LabBar(ratio: Double(score) / 100, tint: score >= 70 ? Palette.positive : Color(hex: 0xFFB020), height: 8)
            }

            LabBox(title: "Componenti", icon: "list.bullet.rectangle") {
                LabRow(title: "Concentrazione massima", subtitle: "Quota del singolo asset più grande", trailing: String(format: "%.1f%%", concentration * 100))
                LabDivider()
                LabRow(title: "Liquidità", subtitle: "Quota disponibile subito", trailing: String(format: "%.1f%%", liquidityRatio * 100))
                LabDivider()
                LabRow(title: "Volatilità media", subtitle: "Deviazione dei rendimenti giornalieri", trailing: String(format: "%.2f%%", store.positions.map { volatility($0) }.reduce(0, +) / Double(max(store.positions.count, 1))))
            }

            LabBox(title: "Per asset", icon: "square.stack.3d.up.fill") {
                if store.positions.isEmpty { LabEmpty(text: "Nessuna posizione.") }
                ForEach(store.sortedPositions.prefix(8)) { position in
                    LabRow(
                        title: position.symbol,
                        subtitle: "Volatilità " + String(format: "%.2f%%", volatility(position)),
                        trailing: String(format: "%.1f%% del totale", store.value(of: position) / max(store.portfolioValue, 1) * 100)
                    )
                }
            }
        }
    }
}

// MARK: 37 · Correlazione

struct LabCorrelationView: View {
    @EnvironmentObject private var store: AppStore

    private var assets: [Position] { Array(store.sortedPositions.prefix(3)) }

    private func series(_ position: Position) -> [Double] {
        return store.coins.first(where: { $0.id == position.coinID })?.sparklineValues ?? []
    }

    private func correlation(_ a: [Double], _ b: [Double]) -> Double {
        let count = min(a.count, b.count)
        guard count > 2 else { return 0 }
        let x = Array(a.suffix(count))
        let y = Array(b.suffix(count))
        let meanX = x.reduce(0, +) / Double(count)
        let meanY = y.reduce(0, +) / Double(count)
        var numerator = 0.0
        var denominatorX = 0.0
        var denominatorY = 0.0
        for index in 0..<count {
            numerator += (x[index] - meanX) * (y[index] - meanY)
            denominatorX += pow(x[index] - meanX, 2)
            denominatorY += pow(y[index] - meanY, 2)
        }
        let denominator = sqrt(denominatorX * denominatorY)
        return denominator > 0 ? numerator / denominator : 0
    }

    var body: some View {
        LabScreen(title: "Correlazione asset", subtitle: "Valori vicini a 1 significano che si muovono insieme.") {
            if assets.count < 2 {
                InlineBanner(kind: .info, message: "Servono almeno due asset con storico prezzi per calcolare la correlazione.")
            }

            LabBox(title: "Matrice", icon: "circles.hexagonpath") {
                ForEach(Array(assets.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element.symbol)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .frame(width: 52, alignment: .leading)
                        ForEach(Array(assets.enumerated()), id: \.offset) { inner in
                            let value = pair.offset == inner.offset ? 1 : correlation(series(pair.element), series(inner.element))
                            Text(String(format: "%.2f", value))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(value >= 0 ? Palette.accent.opacity(0.2 + 0.6 * abs(value)) : Palette.negative.opacity(0.2 + 0.6 * abs(value)), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
            }

            LabBox(title: "Interpretazione", icon: "text.magnifyingglass") {
                if assets.count >= 2 {
                    let value = correlation(series(assets[0]), series(assets[1]))
                    LabRow(
                        title: assets[0].symbol + " e " + assets[1].symbol,
                        subtitle: value > 0.7 ? "Molto correlate: diversificano poco" : (value < 0.2 ? "Poco correlate: buona diversificazione" : "Correlazione moderata"),
                        trailing: String(format: "%.2f", value)
                    )
                }
                LabNote(text: "La correlazione usa la sparkline a 7 giorni già presente nella cache dei prezzi.")
            }
        }
    }
}

// MARK: 38 · Whale watch

struct LabWhaleWatchView: View {
    @EnvironmentObject private var store: AppStore
    @State private var threshold: Double = Lab.number("whaleThreshold") == 0 ? 100 : Lab.number("whaleThreshold")

    private var big: [PaymentRecord] {
        return store.payments.filter { ($0.debitUSD ?? store.usdValue(of: $0.amount, in: $0.currency)) >= threshold }
    }

    var body: some View {
        LabScreen(title: "Whale watch", subtitle: "Evidenzia i pagamenti grandi: utile per controllare i movimenti insoliti.") {
            LabBox(title: "Soglia", icon: "eye.fill") {
                HStack {
                    Text("Mostra oltre")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $threshold, in: 10...2000, step: 10)
                        .tint(Palette.accent)
                        .onChange(of: threshold) { _, value in
                            Lab.setNumber(value, "whaleThreshold")
                        }
                    Text(Fmt.currency(threshold, code: "USD", decimals: 0))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 66)
                }
                LabStatRow {
                    LabStat(label: "Movimenti", value: "\(big.count)")
                    LabStat(label: "Totale", value: Fmt.currency(big.reduce(0) { $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency)) }, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Media", value: Fmt.currency(big.isEmpty ? 0 : big.reduce(0) { $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency)) } / Double(big.count), code: "USD", decimals: 2))
                }
            }

            LabBox(title: "Pagamenti sopra soglia", icon: "list.bullet") {
                if big.isEmpty { LabEmpty(text: "Nessun pagamento sopra la soglia scelta.") }
                ForEach(big) { payment in
                    LabRow(
                        title: payment.merchant ?? payment.symbol,
                        subtitle: LabDate.long(payment.date) + " · " + PaymentCategory.from(payment.category).label,
                        trailing: payment.formatted,
                        tint: Palette.text
                    )
                }
            }
        }
    }
}

// MARK: 39 · Obiettivi watchlist

struct LabWatchTargetsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var symbol = ""
    @State private var target: Double = 100
    @State private var items: [String] = Lab.list("watchTargets")

    private func price(for symbol: String) -> Double? {
        return store.coins.first(where: { $0.symbolUpper == symbol.uppercased() })?.currentPrice
    }

    var body: some View {
        LabScreen(title: "Obiettivi watchlist", subtitle: "Imposta un prezzo target e controlla la distanza dal mercato.") {
            LabBox(title: "Nuovo obiettivo", icon: "target") {
                LabField(title: "Simbolo", text: $symbol, placeholder: "ETH")
                LabNumberField(title: "Prezzo target", value: $target)
                LabButton(title: "Aggiungi obiettivo", icon: "plus", enabled: !symbol.isEmpty && target > 0) {
                    let entry = symbol.uppercased() + "|" + String(format: "%.4f", target)
                    if !items.contains(where: { $0.hasPrefix(symbol.uppercased() + "|") }) {
                        items.insert(entry, at: 0)
                        Lab.setList(items, "watchTargets")
                    }
                    symbol = ""
                }
            }

            LabBox(title: "Obiettivi · \(items.count)", icon: "list.star") {
                if items.isEmpty { LabEmpty(text: "Nessun obiettivo impostato.") }
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    let targetValue = parts.count > 1 ? (Double(parts[1]) ?? 0) : 0
                    let live = parts.count > 0 ? price(for: parts[0]) : nil
                    let progress = (live != nil && targetValue > 0) ? min(1, (live ?? 0) / targetValue) : 0
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(live == nil ? "Prezzo non disponibile" : Fmt.price(live ?? 0) + " → " + Fmt.price(targetValue))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textSecondary)
                            LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                                var copy = items
                                copy.remove(at: pair.offset)
                                items = copy
                                Lab.setList(copy, "watchTargets")
                            }
                        }
                        LabBar(ratio: progress, tint: progress >= 1 ? Palette.positive : Palette.accent, height: 5)
                        Text(progress >= 1 ? "Obiettivo raggiunto" : String(format: "%.0f%% del target", progress * 100))
                            .font(.system(size: 9))
                            .foregroundStyle(progress >= 1 ? Palette.positive : Palette.textTertiary)
                    }
                    .padding(.vertical, 7)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 40 · Profili di portafoglio

struct LabProfilesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var name = ""
    @State private var items: [String] = Lab.list("portfolioProfiles")

    private var currentLine: String {
        return Fmt.currency(store.totalValue, code: "USD", decimals: 2)
    }

    var body: some View {
        LabScreen(title: "Profili di portafoglio", subtitle: "Salva una fotografia dei valori e confrontala con oggi.") {
            LabBox(title: "Nuova fotografia", icon: "camera.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Prima di dicembre")
                LabRow(title: "Valore attuale", trailing: currentLine)
                LabDivider()
                LabRow(title: "Liquidità", trailing: Fmt.fiat(store.cashBalance))
                LabButton(title: "Salva profilo", icon: "square.stack.3d.up.fill", enabled: !name.isEmpty) {
                    let entry = [name, String(format: "%.2f", store.totalValue), String(format: "%.2f", store.cashBalance), LabDate.stamp()].joined(separator: "|")
                    items.insert(entry, at: 0)
                    Lab.setList(items, "portfolioProfiles")
                    name = ""
                    Haptics.success()
                }
            }

            LabBox(title: "Profili · \(items.count)", icon: "clock.arrow.circlepath") {
                if items.isEmpty { LabEmpty(text: "Nessun profilo salvato.") }
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    let value = parts.count > 1 ? (Double(parts[1]) ?? 0) : 0
                    let delta = store.totalValue - value
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text((parts.count > 3 ? parts[3] : "") + " · " + Fmt.currency(value, code: "USD", decimals: 2))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text((delta >= 0 ? "+" : "") + Fmt.currency(delta, code: "USD", decimals: 2))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(delta >= 0 ? Palette.positive : Palette.negative)
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = items
                            copy.remove(at: pair.offset)
                            items = copy
                            Lab.setList(copy, "portfolioProfiles")
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
            InlineBanner(kind: .info, message: "I profili salvano solo i valori di riferimento: non modificano il portafoglio.")
        }
    }
}
