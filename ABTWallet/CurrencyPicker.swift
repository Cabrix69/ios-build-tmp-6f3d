import SwiftUI

struct CurrencyPickerView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""

    private var codes: [String] {
        let base = CurrencyService.shared.fiatCodes()
        let list = base.isEmpty
            ? ["USD", "EUR", "GBP", "JPY", "CHF", "CAD", "AUD", "CNY", "INR", "BRL"]
            : base
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered: [String]
        if trimmed.isEmpty {
            filtered = list
        } else {
            filtered = list.filter { code in
                let name = Locale.current.localizedString(forCurrencyCode: code) ?? ""
                return code.lowercased().contains(trimmed) || name.lowercased().contains(trimmed)
            }
        }
        return filtered.sorted { lhs, rhs in
            if lhs == "USD" { return true }
            if rhs == "USD" { return false }
            let left = Locale.current.localizedString(forCurrencyCode: lhs) ?? lhs
            let right = Locale.current.localizedString(forCurrencyCode: rhs) ?? rhs
            return left.localizedCaseInsensitiveCompare(right) == .orderedAscending
        }
    }

    var body: some View {
        SheetShell(title: "Valuta", subtitle: "Cambio aggiornato automaticamente") {
            VStack(spacing: 0) {
                SearchField(text: $query, placeholder: "Cerca valuta o codice")
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)

                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(codes, id: \.self) { code in
                            Button {
                                store.setCurrency(code)
                                Haptics.tap()
                                dismiss()
                            } label: {
                                row(code)
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 20)
                }

                HStack {
                    Text(ratePreview)
                    Spacer()
                    Text(Fmt.refreshLabel(store.fxUpdated))
                }
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
        }
        .task {
            await store.refreshRates()
        }
    }

    private var ratePreview: String {
        let rate = CurrencyService.shared.rate(for: Fmt.code)
        if Fmt.code.lowercased() == "usd" {
            return "1 USD = 1.00 USD"
        }
        return "1 USD = " + Fmt.currency(rate, code: Fmt.code, decimals: rate >= 100 ? 2 : 4)
    }

    private func row(_ code: String) -> some View {
        let rate = CurrencyService.shared.rate(for: code)
        let name = Locale.current.localizedString(forCurrencyCode: code) ?? code
        let selected = store.currency.uppercased() == code
        return HStack(spacing: 12) {
            Text(flag(for: code))
                .font(.system(size: 22))
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(code)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(name)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.currency(rate, code: code, decimals: rate >= 100 ? 2 : 4))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .monospacedDigit()
                Text("per 1 USD")
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.textTertiary)
            }
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Palette.accentBright)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(
            selected ? Palette.accent.opacity(0.12) : Color.clear,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .contentShape(Rectangle())
    }

    private func flag(for code: String) -> String {
        let base = String(code.prefix(2)).uppercased()
        var result = ""
        for scalar in base.unicodeScalars {
            guard let flagScalar = UnicodeScalar(127397 + scalar.value) else { return "🏳️" }
            result.unicodeScalars.append(flagScalar)
        }
        return result
    }
}
