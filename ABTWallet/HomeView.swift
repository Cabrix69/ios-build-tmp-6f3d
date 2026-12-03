import SwiftUI
import UIKit

struct CoinRoute: Hashable {
    let id: String
}

// MARK: - Main

struct MainTabView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var profileStyle = ProfileStyleStore.shared
    @ObservedObject private var deposit = TradeDepositPresenter.shared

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

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar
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
            }
            // La barra vive nell'area sicura: non finisce mai sotto l'home
            // indicator e le liste ricevono da sole lo spazio giusto in fondo.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomBar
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
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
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
            // Aggiornamento automatico solo in primo piano, ogni due minuti:
            // meno rete e meno batteria rispetto al ciclo precedente.
            var announcementTick = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 120_000_000_000)
                if Task.isCancelled { break }
                await store.refreshTicker()
                await store.refreshRates()
                // Solo i dati della scheda visibile: niente fetch inutili
                // di mercati e news mentre l'utente guarda un'altra sezione.
                if tab == 2 { await store.refreshNews() }
                if tab == 0 || tab == 4 {
                    await store.refreshExtras(force: true)
                    await store.refreshMarkets(force: true)
                }
                announcementTick += 1
                if announcementTick % 3 == 0 { await store.refreshAnnouncements() }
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
        .sheet(isPresented: $deposit.isPresented) {
            TradeDepositSheet().environmentObject(store)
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
                    CosmeticAvatar(image: store.avatar, initials: store.initials, size: 32, frame: profileStyle.frame, glow: profileStyle.glow)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            StyledName(
                                text: store.profile.username.isEmpty ? "ABT Vault" : store.profile.username,
                                style: profileStyle.nameStyle,
                                size: 14
                            )
                            .lineLimit(1)
                            if profileStyle.title != .none {
                                ProfileTitleBadge(
                                    title: profileStyle.title,
                                    size: 6.5,
                                    customText: profileStyle.customTitle,
                                    customIcon: profileStyle.customIcon
                                )
                                .fixedSize()
                            }
                        }
                        Text(tabSubtitle)
                            .font(.pro(10, .medium))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Image(systemName: "chevron.down")
                        .font(.pro(9, .bold))
                        .foregroundStyle(Palette.textSecondary)
                }
                .padding(.leading, 4)
                .padding(.trailing, 10)
                .padding(.vertical, 5)
                .background {
                    ProfileBackdropFill(backdrop: profileStyle.backdrop, shape: Capsule(), scrim: 0.42)
                }
                .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())
            .contextMenu {
                Button {
                    showTools = true
                } label: {
                    Label(L10n.t("Strumenti portafoglio"), systemImage: "wrench.and.screwdriver.fill")
                }
                Button {
                    showAnalytics = true
                } label: {
                    Label(L10n.t("Analisi portafoglio"), systemImage: "chart.pie.fill")
                }
                Button {
                    store.lock()
                    Haptics.warning()
                } label: {
                    Label(L10n.t("Blocca app"), systemImage: "lock")
                }
            }

            Spacer(minLength: 6)

            RoundIconButton(systemName: "magnifyingglass") {
                showAssetSearch = true
            }
            .accessibilityLabel(L10n.t("Cerca asset", "Search assets"))
            RoundIconButton(systemName: store.hideBalances ? "eye.slash" : "eye") {
                store.toggleHidden()
                Haptics.tap()
            }
            .accessibilityLabel(store.hideBalances ? L10n.t("Mostra saldi", "Show balances") : L10n.t("Nascondi saldi", "Hide balances"))
            RoundIconButton(systemName: "gearshape") {
                openSettings()
            }
            .accessibilityLabel(L10n.t("Impostazioni", "Settings"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    private func selectTab(_ index: Int) {
        // Ritoccare il tab già aperto non fa nulla.
        guard index != tab else {
            Haptics.tap()
            return
        }
        withAnimation(.easeOut(duration: 0.18)) { tab = index }
        if index == 2 { store.markNewsSeen() }
        Haptics.selection()
    }

    private var tabSubtitle: String {
        switch tab {
        case 0: return L10n.t("Portafoglio", "Portfolio")
        case 1: return L10n.t("Liquidità")
        case 2: return L10n.t("News live")
        case 4: return L10n.t("Mercati globali", "Global markets")
        default: return L10n.t("Carte e pass")
        }
    }

    /// Barra inferiore: cinque destinazioni sempre a portata di pollice.
    private var bottomBar: some View {
        HStack(spacing: 0) {
            tabButton("Portafoglio", "Portfolio", icon: "wallet.pass.fill", index: 0)
            tabButton("Liquidità", "Cash", icon: "banknote.fill", index: 1)
            tabButton("Mercati", "Markets", icon: "chart.line.uptrend.xyaxis", index: 4)
            tabButton("Carte", "Cards", icon: "creditcard.fill", index: 3)
            tabButton("News", "News", icon: "newspaper.fill", index: 2, badge: store.unseenNewsCount)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 7)
        .background(Palette.card.opacity(0.94), in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.stroke, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.35), radius: 22, y: 12)
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    private func openSettings() {
        showSettings = true
    }

    private func tabButton(_ title: String, _ english: String, icon: String, index: Int, badge: Int = 0) -> some View {
        Button {
            selectTab(index)
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.pro(15.5, .semibold))
                        .frame(width: 46, height: 26)
                        .background {
                            if index == tab {
                                Capsule()
                                    .fill(Palette.accent.opacity(0.20))
                                    .overlay(Capsule().strokeBorder(Palette.accent.opacity(0.35), lineWidth: 1))
                            }
                        }
                    if badge > 0 {
                        Text(badge > 9 ? "9+" : "\(badge)")
                            .font(.custom("Inter-Bold", size: 8))
                            .foregroundStyle(Color(hex: 0x1B1B1F))
                            .padding(.horizontal, 3)
                            .frame(minWidth: 14, minHeight: 14)
                            .background(Palette.accentBright, in: Capsule())
                            .offset(x: 4, y: -3)
                    }
                }
                Text(L10n.t(title, english))
                    .font(.pro(9.5, index == tab ? .semibold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(index == tab ? Palette.accentBright : Palette.textTertiary)
            .contentShape(Rectangle())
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

                HStack(spacing: 10) {
                    actionButton(title: L10n.t("Fondi", "Funds"), icon: "plus", primary: true, action: onFunding)
                    actionButton(title: L10n.t("Posizione", "Position"), icon: "chart.pie.fill", primary: false, action: onAddPosition)
                    actionButton(title: L10n.t("Mercati", "Markets"), icon: "chart.bar.fill", primary: false, action: onMarkets)
                    actionButton(title: L10n.t("Converti", "Convert"), icon: "arrow.left.arrow.right", primary: false, action: onConverter)
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)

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
            Text(L10n.t("Patrimonio totale", "Total balance"))
                .font(.pro(12, .medium))
                .foregroundStyle(Palette.textSecondary)

            Text(store.hideBalances ? "••••••" : Fmt.fiat(store.netWorth))
                .font(.pro(44, .bold))
                .tracking(-1.4)
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .minimumScaleFactor(0.55)
                .lineLimit(1)
                .contentTransition(.numericText())
                .animation(Motion.gentle, value: store.netWorth)
                .padding(.top, 2)

            HStack(spacing: 8) {
                if store.costBasis > 0 {
                    Text((store.profit >= 0 ? "+" : "") + Fmt.fiat(store.profit))
                        .font(.pro(13, .semibold))
                        .foregroundStyle(store.profit >= 0 ? Palette.positive : Palette.negative)
                    ChangePill(percent: store.profitPercent, compact: true)
                } else {
                    Text(L10n.t("Nessun acquisto registrato"))
                        .font(.pro(12))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Text(Fmt.refreshLabel(store.lastMarketUpdate))
                    .font(.pro(10, .medium))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.top, 6)

            Text(L10n.t("Liquidità disponibile") + ": " + (store.hideBalances ? "••••" : Fmt.fiat(store.cashBalance)))
                .font(.pro(11, .medium))
                .foregroundStyle(Palette.textTertiary)
                .padding(.top, 8)
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
    }

    private func actionButton(title: String, icon: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.pro(17, .semibold))
                    .foregroundStyle(primary ? Color(hex: 0x1B1B1F) : Palette.text)
                    .frame(width: 52, height: 52)
                    .background(primary ? AnyShapeStyle(Palette.accentGradient) : AnyShapeStyle(Palette.card), in: Circle())
                    .overlay(Circle().stroke(primary ? Color.clear : Palette.stroke, lineWidth: 1))
                    .shadow(color: primary ? Palette.accent.opacity(0.28) : Color.black.opacity(0.18), radius: 12, y: 6)
                Text(title)
                    .font(.pro(11, .medium))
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
                                            .font(.pro(12, .semibold))
                                            .foregroundStyle(Palette.text)
                                        Spacer(minLength: 0)
                                    }
                                    Text(Fmt.price(coin.currentPrice))
                                        .font(.pro(13, .bold))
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
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.pro(11, .bold))
                    .foregroundStyle(Palette.accentBright)
            }
            ProgressView(value: progress)
                .tint(Palette.accent)
            Text((remaining > 0 ? "Mancano " : "Obiettivo raggiunto · ") + Fmt.fiat(remaining > 0 ? remaining : store.goalUSD))
                .font(.pro(10, .regular))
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
                    .font(.pro(15, .semibold))
                    .foregroundStyle(Palette.text)
                Text(store.hideBalances ? "••••" : Fmt.amount(position.amount) + " " + position.symbol)
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 3) {
                Text(store.hideBalances ? "••••" : Fmt.fiat(value))
                    .font(.pro(15, .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                if position.costBasis > 0 {
                    Text((profit >= 0 ? "+" : "") + Fmt.fiat(profit) + " · " + Fmt.percent(profitPercent))
                        .font(.pro(10, .medium))
                        .foregroundStyle(profit >= 0 ? Palette.positive : Palette.negative)
                        .lineLimit(1)
                } else {
                    Text(Fmt.price(price))
                        .font(.pro(10, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .frame(width: 130, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(position.symbol), \(Fmt.amount(position.amount)) \(position.symbol)")
        .accessibilityValue(store.hideBalances ? "Valore nascosto" : "\(Fmt.fiat(value)), \(Fmt.percent(profitPercent))")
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
                        .font(.pro(20, .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.pro(12, .bold))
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
                            .font(.pro(11, .semibold))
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
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(Fmt.refreshLabel(store.lastMarketUpdate))
                    .font(.pro(10, .regular))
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
                    .font(.pro(12, .regular))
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
                                .font(.pro(14, .semibold))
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
                        .font(.pro(12, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(18)
            } else if results.isEmpty {
                Text("Nessun risultato per “\(query)”")
                    .font(.pro(13, .regular))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(18)
            } else {
                ForEach(results) { item in
                    NavigationLink(value: CoinRoute(id: item.id)) {
                        HStack(spacing: 12) {
                            CoinBadge(symbol: item.symbol, imageURL: "", size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.symbol.uppercased())
                                    .font(.pro(14, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(item.name)
                                    .font(.pro(11, .regular))
                                    .foregroundStyle(Palette.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.pro(11, .bold))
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
                    .font(.pro(15, .semibold))
                    .foregroundStyle(Palette.text)
                Text(coin.name)
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Sparkline(values: coin.sparklineValues, color: (coin.priceChange24h ?? 0) >= 0 ? Palette.positive : Palette.negative)
                .frame(width: 52)
            VStack(alignment: .trailing, spacing: 3) {
                Text(Fmt.price(coin.currentPrice))
                    .font(.pro(14, .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(Fmt.percent(coin.priceChange24h ?? 0))
                    .font(.pro(11, .medium))
                    .foregroundStyle((coin.priceChange24h ?? 0) >= 0 ? Palette.positive : Palette.negative)
            }
            .frame(width: 100, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coin.symbolUpper), \(coin.name)")
        .accessibilityValue("\(Fmt.price(coin.currentPrice)), \(Fmt.percent(coin.priceChange24h ?? 0)) nelle 24 ore")
    }
}
