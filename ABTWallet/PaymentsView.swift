import SwiftUI

struct PaymentsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showClear = false

    private var total: Double {
        return store.payments.reduce(0) { $0 + $1.amount }
    }

    private var monthTotal: Double {
        let calendar = Calendar.current
        return store.payments
            .filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        SheetShell(title: "Pagamenti", subtitle: "Storico contactless") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.payments.isEmpty {
                        EmptyStateView(
                            icon: "wave.3.right",
                            title: "Nessun pagamento",
                            message: "I pagamenti autorizzati con ABT Pay finiscono qui, con importo, carta e data."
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

                        VStack(spacing: 0) {
                            ForEach(Array(store.payments.enumerated()), id: \.element.id) { index, payment in
                                HStack(spacing: 12) {
                                    CoinBadge(symbol: payment.symbol, imageURL: payment.image, size: 34)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(payment.symbol + " · •••• " + payment.last4)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Text(Fmt.dateGroup(payment.date) + " · " + Fmt.time(payment.date))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                    Spacer(minLength: 6)
                                    Text(Fmt.currency(payment.amount, code: payment.currency, decimals: 2))
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                        .monospacedDigit()
                                }
                                .padding(.vertical, 10)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.removePayment(payment.id)
                                    } label: {
                                        Label("Rimuovi", systemImage: "trash")
                                    }
                                }
                                if index < store.payments.count - 1 {
                                    Rectangle().fill(Palette.stroke).frame(height: 1)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .abtCard()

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
}
