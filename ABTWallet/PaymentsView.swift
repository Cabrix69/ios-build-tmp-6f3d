import SwiftUI

struct PaymentsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showClear = false
    @State private var query = ""
    @State private var filter: PaymentCategory?

    private var filtered: [PaymentRecord] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.payments.filter { payment in
            let matchesCategory = filter == nil || PaymentCategory.from(payment.category) == filter
            guard matchesCategory else { return false }
            guard !needle.isEmpty else { return true }
            let text = (payment.symbol + " " + (payment.merchant ?? "") + " " + PaymentCategory.label(for: payment.category) + " " + payment.last4).lowercased()
            return text.contains(needle)
        }
    }

    private var total: Double {
        return store.payments.reduce(0) { $0 + $1.amount }
    }

    private var monthTotal: Double {
        let calendar = Calendar.current
        return store.payments
            .filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }

    private var breakdown: [CategoryTotal] {
        var result: [CategoryTotal] = []
        for category in PaymentCategory.allCases {
            let sum = store.payments
                .filter { PaymentCategory.from($0.category) == category }
                .reduce(0) { $0 + $1.amount }
            if sum > 0 {
                result.append(CategoryTotal(category: category, total: sum))
            }
        }
        return result.sorted { $0.total > $1.total }
    }

    var body: some View {
        SheetShell(title: "Pagamenti", subtitle: "Storico contactless") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.payments.isEmpty {
                        EmptyStateView(
                            icon: "wave.3.right",
                            title: "Nessun pagamento",
                            message: "I pagamenti autorizzati con ABT Pay finiscono qui, con importo, carta, categoria e data."
                        )
                        .padding(.top, 30)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TOTALE PAGATO")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(Palette.textTertiary)
                            Text(Fmt.currency(total, code: Fmt.code, decimals: 2))
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(Palette.text)
                                .monospacedDigit()
                            Text("Questo mese: " + Fmt.currency(monthTotal, code: Fmt.code, decimals: 2) + " · " + "\(store.payments.count) pagamenti")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .abtCard()

                        if !breakdown.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Categorie")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                ForEach(breakdown) { row in
                                    HStack(spacing: 8) {
                                        Image(systemName: row.category.icon)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Palette.accentBright)
                                            .frame(width: 18)
                                        Text(row.category.label)
                                            .font(.system(size: 11))
                                            .foregroundStyle(Palette.textSecondary)
                                            .frame(width: 68, alignment: .leading)
                                        GeometryReader { proxy in
                                            ZStack(alignment: .leading) {
                                                Capsule().fill(Palette.cardAlt)
                                                Capsule()
                                                    .fill(Palette.accent)
                                                    .frame(width: max(3, proxy.size.width * row.total / max(total, 1)))
                                            }
                                        }
                                        .frame(height: 6)
                                        Text(Fmt.currency(row.total, code: Fmt.code, decimals: 2))
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                            .frame(width: 78, alignment: .trailing)
                                    }
                                }
                            }
                            .padding(14)
                            .abtCard()
                        }

                        SearchField(text: $query, placeholder: "Cerca esercente, carta o categoria")
                            .padding(.top, 2)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                chip("Tutte", active: filter == nil) { filter = nil }
                                ForEach(PaymentCategory.allCases) { item in
                                    chip(item.label, active: filter == item) { filter = item }
                                }
                            }
                            .padding(.horizontal, 2)
                        }

                        if filtered.isEmpty {
                            Text("Nessun pagamento per questo filtro.")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.textTertiary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, payment in
                                    row(payment)
                                    if index < filtered.count - 1 {
                                        Rectangle().fill(Palette.stroke).frame(height: 1)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                            .abtCard()
                        }

                        Button("Azzera storico") {
                            showClear = true
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.negative)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .alert("Azzera lo storico?", isPresented: $showClear) {
            Button("Azzera", role: .destructive) {
                store.clearPayments()
                Haptics.tap()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("I pagamenti registrati verranno eliminati da questo dispositivo.")
        }
    }

    private func row(_ payment: PaymentRecord) -> some View {
        HStack(spacing: 12) {
            CoinBadge(symbol: payment.symbol, imageURL: payment.image, size: 34)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(payment.merchant ?? (payment.symbol + " · •••• " + payment.last4))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                    if payment.refunded == true {
                        Text("RIMBORSATO")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(Palette.positive)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Palette.positive.opacity(0.14), in: Capsule())
                    }
                }
                HStack(spacing: 4) {
                    Image(systemName: PaymentCategory.icon(for: payment.category))
                        .font(.system(size: 8, weight: .semibold))
                    Text(PaymentCategory.label(for: payment.category) + " · " + Fmt.dateGroup(payment.date) + " · " + Fmt.time(payment.date))
                        .font(.system(size: 10))
                }
                .foregroundStyle(Palette.textTertiary)
            }
            Spacer(minLength: 6)
            Text(Fmt.currency(payment.amount, code: payment.currency, decimals: 2))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(payment.refunded == true ? Palette.textTertiary : Palette.text)
                .strikethrough(payment.refunded == true)
                .monospacedDigit()
        }
        .padding(.vertical, 10)
        .contextMenu {
            if payment.refunded != true {
                Button {
                    store.refundPayment(payment.id)
                    Haptics.success()
                } label: {
                    Label("Rimborsa", systemImage: "arrow.uturn.backward")
                }
            }
            Button(role: .destructive) {
                store.removePayment(payment.id)
            } label: {
                Label("Rimuovi", systemImage: "trash")
            }
        }
    }

    private func chip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(active ? .white : Palette.textSecondary)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(active ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.cardAlt), in: Capsule())
        }
        .buttonStyle(ABTPressableStyle())
    }
}
