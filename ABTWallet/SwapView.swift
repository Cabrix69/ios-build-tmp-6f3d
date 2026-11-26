import SwiftUI

struct SwapView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    var initialToken: TokenInfo? = nil

    @State private var fromToken: TokenInfo = Catalog.info("sol")
    @State private var toToken: TokenInfo = Catalog.info("usdc")
    @State private var amountText = ""
    @State private var showPicker = false
    @State private var pickerForFrom = true
    @State private var completed = false
    @State private var error: String?

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var balance: Double {
        store.account.amount(fromToken.id)
    }

    private var rate: Double {
        return fromToken.price / max(toToken.price, 0.0000001)
    }

    private var output: Double {
        return amount * rate * 0.997
    }

    private var canSwap: Bool {
        return amount > 0 && amount <= balance && fromToken.id != toToken.id
    }

    var body: some View {
        SheetShell(title: "Swap", subtitle: "Simulated exchange") {
            ScrollView {
                VStack(spacing: 12) {
                    inputCard
                    swapButton
                    outputCard
                    detailsCard
                    if let error = error {
                        Text(error)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Palette.negative)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button {
                        performSwap()
                    } label: {
                        Text("Swap now")
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(!canSwap)
                    .opacity(canSwap ? 1 : 0.45)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showPicker) {
            TokenPickerSheet(tokens: Catalog.tokens) { token in
                if pickerForFrom {
                    if token.id == toToken.id { toToken = fromToken }
                    fromToken = token
                } else {
                    if token.id == fromToken.id { fromToken = toToken }
                    toToken = token
                }
                amountText = ""
            }
        }
        .alert("Swap complete", isPresented: $completed) {
            Button("Done") { dismiss() }
        } message: {
            Text("Your simulated balances were updated.")
        }
        .onAppear {
            if let initialToken = initialToken {
                fromToken = initialToken
                toToken = Catalog.tokens.first(where: { $0.id != initialToken.id }) ?? Catalog.info("usdc")
            }
        }
    }

    private var inputCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text("You pay")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Text("Balance " + Fmt.tokenAmount(balance, decimals: fromToken.decimals))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
            HStack(spacing: 10) {
                TextField("0", text: $amountText)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .keyboardType(.decimalPad)
                Button {
                    pickerForFrom = true
                    showPicker = true
                } label: {
                    tokenChip(fromToken)
                }
                .buttonStyle(ABTPressableStyle())
            }
            HStack {
                Text("≈ " + Fmt.fiat(amount * fromToken.price))
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Button("Max") {
                    amountText = String(format: "%.6f", balance)
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Palette.accentBright)
            }
        }
        .padding(16)
        .abtCard(radius: 20)
    }

    private func tokenChip(_ token: TokenInfo) -> some View {
        HStack(spacing: 6) {
            TokenBadge(token: token, size: 24)
            Text(token.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.text)
            Image(systemName: "chevron.down")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Palette.cardAlt, in: Capsule())
    }

    private var swapButton: some View {
        Button {
            let temp = fromToken
            fromToken = toToken
            toToken = temp
            amountText = ""
            Haptics.tap()
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Palette.accentBright)
                .frame(width: 38, height: 38)
                .background(Palette.card, in: Circle())
                .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var outputCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text("You receive")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Text("Balance " + Fmt.tokenAmount(store.account.amount(toToken.id), decimals: toToken.decimals))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
            HStack(spacing: 10) {
                Text(Fmt.tokenAmount(output, decimals: toToken.decimals))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer()
                Button {
                    pickerForFrom = false
                    showPicker = true
                } label: {
                    tokenChip(toToken)
                }
                .buttonStyle(ABTPressableStyle())
            }
            HStack {
                Text("≈ " + Fmt.fiat(output * toToken.price))
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
            }
        }
        .padding(16)
        .abtCard(radius: 20)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            detailRow("Rate", "1 \(fromToken.symbol) = " + Fmt.tokenAmount(rate, decimals: 4) + " " + toToken.symbol)
            Divider().overlay(Palette.stroke)
            detailRow("Slippage", "0.3%")
            Divider().overlay(Palette.stroke)
            detailRow("Network fee", "0.000005 SOL")
            Divider().overlay(Palette.stroke)
            detailRow("Route", "\(fromToken.symbol) → \(toToken.symbol)")
        }
        .padding(.horizontal, 16)
        .abtCard(radius: 18)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text)
                .lineLimit(1)
        }
        .padding(.vertical, 12)
    }

    private func performSwap() {
        error = nil
        if store.swap(from: fromToken.id, to: toToken.id, amount: amount) {
            Haptics.success()
            completed = true
        } else {
            error = "Swap failed. Check your balance."
            Haptics.warning()
        }
    }
}
