import SwiftUI

struct TokenDetailView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    let token: TokenInfo

    @State private var range: TimeRange = .d1
    @State private var showSend = false
    @State private var showReceive = false
    @State private var showSwap = false

    private var series: [Double] {
        PriceSeries.values(for: token, range: range)
    }

    private var amount: Double {
        store.account.amount(token.id)
    }

    private var history: [TxRecord] {
        store.account.history.filter { $0.tokenID == token.id }.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    priceBlock
                    chartBlock
                    holdingsCard
                    rangePills
                    statsGrid
                    actionRow
                    historySection
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
        }
        .abtScreen()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showSend) {
            SendView(initialToken: token).environmentObject(store)
        }
        .sheet(isPresented: $showReceive) {
            ReceiveView(initialToken: token).environmentObject(store)
        }
        .sheet(isPresented: $showSwap) {
            SwapView(initialToken: token).environmentObject(store)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .frame(width: 34, height: 34)
                    .background(Palette.card, in: Circle())
                    .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())

            TokenBadge(token: token, size: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text(token.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(token.chain)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }

    private var priceBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Fmt.price(token.price))
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
            HStack(spacing: 8) {
                Text(Fmt.percent(token.change24h))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(token.change24h >= 0 ? Palette.positive : Palette.negative)
                Text("today")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
            }
        }
        .padding(.top, 8)
    }

    private var chartBlock: some View {
        PriceChart(
            values: series,
            accent: token.change24h >= 0 ? Palette.positive : Palette.negative,
            scrubLabel: { value in Fmt.price(value) }
        )
        .frame(height: 210)
        .padding(.top, 18)
    }

    private var rangePills: some View {
        HStack(spacing: 6) {
            ForEach(TimeRange.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { range = item }
                    Haptics.tap()
                } label: {
                    Text(item.rawValue)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(item == range ? Palette.bg : Palette.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            item == range ? Palette.accentBright : Color.clear,
                            in: Capsule()
                        )
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
        .background(Palette.card, in: Capsule())
        .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
        .padding(.top, 16)
    }

    private var holdingsCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Your holdings")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                Text(store.settings.hideBalances ? "••••" : Fmt.tokenAmount(amount, decimals: token.decimals) + " " + token.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.text)
            }
            Spacer()
            Text(store.settings.hideBalances ? "••••" : Fmt.fiat(amount * token.price))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
        }
        .padding(16)
        .abtCard(radius: 18)
        .padding(.top, 18)
    }

    private var statsGrid: some View {
        let high = series.max() ?? token.price
        let low = series.min() ?? token.price
        let volume = token.price * 84_000_000 * (1 + abs(token.change24h) / 100)
        let marketCap = token.price * 390_000_000
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                statCell("Market cap", Fmt.compact(marketCap))
                statCell("Volume 24h", Fmt.compact(volume))
            }
            HStack(spacing: 10) {
                statCell("High", Fmt.price(high))
                statCell("Low", Fmt.price(low))
            }
        }
        .padding(.top, 14)
    }

    private func statCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .abtCard(radius: 16)
    }

    private var actionRow: some View {
        HStack(spacing: 10) {
            Button("Send") { showSend = true }
                .buttonStyle(ABTPrimaryButtonStyle())
            Button("Receive") { showReceive = true }
                .buttonStyle(ABTSecondaryButtonStyle())
            Button {
                showSwap = true
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .frame(width: 54, height: 54)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(.top, 18)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Activity")
                .padding(.top, 26)
                .padding(.bottom, 8)
            if history.isEmpty {
                Text("No transactions for \(token.symbol) yet.")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.vertical, 16)
            } else {
                ForEach(history) { record in
                    TransactionRow(record: record)
                }
            }
        }
    }
}
