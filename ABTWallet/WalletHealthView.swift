import SwiftUI
import Foundation

/// Salute del portafoglio: diversificazione, concentrazione, liquidità e suggerimenti.
struct WalletHealthView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private var allocation: [(symbol: String, value: Double)] {
        var map: [String: Double] = [:]
        for position in store.positions {
            map[position.symbol, default: 0] += store.value(of: position)
        }
        return map.map { (symbol: $0.key, value: $0.value) }.sorted { $0.value > $1.value }
    }

    private var investedValue: Double {
        allocation.reduce(0) { $0 + $1.value }
    }

    private var topShare: Double {
        guard investedValue > 0, let first = allocation.first else { return 0 }
        return first.value / investedValue
    }

    private var hhi: Double {
        guard investedValue > 0 else { return 1 }
        return allocation.reduce(0) { $0 + pow($1.value / investedValue, 2) }
    }

    /// 0 = tutto in un asset, 100 = massima diversificazione possibile con questi asset.
    private var diversification: Double {
        guard allocation.count > 1 else { return 0 }
        let normalized = (1 - hhi) / (1 - 1 / Double(allocation.count))
        return min(100, max(0, normalized * 100))
    }

    private var cashShare: Double {
        let total = store.portfolioValue
        guard total > 0 else { return 0 }
        return min(1, store.cashBalance / total)
    }

    private var score: Int {
        let diversificationPart = diversification * 0.55
        let cashPart = min(cashShare / 0.15, 1) * 20
        let concentrationPart = topShare <= 0.35
            ? 25
            : max(0, 1 - (topShare - 0.35) / 0.65) * 25
        return Int(min(100, max(0, diversificationPart + cashPart + concentrationPart)))
    }

    private var scoreColor: Color {
        score >= 75 ? Palette.positive : (score >= 50 ? Palette.accentBright : Palette.negative)
    }

    private var scoreLabel: String {
        score >= 75 ? "Equilibrato" : (score >= 50 ? "Da bilanciare" : "Fragile")
    }

    private var suggestions: [(icon: String, text: String, positive: Bool)] {
        var items: [(String, String, Bool)] = []
        if store.positions.isEmpty {
            items.append(("tray", "Aggiungi i primi asset per calcolare la salute del portafoglio.", false))
        } else {
            if allocation.count < 3 {
                items.append(("square.grid.2x2", "Hai \(allocation.count) asset: con almeno 3 riduci il rischio di una singola posizione.", false))
            }
            if topShare > 0.5 {
                items.append(("chart.pie", "\(allocation.first?.symbol ?? "Un asset") pesa il \(String(format: "%.0f", topShare * 100))% del portafoglio: valuta di ridurlo.", false))
            }
            if cashShare < 0.05 {
                items.append(("banknote", "Liquidità sotto il 5%: una piccola riserva copre le spese impreviste.", false))
            }
            if cashShare > 0.4 {
                items.append(("tray.full", "Oltre il 40% è liquidità ferma: potresti investirne una parte.", false))
            }
            if store.profitPercent < 0 {
                items.append(("arrow.down.right", "Sei sotto il costo di carico (\(Fmt.percent(store.profitPercent))): valuta il medio termine, non inseguire il recupero.", false))
            }
            if items.isEmpty {
                items.append(("checkmark.seal", "Buon equilibrio: diversificazione e liquidità sono nella norma.", true))
            }
        }
        return items.map { (icon: $0.0, text: $0.1, positive: $0.2) }
    }

    var body: some View {
        SheetShell(title: "Salute del portafoglio", subtitle: "Rischio, equilibrio e suggerimenti") {
            ScrollView {
                VStack(spacing: 16) {
                    scoreCard
                    diversificationCard
                    concentrationCard
                    liquidityCard
                    performanceCard
                    suggestionsCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
    }

    private var scoreCard: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle().stroke(Palette.stroke, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(score) / 100)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(score)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                    Text("/ 100")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .frame(width: 92, height: 92)

            VStack(alignment: .leading, spacing: 5) {
                Text(scoreLabel)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text("Calcolato da diversificazione, peso del primo asset e liquidità. Solo sul dispositivo.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .abtCard()
    }

    private var diversificationCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Diversificazione")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text("\(Int(diversification))%")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
            }
            ProgressView(value: diversification, total: 100)
                .tint(diversification >= 60 ? Palette.positive : Palette.accentBright)
            Text(allocation.isEmpty ? "Nessun asset nel portafoglio." : "\(allocation.count) asset · indice di concentrazione \(String(format: "%.2f", hhi))")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(16)
        .abtCard()
    }

    private var concentrationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CONCENTRAZIONE")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Palette.textTertiary)

            if allocation.isEmpty {
                Text("Aggiungi asset per vedere la distribuzione.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
            } else {
                ForEach(Array(allocation.prefix(4).enumerated()), id: \.offset) { _, item in
                    let share = investedValue > 0 ? item.value / investedValue : 0
                    VStack(spacing: 5) {
                        HStack {
                            Text(item.symbol)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(String(format: "%.1f%%", share * 100))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                                .monospacedDigit()
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Palette.stroke)
                                Capsule()
                                    .fill(share > 0.5 ? Palette.accentBright : Palette.accent)
                                    .frame(width: max(4, proxy.size.width * share))
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    private var liquidityCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Liquidità")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text(Fmt.fiat(store.cashBalance))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
            }
            ProgressView(value: min(1, cashShare), total: 1)
                .tint(Palette.accent)
            Text(String(format: "%.1f%% del portafoglio", cashShare * 100))
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(16)
        .abtCard()
    }

    private var performanceCard: some View {
        HStack(spacing: 14) {
            Image(systemName: store.profit >= 0 ? "arrow.up.right.circle.fill" : "arrow.down.right.circle.fill")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(store.profit >= 0 ? Palette.positive : Palette.negative)
            VStack(alignment: .leading, spacing: 3) {
                Text("Risultato non realizzato")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Text(Fmt.fiat(store.profit) + " · " + Fmt.percent(store.profitPercent))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(store.profit >= 0 ? Palette.positive : Palette.negative)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .abtCard()
    }

    private var suggestionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SUGGERIMENTI")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Palette.textTertiary)

            ForEach(Array(suggestions.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: item.icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(item.positive ? Palette.positive : Palette.accentBright)
                        .frame(width: 18)
                    Text(item.text)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }
}
