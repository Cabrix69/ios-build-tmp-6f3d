import Foundation
import SwiftUI

// MARK: - Motore delle schede di mercato

struct TradeLabOutput {
    let label: String
    let value: String
    var tint: Color = Palette.text
}

struct TradeLabRow: Identifiable {
    let id = UUID()
    let left: String
    let middle: String
    let right: String
    var tint: Color = Palette.textSecondary
}

struct TradeLabField {
    let label: String
    let placeholder: String
    let defaultText: String
    var keyboard: UIKeyboardType = .decimalPad
}

struct TradeLabSpec {
    let key: String
    let title: String
    let subtitle: String
    let note: String
    var fields: [TradeLabField] = []
    var compute: ([Double]) -> [TradeLabOutput] = { _ in [] }
    var rowsTitle: String = "Dettaglio"
    var rows: (([Double]) -> [TradeLabRow])? = nil
}

/// Schermata comune a tutte le schede di mercato: campi reali, calcolo live,
/// persistenza su file e nessun crash con input vuoto o non valido.
struct TradeLabScreen: View {
    let spec: TradeLabSpec

    @State private var raw: [String] = []
    @State private var loaded = false

    private var storageKey: String { "trade.lab.\(spec.key)" }

    private var values: [Double] {
        spec.fields.enumerated().map { index, field in
            let text: String
            if raw.indices.contains(index) {
                text = raw[index]
            } else {
                text = field.defaultText
            }
            return Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0
        }
    }

    var body: some View {
        LabScreen(title: spec.title, subtitle: spec.subtitle) {
            if !spec.fields.isEmpty {
                LabBox(title: "Dati di input", icon: "square.and.pencil") {
                    VStack(spacing: 10) {
                        ForEach(spec.fields.indices, id: \.self) { index in
                            LabField(
                                title: spec.fields[index].label,
                                text: binding(index),
                                placeholder: spec.fields[index].placeholder,
                                keyboard: spec.fields[index].keyboard
                            )
                        }
                    }
                }
            }

            LabBox(title: "Risultato", icon: "function") {
                VStack(spacing: 10) {
                    ForEach(Array(spec.compute(values).enumerated()).indices, id: \.self) { index in
                        let output = spec.compute(values)[index]
                        HStack(alignment: .firstTextBaseline) {
                            Text(output.label)
                                .font(.system(size: 11.5))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer(minLength: 8)
                            Text(output.value)
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(output.tint)
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                }
            }

            if let rows = spec.rows {
                LabBox(title: spec.rowsTitle, icon: "tablecells") {
                    VStack(spacing: 7) {
                        ForEach(rows(values)) { row in
                            HStack(spacing: 8) {
                                Text(row.left)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .lineLimit(1)
                                Text(row.middle)
                                    .font(.system(size: 10.5, design: .rounded))
                                    .foregroundStyle(Palette.textTertiary)
                                    .monospacedDigit()
                                Text(row.right)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(row.tint)
                                    .monospacedDigit()
                                    .frame(width: 92, alignment: .trailing)
                            }
                        }
                    }
                }
            }

            LabNote(text: spec.note)
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let saved = LabCodec.load([String].self, key: storageKey), saved.count == spec.fields.count {
                raw = saved
            } else {
                raw = spec.fields.map { $0.defaultText }
            }
        }
        .onChange(of: raw) { _, newValue in
            LabCodec.save(newValue, key: storageKey)
        }
    }

    private func binding(_ index: Int) -> Binding<String> {
        Binding(
            get: {
                if raw.indices.contains(index) { return raw[index] }
                return spec.fields.indices.contains(index) ? spec.fields[index].defaultText : ""
            },
            set: { newValue in
                if !raw.indices.contains(index) {
                    raw = spec.fields.map { $0.defaultText }
                }
                guard raw.indices.contains(index) else { return }
                raw[index] = newValue
            }
        )
    }
}

// MARK: - Helper condivisi dalle schede

func tradeField(_ label: String, _ value: Double, _ placeholder: String = "", keyboard: UIKeyboardType = .decimalPad) -> TradeLabField {
    TradeLabField(
        label: label,
        placeholder: placeholder,
        defaultText: tradeNum(value),
        keyboard: keyboard
    )
}

func tradeNum(_ value: Double, _ decimals: Int = 2, signed: Bool = false) -> String {
    let text = TradeFmt.num(value, decimals)
    if signed, value > 0 { return "+" + text }
    return text
}

func tradeMoney(_ value: Double, _ currency: String = Fmt.code.uppercased()) -> String {
    TradeFmt.money(value, currency)
}

func tradePct(_ value: Double, _ decimals: Int = 2, signed: Bool = false) -> String {
    let text = TradeFmt.percent(value, decimals)
    if signed, value > 0 { return "+" + text }
    return text
}

func tradeOut(_ label: String, _ value: String, tint: Color = Palette.text) -> TradeLabOutput {
    TradeLabOutput(label: label, value: value, tint: tint)
}

func tradeSafe(_ numerator: Double, _ denominator: Double) -> Double {
    guard denominator != 0, denominator.isFinite, numerator.isFinite else { return 0 }
    return numerator / denominator
}

/// Probabilità cumulata della normale standard, usata per Black-Scholes.
func tradeNormalCDF(_ x: Double) -> Double {
    0.5 * (1 + erf(x / 2.0.squareRoot()))
}

func tradeColor(_ value: Double) -> Color {
    value >= 0 ? Palette.positive : Palette.negative
}
