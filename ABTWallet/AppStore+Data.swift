import Foundation

extension AppStore {

    // MARK: Markets

    func refreshMarkets(force: Bool = false) async {
        if isLoadingMarkets { return }
        if !force, let last = lastMarketUpdate, Date().timeIntervalSince(last) < 45, !coins.isEmpty {
            return
        }
        isLoadingMarkets = coins.isEmpty
        do {
            let page = try await MarketService.shared.markets(currency: "usd", page: 1, perPage: 100)
            if !page.isEmpty {
                coins = page
                lastMarketUpdate = Date()
                marketError = nil
                syncPositionPrices()
                recordSnapshot()
                if !watchAddresses.isEmpty {
                    await refreshWatch()
                }
            } else if coins.isEmpty {
                marketError = "Nessun dato ricevuto dal servizio prezzi."
            }
        } catch {
            if !error.isCancellation {
                marketError = error.localizedDescription
            }
        }
        isLoadingMarkets = false
    }

    /// Aggiorna i prezzi spot tramite il ticker pubblico (una volta al minuto).
    func refreshTicker() async {
        guard !coins.isEmpty, !isRefreshingTicker else { return }
        isRefreshingTicker = true
        let symbols = coins.map { $0.symbol }
        let prices = await TickerService.shared.prices(forSymbols: symbols)
        defer { isRefreshingTicker = false }
        guard !prices.isEmpty else { return }

        var updated = coins
        var changed = false
        for index in updated.indices {
            let key = updated[index].symbol.lowercased()
            if let price = prices[key], price > 0, price != updated[index].currentPrice {
                updated[index] = updated[index].withPrice(price)
                changed = true
            }
        }
        if changed {
            coins = updated
            lastMarketUpdate = Date()
            if marketError != nil {
                marketError = nil
            }
            // Aggiornamento in memoria: niente scrittura su disco ogni secondo.
            for index in positions.indices {
                if let price = livePrice(for: positions[index].coinID) {
                    positions[index].lastPrice = price
                }
            }
        }
        checkAlerts()
    }

    func checkAlerts(prices: [String: Double]? = nil) {
        checkMoveAlerts()
        guard !priceAlerts.isEmpty else { return }
        var fired: [(PriceAlert, Double)] = []
        for alert in priceAlerts where alert.enabled {
            let price = prices?[alert.coinID] ?? livePrice(for: alert.coinID)
            guard let price = price, price > 0 else { continue }
            let hit = alert.above ? price >= alert.targetUSD : price <= alert.targetUSD
            if hit {
                fired.append((alert, price))
            }
        }
        guard !fired.isEmpty else { return }
        for (alert, price) in fired {
            NotificationService.shared.notifyAlert(alert: alert, currentUSD: price)
            if let index = priceAlerts.firstIndex(where: { $0.id == alert.id }) {
                priceAlerts[index].enabled = false
            }
        }
        persist()
    }

    // MARK: News

    /// Scarica i feed RSS. Alla prima esecuzione salva il baseline senza notificare;
    /// dalle successive notifica al massimo i 3 articoli nuovi più recenti.
    func refreshNews(force: Bool = false, notify: Bool = true) async {
        if isLoadingNews { return }
        if !force, let last = newsLastUpdate, Date().timeIntervalSince(last) < 45, !newsItems.isEmpty {
            return
        }
        isLoadingNews = newsItems.isEmpty
        let fetched = await NewsService.shared.latest()
        isLoadingNews = false
        guard !fetched.isEmpty else {
            if newsItems.isEmpty {
                newsError = "Impossibile caricare le news. Controlla la connessione e riprova."
            }
            return
        }

        let baseline = newsItems.isEmpty && newsSeenIDs.isEmpty
        let known = Set(newsSeenIDs)
        let fresh = fetched.filter { !known.contains($0.id) }
        newsItems = fetched
        newsLastUpdate = Date()
        newsError = nil
        if newsLastReadAt == nil {
            newsLastReadAt = Date()
        }

        var seenList = newsSeenIDs
        var seenSet = known
        for item in fetched where !seenSet.contains(item.id) {
            seenList.append(item.id)
            seenSet.insert(item.id)
        }
        if seenList.count > 800 {
            seenList.removeFirst(seenList.count - 800)
        }
        newsSeenIDs = seenList

        // L'aggiornamento automatico non chiede il permesso notifiche: il dialogo
        // compare solo quando l'utente attiva le news o un avviso nelle impostazioni.
        if notify, !baseline, newsNotificationsEnabled {
            let cutoff = Date().addingTimeInterval(-12 * 3600)
            let recent = fresh
                .filter { $0.publishedAt > cutoff }
                .sorted { $0.publishedAt > $1.publishedAt }
            for item in recent.prefix(3) {
                NotificationService.shared.notifyNews(item)
            }
        }
        persist()
    }

    /// Aggiornamento eseguito da BGTaskScheduler quando iOS concede tempo in background.
    /// Controlla avvisi di prezzo e di movimento anche ad app chiusa, poi riprogramma i promemoria.
    func performBackgroundRefresh() async {
        let priceIDs = priceAlerts.filter { $0.enabled }.map { $0.coinID }
        let moveIDs = moveAlerts.filter { $0.enabled }.map { $0.coinID }
        let ids = Array(Set(priceIDs + moveIDs))

        if !ids.isEmpty {
            if let prices = try? await MarketService.shared.simplePrices(ids: ids, currency: "usd"),
               !prices.isEmpty {
                applyBackgroundPrices(prices)
                checkAlerts(prices: prices)
            } else {
                let symbols = Array(Set(
                    priceAlerts.filter { $0.enabled }.map { $0.symbol }
                        + moveAlerts.filter { $0.enabled }.map { $0.symbol }
                ))
                let ticker = await TickerService.shared.prices(forSymbols: symbols)
                var mapped: [String: Double] = [:]
                for alert in priceAlerts where alert.enabled {
                    if let price = ticker[alert.symbol.lowercased()], price > 0 {
                        mapped[alert.coinID] = price
                    }
                }
                for alert in moveAlerts where alert.enabled {
                    if let price = ticker[alert.symbol.lowercased()], price > 0 {
                        mapped[alert.coinID] = price
                    }
                }
                if !mapped.isEmpty {
                    applyBackgroundPrices(mapped)
                    checkAlerts(prices: mapped)
                }
            }
        }

        await refreshNews()
        persist()
        NotificationService.shared.scheduleRecurringReminders(recurringPayments)
        NotificationService.shared.scheduleWeeklySummary(enabled: dailySummary)
    }

    /// Allinea i prezzi in memoria (anche se il listino non è ancora stato scaricato)
    /// così gli avvisi di movimento possono essere valutati in background.
    private func applyBackgroundPrices(_ prices: [String: Double]) {
        var updated = coins
        for (coinID, price) in prices where price > 0 {
            if let index = updated.firstIndex(where: { $0.id == coinID }) {
                updated[index] = updated[index].withPrice(price)
            }
        }
        coins = updated
        lastMarketUpdate = Date()
    }

    func refreshRates() async {
        let changed = await CurrencyService.shared.refresh()
        fxRates = CurrencyService.shared.rates
        fxUpdated = CurrencyService.shared.lastUpdate
        if changed {
            persist()
        }
    }

    /// Sentiment, statistiche globali e gas: dati di contesto aggiornati ogni minuto.
    func refreshExtras(force: Bool = false) async {
        if !force, let last = extrasUpdated, Date().timeIntervalSince(last) < 50, fearGreed != nil {
            return
        }
        if let sentiment = await MarketExtrasService.shared.fearGreed() {
            fearGreed = sentiment
        }
        if let global = await MarketExtrasService.shared.global() {
            globalMarket = global
        }
        let gas = await MarketExtrasService.shared.gasEstimates()
        if !gas.isEmpty {
            gasEstimates = gas
        }
        extrasUpdated = Date()
    }

    func loadCoin(id: String) async -> Coin? {
        if let existing = coins.first(where: { $0.id == id }) {
            return existing
        }
        do {
            let result = try await MarketService.shared.markets(ids: [id], currency: "usd")
            guard let coin = result.first else { return nil }
            coins.append(coin)
            return coin
        } catch {
            if !error.isCancellation {
                marketError = error.localizedDescription
            }
            return nil
        }
    }

    func searchCatalog(_ query: String) async -> [CoinListItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.count >= 1 else { return [] }
        guard let list = try? await MarketService.shared.coinList() else { return [] }
        var results: [CoinListItem] = []
        for item in list {
            if item.symbol.lowercased().hasPrefix(trimmed) {
                results.append(item)
            } else if item.name.lowercased().hasPrefix(trimmed) {
                results.append(item)
            }
            if results.count >= 40 { break }
        }
        return results
    }

    // MARK: Watch addresses

    func refreshWatch() async {
        guard !watchAddresses.isEmpty else {
            watchHoldings = []
            return
        }
        isRefreshingWatch = true
        var collected: [WatchedHolding] = []
        var messages: [String] = []

        for watch in watchAddresses {
            do {
                let items = try await ChainService.shared.holdings(for: watch)
                collected.append(contentsOf: items)
            } catch {
                messages.append("\(watch.chain.label): \(error.localizedDescription)")
            }
        }

        var nativeIDs: [String] = []
        for holding in collected where holding.contract == nil {
            if !nativeIDs.contains(holding.coinID) { nativeIDs.append(holding.coinID) }
        }
        // I token ERC-20 arrivano già con il cambio in USD fornito da Blockscout.
        // Per i nativi (BTC, ETH, SOL) usiamo il prezzo spot di CoinGecko.
        var prices: [String: Double] = [:]
        if !nativeIDs.isEmpty,
           let result = try? await MarketService.shared.simplePrices(ids: nativeIDs, currency: "usd") {
            for (key, value) in result where value > 0 { prices[key] = value }
        }

        for index in collected.indices where collected[index].contract == nil {
            if let price = prices[collected[index].coinID] {
                collected[index].price = price
            }
        }

        watchHoldings = collected
        lastWatchUpdate = Date()
        watchError = messages.isEmpty ? nil : messages.joined(separator: " · ")
        isRefreshingWatch = false
    }

    func addAndRefreshWatch(chain: Chain, address: String, label: String) async {
        let watch = WatchAddress(chain: chain, address: address, label: label)
        addWatchAddress(watch)
        await refreshWatch()
    }

    // MARK: Combined refresh

    func refreshAll() async {
        await refreshMarkets(force: true)
        if !watchAddresses.isEmpty {
            await refreshWatch()
        }
        await refreshNews()
    }

    // MARK: Formatting helpers

    func valueLabel(for position: Position) -> String {
        let value = value(of: position)
        return hideBalances ? "••••" : Fmt.fiat(value)
    }

    func profitLabel(for position: Position) -> String {
        let price = livePrice(for: position.coinID) ?? position.lastPrice
        let value = position.amount * price
        let profit = value - position.costBasis
        return (profit >= 0 ? "+" : "") + Fmt.fiat(profit)
    }

    func watchRows() -> [WatchedHolding] {
        return watchHoldings.sorted { ($0.value ?? 0) > ($1.value ?? 0) }
    }
}
