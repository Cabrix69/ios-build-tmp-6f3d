import SwiftUI

struct CoinRoute: Hashable {
    let id: String
}

// MARK: - Main

struct MainTabView: View {
    @EnvironmentObject private var store: AppStore

    @State private var tab = 0
    @State private var showSettings = false
    @State private var showFunding = false
    @State private var showAddPosition = false
    @State private var showWatch = false
    @State private var query = ""
    @State private var results: [CoinListItem] = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar
                tabs
                Group {
                    if tab == 0 {
                        PortfolioTab(
                            onAddFunds: { showFunding = true },
                            onAddPosition: { showAddPosition = true },
                            onWatch: { showWatch = true }
                        )
                    } else {
                        MarketsTab(query: $query, results: results, isSearching: isSearching)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .abtScreen()
            .navigationDestination(for: Coin.self) { coin in
                CoinDetailView(coin: coin, coinID: coin.id)
            }
            .navigationDestination(for: CoinRoute.self) { route in
                CoinDetailView(coin: nil, coinID: route.id)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(Palette.accentBright)
        .task {
            await store.refreshMarkets()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                await store.refreshMarkets(force: true)
            }
        }
        .onChange(of: query) { _, value in
            searchTask?.cancel()
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                results = []
                isSearching = false
                return
            }
            isSearching = true
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 320_000_000)
                guard !Task.isCancelled else { return }
                let found = await store.searchCatalog(trimmed)
                guard !Task.isCancelled else { return }
                results = found
                isSearching = false
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(store)
        }
        .sheet(isPresented: $showFunding) {
            FundingView().environmentObject(store)
        }
        .sheet(isPresented: $showAddPosition) {
            AddPositionView().environmentObject(store)
        }
        .sheet(isPresented: $showWatch) {
            WatchListView().environmentObject(store)
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                showSettings = true
            } label: {
                HStack(spacing: 9) {
                    AvatarView(image: store.avatar, initials: store.initials, size: 32)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .lineLimit(1)
                        Text("Portfolio")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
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

            RoundIconButton(systemName: store.hideBalances ? "eye.slash" : "eye") {
                store.toggleHidden()
                Haptics.tap()
            }
            RoundIconButton(systemName: "gearshape") {
                showSettings = true
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }

    private var tabs: some View {
        HStack(spacing: 6) {
            tabButton("Portfolio", index: 0)
            tabButton("Mercati", index: 1)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 4)
    }

    private func tabButton(_ title: String, index: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.16)) { tab = index }
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(index == tab ? Palette.text : Palette.textSecondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(index == tab ? Palette.cardAlt : Color.clear, in: Capsule())
                .overlay(Capsule().stroke(index == tab ? Palette.stroke : Color.clear, lineWidth: 1))
        }
        .buttonStyle(ABTPressableStyle())
    }
}

// MARK: - Portfolio tab

struct PortfolioTab: View {
    @EnvironmentObject private var store: AppStore
    @State private var errorDismissed = false

    var onAddFunds: () -> Void
    var onAddPosition: () -> Void
    var onWatch: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                balance

                HStack(spacing: 10) {
                    actionButton(title: "Aggiungi fondi", icon: "plus.circle.fill", primary: true, action: onAddFunds)
                    actionButton(title: "Posizione", icon: "chart.pie.fill", primary: false, action: onAddPosition)
                    actionButton(title: "Indirizzi", icon: "link", primary: false, action: onWatch)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

                if let error = store.marketError, !errorDismissed {
                    InlineBanner(kind: .error, message: error, actionTitle: "Riprova") {
                        Task { await store.refreshMarkets(force: true) }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                }

                positionsSection
                watchSection
                disclaimer
            }
            .padding(.bottom, 26)
        }
        .refreshable {
            await store.refreshAll()
        }
    }

    private var balance: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(store.displayedTotal)
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Button {
                    Task { await store.refreshAll() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                        .rotationEffect(.degrees(store.isLoadingMarkets ? 360 : 0))
                        .animation(store.isLoadingMarkets ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: store.isLoadingMarkets)
                }
                .buttonStyle(ABTPressableStyle())
            }

            HStack(spacing: 8) {
                if store.costBasis > 0 {
                    Text((store.profit >= 0 ? "+" : "") + Fmt.fiat(store.profit))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.profit >= 0 ? Palette.positive : Palette.negative)
                    ChangePill(percent: store.profitPercent, compact: true)
                } else {
                    Text("Nessun investimento registrato")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Text(Fmt.refreshLabel(store.lastMarketUpdate))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.top, 6)
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private func actionButton(title: String, icon: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(primary ? .white : Palette.text)
                    .frame(width: 42, height: 42)
                    .background(primary ? AnyShapeStyle(Palette.accentGradient) : AnyShapeStyle(Palette.cardAlt), in: Circle())
                    .overlay(Circle().stroke(primary ? Color.clear : Palette.stroke, lineWidth: 1))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var positionsSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Posizioni")
                .padding(.horizontal, 18)
                .padding(.top, 24)
                .padding(.bottom, 6)

            if store.isLoadingMarkets && store.positions.isEmpty {
                VStack(spacing: 2) {
                    SkeletonRow()
                    SkeletonRow()
                    SkeletonRow()
                }
                .padding(.top, 4)
            } else if store.positions.isEmpty {
                EmptyStateView(
                    icon: "chart.pie",
                    title: "Portafoglio vuoto",
                    message: "Aggiungi le crypto che possiedi con il prezzo di acquisto, oppure collega un indirizzo pubblico per importarle.",
                    actionTitle: "Aggiungi posizione",
                    action: onAddPosition
                )
            } else {
                VStack(spacing: 2) {
                    ForEach(store.sortedPositions) { position in
                        if let coin = store.coins.first(where: { $0.id == position.coinID }) {
                            NavigationLink(value: coin) {
                                PositionRow(position: position)
                            }
                            .buttonStyle(ABTPressableStyle())
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.removePosition(position.id)
                                } label: {
                                    Label("Rimuovi", systemImage: "trash")
                                }
                            }
                            .padding(.horizontal, 10)
                        } else {
                            PositionRow(position: position)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.removePosition(position.id)
                                    } label: {
                                        Label("Rimuovi", systemImage: "trash")
                                    }
                                }
                                .padding(.horizontal, 10)
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private var watchSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Indirizzi collegati", action: onWatch)
                .padding(.horizontal, 18)
                .padding(.top, 24)

            if store.watchAddresses.isEmpty {
                Button(action: onWatch) {
                    HStack(spacing: 12) {
                        Image(systemName: "link.badge.plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 38, height: 38)
                            .background(Palette.accentDim, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Collega un indirizzo")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text("Bitcoin, Ethereum o Solana in sola lettura")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .padding(14)
                    .abtCard(radius: 18)
                }
                .buttonStyle(ABTPressableStyle())
                .padding(.horizontal, 18)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.watchAddresses) { watch in
                        HStack(spacing: 12) {
                            Image(systemName: watch.chain == .bitcoin ? "bitcoinsign.circle.fill" : (watch.chain == .ethereum ? "diamond.fill" : "sun.max.fill"))
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                                .frame(width: 36, height: 36)
                                .background(Palette.accentDim, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(watch.label.isEmpty ? watch.chain.label : watch.label)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(Fmt.shortAddress(watch.address, keep: 6))
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            if let value = watchValue(for: watch) {
                                Text(store.hideBalances ? "••••" : Fmt.fiat(value))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                            } else {
                                Text("—")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .padding(12)
                        .abtCard(radius: 16)
                    }
                }
                .padding(.horizontal, 18)
            }

            if store.isRefreshingWatch {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(Palette.accentBright)
                    Text("Lettura degli indirizzi…")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
            } else if let error = store.watchError {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.horizontal, 20)
            }
        }
        .padding(.bottom, 4)
    }

    private func watchValue(for watch: WatchAddress) -> Double? {
        var total = 0.0
        var known = false
        for holding in store.watchHoldings where holding.sourceChain == watch.chain {
            if let value = holding.value {
                total += value
                known = true
            }
        }
        return known ? total : nil
    }

    private var disclaimer: some View {
        Text("ABT Wallet mostra solo dati pubblici e posizioni inserite da te. Non custodisce fondi, non invia transazioni e non è collegata a una carta di credito.")
            .font(.system(size: 10))
            .foregroundStyle(Palette.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 26)
            .padding(.top, 26)
    }
}

// MARK: - Position row

struct PositionRow: View {
    @EnvironmentObject private var store: AppStore
    let position: Position

    private var price: Double { store.livePrice(for: position.coinID) ?? position.lastPrice }
    private var value: Double { position.amount * price }
    private var profit: Double { value - position.costBasis }
    private var profitPercent: Double {
        guard position.costBasis > 0 else { return 0 }
        return (profit / position.costBasis) * 100
    }

    var body: some View {
        HStack(spacing: 12) {
            CoinBadge(symbol: position.symbol, imageURL: position.image)
            VStack(alignment: .leading, spacing: 3) {
                Text(position.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(store.hideBalances ? "••••" : Fmt.amount(position.amount) + " " + position.symbol)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 3) {
                Text(store.hideBalances ? "••••" : Fmt.fiat(value))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                if position.costBasis > 0 {
                    Text((profit >= 0 ? "+" : "") + Fmt.fiat(profit) + " · " + Fmt.percent(profitPercent))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(profit >= 0 ? Palette.positive : Palette.negative)
                        .lineLimit(1)
                } else {
                    Text(Fmt.price(price))
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .frame(width: 130, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

// MARK: - Markets tab

struct MarketsTab: View {
    @EnvironmentObject private var store: AppStore
    @Binding var query: String
    var results: [CoinListItem]
    var isSearching: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SearchField(text: $query)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)

                if !query.isEmpty {
                    searchList
                } else {
                    marketList
                }
            }
            .padding(.bottom, 24)
        }
        .refreshable {
            await store.refreshMarkets(force: true)
        }
    }

    private var marketList: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("Top 100 per capitalizzazione")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(Fmt.refreshLabel(store.lastMarketUpdate))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 6)

            if let error = store.marketError, store.coins.isEmpty {
                InlineBanner(kind: .error, message: error, actionTitle: "Riprova") {
                    Task { await store.refreshMarkets(force: true) }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
            }

            if store.isLoadingMarkets && store.coins.isEmpty {
                VStack(spacing: 0) {
                    SkeletonRow()
                    SkeletonRow()
                    SkeletonRow()
                    SkeletonRow()
                    SkeletonRow()
                }
            } else {
                ForEach(store.coins) { coin in
                    NavigationLink(value: coin) {
                        MarketCoinRow(coin: coin)
                    }
                    .buttonStyle(ABTPressableStyle())
                    .padding(.horizontal, 10)
                }
            }
        }
    }

    private var searchList: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isSearching {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(Palette.accentBright)
                    Text("Ricerca in corso…")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(18)
            } else if results.isEmpty {
                Text("Nessun risultato per \u{201C}\(query)\u{201D}")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(18)
            } else {
                ForEach(results) { item in
                    NavigationLink(value: CoinRoute(id: item.id)) {
                        HStack(spacing: 12) {
                            CoinBadge(symbol: item.symbol, imageURL: "", size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.symbol.uppercased())
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(item.name)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
    }
}

struct MarketCoinRow: View {
    let coin: Coin

    var body: some View {
        HStack(spacing: 12) {
            CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text(coin.symbolUpper)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(coin.name)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Sparkline(values: coin.sparklineValues, color: (coin.priceChange24h ?? 0) >= 0 ? Palette.positive : Palette.negative)
                .frame(width: 52)
            VStack(alignment: .trailing, spacing: 3) {
                Text(Fmt.price(coin.currentPrice))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(Fmt.percent(coin.priceChange24h ?? 0))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle((coin.priceChange24h ?? 0) >= 0 ? Palette.positive : Palette.negative)
            }
            .frame(width: 100, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
