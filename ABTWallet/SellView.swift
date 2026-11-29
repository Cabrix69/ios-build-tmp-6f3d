import SwiftUI
import UIKit

struct SellView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let coinID: String
    let symbol: String

    @State private var amountText = ""
    @State private var priceText = ""
    @State private var feeText = ""
    @State private var date = Date()
    @State private var error: String?

    private var ownedUnits: Double {
        return store.positions.filter { $0.coinID == coinID }.reduce(0) { $0 + $1.amount }
    }

    private var livePriceUSD: Double {
        if let price = store.livePrice(for: coinID) { return price }
        return store.positions.first(where: { $0.coinID == coinID })?.lastPrice ?? 0
    }

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var priceDisplay: Double {
        return Double(priceText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var priceUSD: Double {
        return store.toUSD(priceDisplay)
    }

    private var feeUSD: Double {
        return store.toUSD(Double(feeText.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    private var proceedsUSD: Double {
        return max(0, amount * priceUSD - feeUSD)
    }

    private var costUSD: Double {
        return store.estimatedCost(coinID: coinID, amount: amount)
    }

    private var gainUSD: Double {
        return proceedsUSD - costUSD
    }

    private var insufficient: Bool {
        return amount > ownedUnits + 1e-9
    }

    var body: some View {
        SheetShell(title: "Vendi \(symbol)", subtitle: "Metodo costi: \(store.costMethod.label)") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Disponibili")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        Text(Fmt.amount(ownedUnits) + " " + symbol)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .monospacedDigit()
                    }
                    .padding(12)
                    .abtCard(radius: 14)

                    inputField(title: "Quantità", text: $amountText, keyboard: .decimalPad, placeholder: "es. 0.1")

                    HStack(spacing: 8) {
                        ForEach([0.25, 0.5, 1.0], id: \.self) { fraction in
                            Button {
                                amountText = Self.numberString(ownedUnits * fraction)
                            } label: {
                                Text(fraction == 1 ? "Tutto" : "\(Int(fraction * 100))%")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Palette.cardAlt, in: Capsule())
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }

                    inputField(
                        title: "Prezzo unitario (\(Fmt.code.uppercased()))",
                        text: $priceText,
                        keyboard: .decimalPad,
                        placeholder: Self.numberString(livePriceUSD * store.displayRate)
                    )

                    inputField(title: "Commissioni (\(Fmt.code.uppercased()))", text: $feeText, keyboard: .decimalPad, placeholder: "0")

                    HStack {
                        Text("Data di vendita")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        DatePicker("", selection: $date, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .tint(Palette.accentBright)
                    }

                    VStack(spacing: 8) {
                        summaryRow("Ricavo", Fmt.fiat(proceedsUSD))
                        summaryRow("Costo fiscale (\(store.costMethod.label))", Fmt.fiat(costUSD))
                        summaryRow("P&L realizzato", (gainUSD >= 0 ? "+" : "") + Fmt.fiat(gainUSD))
                    }
                    .padding(12)
                    .abtCard(radius: 14)

                    if insufficient {
                        InlineBanner(
                            kind: .error,
                            message: "Non hai abbastanza \(symbol): disponibili \(Fmt.amount(ownedUnits))."
                        )
                    }

                    if let error = error {
                        InlineBanner(kind: .error, message: error)
                    }

                    Button("Vendi") {
                        performSale()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(amount <= 0 || priceUSD <= 0 || insufficient)
                    .opacity(amount > 0 && priceUSD > 0 && !insufficient ? 1 : 0.45)

                    Text("Il ricavo viene aggiunto alla liquidità e la vendita compare nel P&L realizzato. Il costo fiscale dipende dal metodo scelto nelle impostazioni.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .onAppear {
            if priceText.isEmpty {
                priceText = Self.numberString(livePriceUSD * store.displayRate)
            }
        }
    }

    private func performSale() {
        guard amount > 0 else {
            error = "Inserisci una quantità maggiore di zero."
            return
        }
        guard priceUSD > 0 else {
            error = "Inserisci un prezzo unitario valido."
            return
        }
        guard !insufficient else {
            error = "Quantità superiore a quella posseduta."
            return
        }
        let success = store.sell(
            coinID: coinID,
            symbol: symbol,
            amount: amount,
            priceUSD: priceUSD,
            feeUSD: feeUSD,
            date: date
        )
        if success {
            Haptics.success()
            dismiss()
        } else {
            error = "Vendita non riuscita."
            Haptics.warning()
        }
    }

    private func inputField(title: String, text: Binding<String>, keyboard: UIKeyboardType, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            TextField("", text: text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                .keyboardType(keyboard)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
        }
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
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

    private static func numberString(_ value: Double) -> String {
        if value >= 1000 { return String(format: "%.2f", value) }
        if value >= 1 { return String(format: "%.4f", value) }
        return String(format: "%.8f", value)
    }
}
