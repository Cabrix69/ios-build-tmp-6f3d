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
    @State private var showMarkets = false
    @State private var showAnalytics = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar
                tabs
                Group {
                    if tab == 0 {
                        HomeTab(
                            onFunding: { showFunding = true },
                            onAddPosition: { showAddPosition = true },
                            onMarkets: { showMarkets = true }
                        )
                    } else if tab == 1 {
                        CashTab()
                    } else {
                        NewsTab()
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
            if UserDefaults.standard.bool(forKey: NotificationService.pendingNewsKey) {
                UserDefaults.standard.set(false, forKey: NotificationService.pendingNewsKey)
                tab = 2
                store.markNewsSeen()
            }
            await store.refreshRates()
            await store.refreshMarkets()
            await store.refreshNews()
            var seconds = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { break }
                seconds += 1
                await store.refreshTicker()
                if seconds % 60 == 0 {
                    await store.refreshMarkets(force: true)
                    await store.refreshRates()
                    await store.refreshNews()
                }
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
        .sheet(isPresented: $showMarkets) {
            MarketsView().environmentObject(store)
        }
        .sheet(isPresented: $showAnalytics) {
            AnalyticsView().environmentObject(store)
        }
        .onReceive(NotificationCenter.default.publisher(for: .abtOpenNews)) { _ in
            UserDefaults.standard.set(false, forKey: NotificationService.pendingNewsKey)
            tab = 2
            store.markNewsSeen()
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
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
                        Text(tab == 0 ? "Acquisti" : (tab == 1 ? "Liquidità" : "News live"))
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                }
                .padding(.leading, 4)
                .padding(.trailing, 11)
                .padding(.vertical, 4)
                .background(Palette.card, in: Capsule())
                .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())

            Spacer()

            RoundIconButton(systemName: "chart.pie.fill") {
                showAnalytics = true
            }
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
            tabButton("Home", index: 0)
            tabButton("Liquidità", index: 1)
            tabButton("News", index: 2, badge: store.unseenNewsCount)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 4)
    }

    private func tabButton(_ title: String, index: Int, badge: Int = 0) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.16)) { tab = index }
            if index == 2 {
                store.markNewsSeen()
            }
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(index == tab ? Palette.text : Palette.textSecondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(index == tab ? Palette.cardAlt : Color.clear, in: Capsule())
                .overlay(Capsule().stroke(index == tab ? Palette.stroke : Color.clear, lineWidth: 1))
                .overlay(alignment: .topTrailing) {
                    if badge > 0 {
                        Text(badge > 9 ? "9+" : "\(badge)")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .frame(minWidth: 15, minHeight: 15)
                            .background(Palette.negative, in: Capsule())
                            .offset(x: 5, y: -5)
                    }
                }
        }
        .buttonStyle(ABTPressableStyle())
    }
}

// MARK: - Home tab (solo acquisti)

struct HomeTab: View {
    @EnvironmentObject private var store: AppStore

    var onFunding: () -> Void
    var onAddPosition: () -> Void
    var onMarkets: () -> Void

    @State private var editing: Position?
    @State private var selling: Position?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                balance

                HStack(spacing: 10) {
                    actionButton(title: "Aggiungi fondi", icon: "plus.circle.fill", primary: true, action: onFunding)
                    actionButton(title: "Posizione", icon: "chart.pie.fill", primary: false, action: onAddPosition)
                    actionButton(title: "Mercati", icon: "chart.bar.fill", primary: false, action: onMarkets)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

                if let error = store.marketError, !store.positions.isEmpty {
                    InlineBanner(kind: .error, message: error, actionTitle: "Riprova") {
                        Task { await store.refreshMarkets(force: true) }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                }

                positionsSection
                disclaimer
            }
            .padding(.bottom, 26)
        }
        .refreshable {
            await store.refreshMarkets(force: true)
        }
        .sheet(item: $editing) { position in
            AddPositionView(editing: position).environmentObject(store)
        }
        .sheet(item: $selling) { position in
            SellView(coinID: position.coinID, symbol: position.symbol).environmentObject(store)
        }
    }

    private var balance: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(store.hideBalances ? "••••••" : Fmt.fiat(store.portfolioValue))
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            HStack(spacing: 8) {
                if store.costBasis > 0 {
                    Text((store.profit >= 0 ? "+" : "") + Fmt.fiat(store.profit))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.profit >= 0 ? Palette.positive : Palette.negative)
                    ChangePill(percent: store.profitPercent, compact: true)
                } else {
                    Text("Nessun acquisto registrato")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Text(Fmt.refreshLabel(store.lastMarketUpdate))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.top, 6)

            Text("Liquidità disponibile: " + (store.hideBalances ? "••••" : Fmt.fiat(store.cashBalance)))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.textTertiary)
                .padding(.top, 8)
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
            SectionHeader(title: "I tuoi acquisti")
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
                    title: "Nessun acquisto",
                    message: "Qui vedi solo le crypto che hai comprato e registrato. Aggiungi una posizione con quantità e prezzo di acquisto per calcolare il P&L reale.",
                    actionTitle: "Registra un acquisto",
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
                                Button {
                                    editing = position
                                } label: {
                                    Label("Modifica", systemImage: "pencil")
                                }
                                Button {
                                    selling = position
                                } label: {
                                    Label("Vendi", systemImage: "arrow.up.right")
                                }
                                removeButton(position)
                            }
                            .padding(.horizontal, 10)
                        } else {
                            PositionRow(position: position)
                                .contextMenu {
                                    Button {
                                        editing = position
                                    } label: {
                                        Label("Modifica", systemImage: "pencil")
                                    }
                                    removeButton(position)
                                }
                                .padding(.horizontal, 10)
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    @ViewBuilder
    private func removeButton(_ position: Position) -> some View {
        Button(role: .destructive) {
            store.removePosition(position.id)
        } label: {
            Label("Rimuovi", systemImage: "trash")
        }
    }

    private var disclaimer: some View {
        Text("La liquidità che hai nell'app è nel pannello “Liquidità”. ABT Wallet non custodisce fondi e non invia transazioni.")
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

// MARK: - Markets sheet

struct MarketsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var results: [CoinListItem] = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    Text("Mercati")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(Palette.cardAlt, in: Circle())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)

                SearchField(text: $query)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)

                ScrollView {
                    if query.isEmpty {
                        marketList
                    } else {
                        searchList
                    }
                }
                .refreshable {
                    await store.refreshMarkets(force: true)
                }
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
        .padding(.bottom, 20)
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
                Text("Nessun risultato per “\(query)”")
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
        .padding(.bottom, 20)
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
