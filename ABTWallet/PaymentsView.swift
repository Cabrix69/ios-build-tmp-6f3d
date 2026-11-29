import SwiftUI

struct PaymentsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showClear = false
    @State private var query = ""
    @State private var filter: PaymentCategory?
    @State private var showBudgets = false
    @State private var budgetDraft: [String: String] = [:]
    @State private var selectedPayment: PaymentRecord?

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

                        budgetCard

                        recurringCard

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
        .sheet(isPresented: $showBudgets) {
            BudgetEditorSheet(draft: $budgetDraft)
                .environmentObject(store)
        }
        .sheet(item: $selectedPayment) { payment in
            TransactionDetailView(payment: payment)
                .environmentObject(store)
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

    // MARK: Budget

    private var budgetedCategories: [PaymentCategory] {
        return PaymentCategory.allCases.filter { store.budgetUSD(for: $0.rawValue) > 0 }
    }

    private var budgetCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "target")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                Text("Budget del mese")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Button(store.monthlyBudgetUSD > 0 ? "Modifica" : "Imposta") {
                    budgetDraft = Dictionary(uniqueKeysWithValues: PaymentCategory.allCases.map { category in
                        let value = store.budgetUSD(for: category.rawValue) * Fmt.rate
                        return (category.rawValue, value > 0 ? String(format: "%.0f", value) : "")
                    })
                    showBudgets = true
                    Haptics.tap()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
            }

            if store.monthlyBudgetUSD <= 0 {
                Text("Imposta un tetto di spesa per categoria: l'app ti dice quanto hai speso e se, con questo ritmo, lo supererai.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                let ratio = store.monthSpentUSD / max(store.monthlyBudgetUSD, 1)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(Fmt.currency(store.monthSpentUSD, code: Fmt.code, decimals: 2))
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(ratio > 1 ? Palette.negative : Palette.text)
                        .monospacedDigit()
                    Text("di \(Fmt.currency(store.monthlyBudgetUSD, code: Fmt.code, decimals: 2))")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                    Text("\(Int(min(999, ratio * 100)))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ratio > 1 ? Palette.negative : Palette.accentBright)
                        .monospacedDigit()
                }
                ProgressView(value: min(1, max(0, ratio)))
                    .tint(ratio > 1 ? Palette.negative : Palette.accent)
                ForEach(budgetedCategories) { category in
                    budgetRow(category)
                }
            }
        }
        .padding(14)
        .abtCard()
    }

    private func budgetRow(_ category: PaymentCategory) -> some View {
        let budget = store.budgetUSD(for: category.rawValue)
        let spent = store.spentUSD(category: category.rawValue)
        let pace = store.budgetPaceUSD(budget)
        let ahead = budget > 0 && spent > pace * 1.15
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 14)
                Text(category.label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Text(Fmt.currency(spent, code: Fmt.code, decimals: 2) + " / " + Fmt.currency(budget, code: Fmt.code, decimals: 2))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(spent > budget ? Palette.negative : Palette.text)
                    .monospacedDigit()
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.cardAlt)
                    Capsule()
                        .fill(spent > budget ? Palette.negative : Palette.accent)
                        .frame(width: max(3, proxy.size.width * min(1, spent / max(budget, 1))))
                    Rectangle()
                        .fill(Palette.text.opacity(0.35))
                        .frame(width: 1)
                        .offset(x: max(0, min(proxy.size.width - 1, proxy.size.width * min(1, pace / max(budget, 1)))))
                }
            }
            .frame(height: 5)
            if ahead {
                Text("A questo ritmo superi il budget: sei al \(Int(min(999, spent / max(budget, 1) * 100)))% al giorno \(Calendar.current.component(.day, from: Date())).")
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.negative)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 2)
    }

    // MARK: Spese ricorrenti

    private var recurringSpends: [RecurringSpend] {
        return store.detectedRecurringSpends
    }

    @ViewBuilder
    private var recurringCard: some View {
        if !recurringSpends.isEmpty {
            let monthly = recurringSpends.reduce(0) { $0 + $1.amountUSD }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                    Text("Spese ricorrenti")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Text("~ " + Fmt.currency(monthly, code: Fmt.code, decimals: 2) + " al mese")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
                Text("Riconosciute dallo storico dei pagamenti: sono gli abbonamenti che continuano a uscire ogni mese.")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(recurringSpends) { item in
                    HStack(spacing: 8) {
                        Text(item.merchant)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Palette.text)
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        Text("ogni ~\(item.cadenceDays) g")
                            .font(.system(size: 9))
                            .foregroundStyle(Palette.textTertiary)
                        Text(Fmt.currency(item.amountUSD, code: Fmt.code, decimals: 2))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .monospacedDigit()
                    }
                }
            }
            .padding(14)
            .abtCard()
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
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.tap()
            selectedPayment = payment
        }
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

// MARK: - Editor budget

struct BudgetEditorSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Binding var draft: [String: String]

    var body: some View {
        SheetShell(title: "Budget mensile", subtitle: "Tetto di spesa per categoria") {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(PaymentCategory.allCases) { category in
                        HStack(spacing: 10) {
                            Image(systemName: category.icon)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                                .frame(width: 20)
                            Text(category.label)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer(minLength: 8)
                            Text(Fmt.symbol(for: Fmt.code))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                            TextField("0", text: Binding(
                                get: { draft[category.rawValue] ?? "" },
                                set: { value in
                                    draft[category.rawValue] = String(value.filter { $0.isNumber || $0 == "," || $0 == "." }.prefix(9))
                                }
                            ))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .frame(width: 72)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    Text("Lascia vuoto per non impostare un budget. Gli importi sono in \(Fmt.code.uppercased()).")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Button("Salva budget") {
                        let rate = Fmt.rate > 0 ? Fmt.rate : 1
                        for category in PaymentCategory.allCases {
                            let raw = (draft[category.rawValue] ?? "").replacingOccurrences(of: ",", with: ".")
                            let value = (Double(raw) ?? 0) / rate
                            store.setBudgetUSD(value, for: category.rawValue)
                        }
                        Haptics.success()
                        dismiss()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
        }
    }
}
