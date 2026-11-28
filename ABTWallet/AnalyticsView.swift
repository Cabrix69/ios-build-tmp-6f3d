import SwiftUI
import Charts
import UIKit

struct AllocationSlice: Identifiable {
    let id: String
    let value: Double
}

struct HistoryPoint: Identifiable {
    let id = UUID()
    let index: Int
    let series: String
    let change: Double
}

struct AnalyticsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var compareBTC = true
    @State private var btcSeries: [Double] = []
    @State private var showGoalEditor = false
    @State private var goalText = ""
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showHealth = false

    private var allocation: [AllocationSlice] {
        var map: [String: Double] = [:]
        for position in store.positions {
            map[position.symbol, default: 0] += store.value(of: position)
        }
        return map.map { AllocationSlice(id: $0.key, value: $0.value) }
            .sorted { $0.value > $1.value }
    }

    private var totalAllocated: Double {
        allocation.reduce(0) { $0 + $1.value }
    }

    private var topShare: Double {
        guard totalAllocated > 0, let first = allocation.first else { return 0 }
        return first.value / totalAllocated * 100
    }

    private var historyValues: [Double] {
        store.history.map { $0.valueUSD }
    }

    private var btcDaily: [Double] {
        guard btcSeries.count > 2 else { return [] }
        let target = min(30, btcSeries.count)
        let step = max(1, btcSeries.count / target)
        var sampled: [Double] = []
        var index = 0
        while index < btcSeries.count {
            sampled.append(btcSeries[index])
            index += step
        }
        return Array(sampled.suffix(30))
    }

    private var historyPoints: [HistoryPoint] {
        let values = historyValues
        let source = compareBTC ? Array(values.suffix(30)) : values
        guard source.count > 1, let base = source.first, base > 0 else { return [] }
        var points = source.enumerated().map {
            HistoryPoint(index: $0.offset, series: "Portafoglio", change: ($0.element / base - 1) * 100)
        }
        if compareBTC {
            let btc = btcDaily
            if btc.count > 1, let btcBase = btc.first, btcBase > 0 {
                points.append(contentsOf: btc.enumerated().map {
                    HistoryPoint(index: $0.offset, series: "Bitcoin", change: ($0.element / btcBase - 1) * 100)
                })
            }
        }
        return points
    }

    private var maxDrawdown: Double {
        var peak = 0.0
        var worst = 0.0
        for snapshot in store.history {
            peak = max(peak, snapshot.valueUSD)
            if peak > 0 {
                worst = min(worst, (snapshot.valueUSD - peak) / peak * 100)
            }
        }
        return worst
    }

    private var averageHoldingDays: Double {
        let total = store.portfolioValue
        guard total > 0 else { return 0 }
        let weighted = store.positions.reduce(0.0) { result, position in
            let days = max(0, Date().timeIntervalSince(position.date) / 86_400)
            return result + store.value(of: position) * days
        }
        return weighted / total
    }

    private var best: Position? {
        return store.positions.filter { $0.costBasis > 0 }.max { $0.profitPercent < $1.profitPercent }
    }

    private var worst: Position? {
        return store.positions.filter { $0.costBasis > 0 }.min { $0.profitPercent < $1.profitPercent }
    }

    var body: some View {
        SheetShell(title: "Analisi", subtitle: "Allocazione, storico e metriche") {
            ScrollView {
                VStack(spacing: 14) {
                    goalCard
                    Button {
                        renderShareCard()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Condividi card portafoglio")
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())
                    Button {
                        showHealth = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "shield.lefthalf.filled")
                            Text("Salute del portafoglio")
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())
                    if allocation.isEmpty {
                        emptyAllocation
                    } else {
                        allocationCard
                        if topShare >= 50 {
                            InlineBanner(
                                kind: .info,
                                message: "Concentrazione alta: \(allocation.first?.id ?? "") è il \(String(format: "%.1f", topShare))% del portafoglio. Valuta se diversificare."
                            )
                        }
                    }
                    historyCard
                    metricsCard
                    if !store.realizedGains.isEmpty {
                        realizedCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .task {
            await loadBTC()
        }
        .sheet(isPresented: $showShare) {
            if let url = shareURL {
                ShareSheet(items: [url]).ignoresSafeArea()
            }
        }
        .sheet(isPresented: $showHealth) {
            WalletHealthView().environmentObject(store)
        }
    }

    private func renderShareCard() {
        let view = PortfolioShareCard(
            username: store.profile.username.isEmpty ? "ABT Wallet" : "@" + store.profile.username,
            total: Fmt.fiat(store.portfolioValue),
            change: (store.profit >= 0 ? "+" : "") + Fmt.fiat(store.profit) + " · " + Fmt.percent(store.profitPercent),
            positive: store.profit >= 0,
            date: DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .none)
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        guard let image = renderer.uiImage, let data = image.pngData() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ABTWallet-card.png")
        do {
            try data.write(to: url, options: .atomic)
            shareURL = url
            showShare = true
        } catch {
            shareURL = nil
        }
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Obiettivo di portafoglio")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Button(store.goalUSD > 0 ? "Modifica" : "Imposta") {
                    goalText = store.goalUSD > 0 ? String(format: "%.0f", store.goalUSD * store.displayRate) : ""
                    showGoalEditor = true
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
            }
            if store.goalUSD > 0 {
                ProgressView(value: min(1, store.portfolioValue / store.goalUSD))
                    .tint(Palette.accent)
                HStack {
                    Text(Fmt.fiat(store.portfolioValue) + " di " + Fmt.fiat(store.goalUSD))
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text(String(format: "%.0f%%", min(100, store.portfolioValue / store.goalUSD * 100)))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.text)
                }
            } else {
                Text("Imposta un obiettivo per vedere quanto manca.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .padding(14)
        .abtCard()
        .alert("Obiettivo di portafoglio", isPresented: $showGoalEditor) {
            TextField("Importo", text: $goalText)
                .keyboardType(.decimalPad)
            Button("Salva") {
                if let value = Double(goalText.replacingOccurrences(of: ",", with: ".")) {
                    store.setGoal(displayAmount: value)
                }
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Importo in \(Fmt.code.uppercased()).")
        }
    }

    private var emptyAllocation: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.pie")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
            Text("Aggiungi posizioni per vedere l'allocazione.")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .abtCard()
    }

    private var allocationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Allocazione per coin")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)
            Chart(Array(allocation.prefix(8))) { slice in
                SectorMark(
                    angle: .value("Valore", slice.value),
                    innerRadius: .ratio(0.58),
                    angularInset: 1.5
                )
                .cornerRadius(4)
                .foregroundStyle(by: .value("Coin", slice.id))
            }
            .frame(height: 190)
            .chartLegend(position: .bottom, spacing: 8)
            .chartBackground { _ in
                VStack(spacing: 2) {
                    Text(store.hideBalances ? "••••" : Fmt.fiat(totalAllocated))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text("totale")
                        .font(.system(size: 9))
                        .foregroundStyle(Palette.textTertiary)
                }
            }

            ForEach(allocation.prefix(8)) { slice in
                HStack {
                    Circle()
                        .fill(Palette.accent.opacity(0.85))
                        .frame(width: 7, height: 7)
                    Text(slice.id)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text(totalAllocated > 0 ? String(format: "%.1f%%", slice.value / totalAllocated * 100) : "—")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                }
            }
        }
        .padding(14)
        .abtCard()
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Storico del portafoglio")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Toggle("BTC", isOn: $compareBTC)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .labelsHidden()
                    .tint(Palette.accent)
                Text("BTC")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
            }

            if historyPoints.isEmpty {
                Text("Lo storico inizia quando registri la prima posizione: viene salvato un valore al giorno.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.vertical, 18)
            } else {
                Chart(historyPoints) { point in
                    LineMark(
                        x: .value("Giorno", point.index),
                        y: .value("Variazione", point.change)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(by: .value("Serie", point.series))
                    .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine().foregroundStyle(Palette.stroke.opacity(0.5))
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(String(format: "%+.0f%%", number))
                                    .font(.system(size: 9))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine().foregroundStyle(Palette.stroke.opacity(0.35))
                    }
                }
                .frame(height: 180)
                .chartLegend(position: .bottom, spacing: 8)
            }

            if !btcSeries.isEmpty {
                Text("Bitcoin: ultimi 30 giorni, variazione percentuale.")
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .padding(14)
        .abtCard()
    }

    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Metriche")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)

            metric("Miglior investimento", value: positionLabel(best))
            divider
            metric("Peggior investimento", value: positionLabel(worst))
            divider
            metric("Tempo medio di detenzione", value: String(format: "%.0f giorni", averageHoldingDays))
            divider
            metric("Drawdown massimo", value: store.history.count > 1 ? String(format: "%.1f%%", maxDrawdown) : "—")
            divider
            metric("P&L non realizzato", value: Fmt.fiat(store.profit))
            divider
            metric("P&L realizzato", value: Fmt.fiat(store.realizedProfit))
            divider
            metric("P&L totale", value: Fmt.fiat(store.profit + store.realizedProfit))
        }
        .padding(14)
        .abtCard()
    }

    private var realizedCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plusvalenze realizzate")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)
            ForEach(store.realizedGains.prefix(8)) { gain in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(gain.symbol + " · " + gain.method)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Text(Fmt.amount(gain.amount) + " · " + Fmt.dateGroup(gain.date))
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text((gain.gainUSD >= 0 ? "+" : "") + Fmt.fiat(gain.gainUSD))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(gain.gainUSD >= 0 ? Palette.positive : Palette.negative)
                            .monospacedDigit()
                        Text(Fmt.percent(gain.gainPercent))
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
                .padding(.vertical, 4)
                if gain.id != store.realizedGains.prefix(8).last?.id {
                    divider
                }
            }
        }
        .padding(14)
        .abtCard()
    }

    private func positionLabel(_ position: Position?) -> String {
        guard let position = position else { return "—" }
        return position.symbol + " " + Fmt.percent(position.profitPercent)
    }

    private func metric(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private func loadBTC() async {
        guard btcSeries.isEmpty else { return }
        if let values = try? await MarketService.shared.chart(coinID: "bitcoin", range: .month, currency: "usd") {
            btcSeries = values
        }
    }
}

struct PortfolioShareCard: View {
    let username: String
    let total: String
    let change: String
    let positive: Bool
    let date: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ABT Wallet")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                Spacer()
                Text("PORTFOLIO")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(2)
            }
            Spacer(minLength: 12)
            Text(total)
                .font(.system(size: 34, weight: .bold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(change)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(positive ? Color(hex: 0x35D07F) : Color(hex: 0xFF5E7A))
            Spacer(minLength: 12)
            HStack {
                Text(username)
                    .font(.system(size: 11, weight: .medium))
                Spacer()
                Text(date)
                    .font(.system(size: 9))
            }
            .foregroundStyle(.white.opacity(0.75))
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(width: 420, height: 260, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x1B5CFF), Color(hex: 0x0B2E7A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}
