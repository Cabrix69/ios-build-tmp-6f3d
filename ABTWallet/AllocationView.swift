import SwiftUI

struct AllocationView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private var rows: [(position: Position, value: Double, actual: Double, target: Double)] {
        let total = store.portfolioValue
        return store.sortedPositions.prefix(8).map { position in
            let value = store.value(of: position)
            let actual = total > 0 ? value / total * 100 : 0
            let target = store.allocationTargets[position.coinID] ?? 0
            return (position, value, actual, target)
        }
    }

    private var totalTarget: Double {
        return rows.reduce(0) { $0 + $1.target }
    }

    private var suggestions: [String] {
        rows.compactMap { row in
            let diff = row.actual - row.target
            guard abs(diff) >= 3 else { return nil }
            let amount = store.portfolioValue * abs(diff) / 100
            if diff > 0 {
                return "\(row.position.symbol): sopra di \(String(format: "%.1f", diff))% · valuta \(Fmt.fiat(amount)) da spostare"
            }
            return "\(row.position.symbol): sotto di \(String(format: "%.1f", abs(diff)))% · servono \(Fmt.fiat(amount))"
        }
    }

    var body: some View {
        SheetShell(title: "Allocazione target", subtitle: "Ribilanciamento del portafoglio") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.positions.isEmpty {
                        EmptyStateView(
                            icon: "chart.pie",
                            title: "Nessuna posizione",
                            message: "Aggiungi delle posizioni per impostare l'allocazione desiderata."
                        )
                        .padding(.top, 30)
                    } else {
                        HStack {
                            Text("Totale target")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            Text("\(Int(totalTarget.rounded()))%")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(abs(totalTarget - 100) < 0.5 ? Palette.positive : Palette.negative)
                        }
                        .padding(14)
                        .abtCard()

                        VStack(spacing: 14) {
                            ForEach(rows, id: \.position.id) { row in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        CoinBadge(symbol: row.position.symbol, imageURL: row.position.image, size: 26)
                                        Text(row.position.symbol)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Spacer()
                                        Text("attuale \(String(format: "%.0f", row.actual))%")
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                        Text("target \(Int(row.target))%")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(Palette.accentBright)
                                    }
                                    Slider(
                                        value: Binding(
                                            get: { row.target },
                                            set: { store.setAllocationTarget(coinID: row.position.coinID, percent: $0.rounded()) }
                                        ),
                                        in: 0...100,
                                        step: 5
                                    )
                                    .tint(Palette.accent)
                                }
                            }
                        }
                        .padding(14)
                        .abtCard()

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Suggerimenti")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            if suggestions.isEmpty {
                                Text("Il portafoglio è allineato ai target impostati.")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.textSecondary)
                            } else {
                                ForEach(suggestions, id: \.self) { line in
                                    Text(line)
                                        .font(.system(size: 12))
                                        .foregroundStyle(Palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .abtCard()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}
