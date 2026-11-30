import SwiftUI

struct CoinRoute: Hashable {
    let id: String
}

// MARK: - Main

struct MainTabView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var profileStyle = ProfileStyleStore.shared

    /// Ricordata anche dopo la chiusura dell'app, così si riapre l'ultima scheda.
    @SceneStorage("abt.main.tab") private var tab = 0
    @State private var showSettings = false
    @State private var showFunding = false
    @State private var showAddPosition = false
    @State private var showMarkets = false
    @State private var showAnalytics = false
    @State private var showConverter = false
    @State private var showTools = false
    @State private var showTour = false
    @State private var showAssetSearch = false
    @Namespace private var tabNamespace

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
                            onMarkets: { showMarkets = true },
                            onConverter: { showConverter = true }
                        )
                    } else if tab == 1 {
                        CashTab()
                    } else if tab == 2 {
                        NewsTab()
                    } else if tab == 4 {
                        TradingDeskView()
                    } else {
                        WalletCardsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.bottom, 52)
            }
            .overlay(alignment: .bottom) {
                AssetSearchBar { showAssetSearch = true }
                    .environmentObject(store)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
                    .background(Color.clear)
                    .compositingGroup()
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
        .fullScreenCover(isPresented: $showAssetSearch) {
            AssetSearchView()
                .environmentObject(store)
        }
        .task {
            SpotlightService.reindex(store.payments)
            if UserDefaults.standard.bool(forKey: NotificationService.pendingPayKey) {
                UserDefaults.standard.set(false, forKey: NotificationService.pendingPayKey)
                tab = 3
            }
            if UserDefaults.standard.bool(forKey: NotificationService.pendingNewsKey) {
                UserDefaults.standard.set(false, forKey: NotificationService.pendingNewsKey)
                tab = 2
                store.markNewsSeen()
            }
            await store.refreshRates()
            await store.refreshMarkets()
            await store.refreshNews()
            await store.refreshAnnouncements()
            await store.refreshExtras()
            // Aggiornamento automatico ogni 60 secondi: un solo ciclo al minuto
            // evita richieste e ridisegni continui che rendevano l'app laggosa.
            var announcementTick = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                await store.refreshTicker()
                await store.refreshRates()
                await store.refreshNews()
                await store.refreshExtras(force: true)
                await store.refreshMarkets(force: true)
                announcementTick += 1
                if announcementTick % 5 == 0 { await store.refreshAnnouncements() }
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
        .sheet(isPresented: $showConverter) {
            ConverterView().environmentObject(store)
        }
        .sheet(isPresented: $showTools) {
            PortfolioToolsView().environmentObject(store)
        }
        .onReceive(NotificationCenter.default.publisher(for: .abtOpenNews)) { _ in
            UserDefaults.standard.set(false, forKey: NotificationService.pendingNewsKey)
            tab = 2
            store.markNewsSeen()
        }
        .onReceive(NotificationCenter.default.publisher(for: .abtOpenPay)) { _ in
            UserDefaults.standard.set(false, forKey: NotificationService.pendingPayKey)
            tab = 3
        }
        .onReceive(NotificationCenter.default.publisher(for: .abtShowTour)) { _ in
            showTour = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .abtQuickAction)) { note in
            guard let action = note.object as? String else { return }
            switch action {
            case "convert": showConverter = true
            case "cards", "pay": tab = 3
            case "tools": showTools = true
            default: break
            }
        }
        .overlay {
            if showTour {
                OnboardingTourView {
                    withAnimation(.easeInOut(duration: 0.2)) { showTour = false }
                    UISound.play()
                }
                .transition(.opacity)
                .zIndex(6)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                openSettings()
            } label: {
                HStack(spacing: 9) {
                    CosmeticAvatar(image: store.avatar, initials: store.initials, size: 32, frame: profileStyle.frame)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .lineLimit(1)
                        Text(tabSubtitle)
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
                .background(
                    LinearGradient(
                        colors: [Palette.card.opacity(0.95), Palette.cardAlt.opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .overlay(Capsule().stroke(Palette.accentBright.opacity(0.35), lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())
            .contextMenu {
                Button {
                    showTools = true
                } label: {
                    Label(L10n.t("Strumenti portafoglio"), systemImage: "wrench.and.screwdriver.fill")
                }
                Button {
                    store.lock()
                    Haptics.warning()
                } label: {
                    Label(L10n.t("Blocca app"), systemImage: "lock")
                }
            }

            Spacer()

            RoundIconButton(systemName: "magnifyingglass") {
                showAssetSearch = true
            }
            RoundIconButton(systemName: "chart.pie.fill") {
                showAnalytics = true
            }
            RoundIconButton(systemName: store.hideBalances ? "eye.slash" : "eye") {
                store.toggleHidden()
                Haptics.tap()
            }
            RoundIconButton(systemName: "gearshape") {
                openSettings()
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }

    private func selectTab(_ index: Int) {
        // Ritoccare il tab già aperto non fa nulla.
        guard index != tab else {
            Haptics.tap()
            return
        }
        withAnimation(.easeOut(duration: 0.16)) { tab = index }
        if index == 2 { store.markNewsSeen() }
        Haptics.tap()
    }

    private var tabSubtitle: String {
        switch tab {
        case 0: return L10n.t("Acquisti")
        case 1: return L10n.t("Liquidità")
        case 2: return L10n.t("News live")
        case 4: return L10n.t("Mercati globali", "Global markets")
        default: return L10n.t("Carte e pass")
        }
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            tabButton(L10n.t("Home", "Home"), index: 0, icon: "house.fill")
            tabButton(L10n.t("Liquidità", "Cash"), index: 1, icon: "banknote.fill")
            tabButton(L10n.t("News"), index: 2, icon: "newspaper.fill", badge: store.unseenNewsCount)
            tabButton(L10n.t("Carte", "Cards"), index: 3, icon: "creditcard.fill")
            tabButton(L10n.t("Trade", "Trade"), index: 4, icon: "chart.line.uptrend.xyaxis")
        }
        .padding(4)
        .abtGlass(Capsule())
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
        .simultaneousGesture(
            DragGesture(minimumDistance: 18)
                .onEnded { value in
                    let dx = value.translation.width
                    guard abs(dx) > 30, abs(dx) > abs(value.translation.height) else { return }
                    if dx < 0, tab < 4 { selectTab(tab + 1) }
                    if dx > 0, tab > 0 { selectTab(tab - 1) }
                }
        )
    }

    private func openSettings() {
        showSettings = true
    }


    private func tabButton(_ title: String, index: Int, icon: String, badge: Int = 0) -> some View {
        Button {
            selectTab(index)
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 9.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(index == tab ? Palette.accentBright : Palette.textTertiary)
            .padding(.vertical, 7)
            .background {
                if index == tab {
                    Capsule()
                        .fill(Palette.accent.opacity(0.20))
                        .overlay(Capsule().strokeBorder(Palette.accentBright.opacity(0.45), lineWidth: 1))
                        .matchedGeometryEffect(id: "selectedTab", in: tabNamespace)
                        .shadow(color: Palette.accent.opacity(0.35), radius: 8)
                }
            }
            .overlay(alignment: .topTrailing) {
                if badge > 0 {
                    Text(badge > 9 ? "9+" : "\(badge)")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 15, minHeight: 15)
                        .background(Palette.negative, in: Capsule())
                        .offset(x: -4, y: 1)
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
    var onConverter: () -> Void

    @State private var editing: Position?
    @State private var selling: Position?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                balance

                HStack(spacing: 8) {
                    actionButton(title: L10n.t("Fondi", "Funds"), icon: "plus.circle.fill", primary: true, action: onFunding)
                    actionButton(title: L10n.t("Posizione", "Position"), icon: "chart.pie.fill", primary: false, action: onAddPosition)
                    actionButton(title: L10n.t("Mercati", "Markets"), icon: "chart.bar.fill", primary: false, action: onMarkets)
                    actionButton(title: L10n.t("Converti", "Convert"), icon: "arrow.left.arrow.right", primary: false, action: onConverter)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

                if !store.unreadAnnouncements.isEmpty {
                    AnnouncementBanner()
                        .environmentObject(store)
                        .padding(.horizontal, 18)
                        .padding(.top, 14)
                }

                MarketPulseCard()
                    .padding(.horizontal, 18)
                    .padding(.top, 14)

                if store.goalUSD > 0 {
                    goalCard
                        .padding(.horizontal, 18)
                        .padding(.top, 12)
                }

                if let error = store.marketError, !store.positions.isEmpty {
                    InlineBanner(kind: .error, message: error, actionTitle: "Riprova") {
                        Task { await store.refreshMarkets(force: true) }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                }

                favoritesSection
                positionsSection
            }
            .padding(.bottom, 26)
        }
        .refreshable {
            await store.refreshMarkets(force: true)
            await store.refreshAnnouncements()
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
                .contentTransition(.numericText())
                .animation(Motion.gentle, value: store.portfolioValue)

            HStack(spacing: 8) {
                if store.costBasis > 0 {
                    Text((store.profit >= 0 ? "+" : "") + Fmt.fiat(store.profit))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.profit >= 0 ? Palette.positive : Palette.negative)
                    ChangePill(percent: store.profitPercent, compact: true)
                } else {
                    Text(L10n.t("Nessun acquisto registrato"))
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Text(Fmt.refreshLabel(store.lastMarketUpdate))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.top, 6)

            Text(L10n.t("Liquidità disponibile") + ": " + (store.hideBalances ? "••••" : Fmt.fiat(store.cashBalance)))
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

    @ViewBuilder
    private var favoritesSection: some View {
        if !store.favoriteCoins.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Preferiti")
                    .padding(.horizontal, 18)
                    .padding(.top, 24)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.favoriteCoins) { coin in
                            NavigationLink(value: coin) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 7) {
                                        CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 24)
                                        Text(coin.symbolUpper)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Spacer(minLength: 0)
                                    }
                                    Text(Fmt.price(coin.currentPrice))
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(Palette.text)
                                        .monospacedDigit()
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                    ChangePill(percent: coin.priceChange24h ?? 0, compact: true)
                                }
                                .padding(12)
                                .frame(width: 146, alignment: .leading)
                                .abtCard(radius: 16)
                            }
                            .buttonStyle(ABTPressableStyle())
                            .contextMenu {
                                Button {
                                    store.toggleFavorite(coin.id)
                                    Haptics.tap()
                                } label: {
                                    Label("Rimuovi dai preferiti", systemImage: "star.slash")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                }
            }
        }
    }

    private var goalCard: some View {
        let progress = min(1, store.portfolioValue / max(store.goalUSD, 1))
        let remaining = max(0, store.goalUSD - store.portfolioValue)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Obiettivo", systemImage: "target")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.accentBright)
            }
            ProgressView(value: progress)
                .tint(Palette.accent)
            Text((remaining > 0 ? "Mancano " : "Obiettivo raggiunto · ") + Fmt.fiat(remaining > 0 ? remaining : store.goalUSD))
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(14)
        .abtCard(radius: 16)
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
    @State private var filter: MarketsFilter = .top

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

                filterChips
                    .padding(.bottom, 8)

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

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(MarketsFilter.allCases) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) { filter = item }
                        Haptics.tap()
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(item == filter ? Palette.bg : Palette.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(item == filter ? Palette.accentBright : Palette.card, in: Capsule())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.horizontal, 18)
        }
    }

    private var marketList: some View {
        VStack(alignment: .leading, spacing: 2) {
            VStack(spacing: 10) {
                MarketPulseCard()
                GasCard()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 8)

            HStack {
                Text(filter == .top ? "Top 100 per capitalizzazione" : filter.rawValue)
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
            } else if filter == .favorites && visibleCoins.isEmpty {
                Text("Tocca la stella accanto a una crypto per aggiungerla ai preferiti.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
            } else {
                ForEach(visibleCoins) { coin in
                    HStack(spacing: 0) {
                        NavigationLink(value: coin) {
                            MarketCoinRow(coin: coin)
                        }
                        .buttonStyle(ABTPressableStyle())
                        Button {
                            store.toggleFavorite(coin.id)
                            Haptics.tap()
                        } label: {
                            Image(systemName: store.isFavorite(coin.id) ? "star.fill" : "star")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(store.isFavorite(coin.id) ? Palette.accentBright : Palette.textTertiary)
                                .frame(width: 32, height: 40)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(ABTPressableStyle())
                        .padding(.trailing, 8)
                    }
                }
            }
        }
        .padding(.bottom, 20)
    }

    private var visibleCoins: [Coin] {
        switch filter {
        case .top:
            return store.coins
        case .gainers:
            return store.coins
                .filter { ($0.priceChange24h ?? 0) > 0 }
                .sorted { ($0.priceChange24h ?? 0) > ($1.priceChange24h ?? 0) }
                .prefix(30)
                .map { $0 }
        case .losers:
            return store.coins
                .filter { ($0.priceChange24h ?? 0) < 0 }
                .sorted { ($0.priceChange24h ?? 0) < ($1.priceChange24h ?? 0) }
                .prefix(30)
                .map { $0 }
        case .favorites:
            return store.favoriteCoins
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

enum MarketsFilter: String, CaseIterable, Identifiable {
    case top = "Top 100"
    case gainers = "In rialzo"
    case losers = "In calo"
    case favorites = "Preferiti"

    var id: String { rawValue }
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
