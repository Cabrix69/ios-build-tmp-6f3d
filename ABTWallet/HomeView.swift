import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var store: WalletStore

    @State private var tab = 0
    @State private var query = ""
    @State private var showSettings = false
    @State private var showAccounts = false
    @State private var showCash = false
    @State private var showActions = false
    @State private var showSend = false
    @State private var showReceive = false
    @State private var showSwap = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TopBar(
                    onAccounts: { showAccounts = true },
                    onSettings: { showSettings = true }
                )
                PillTabs(titles: ["Home", "Explore", "Activity"], selection: $tab)
                    .padding(.top, 6)
                    .padding(.bottom, 4)

                Group {
                    if tab == 0 {
                        homeTab
                    } else if tab == 1 {
                        ExploreView(query: $query)
                    } else {
                        ActivityTabView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                BottomBar(
                    query: $query,
                    onPlus: { showActions = true }
                )
            }
            .abtScreen()
            .navigationDestination(for: TokenInfo.self) { token in
                TokenDetailView(token: token)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(Palette.accentBright)
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAccounts) {
            AccountSwitcherView()
                .environmentObject(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCash) {
            CashSheet()
                .environmentObject(store)
                .presentationDetents([.height(420)])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSend) {
            SendView()
                .environmentObject(store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showReceive) {
            ReceiveView()
                .environmentObject(store)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSwap) {
            SwapView()
                .environmentObject(store)
                .presentationDragIndicator(.visible)
        }
        .confirmationDialog("What do you want to do?", isPresented: $showActions, titleVisibility: .visible) {
            Button("Send") { showSend = true }
            Button("Receive") { showReceive = true }
            Button("Swap") { showSwap = true }
            Button("Add cash") { showCash = true }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var homeTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BalanceHeader(onCash: { showCash = true })
                    .padding(.horizontal, 18)
                    .padding(.top, 10)

                HStack(spacing: 10) {
                    QuickAction(title: "Send", icon: "arrow.up.right", action: { showSend = true })
                    QuickAction(title: "Receive", icon: "arrow.down.left", action: { showReceive = true })
                    QuickAction(title: "Swap", icon: "arrow.left.arrow.right", action: { showSwap = true })
                    QuickAction(title: "Cash", icon: "dollarsign", action: { showCash = true })
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

                TokenListSection(query: query)
                    .padding(.top, 22)

                Text("Simulated balances. No blockchain connection is used.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 22)
                    .padding(.bottom, 12)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

// MARK: - Top bar

struct TopBar: View {
    @EnvironmentObject private var store: WalletStore
    var onAccounts: () -> Void
    var onSettings: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onAccounts) {
                HStack(spacing: 9) {
                    GradientCircle(hue: store.account.hue, size: 32)
                    Text(store.account.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                }
                .padding(.leading, 4)
                .padding(.trailing, 12)
                .padding(.vertical, 4)
                .background(Palette.card, in: Capsule())
                .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())

            Spacer()

            RoundIconButton(systemName: store.settings.hideBalances ? "eye.slash" : "eye") {
                store.toggleHidden()
                Haptics.tap()
            }
            RoundIconButton(systemName: "gearshape", action: onSettings)
        }
        .padding(.horizontal, 18)
        .padding(.top, 6)
    }
}

// MARK: - Balance

struct BalanceHeader: View {
    @EnvironmentObject private var store: WalletStore
    var onCash: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(store.displayTotal)
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            HStack(spacing: 8) {
                Text(store.displayChange)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(store.totalChangeValue >= 0 ? Palette.positive : Palette.negative)
                ChangePill(percent: store.totalChangePercent, compact: true)
                Spacer()
            }
            .padding(.top, 6)

            Button(action: onCash) {
                HStack(spacing: 12) {
                    Image(systemName: "banknote.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .frame(width: 34, height: 34)
                        .background(Palette.cardAlt, in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Cash")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("Simulated balance")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                    Text(store.settings.hideBalances ? "••••" : Fmt.fiat(store.account.cash))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .abtCard(radius: 20)
            }
            .buttonStyle(ABTPressableStyle())
            .padding(.top, 16)
        }
    }
}

struct QuickAction: View {
    let title: String
    let icon: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .frame(width: 44, height: 44)
                    .background(Palette.cardAlt, in: Circle())
                    .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(ABTPressableStyle())
    }
}

// MARK: - Token list

struct TokenListSection: View {
    @EnvironmentObject private var store: WalletStore
    var query: String = ""

    private var tokens: [TokenInfo] {
        let base = store.sortedTokens
        guard !query.isEmpty else { return base }
        let needle = query.lowercased()
        return base.filter { $0.symbol.lowercased().contains(needle) || $0.name.lowercased().contains(needle) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Tokens")
                .padding(.horizontal, 18)
                .padding(.bottom, 6)

            if tokens.isEmpty {
                Text("No tokens match \"\(query)\"")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 20)
            } else {
                ForEach(tokens) { token in
                    NavigationLink(value: token) {
                        TokenRow(token: token)
                    }
                    .buttonStyle(ABTPressableStyle())
                    .padding(.horizontal, 12)
                }
            }
        }
    }
}

struct TokenRow: View {
    @EnvironmentObject private var store: WalletStore
    let token: TokenInfo

    private var amount: Double { store.account.amount(token.id) }
    private var value: Double { amount * token.price }
    private var series: [Double] { PriceSeries.values(for: token, range: .d1) }

    var body: some View {
        HStack(spacing: 12) {
            TokenBadge(token: token)
            VStack(alignment: .leading, spacing: 3) {
                Text(token.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(store.settings.hideBalances ? "••••" : Fmt.tokenAmount(amount, decimals: token.decimals) + " " + token.symbol)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Sparkline(values: series, color: token.change24h >= 0 ? Palette.positive : Palette.negative)
                .frame(width: 54)
            VStack(alignment: .trailing, spacing: 3) {
                Text(store.settings.hideBalances ? "••••" : Fmt.fiat(value))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(Fmt.percent(token.change24h))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(token.change24h >= 0 ? Palette.positive : Palette.negative)
            }
            .frame(width: 84, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

// MARK: - Bottom bar

struct BottomBar: View {
    @Binding var query: String
    var onPlus: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                TextField("", text: $query, prompt: Text("Search ABT").foregroundStyle(Palette.textSecondary))
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Palette.card, in: Capsule())
            .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))

            Button(action: onPlus) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(Palette.accentGradient, in: Circle())
                    .shadow(color: Palette.accent.opacity(0.45), radius: 16, y: 6)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }
}

// MARK: - Explore

struct ExploreView: View {
    @EnvironmentObject private var store: WalletStore
    @Binding var query: String

    private var tokens: [TokenInfo] {
        guard !query.isEmpty else { return Catalog.tokens }
        let needle = query.lowercased()
        return Catalog.tokens.filter { $0.symbol.lowercased().contains(needle) || $0.name.lowercased().contains(needle) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Markets")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                Text("Simulated prices with generated history.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.horizontal, 18)

                ForEach(tokens) { token in
                    NavigationLink(value: token) {
                        MarketRow(token: token)
                    }
                    .buttonStyle(ABTPressableStyle())
                    .padding(.horizontal, 12)
                }
            }
        }
    }
}

struct MarketRow: View {
    let token: TokenInfo

    var body: some View {
        HStack(spacing: 12) {
            TokenBadge(token: token, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(token.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(token.symbol + " · " + token.chain)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
            Spacer()
            Sparkline(values: PriceSeries.values(for: token, range: .h1), color: token.change24h >= 0 ? Palette.positive : Palette.negative)
                .frame(width: 52)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.price(token.price))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(Fmt.percent(token.change24h))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(token.change24h >= 0 ? Palette.positive : Palette.negative)
            }
            .frame(width: 86, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Account switcher

struct AccountSwitcherView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    @State private var adding = false

    var body: some View {
        SheetShell(title: "Accounts", subtitle: "Switch between simulated wallets") {
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(store.accounts) { account in
                        Button {
                            store.selectAccount(account.id)
                            Haptics.tap()
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                GradientCircle(hue: account.hue, size: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(account.name)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text(Fmt.shortAddress(account.address))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Text(Fmt.fiat(account.totalValue))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Palette.textSecondary)
                                if account.id == store.selectedAccountID {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Palette.accentBright)
                                }
                            }
                            .padding(14)
                            .abtCard(radius: 18)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }

                    if adding {
                        HStack(spacing: 8) {
                            TextField("", text: $newName, prompt: Text("Account name").foregroundStyle(Palette.textTertiary))
                                .font(.system(size: 14))
                                .foregroundStyle(Palette.text)
                            Button("Add") {
                                let name = newName.isEmpty ? "Account \(store.accounts.count + 1)" : newName
                                store.addAccount(name: name)
                                newName = ""
                                adding = false
                                dismiss()
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                        .padding(14)
                        .abtCard(radius: 18)
                    } else {
                        Button {
                            adding = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                Text("Add account")
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity)
                            .background(Palette.accentDim.opacity(0.45), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(ABTPressableStyle())
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
    }
}

// MARK: - Cash

struct CashSheet: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    @State private var amount = "100"

    var body: some View {
        SheetShell(title: "Cash", subtitle: "Simulated fiat balance") {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Available")
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text(Fmt.fiat(store.account.cash))
                        .foregroundStyle(Palette.text)
                        .font(.system(size: 17, weight: .bold))
                }
                .font(.system(size: 14))

                HStack(spacing: 6) {
                    Text(Fmt.symbol)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                    TextField("", text: $amount)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Palette.text)
                        .keyboardType(.decimalPad)
                }
                .padding(.vertical, 8)

                HStack(spacing: 8) {
                    ForEach([50, 100, 250, 500], id: \.self) { value in
                        Button {
                            amount = String(value)
                        } label: {
                            Text(Fmt.currency(Double(value), decimals: 0))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Palette.cardAlt, in: Capsule())
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }

                HStack(spacing: 10) {
                    Button("Add") {
                        store.addCash(Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0)
                        Haptics.success()
                        dismiss()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Button("Withdraw") {
                        let value = Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0
                        store.addCash(-min(value, store.account.cash))
                        Haptics.tap()
                        dismiss()
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            Spacer()
        }
    }
}
