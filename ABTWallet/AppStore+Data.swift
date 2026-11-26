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
            let page = try await MarketService.shared.markets(currency: currency, page: 1, perPage: 100)
            if !page.isEmpty {
                coins = page
                lastMarketUpdate = Date()
                marketError = nil
                syncPositionPrices()
                if !watchAddresses.isEmpty {
                    await refreshWatch()
                }
            } else if coins.isEmpty {
                marketError = "Nessun dato ricevuto dal servizio prezzi."
            }
        } catch {
            marketError = error.localizedDescription
        }
        isLoadingMarkets = false
    }

    func loadCoin(id: String) async -> Coin? {
        if let existing = coins.first(where: { $0.id == id }) {
            return existing
        }
        do {
            let result = try await MarketService.shared.markets(ids: [id], currency: currency)
            guard let coin = result.first else { return nil }
            coins.append(coin)
            return coin
        } catch {
            marketError = error.localizedDescription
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
        var contracts: [String] = []
        for holding in collected {
            if let contract = holding.contract, !contracts.contains(contract) {
                contracts.append(contract)
            }
        }

        var prices: [String: Double] = [:]
        if !nativeIDs.isEmpty,
           let result = try? await MarketService.shared.simplePrices(ids: nativeIDs, currency: currency) {
            for (key, value) in result where value > 0 { prices[key] = value }
        }
        if !contracts.isEmpty,
           let result = try? await MarketService.shared.tokenPrices(contracts: Array(contracts.prefix(20)), currency: currency) {
            for (key, value) in result where value > 0 { prices["eth:" + key] = value }
        }

        for index in collected.indices {
            if let contract = collected[index].contract {
                if let price = prices["eth:" + contract] {
                    collected[index].price = price
                }
            } else if let price = prices[collected[index].coinID] {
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
