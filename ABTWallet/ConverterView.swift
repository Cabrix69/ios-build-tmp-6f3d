import SwiftUI
import UIKit

struct ConverterView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var amountText = "1"
    @State private var fromKey = "coin:bitcoin"
    @State private var toKey = "fiat:usd"
    @State private var showConfirm = false
    @State private var result: String?
    @State private var resultIsError = false

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var fiatKeys: [String] {
        var codes = CurrencyService.shared.fiatCodes()
        if !codes.contains("USD") { codes.append("USD") }
        return codes.sorted()
    }

    private var allKeys: [String] {
        let coins = store.coins.map { "coin:" + $0.id }
        return coins + fiatKeys.map { "fiat:" + $0 }
    }

    private var usdValue: Double {
        guard amount > 0 else { return 0 }
        if fromKey.hasPrefix("coin:") {
            guard let price = priceUSD(for: fromKey), price > 0 else { return 0 }
            return amount * price
        }
        let rate = CurrencyService.shared.rate(for: fiatCode(fromKey))
        return rate > 0 ? amount / rate : 0
    }

    private var outputValue: Double {
        guard usdValue > 0 else { return 0 }
        let fee = min(max(store.conversionFeePercent, 0), 5) / 100
        let net = usdValue * (1 - fee)
        if toKey.hasPrefix("coin:") {
            guard let price = priceUSD(for: toKey), price > 0 else { return 0 }
            return net / price
        }
        return net * CurrencyService.shared.rate(for: fiatCode(toKey))
    }

    private var outputText: String {
        if toKey.hasPrefix("coin:") {
            return Fmt.amount(outputValue, decimals: 8) + " " + symbolForCoin(toKey)
        }
        return Fmt.currency(outputValue, code: fiatCode(toKey), decimals: 2)
    }

    private var minimumOutputText: String {
        let value = outputValue * (1 - store.slippagePercent / 100)
        if toKey.hasPrefix("coin:") {
            return Fmt.amount(value, decimals: 8) + " " + symbolForCoin(toKey)
        }
        return Fmt.currency(value, code: fiatCode(toKey), decimals: 2)
    }

    private var availableText: String {
        if store.hideBalances { return "Disponibile: ••••" }
        let available = store.availableBalance(for: fromKey)
        let label = store.conversionLabel(for: fromKey)
        let formatted = fromKey.hasPrefix("coin:")
            ? Fmt.amount(available, decimals: available < 1 ? 8 : 4)
            : Fmt.currency(available, code: label, decimals: 2)
        return "Disponibile: " + formatted + " " + label
    }

    private var canConvert: Bool {
        return amount > 0 && fromKey != toKey
    }

    private var rateLine: String {
        let one = "1 " + label(for: fromKey)
        let converted = convert(1)
        return one + " = " + converted
    }

    var body: some View {
        SheetShell(title: "Converti", subtitle: "Prezzi spot e cambi live") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Importo")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("", text: $amountText, prompt: Text("0").foregroundStyle(Palette.textTertiary))
                            .keyboardType(.decimalPad)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }

                    HStack(spacing: 8) {
                        ForEach([10, 50, 100], id: \.self) { value in
                            Button {
                                amountText = String(value)
                            } label: {
                                Text(String(value))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Palette.cardAlt, in: Capsule())
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                        Button {
                            setMax()
                        } label: {
                            Text("Max")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Palette.accentBright)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Palette.accentDim, in: Capsule())
                        }
                        .buttonStyle(ABTPressableStyle())
                    }

                    pickerRow(title: "Da", selection: $fromKey)

                    Text(availableText)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)

                    pickerRow(title: "A", selection: $toKey)

                    Button {
                        let previous = fromKey
                        fromKey = toKey
                        toKey = previous
                        Haptics.tap()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.arrow.down")
                            Text("Inverti")
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                    }
                    .buttonStyle(ABTPressableStyle())
                    .frame(maxWidth: .infinity)

                    HStack {
                        Text("Costo conversione")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                        Spacer()
                        Text(String(format: "%.2f%%", store.conversionFeePercent) + (store.conversionFeePercent > 0 ? " · " + Fmt.currency(usdValue * store.conversionFeePercent / 100 * CurrencyService.shared.rate(for: Fmt.code), code: Fmt.code, decimals: 2) : ""))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                    }

                    HStack {
                        Text("Slippage massimo")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                        Spacer()
                        Text(String(format: "%.2f%%", store.slippagePercent) + " · min " + minimumOutputText)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Risultato")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(Palette.textTertiary)
                        Text(outputText)
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Palette.text)
                            .monospacedDigit()
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                        Text(rateLine)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .abtCard(radius: 18)

                    if let result = result {
                        InlineBanner(kind: resultIsError ? .error : .success, message: result)
                    }

                    Button {
                        showConfirm = true
                    } label: {
                        Label("Converti", systemImage: "arrow.left.arrow.right")
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(!canConvert)
                    .opacity(canConvert ? 1 : 0.45)

                    if !store.conversions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Conversioni recenti")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            ForEach(store.conversions.prefix(5)) { record in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(record.fromLabel + " → " + record.toLabel)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Palette.text)
                                        Text(Fmt.dateGroup(record.date) + " · " + Fmt.time(record.date))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                    Spacer()
                                    if record.feeUSD > 0 {
                                        Text(Fmt.fiat(record.feeUSD))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .abtCard()
                    }

                    Text("La conversione sposta il controvalore nel portafoglio: scala la posizione o la liquidità di partenza e accredita la valuta scelta. I prezzi arrivano dal ticker spot, i cambi fiat dal servizio di cambio.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .alert("Confermi la conversione?", isPresented: $showConfirm) {
            Button("Converti") { applyConversion() }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("\(amountText) \(label(for: fromKey)) → \(outputText)\n\nLa posizione o la liquidità di partenza verrà ridotta di questo importo.")
        }
    }

    private func setMax() {
        let available = store.availableBalance(for: fromKey)
        guard available > 0 else { return }
        if fromKey.hasPrefix("coin:") {
            var text = String(format: "%.8f", available)
            while text.contains(".") && (text.hasSuffix("0") || text.hasSuffix(".")) {
                text.removeLast()
            }
            amountText = text
        } else {
            amountText = String(format: "%.2f", available)
        }
        Haptics.tap()
    }

    private func applyConversion() {
        do {
            result = "Convertiti " + (try store.convertCurrency(from: fromKey, to: toKey, amount: amount))
            resultIsError = false
            Haptics.success()
            amountText = "1"
        } catch {
            result = error.localizedDescription
            resultIsError = true
            Haptics.warning()
        }
    }

    private func pickerRow(title: String, selection: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            Menu {
                Picker(title, selection: selection) {
                    ForEach(allKeys, id: \.self) { key in
                        Text(label(for: key)).tag(key)
                    }
                }
            } label: {
                HStack {
                    Text(label(for: selection.wrappedValue))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            }
        }
    }

    private func convert(_ value: Double) -> String {
        let usd: Double
        if fromKey.hasPrefix("coin:") {
            guard let price = priceUSD(for: fromKey) else { return "—" }
            usd = value * price
        } else {
            let rate = CurrencyService.shared.rate(for: fiatCode(fromKey))
            usd = rate > 0 ? value / rate : 0
        }
        if toKey.hasPrefix("coin:") {
            guard let price = priceUSD(for: toKey), price > 0 else { return "—" }
            return Fmt.amount(usd / price, decimals: 8) + " " + symbolForCoin(toKey)
        }
        return Fmt.currency(usd * CurrencyService.shared.rate(for: fiatCode(toKey)), code: fiatCode(toKey), decimals: 2)
    }

    private func priceUSD(for key: String) -> Double? {
        let id = String(key.dropFirst(5))
        if let live = store.livePrice(for: id) { return live }
        return store.coins.first(where: { $0.id == id })?.currentPrice
    }

    private func fiatCode(_ key: String) -> String {
        return String(key.dropFirst(5)).uppercased()
    }

    private func label(for key: String) -> String {
        if key.hasPrefix("coin:") {
            let id = String(key.dropFirst(5))
            if let coin = store.coins.first(where: { $0.id == id }) {
                return coin.symbolUpper + " · " + coin.name
            }
            if let position = store.positions.first(where: { $0.coinID == id }) {
                return position.symbol
            }
            return id.uppercased()
        }
        return fiatCode(key)
    }

    private func symbolForCoin(_ key: String) -> String {
        let id = String(key.dropFirst(5))
        return store.coins.first(where: { $0.id == id })?.symbolUpper ?? id.uppercased()
    }
}
