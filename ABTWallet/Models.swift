import Foundation
import SwiftUI
import UIKit

// MARK: - Market

struct Coin: Codable, Identifiable, Hashable {
    struct Sparkline: Codable, Hashable {
        let price: [Double]?
    }

    let id: String
    let symbol: String
    let name: String
    let image: String
    let currentPrice: Double
    let marketCap: Double?
    let marketCapRank: Int?
    let totalVolume: Double?
    let high24h: Double?
    let low24h: Double?
    let priceChange24h: Double?
    let priceChange7d: Double?
    let sparkline: Sparkline?

    enum CodingKeys: String, CodingKey {
        case id, symbol, name, image
        case currentPrice = "current_price"
        case marketCap = "market_cap"
        case marketCapRank = "market_cap_rank"
        case totalVolume = "total_volume"
        case high24h = "high_24h"
        case low24h = "low_24h"
        case priceChange24h = "price_change_24h"
        case priceChange7d = "price_change_percentage_7d_in_currency"
        case sparkline = "sparkline_in_7d"
    }

    var sparklineValues: [Double] {
        return sparkline?.price ?? []
    }

    func withPrice(_ price: Double) -> Coin {
        return Coin(
            id: id,
            symbol: symbol,
            name: name,
            image: image,
            currentPrice: price,
            marketCap: marketCap,
            marketCapRank: marketCapRank,
            totalVolume: totalVolume,
            high24h: high24h,
            low24h: low24h,
            priceChange24h: priceChange24h,
            priceChange7d: priceChange7d,
            sparkline: sparkline
        )
    }

    var symbolUpper: String {
        return symbol.uppercased()
    }

    static func placeholder(id: String, symbol: String, name: String, price: Double) -> Coin {
        return Coin(
            id: id,
            symbol: symbol,
            name: name,
            image: "",
            currentPrice: price,
            marketCap: nil,
            marketCapRank: nil,
            totalVolume: nil,
            high24h: nil,
            low24h: nil,
            priceChange24h: nil,
            priceChange7d: nil,
            sparkline: nil
        )
    }
}

enum ChartRange: String, CaseIterable, Identifiable {
    case day = "1D"
    case week = "7D"
    case month = "30D"
    case year = "1Y"

    var id: String { rawValue }

    var days: Int {
        switch self {
        case .day: return 1
        case .week: return 7
        case .month: return 30
        case .year: return 365
        }
    }
}

// MARK: - Portfolio

struct Position: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var name: String
    var image: String
    var amount: Double
    var costBasis: Double
    var lastPrice: Double
    var date: Date
    var note: String

    var currentValue: Double { amount * lastPrice }

    var profit: Double { currentValue - costBasis }

    var profitPercent: Double {
        guard costBasis > 0 else { return 0 }
        return (profit / costBasis) * 100
    }
}

struct CashEntry: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var amount: Double
    var date: Date = Date()
    var note: String
}

struct ValueSnapshot: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var date: Date
    var valueUSD: Double
}

enum CostMethod: String, Codable, CaseIterable, Identifiable {
    case average, fifo, lifo

    var id: String { rawValue }

    var label: String {
        switch self {
        case .average: return "Costo medio"
        case .fifo: return "FIFO"
        case .lifo: return "LIFO"
        }
    }
}

struct RealizedGain: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var amount: Double
    var proceedsUSD: Double
    var costUSD: Double
    var date: Date = Date()
    var method: String

    var gainUSD: Double { proceedsUSD - costUSD }

    var gainPercent: Double {
        guard costUSD > 0 else { return 0 }
        return gainUSD / costUSD * 100
    }
}

struct PriceAlert: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var targetUSD: Double
    var above: Bool
    var enabled: Bool = true
    var createdAt: Date = Date()
}

enum Chain: String, Codable, CaseIterable, Identifiable {
    case bitcoin
    case ethereum
    case polygon
    case arbitrum
    case base
    case optimism
    case solana

    var id: String { rawValue }

    var isEVM: Bool {
        switch self {
        case .ethereum, .polygon, .arbitrum, .base, .optimism: return true
        case .bitcoin, .solana: return false
        }
    }

    var label: String {
        switch self {
        case .bitcoin: return "Bitcoin"
        case .ethereum: return "Ethereum"
        case .polygon: return "Polygon"
        case .arbitrum: return "Arbitrum"
        case .base: return "Base"
        case .optimism: return "Optimism"
        case .solana: return "Solana"
        }
    }

    var nativeCoinID: String {
        switch self {
        case .bitcoin: return "bitcoin"
        case .polygon: return "matic-network"
        case .ethereum, .arbitrum, .base, .optimism: return "ethereum"
        case .solana: return "solana"
        }
    }

    var nativeSymbol: String {
        switch self {
        case .bitcoin: return "BTC"
        case .polygon: return "POL"
        case .ethereum, .arbitrum, .base, .optimism: return "ETH"
        case .solana: return "SOL"
        }
    }

    var nativeName: String {
        switch self {
        case .bitcoin: return "Bitcoin"
        case .polygon: return "Polygon"
        case .ethereum, .arbitrum, .base, .optimism: return "Ethereum"
        case .solana: return "Solana"
        }
    }

    var placeholder: String {
        switch self {
        case .bitcoin: return "bc1... oppure 1... / 3..."
        case .ethereum, .polygon, .arbitrum, .base, .optimism: return "0x..."
        case .solana: return "Base58, 32-44 caratteri"
        }
    }

    var explorer: String {
        switch self {
        case .bitcoin: return "https://blockstream.info/address/"
        case .ethereum: return "https://eth.blockscout.com/address/"
        case .polygon: return "https://polygonscan.com/address/"
        case .arbitrum: return "https://arbiscan.io/address/"
        case .base: return "https://basescan.org/address/"
        case .optimism: return "https://optimistic.etherscan.io/address/"
        case .solana: return "https://solscan.io/account/"
        }
    }

    var rpcURL: String? {
        switch self {
        case .polygon: return "https://polygon-bor-rpc.publicnode.com"
        case .arbitrum: return "https://arb1.arbitrum.io/rpc"
        case .base: return "https://mainnet.base.org"
        case .optimism: return "https://mainnet.optimism.io"
        default: return nil
        }
    }
}

struct WatchAddress: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var chain: Chain
    var address: String
    var label: String
    var addedAt: Date = Date()
}

struct WatchedHolding: Identifiable, Codable, Hashable {
    var id: String
    var coinID: String
    var symbol: String
    var name: String
    var amount: Double
    var price: Double?
    var sourceChain: Chain
    var contract: String? = nil

    var value: Double? {
        guard let price = price else { return nil }
        return amount * price
    }
}

// MARK: - Profile

struct Profile: Codable, Hashable {
    var username: String
    var createdAt: Date

    static let empty = Profile(username: "", createdAt: Date())
}

// MARK: - Store

@MainActor
final class AppStore: ObservableObject {

    static let shared = AppStore()

    // Profilo e contenuti
    @Published var profile: Profile = .empty
    @Published var positions: [Position] = []
    @Published var cashEntries: [CashEntry] = []
    @Published var history: [ValueSnapshot] = []
    @Published var priceAlerts: [PriceAlert] = []
    @Published var newsItems: [NewsItem] = []
    @Published var newsLastUpdate: Date?
    @Published var newsLastReadAt: Date?
    @Published var newsError: String?
    @Published var isLoadingNews = false
    @Published var newsNotificationsEnabled = true
    var newsSeenIDs: [String] = []
    @Published var realizedGains: [RealizedGain] = []
    @Published var costMethod: CostMethod = .average
    @Published var goalUSD: Double = 0
    @Published var dailySummary = false
    @Published var watchAddresses: [WatchAddress] = []
    @Published var watchHoldings: [WatchedHolding] = []
    @Published var avatar: UIImage?
    @Published var favoriteIDs: [String] = []

    // Contesto di mercato (non persistito)
    @Published var fearGreed: FearGreed?
    @Published var globalMarket: GlobalMarket?
    @Published var gasEstimates: [GasEstimate] = []
    @Published var extrasUpdated: Date?

    // Stato applicazione
    @Published var hasProfile = false
    @Published var isUnlocked = false
    @Published var faceIDEnabled = false
    @Published var hideBalances = false
    @Published var currency = "usd"
    @Published var accentHex: UInt32 = ThemeConfig.defaultAccent
    @Published var pureBlack = false
    @Published var themeMode = 0
    @Published var lockDelay = 0
    @Published var backgroundImage: UIImage?

    // Cambi
    @Published var fxRates: [String: Double] = ["USD": 1]
    @Published var fxUpdated: Date?

    // Mercato
    @Published var coins: [Coin] = []
    @Published var isLoadingMarkets = false
    @Published var isRefreshingTicker = false
    @Published var marketError: String?
    @Published var lastMarketUpdate: Date?

    // Watch
    @Published var isRefreshingWatch = false
    @Published var watchError: String?
    @Published var lastWatchUpdate: Date?

    private let dataURL: URL
    private let avatarURL: URL
    private let backgroundURL: URL
    private var refreshedAt: Date?

    private struct Snapshot: Codable {
        var profile: Profile
        var positions: [Position]
        var cashEntries: [CashEntry]?
        var watchAddresses: [WatchAddress]
        var watchHoldings: [WatchedHolding]
        var favoriteIDs: [String]?
        var faceIDEnabled: Bool
        var hideBalances: Bool
        var currency: String
        var accentHex: UInt32?
        var pureBlack: Bool?
        var rates: [String: Double]?
        var ratesDate: Date?
        var history: [ValueSnapshot]?
        var priceAlerts: [PriceAlert]?
        var lockDelay: Int?
        var themeMode: Int?
        var realizedGains: [RealizedGain]?
        var costMethod: CostMethod?
        var goalUSD: Double?
        var dailySummary: Bool?
        var newsItems: [NewsItem]?
        var newsLastUpdate: Date?
        var newsLastReadAt: Date?
        var newsNotificationsEnabled: Bool?
        var newsSeenIDs: [String]?
    }

    init() {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        dataURL = directory.appendingPathComponent("abt-tracker.json")
        avatarURL = directory.appendingPathComponent("abt-avatar.jpg")
        backgroundURL = directory.appendingPathComponent("abt-background.jpg")
        load()
        fxRates = CurrencyService.shared.rates
        fxUpdated = CurrencyService.shared.lastUpdate
        ThemeConfig.apply(accentHex: accentHex, pureBlack: pureBlack, mode: themeMode)
        if let data = try? Data(contentsOf: backgroundURL), let image = UIImage(data: data) {
            backgroundImage = image
            ThemeConfig.backgroundImage = image
        }
    }

    // MARK: Derived

    var coinMap: [String: Coin] {
        var map: [String: Coin] = [:]
        for coin in coins { map[coin.id] = coin }
        return map
    }

    func livePrice(for coinID: String) -> Double? {
        return coinMap[coinID]?.currentPrice
    }

    var displayRate: Double {
        return CurrencyService.shared.rate(for: currency)
    }

    func toUSD(_ display: Double) -> Double {
        let rate = displayRate
        return rate > 0 ? display / rate : display
    }

    func value(of position: Position) -> Double {
        let price = livePrice(for: position.coinID) ?? position.lastPrice
        return position.amount * price
    }

    var portfolioValue: Double {
        var total = 0.0
        for position in positions { total += value(of: position) }
        return total
    }

    var cashBalance: Double {
        var total = 0.0
        for entry in cashEntries { total += entry.amount }
        return total
    }

    var cashTotal: Double {
        return cashBalance + (watchValue ?? 0)
    }

    var watchValue: Double? {
        var total = 0.0
        var known = false
        for holding in watchHoldings {
            if let value = holding.value {
                total += value
                known = true
            }
        }
        return known ? total : nil
    }

    var totalValue: Double {
        return portfolioValue + (watchValue ?? 0)
    }

    var costBasis: Double {
        var total = 0.0
        for position in positions { total += position.costBasis }
        return total
    }

    var profit: Double {
        return portfolioValue - costBasis
    }

    var profitPercent: Double {
        guard costBasis > 0 else { return 0 }
        return (profit / costBasis) * 100
    }

    var displayedTotal: String {
        hideBalances ? "••••••" : Fmt.fiat(totalValue)
    }

    func displayedValue(_ value: Double) -> String {
        hideBalances ? "••••" : Fmt.fiat(value)
    }

    func symbol(for coinID: String) -> String {
        return coinMap[coinID]?.symbolUpper ?? coinID.uppercased()
    }

    var sortedPositions: [Position] {
        return positions.sorted { value(of: $0) > value(of: $1) }
    }

    // MARK: Profile lifecycle

    func createProfile(username: String, password: String, faceID: Bool, avatar image: UIImage?) {
        profile = Profile(username: username, createdAt: Date())
        Keychain.savePassword(password, for: "primary")
        hasProfile = true
        faceIDEnabled = faceID && Biometrics.available
        if let image = image {
            saveAvatar(image)
        }
        isUnlocked = true
        persist()
    }

    func updateUsername(_ name: String) {
        profile.username = name
        persist()
    }

    func changePassword(current: String, new: String) -> Bool {
        guard Keychain.verify(current, for: "primary") else { return false }
        Keychain.savePassword(new, for: "primary")
        return true
    }

    func unlock(with password: String) -> Bool {
        guard Keychain.verify(password, for: "primary") else { return false }
        isUnlocked = true
        return true
    }

    func lock() {
        isUnlocked = false
    }

    var accentColorValue: Color {
        return Color(hex: accentHex)
    }

    var initials: String {
        let name = profile.username.trimmingCharacters(in: .whitespaces)
        guard let first = name.first else { return "AB" }
        return String(first).uppercased()
    }

    func saveAvatar(_ image: UIImage) {
        avatar = image
        guard let data = image.jpegData(compressionQuality: 0.85) else { return }
        try? data.write(to: avatarURL, options: .atomic)
    }

    // MARK: Positions

    func addCash(_ amount: Double, note: String) {
        guard amount != 0 else { return }
        cashEntries.insert(CashEntry(amount: amount, note: note), at: 0)
        persist()
    }

    func removeCashEntry(_ id: UUID) {
        cashEntries.removeAll { $0.id == id }
        persist()
    }

    /// Registra un acquisto e scala il costo dalla liquidità dichiarata.
    func registerPurchase(coin: Coin, amount: Double, costBasis: Double, date: Date, note: String) {
        let position = Position(
            coinID: coin.id,
            symbol: coin.symbolUpper,
            name: coin.name,
            image: coin.image,
            amount: amount,
            costBasis: costBasis,
            lastPrice: coin.currentPrice,
            date: date,
            note: note
        )
        positions.append(position)
        if costBasis > 0 {
            let label = note.isEmpty ? "Acquisto \(coin.symbolUpper)" : "Acquisto \(coin.symbolUpper) · \(note)"
            cashEntries.insert(CashEntry(amount: -costBasis, note: label), at: 0)
        }
        syncPositionPrices()
        persist()
    }

    func addPosition(coin: Coin, amount: Double, costBasis: Double, date: Date, note: String) {
        let position = Position(
            coinID: coin.id,
            symbol: coin.symbolUpper,
            name: coin.name,
            image: coin.image,
            amount: amount,
            costBasis: costBasis,
            lastPrice: coin.currentPrice,
            date: date,
            note: note
        )
        positions.append(position)
        persist()
    }

    func updatePosition(_ position: Position) {
        guard let index = positions.firstIndex(where: { $0.id == position.id }) else { return }
        positions[index] = position
        persist()
    }

    func removePosition(_ id: UUID) {
        positions.removeAll { $0.id == id }
        persist()
    }

    /// Aggiorna i prezzi salvati nelle posizioni con i dati di mercato correnti.
    func syncPositionPrices() {
        var changed = false
        for index in positions.indices {
            if let price = livePrice(for: positions[index].coinID), price > 0, price != positions[index].lastPrice {
                positions[index].lastPrice = price
                changed = true
            }
        }
        if changed { persist() }
    }

    // MARK: Watch addresses

    func addWatchAddress(_ watch: WatchAddress) {
        watchAddresses.append(watch)
        persist()
    }

    func removeWatchAddress(_ id: UUID) {
        watchAddresses.removeAll { $0.id == id }
        persist()
    }

    func setWatchHoldings(_ holdings: [WatchedHolding]) {
        watchHoldings = holdings
        lastWatchUpdate = Date()
        persist()
    }

    // MARK: Preferiti

    func isFavorite(_ coinID: String) -> Bool {
        return favoriteIDs.contains(coinID)
    }

    func toggleFavorite(_ coinID: String) {
        if let index = favoriteIDs.firstIndex(of: coinID) {
            favoriteIDs.remove(at: index)
        } else {
            favoriteIDs.append(coinID)
        }
        persist()
    }

    var favoriteCoins: [Coin] {
        return favoriteIDs.compactMap { id in coins.first(where: { $0.id == id }) }
    }

    var topGainer: Coin? {
        return coins.filter { ($0.priceChange24h ?? 0) > 0 }
            .max { ($0.priceChange24h ?? 0) < ($1.priceChange24h ?? 0) }
    }

    // MARK: Settings

    func toggleHidden() {
        hideBalances.toggle()
        persist()
    }

    func setCurrency(_ code: String) {
        currency = code.lowercased()
        Fmt.code = currency
        persist()
    }

    func setAccentColor(_ color: Color) {
        accentHex = color.hexRGB
        ThemeConfig.apply(accentHex: accentHex, pureBlack: pureBlack, mode: themeMode)
        persist()
    }

    func setPureBlack(_ enabled: Bool) {
        pureBlack = enabled
        themeMode = enabled ? 1 : 0
        ThemeConfig.apply(accentHex: accentHex, pureBlack: pureBlack, mode: themeMode)
        persist()
    }

    func setThemeMode(_ mode: Int) {
        themeMode = mode
        pureBlack = mode == 1
        ThemeConfig.apply(accentHex: accentHex, pureBlack: pureBlack, mode: themeMode)
        persist()
    }

    func setLockDelay(_ seconds: Int) {
        lockDelay = seconds
        persist()
    }

    func setBackgroundImage(_ image: UIImage?) {
        backgroundImage = image
        ThemeConfig.backgroundImage = image
        if let image = image, let data = image.jpegData(compressionQuality: 0.85) {
            try? data.write(to: backgroundURL, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: backgroundURL)
        }
    }

    // MARK: Alerts

    func addAlert(coin: Coin, targetUSD: Double, above: Bool) {
        priceAlerts.insert(
            PriceAlert(coinID: coin.id, symbol: coin.symbolUpper, targetUSD: targetUSD, above: above),
            at: 0
        )
        persist()
        NotificationService.shared.requestPermission()
    }

    func removeAlert(_ id: UUID) {
        priceAlerts.removeAll { $0.id == id }
        persist()
    }

    func toggleAlert(_ id: UUID) {
        guard let index = priceAlerts.firstIndex(where: { $0.id == id }) else { return }
        priceAlerts[index].enabled.toggle()
        persist()
    }

    // MARK: News

    var unseenNewsCount: Int {
        let readAt = newsLastReadAt ?? .distantPast
        return newsItems.filter { $0.publishedAt > readAt }.count
    }

    func setNewsNotifications(_ enabled: Bool) {
        newsNotificationsEnabled = enabled
        persist()
        if enabled {
            NotificationService.shared.requestPermission()
        }
    }

    func markNewsSeen() {
        newsLastReadAt = Date()
        persist()
    }

    // MARK: Selling

    var realizedProfit: Double {
        return realizedGains.reduce(0) { $0 + $1.gainUSD }
    }

    func estimatedCost(coinID: String, amount: Double) -> Double {
        let owned = positions.filter { $0.coinID == coinID }
        let totalUnits = owned.reduce(0) { $0 + $1.amount }
        guard amount > 0, totalUnits > 0 else { return 0 }
        let capped = min(amount, totalUnits)
        switch costMethod {
        case .average:
            let totalCost = owned.reduce(0) { $0 + $1.costBasis }
            return totalCost / totalUnits * capped
        case .fifo, .lifo:
            var lots = owned
            lots.sort { costMethod == .fifo ? $0.date < $1.date : $0.date > $1.date }
            var remaining = capped
            var cost = 0.0
            for lot in lots {
                guard remaining > 0 else { break }
                let units = min(remaining, lot.amount)
                let unitCost = lot.amount > 0 ? lot.costBasis / lot.amount : 0
                cost += units * unitCost
                remaining -= units
            }
            return cost
        }
    }

    @discardableResult
    func sell(coinID: String, symbol: String, amount: Double, priceUSD: Double, feeUSD: Double, date: Date) -> Bool {
        let owned = positions.filter { $0.coinID == coinID }
        let totalUnits = owned.reduce(0) { $0 + $1.amount }
        guard amount > 0, priceUSD > 0, totalUnits + 1e-9 >= amount else { return false }

        let proceeds = max(0, amount * priceUSD - feeUSD)
        let costSold = estimatedCost(coinID: coinID, amount: amount)

        if costMethod == .average {
            let totalCost = owned.reduce(0) { $0 + $1.costBasis }
            let averageUnitCost = totalUnits > 0 ? totalCost / totalUnits : 0
            var remaining = amount
            for lot in owned.sorted(by: { $0.amount > $1.amount }) {
                guard remaining > 1e-12 else { break }
                guard let index = positions.firstIndex(where: { $0.id == lot.id }) else { continue }
                let units = min(remaining, positions[index].amount)
                positions[index].amount -= units
                remaining -= units
                if positions[index].amount <= 1e-12 {
                    positions.remove(at: index)
                }
            }
            // Con il costo medio tutte le unità residue hanno lo stesso costo unitario.
            for index in positions.indices where positions[index].coinID == coinID {
                positions[index].costBasis = positions[index].amount * averageUnitCost
            }
        } else {
            var lots = owned
            lots.sort { costMethod == .fifo ? $0.date < $1.date : $0.date > $1.date }
            var remaining = amount
            for lot in lots {
                guard remaining > 1e-12 else { break }
                guard let index = positions.firstIndex(where: { $0.id == lot.id }) else { continue }
                let units = min(remaining, positions[index].amount)
                let unitCost = positions[index].amount > 0 ? positions[index].costBasis / positions[index].amount : 0
                positions[index].amount -= units
                positions[index].costBasis -= units * unitCost
                remaining -= units
                if positions[index].amount <= 1e-12 {
                    positions.remove(at: index)
                }
            }
        }

        realizedGains.insert(
            RealizedGain(
                coinID: coinID,
                symbol: symbol,
                amount: amount,
                proceedsUSD: proceeds,
                costUSD: costSold,
                date: date,
                method: costMethod.label
            ),
            at: 0
        )
        cashEntries.insert(CashEntry(amount: proceeds, note: "Vendita \(symbol)"), at: 0)
        persist()
        return true
    }

    func setCostMethod(_ method: CostMethod) {
        costMethod = method
        persist()
    }

    func setGoal(displayAmount: Double) {
        goalUSD = max(0, toUSD(displayAmount))
        persist()
    }

    func setDailySummary(_ enabled: Bool) {
        dailySummary = enabled
        persist()
        NotificationService.shared.scheduleDailySummary(enabled: enabled)
    }

    // MARK: History

    func recordSnapshot() {
        guard portfolioValue > 0 else { return }
        let calendar = Calendar.current
        if let last = history.last, calendar.isDateInToday(last.date) {
            history[history.count - 1].valueUSD = portfolioValue
            history[history.count - 1].date = Date()
        } else {
            history.append(ValueSnapshot(date: Date(), valueUSD: portfolioValue))
            if history.count > 400 {
                history.removeFirst(history.count - 400)
            }
        }
        persist()
    }

    func setFaceIDEnabled(_ enabled: Bool) {
        faceIDEnabled = enabled
        persist()
    }

    func resetAll() {
        positions = []
        cashEntries = []
        realizedGains = []
        watchAddresses = []
        watchHoldings = []
        favoriteIDs = []
        fearGreed = nil
        globalMarket = nil
        gasEstimates = []
        extrasUpdated = nil
        newsItems = []
        newsLastUpdate = nil
        newsLastReadAt = nil
        newsSeenIDs = []
        newsError = nil
        profile = .empty
        hasProfile = false
        isUnlocked = false
        Keychain.deletePassword(for: "primary")
        try? FileManager.default.removeItem(at: avatarURL)
        avatar = nil
        persist()
    }

    // MARK: Persistence

    func persist() {
        let snapshot = Snapshot(
            profile: profile,
            positions: positions,
            cashEntries: cashEntries,
            watchAddresses: watchAddresses,
            watchHoldings: watchHoldings,
            favoriteIDs: favoriteIDs,
            faceIDEnabled: faceIDEnabled,
            hideBalances: hideBalances,
            currency: currency,
            accentHex: accentHex,
            pureBlack: pureBlack,
            rates: CurrencyService.shared.rates,
            ratesDate: CurrencyService.shared.lastUpdate,
            history: history,
            priceAlerts: priceAlerts,
            lockDelay: lockDelay,
            themeMode: themeMode,
            realizedGains: realizedGains,
            costMethod: costMethod,
            goalUSD: goalUSD,
            dailySummary: dailySummary,
            newsItems: newsItems,
            newsLastUpdate: newsLastUpdate,
            newsLastReadAt: newsLastReadAt,
            newsNotificationsEnabled: newsNotificationsEnabled,
            newsSeenIDs: newsSeenIDs
        )
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: dataURL, options: .atomic)
        } catch {
            print("ABT: salvataggio fallito - \(error.localizedDescription)")
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: dataURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            Fmt.code = currency
            // iOS conserva il Portachiavi anche dopo la disinstallazione: senza dati salvati
            // una password orfana bloccherebbe l'app chiedendone una che non esiste più.
            Keychain.deletePassword(for: "primary")
            hasProfile = false
            return
        }
        profile = snapshot.profile
        positions = snapshot.positions
        cashEntries = snapshot.cashEntries ?? []
        watchAddresses = snapshot.watchAddresses
        watchHoldings = snapshot.watchHoldings
        favoriteIDs = snapshot.favoriteIDs ?? []
        faceIDEnabled = snapshot.faceIDEnabled
        hideBalances = snapshot.hideBalances
        currency = snapshot.currency
        accentHex = snapshot.accentHex ?? ThemeConfig.defaultAccent
        pureBlack = snapshot.pureBlack ?? false
        themeMode = snapshot.themeMode ?? (pureBlack ? 1 : 0)
        lockDelay = snapshot.lockDelay ?? 0
        history = snapshot.history ?? []
        priceAlerts = snapshot.priceAlerts ?? []
        realizedGains = snapshot.realizedGains ?? []
        costMethod = snapshot.costMethod ?? .average
        goalUSD = snapshot.goalUSD ?? 0
        dailySummary = snapshot.dailySummary ?? false
        favoriteIDs = favoriteIDs.filter { id in !id.isEmpty }
        newsItems = snapshot.newsItems ?? []
        newsLastUpdate = snapshot.newsLastUpdate
        newsLastReadAt = snapshot.newsLastReadAt
        newsNotificationsEnabled = snapshot.newsNotificationsEnabled ?? true
        newsSeenIDs = snapshot.newsSeenIDs ?? []
        if dailySummary {
            NotificationService.shared.scheduleDailySummary(enabled: true)
        }
        if let rates = snapshot.rates, !rates.isEmpty {
            CurrencyService.shared.restore(rates: rates, date: snapshot.ratesDate)
        }
        Fmt.code = snapshot.currency
        hasProfile = Keychain.hasPassword(for: "primary")
        if let data = try? Data(contentsOf: avatarURL), let image = UIImage(data: data) {
            avatar = image
        }
    }
}
