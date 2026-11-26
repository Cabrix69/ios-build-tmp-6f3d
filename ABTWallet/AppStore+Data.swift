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

    /// Aggiorna i prezzi spot ogni secondo tramite il ticker pubblico.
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

    func checkAlerts() {
        guard !priceAlerts.isEmpty else { return }
        var fired: [PriceAlert] = []
        for alert in priceAlerts where alert.enabled {
            guard let price = livePrice(for: alert.coinID), price > 0 else { continue }
            let hit = alert.above ? price >= alert.targetUSD : price <= alert.targetUSD
            if hit {
                fired.append(alert)
            }
        }
        guard !fired.isEmpty else { return }
        for alert in fired {
            let current = livePrice(for: alert.coinID) ?? 0
            NotificationService.shared.notify(
                title: "\(alert.symbol) \(alert.above ? "sopra" : "sotto") \(Fmt.price(alert.targetUSD))",
                body: "Prezzo attuale: \(Fmt.price(current))"
            )
            if let index = priceAlerts.firstIndex(where: { $0.id == alert.id }) {
                priceAlerts[index].enabled = false
            }
        }
        persist()
    }

    func refreshRates() async {
        let changed = await CurrencyService.shared.refresh()
        fxRates = CurrencyService.shared.rates
        fxUpdated = CurrencyService.shared.lastUpdate
        if changed {
            persist()
        }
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
