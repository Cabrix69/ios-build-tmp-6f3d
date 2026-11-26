import SwiftUI

struct TransactionRow: View {
    let record: TxRecord

    private var info: TokenInfo { Catalog.info(record.tokenID) }

    private var title: String {
        switch record.kind {
        case .send: return "Sent " + info.symbol
        case .receive: return "Received " + info.symbol
        case .swap: return "Swapped to " + info.symbol
        case .cash: return record.fiat >= 0 ? "Cash added" : "Cash withdrawn"
        case .buy: return "Bought " + info.symbol
        }
    }

    private var amountText: String {
        let amount = Fmt.tokenAmount(record.amount, decimals: info.decimals)
        switch record.kind {
        case .send: return "-" + amount + " " + info.symbol
        case .receive, .buy: return "+" + amount + " " + info.symbol
        case .swap: return "+" + amount + " " + info.symbol
        case .cash: return (record.fiat >= 0 ? "+" : "-") + Fmt.fiat(abs(record.fiat))
        }
    }

    private var amountColor: Color {
        switch record.kind {
        case .send: return Palette.text
        case .cash: return record.fiat >= 0 ? Palette.positive : Palette.text
        default: return Palette.positive
        }
    }

    private var iconName: String {
        switch record.kind {
        case .send: return "arrow.up.right"
        case .receive: return "arrow.down.left"
        case .swap: return "arrow.left.arrow.right"
        case .cash: return "banknote"
        case .buy: return "creditcard"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Palette.text)
                .frame(width: 36, height: 36)
                .background(Palette.cardAlt, in: Circle())
                .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 2) {
                Text(amountText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(amountColor)
                    .monospacedDigit()
                Text(Fmt.time(record.date))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 8)
    }

    private var subtitle: String {
        switch record.kind {
        case .send, .receive:
            return Fmt.shortAddress(record.counterparty, keep: 5)
        case .swap:
            return record.counterparty
        case .cash, .buy:
            return record.counterparty
        }
    }
}

struct ActivityGroup: Identifiable {
    let id: String
    let records: [TxRecord]
}

struct ActivityTabView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var filter = 0

    private let filters = ["All", "Sent", "Received", "Swaps", "Cash"]

    private var records: [TxRecord] {
        let all = store.portfolioHistory
        switch filter {
        case 1: return all.filter { $0.kind == .send }
        case 2: return all.filter { $0.kind == .receive || $0.kind == .buy }
        case 3: return all.filter { $0.kind == .swap }
        case 4: return all.filter { $0.kind == .cash }
        default: return all
        }
    }

    private var groups: [ActivityGroup] {
        var order: [String] = []
        var buckets: [String: [TxRecord]] = [:]
        for record in records {
            let key = Fmt.dateGroup(record.date)
            if buckets[key] == nil {
                buckets[key] = []
                order.append(key)
            }
            buckets[key]?.append(record)
        }
        return order.map { ActivityGroup(id: $0, records: buckets[$0] ?? []) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(filters.indices, id: \.self) { index in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) { filter = index }
                        } label: {
                            Text(filters[index])
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(index == filter ? Palette.text : Palette.textSecondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    index == filter ? Palette.cardAlt : Color.clear,
                                    in: Capsule()
                                )
                                .overlay(Capsule().stroke(index == filter ? Palette.stroke : Color.clear, lineWidth: 1))
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }
                .padding(.horizontal, 18)
            }
            .padding(.vertical, 10)

            if groups.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(groups) { group in
                            Text(group.id)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                                .padding(.horizontal, 18)
                                .padding(.top, 14)
                                .padding(.bottom, 4)
                            ForEach(group.records) { record in
                                TransactionRow(record: record)
                                    .padding(.horizontal, 10)
                            }
                        }
                    }
                    .padding(.bottom, 20)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Palette.textTertiary)
            Text("No transactions yet")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.text)
            Text("Send, receive or swap to see activity here.")
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}
