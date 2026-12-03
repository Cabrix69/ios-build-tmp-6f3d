import Foundation
import SwiftUI
import UIKit
import CryptoKit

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

enum ConversionError: LocalizedError {
    case invalidAmount
    case sameAsset
    case priceUnavailable(String)
    case notHeld(String)
    case insufficient(String, String)

    var errorDescription: String? {
        switch self {
        case .invalidAmount:
            return "Inserisci un importo maggiore di zero."
        case .sameAsset:
            return "Scegli due valute diverse."
        case .priceUnavailable(let label):
            return "Prezzo di \(label) non disponibile: riprova tra poco."
        case .notHeld(let label):
            return "Non hai \(label) nel portafoglio da convertire."
        case .insufficient(let label, let available):
            return "Disponibile solo \(available) di \(label)."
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

struct MoveAlert: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var percent: Double
    var enabled: Bool = true
    var createdAt: Date = Date()
}

struct PaymentRecord: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var symbol: String
    var image: String
    var amount: Double
    var currency: String
    var last4: String
    var date: Date = Date()
    var merchant: String? = nil
    var assetID: String? = nil
    var category: String? = nil
    var refunded: Bool? = nil
    /// Controvalore in dollari realmente addebitato (utile per le valute diverse da USD).
    var debitUSD: Double? = nil

    var formatted: String {
        return Fmt.currency(amount, code: currency, decimals: 2)
    }
}

struct ConversionRecord: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var fromLabel: String
    var toLabel: String
    var amount: Double
    var received: Double
    var feeUSD: Double
    var date: Date = Date()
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
    var email: String
    var createdAt: Date

    static let empty = Profile(username: "", email: "", createdAt: Date())
    /// Email storica dell'owner, usata solo come contatto visuale.
    static let ownerEmail = "lucabrelle@icloud.com"

    /// Questa edizione è compilata per l'owner: il diritto non dipende
    /// dall'email, che l'utente può modificare liberamente. In una build
    /// distribuita il flag va sostituito con un entitlement verificato.
    static let ownerEdition = true

    var isOwner: Bool { Self.ownerEdition }

    init(username: String, email: String = "", createdAt: Date) {
        self.username = username
        self.email = email
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        username = try container.decode(String.self, forKey: .username)
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}

// MARK: - Store

@MainActor
final class AppStore: ObservableObject {

    static let shared = AppStore()

    // Profilo e contenuti
    @Published var profile: Profile = .empty
    @Published var ownerTag = "OWNER"
    /// Il tag owner è spento di default: si accende solo da "Modifica profilo".
    @Published var showsOwnerTag = UserDefaults.standard.bool(forKey: "abt.ownerTag.visible")
    @Published var positions: [Position] = []
    @Published var cashEntries: [CashEntry] = []
    @Published var history: [ValueSnapshot] = []
    @Published var priceAlerts: [PriceAlert] = []
    @Published var newsItems: [NewsItem] = []
    @Published var announcements: [Announcement] = []
    @Published var readAnnouncementIDs: [String] = UserDefaults.standard.stringArray(forKey: "abt.readAnnouncements") ?? []
    @Published var globalProfiles: [GlobalProfile] = []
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

    // Carta salvata (solo ultime 4 cifre, intestatario e scadenza)
    @Published var savedCardLast4 = ""
    @Published var savedCardHolder = ""
    @Published var savedCardExpiry = ""
    /// Primi 6 numeri della carta: bastano per il circuito, il PAN completo non viene mai salvato.
    @Published var savedCardBIN = ""
    // Carta usata solo per la sessione, quando "Memorizza dati" è deselezionato.
    @Published var sessionCardLast4 = ""
    @Published var sessionCardHolder = ""
    @Published var sessionCardExpiry = ""
    @Published var sessionCardBIN = ""
    @Published var payments: [PaymentRecord] = []
    /// Ultimo rifiuto di pagamento (carta bloccata o limite superato).
    @Published var lastPaymentError: String?
    @Published var conversions: [ConversionRecord] = []
    @Published var cardOrder: [String] = []
    @Published var conversionFeePercent: Double = 0
    @Published var ownerTagColorHex: UInt32 = 0xFF3B30
    @Published var allocationTargets: [String: Double] = [:]
    @Published var moveAlerts: [MoveAlert] = []
    @Published var language = "system"
    @Published var screenshotNotice = true
    @Published var cardNicknames: [String: String] = [:]
    @Published var cardColors: [String: UInt32] = [:]
    @Published var frozenCardIDs: [String] = []
    @Published var cardLimits: [String: Double] = [:]
    @Published var defaultCardID = ""
    @Published var savedNewsIDs: [String] = []
    @Published var recurringPayments: [RecurringPayment] = []
    @Published var savingsGoals: [SavingsGoal] = []
    @Published var archivedPositions: [ArchivedPosition] = []
    @Published var positionTags: [String: [String]] = [:]
    @Published var receiptFiles: [String: String] = [:]
    @Published var stakingPositions: [StakingPosition] = []
    @Published var limitOrders: [LimitOrder] = []
    @Published var conversionRules: [ConversionRule] = []
    @Published var advancedAlerts: [AdvancedAlert] = []
    @Published var followedEmails: [String] = []
    @Published var profileNotes: [String: String] = [:]
    @Published var roundUpEnabled = false
    @Published var roundUpJarUSD: Double = 0
    @Published var slippagePercent: Double = 0.5
    @Published var drawdownAlertPercent: Double = 15
    @Published var projectionRatePercent: Double = 10
    @Published var reconciledIDs: [String] = []
    @Published var holdingsNewsOnly = false

    // Liquidità multi-valuta e budget
    @Published var liquidityCurrency = ""
    @Published var categoryBudgets: [String: Double] = [:]
    @Published var liquidityCardDesignID = "visa-classic"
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
        var savedCardLast4: String?
        var savedCardHolder: String?
        var savedCardExpiry: String?
        var savedCardBIN: String?
        var ownerTag: String?
        var ownerTagColorHex: UInt32?
        var payments: [PaymentRecord]?
        var conversions: [ConversionRecord]?
        var cardOrder: [String]?
        var conversionFeePercent: Double?
        var allocationTargets: [String: Double]?
        var moveAlerts: [MoveAlert]?
        var language: String?
        var screenshotNotice: Bool?
        var cardNicknames: [String: String]?
        var cardColors: [String: UInt32]?
        var frozenCardIDs: [String]?
        var cardLimits: [String: Double]?
        var defaultCardID: String?
        var savedNewsIDs: [String]?
        var recurringPayments: [RecurringPayment]?
        var savingsGoals: [SavingsGoal]?
        var archivedPositions: [ArchivedPosition]?
        var positionTags: [String: [String]]?
        var receiptFiles: [String: String]?
        var stakingPositions: [StakingPosition]?
        var limitOrders: [LimitOrder]?
        var conversionRules: [ConversionRule]?
        var advancedAlerts: [AdvancedAlert]?
        var followedEmails: [String]?
        var profileNotes: [String: String]?
        var roundUpEnabled: Bool?
        var roundUpJarUSD: Double?
        var slippagePercent: Double?
        var drawdownAlertPercent: Double?
        var projectionRatePercent: Double?
        var reconciledIDs: [String]?
        var holdingsNewsOnly: Bool?
        var liquidityCurrency: String?
        var categoryBudgets: [String: Double]?
        var liquidityCardDesignID: String?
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

    /// Valore di asset e indirizzi watch, senza la liquidità.
    var totalValue: Double {
        return portfolioValue + (watchValue ?? 0)
    }

    /// Unica definizione di patrimonio: asset + liquidità + watch.
    var netWorth: Double {
        return portfolioValue + cashBalance + (watchValue ?? 0)
    }

    /// Solo la parte investita, usata dai tool che ragionano sul portafoglio.
    var holdingsValue: Double {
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
        hideBalances ? "••••••" : Fmt.fiat(netWorth)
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

    func createProfile(username: String, email: String = "", code: String, faceID: Bool, avatar image: UIImage?) {
        profile = Profile(username: username, email: email, createdAt: Date())
        Keychain.savePassword(code, for: "primary")
        UserDefaults.standard.set(true, forKey: "abt.code.configured")
        hasProfile = true
        faceIDEnabled = faceID && Biometrics.available
        if let image = image {
            saveAvatar(image)
        }
        isUnlocked = true
        persist()
        SubscriptionStore.shared.syncOwner(profile)
    }

    func updateUsername(_ name: String) {
        profile.username = name
        persist()
    }

    func updateEmail(_ email: String) {
        profile.email = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        persist()
        SubscriptionStore.shared.syncOwner(profile)
    }

    /// Tag personalizzato visibile a tutti, riservato all'account del proprietario.
    var displayOwnerTag: String? {
        guard profile.isOwner, showsOwnerTag else { return nil }
        let trimmed = ownerTag.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed.uppercased()
    }

    func setOwnerTagVisible(_ visible: Bool) {
        showsOwnerTag = visible
        UserDefaults.standard.set(visible, forKey: "abt.ownerTag.visible")
    }

    func updateOwnerTag(_ tag: String) {
        guard profile.isOwner else { return }
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        ownerTag = trimmed.isEmpty ? "OWNER" : String(trimmed.prefix(14))
        persist()
    }

    func changePassword(current: String, new: String) -> Bool {
        guard Keychain.verify(current, for: "primary") else { return false }
        Keychain.savePassword(new, for: "primary")
        UserDefaults.standard.set(true, forKey: "abt.code.configured")
        return true
    }

    /// Recupero via email: l'utente ha dimostrato di possedere l'indirizzo del profilo.
    func resetPassword(_ new: String) {
        Keychain.savePassword(new, for: "primary")
        UserDefaults.standard.set(true, forKey: "abt.code.configured")
        UserDefaults.standard.set(0, forKey: "abt.failed.unlocks")
        isUnlocked = true
        persist()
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
    /// Se l'asset esiste già, somma quantità e costo invece di duplicare la carta.
    func registerPurchase(coin: Coin, amount: Double, costBasis: Double, date: Date, note: String) {
        if let index = positions.firstIndex(where: {
            $0.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == coin.symbolUpper.uppercased()
        }) {
            positions[index].amount += amount
            positions[index].costBasis += costBasis
            if coin.currentPrice > 0 { positions[index].lastPrice = coin.currentPrice }
            if date > positions[index].date { positions[index].date = date }
            if !note.isEmpty, note != "Import CSV" {
                let existing = positions[index].note
                positions[index].note = existing.isEmpty ? note : existing + " · " + note
            }
        } else {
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
        }
        if costBasis > 0 {
            let label = note.isEmpty ? "Acquisto \(coin.symbolUpper)" : "Acquisto \(coin.symbolUpper) · \(note)"
            cashEntries.insert(CashEntry(amount: -costBasis, note: label), at: 0)
        }
        syncPositionPrices()
        persist()
    }

    func addPosition(coin: Coin, amount: Double, costBasis: Double, date: Date, note: String) {
        // Una sola card per asset: se il simbolo esiste già, somma invece di duplicare.
        if let index = positions.firstIndex(where: {
            $0.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == coin.symbolUpper.uppercased()
        }) {
            positions[index].amount += amount
            positions[index].costBasis += costBasis
            if coin.currentPrice > 0 { positions[index].lastPrice = coin.currentPrice }
            if date > positions[index].date { positions[index].date = date }
            if !note.isEmpty, note != "Import CSV" {
                let existing = positions[index].note
                positions[index].note = existing.isEmpty ? note : existing + " · " + note
            }
            persist()
            return
        }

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

    // MARK: Carta salvata

    var activeCardLast4: String {
        return sessionCardLast4.isEmpty ? savedCardLast4 : sessionCardLast4
    }

    var activeCardHolder: String {
        return sessionCardLast4.isEmpty ? savedCardHolder : sessionCardHolder
    }

    var activeCardExpiry: String {
        return sessionCardLast4.isEmpty ? savedCardExpiry : sessionCardExpiry
    }

    var activeCardBIN: String {
        return sessionCardBIN.isEmpty ? savedCardBIN : sessionCardBIN
    }

    var hasSavedCard: Bool {
        return !activeCardLast4.isEmpty
    }

    var savedCardMasked: String {
        return "•••• •••• •••• \(activeCardLast4)"
    }

    func saveCard(number: String, holder: String, expiry: String, remember: Bool = true) {
        let digits = number.filter { $0.isNumber }
        let last4 = String(digits.suffix(4))
        let bin = String(digits.prefix(6))
        let cleanHolder = holder.trimmingCharacters(in: .whitespaces)
        if remember {
            savedCardLast4 = last4
            savedCardHolder = cleanHolder
            savedCardExpiry = expiry
            savedCardBIN = bin
            sessionCardLast4 = ""
            sessionCardHolder = ""
            sessionCardExpiry = ""
            sessionCardBIN = ""
        } else {
            sessionCardLast4 = last4
            sessionCardHolder = cleanHolder
            sessionCardExpiry = expiry
            sessionCardBIN = bin
        }
        persist()
    }

    /// Circuito della carta usata per i fondi, riconosciuto dai primi numeri.
    var activeCardNetwork: CardNetwork? {
        let bin = sessionCardBIN.isEmpty ? savedCardBIN : sessionCardBIN
        return CardNetwork.detect(bin)
    }

    func removeSavedCard() {
        savedCardLast4 = ""
        savedCardHolder = ""
        savedCardExpiry = ""
        savedCardBIN = ""
        sessionCardLast4 = ""
        sessionCardHolder = ""
        sessionCardExpiry = ""
        sessionCardBIN = ""
        persist()
    }

    // MARK: Conversione valute

    func marketPrice(for coinID: String) -> Double? {
        if let live = livePrice(for: coinID), live > 0 { return live }
        if let position = positions.first(where: { $0.coinID == coinID }), position.lastPrice > 0 { return position.lastPrice }
        if let coin = coins.first(where: { $0.id == coinID }), coin.currentPrice > 0 { return coin.currentPrice }
        return nil
    }

    /// Valore dell'asset disponibile per la conversione, nella sua unità (coin o valuta).
    func availableBalance(for key: String) -> Double {
        if key.hasPrefix("coin:") {
            let coinID = String(key.dropFirst(5))
            return positions.filter { $0.coinID == coinID }.reduce(0) { $0 + $1.amount }
        }
        let code = String(key.dropFirst(5)).uppercased()
        let rate = code == "USD" ? 1 : CurrencyService.shared.rate(for: code)
        return rate > 0 ? cashBalance * rate : 0
    }

    func conversionLabel(for key: String) -> String {
        if key.hasPrefix("coin:") {
            let coinID = String(key.dropFirst(5))
            if let coin = coins.first(where: { $0.id == coinID }) { return coin.symbolUpper }
            return symbol(for: coinID)
        }
        return String(key.dropFirst(5)).uppercased()
    }

    /// Sposta davvero il controvalore dall'origine alla destinazione selezionata.
    /// Se l'origine è una crypto scala la posizione (e il suo costo), se è liquidità scala il saldo.
    @discardableResult
    func convertCurrency(from: String, to: String, amount: Double) throws -> String {
        guard amount > 0 else { throw ConversionError.invalidAmount }
        guard from != to else { throw ConversionError.sameAsset }

        let sourceIsCoin = from.hasPrefix("coin:")
        let targetIsCoin = to.hasPrefix("coin:")
        let sourceLabel = conversionLabel(for: from)
        let targetLabel = conversionLabel(for: to)

        let usdValue: Double
        if sourceIsCoin {
            let coinID = String(from.dropFirst(5))
            guard let price = marketPrice(for: coinID) else { throw ConversionError.priceUnavailable(sourceLabel) }
            usdValue = amount * price
        } else {
            let code = String(from.dropFirst(5)).uppercased()
            let rate = code == "USD" ? 1 : CurrencyService.shared.rate(for: code)
            guard rate > 0 else { throw ConversionError.priceUnavailable(code) }
            usdValue = amount / rate
        }
        guard usdValue > 0 else { throw ConversionError.invalidAmount }

        let feePercent = min(max(conversionFeePercent, 0), 5)
        let feeUSD = usdValue * feePercent / 100
        let netUSD = usdValue - feeUSD

        var costOut = 0.0
        if sourceIsCoin {
            let coinID = String(from.dropFirst(5))
            let lots = positions.filter { $0.coinID == coinID }
            let owned = lots.reduce(0) { $0 + $1.amount }
            guard !lots.isEmpty else { throw ConversionError.notHeld(sourceLabel) }
            guard owned + 1e-9 >= amount else {
                throw ConversionError.insufficient(
                    sourceLabel,
                    Fmt.amount(owned, decimals: owned < 1 ? 8 : 4) + " " + (lots.first?.symbol ?? sourceLabel)
                )
            }
            // Scala l'importo su tutti i lotti dello stesso asset, partendo dal più recente.
            var toSell = amount
            for index in positions.indices.reversed() where positions[index].coinID == coinID {
                guard toSell > 1e-12 else { break }
                let lotAmount = positions[index].amount
                guard lotAmount > 0 else { continue }
                let take = min(lotAmount, toSell)
                let cost = positions[index].costBasis * (take / lotAmount)
                costOut += cost
                toSell -= take
                if lotAmount - take <= 1e-9 {
                    positions.remove(at: index)
                } else {
                    positions[index].amount = lotAmount - take
                    positions[index].costBasis = max(0, positions[index].costBasis - cost)
                }
            }
        } else {
            guard cashBalance + 1e-9 >= usdValue else {
                throw ConversionError.insufficient(sourceLabel, Fmt.fiat(cashBalance))
            }
            cashEntries.insert(CashEntry(amount: -usdValue, note: "Conversione in \(targetLabel)"), at: 0)
        }

        let basis = sourceIsCoin ? costOut : usdValue
        var receivedAmount = 0.0
        let message: String
        if targetIsCoin {
            let coinID = String(to.dropFirst(5))
            guard let price = marketPrice(for: coinID), price > 0 else {
                throw ConversionError.priceUnavailable(targetLabel)
            }
            let received = netUSD / price
            receivedAmount = received
            if let index = positions.firstIndex(where: { $0.coinID == coinID }) {
                positions[index].amount += received
                positions[index].costBasis += basis
                positions[index].lastPrice = price
            } else {
                let coin = coins.first(where: { $0.id == coinID })
                positions.append(Position(
                    coinID: coinID,
                    symbol: coin?.symbolUpper ?? symbol(for: coinID),
                    name: coin?.name ?? coinID.uppercased(),
                    image: coin?.image ?? "",
                    amount: received,
                    costBasis: basis,
                    lastPrice: price,
                    date: Date(),
                    note: "Conversione da \(sourceLabel)"
                ))
            }
            message = "\(Fmt.amount(amount, decimals: amount < 1 ? 8 : 4)) \(sourceLabel) → \(Fmt.amount(received, decimals: received < 1 ? 8 : 4)) \(targetLabel)"
        } else {
            let code = String(to.dropFirst(5)).uppercased()
            let rate = code == "USD" ? 1 : CurrencyService.shared.rate(for: code)
            let received = netUSD * rate
            receivedAmount = received
            cashEntries.insert(CashEntry(amount: netUSD, note: "Conversione da \(sourceLabel)"), at: 0)
            message = "\(Fmt.amount(amount, decimals: amount < 1 ? 8 : 4)) \(sourceLabel) → \(Fmt.currency(received, code: code, decimals: 2))"
        }

        conversions.insert(
            ConversionRecord(
                fromLabel: sourceLabel,
                toLabel: targetLabel,
                amount: amount,
                received: receivedAmount,
                feeUSD: feeUSD
            ),
            at: 0
        )
        if conversions.count > 100 { conversions.removeLast(conversions.count - 100) }

        persist()
        return message
    }

    // MARK: Carte, pagamenti e conversioni

    func setCardOrder(_ ids: [UUID]) {
        cardOrder = ids.map { $0.uuidString }
        persist()
    }

    func nickname(for id: UUID) -> String {
        return cardNicknames[id.uuidString] ?? ""
    }

    func setCardNickname(_ id: UUID, _ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            cardNicknames.removeValue(forKey: id.uuidString)
        } else {
            cardNicknames[id.uuidString] = String(trimmed.prefix(18))
        }
        persist()
    }

    func cardColor(_ id: UUID) -> UInt32? {
        return cardColors[id.uuidString]
    }

    func setCardColor(_ id: UUID, _ hex: UInt32?) {
        if let hex {
            cardColors[id.uuidString] = hex
        } else {
            cardColors.removeValue(forKey: id.uuidString)
        }
        persist()
    }

    func isCardFrozen(_ id: UUID) -> Bool {
        return frozenCardIDs.contains(id.uuidString)
    }

    func toggleCardFreeze(_ id: UUID) {
        if let index = frozenCardIDs.firstIndex(of: id.uuidString) {
            frozenCardIDs.remove(at: index)
        } else {
            frozenCardIDs.append(id.uuidString)
        }
        persist()
    }

    func cardLimit(_ id: UUID) -> Double {
        return cardLimits[id.uuidString] ?? 0
    }

    func setCardLimit(_ id: UUID, _ limit: Double) {
        if limit <= 0 {
            cardLimits.removeValue(forKey: id.uuidString)
        } else {
            cardLimits[id.uuidString] = limit
        }
        persist()
    }

    /// Speso oggi sulla carta, normalizzato nella valuta di visualizzazione:
    /// così il limite resta confrontabile anche con pagamenti in valute diverse.
    func paidToday(for id: UUID) -> Double {
        let calendar = Calendar.current
        let displayCode = Fmt.code.uppercased()
        return payments
            .filter { $0.assetID == id.uuidString && calendar.isDateInToday($0.date) }
            .reduce(0) { total, record in
                if let usd = record.debitUSD {
                    return total + usd * displayRate
                }
                let code = record.currency.uppercased()
                if code == displayCode { return total + record.amount }
                let rate = CurrencyService.shared.rate(for: code)
                let usd = rate > 0 ? record.amount / rate : record.amount
                return total + usd * displayRate
            }
    }

    /// Verifica centralizzata: nessun flusso può spendere da una carta bloccata
    /// o oltre il limite giornaliero. Restituisce il motivo del rifiuto.
    func canCharge(cardID: UUID, amount: Double, currency: String) -> String? {
        if isCardFrozen(cardID) {
            return "La carta è bloccata: sbloccala da Gestisci carta."
        }
        let limit = cardLimit(cardID)
        guard limit > 0 else { return nil }
        let code = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let displayAmount: Double
        if code == Fmt.code.uppercased() {
            displayAmount = amount
        } else {
            let rate = CurrencyService.shared.rate(for: code)
            displayAmount = (rate > 0 ? amount / rate : amount) * displayRate
        }
        if paidToday(for: cardID) + displayAmount > limit + 0.001 {
            return "Superi il limite giornaliero della carta."
        }
        return nil
    }

    func setDefaultCard(_ id: UUID?) {
        defaultCardID = id?.uuidString ?? ""
        persist()
    }

    func toggleSavedNews(_ id: String) {
        if let index = savedNewsIDs.firstIndex(of: id) {
            savedNewsIDs.remove(at: index)
        } else {
            savedNewsIDs.append(id)
        }
        persist()
    }

    func isNewsSaved(_ id: String) -> Bool {
        return savedNewsIDs.contains(id)
    }

    @discardableResult
    func recordPayment(symbol: String, image: String, amount: Double, currency: String, last4: String, merchant: String = "", assetID: UUID? = nil, category: String = PaymentCategory.other.rawValue, debitUSD: Double? = nil, notify: Bool = true) -> Bool {
        if let assetID, let problem = canCharge(cardID: assetID, amount: amount, currency: currency) {
            lastPaymentError = problem
            return false
        }
        lastPaymentError = nil
        let cleanMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        let record = PaymentRecord(
            symbol: symbol,
            image: image,
            amount: amount,
            currency: currency,
            last4: last4,
            merchant: cleanMerchant.isEmpty ? nil : cleanMerchant,
            assetID: assetID?.uuidString,
            category: category,
            debitUSD: debitUSD
        )
        payments.insert(record, at: 0)
        SpotlightService.index(record)
        if payments.count > 100 { payments.removeLast(payments.count - 100) }
        // Il pagamento consuma davvero la carta: la quantità dell'asset scende.
        if let assetID, let index = positions.firstIndex(where: { $0.id == assetID }) {
            let price = livePrice(for: positions[index].coinID) ?? positions[index].lastPrice
            if price > 0 {
                let before = positions[index].amount
                let quantity = toUSD(amount) / price
                let remaining = max(0, before - quantity)
                if before > 0 {
                    positions[index].costBasis *= remaining / before
                }
                positions[index].amount = remaining
            }
        } else {
            // Pagamenti senza carta collegata (es. ricorrenti) escono dalla liquidità.
            // Se l'importo è in una valuta diversa da quella del saldo usiamo il controvalore reale.
            cashEntries.insert(CashEntry(amount: -(debitUSD ?? amount), note: "Pagamento \(cleanMerchant.isEmpty ? symbol : cleanMerchant)"), at: 0)
        }
        if roundUpEnabled {
            let display = amount * displayRate
            let rounded = (display / 5).rounded(.up) * 5
            let spare = rounded - display
            if spare > 0.001 { roundUpJarUSD += toUSD(spare) }
        }
        persist()
        if notify {
            NotificationService.shared.notifyPayment(
                amount: amount,
                currency: currency,
                symbol: symbol,
                last4: last4,
                merchant: cleanMerchant,
                category: category
            )
        }
        return true
    }

    func refundPayment(_ id: UUID) {
        guard let index = payments.firstIndex(where: { $0.id == id }) else { return }
        guard payments[index].refunded != true else { return }
        let item = payments[index]
        payments[index].refunded = true
        // Il rimborso restituisce la quantità all'asset usato, oppure la liquidità.
        if let raw = item.assetID,
           let assetID = UUID(uuidString: raw),
           let positionIndex = positions.firstIndex(where: { $0.id == assetID }) {
            let price = livePrice(for: positions[positionIndex].coinID) ?? positions[positionIndex].lastPrice
            if price > 0 {
                positions[positionIndex].amount += toUSD(item.amount) / price
            } else {
                cashEntries.insert(CashEntry(amount: item.debitUSD ?? item.amount, note: "Rimborso \(item.merchant ?? item.symbol)"), at: 0)
            }
        } else {
            cashEntries.insert(CashEntry(amount: item.debitUSD ?? item.amount, note: "Rimborso \(item.merchant ?? item.symbol)"), at: 0)
        }
        persist()
    }

    func removePayment(_ id: UUID) {
        payments.removeAll { $0.id == id }
        persist()
    }

    func clearPayments() {
        payments = []
        persist()
    }

    func setConversionFee(_ percent: Double) {
        conversionFeePercent = min(max(percent, 0), 5)
        persist()
    }

    func setOwnerTagColor(_ hex: UInt32) {
        ownerTagColorHex = hex
        persist()
    }

    func setAllocationTarget(coinID: String, percent: Double) {
        allocationTargets[coinID] = min(max(percent, 0), 100)
        persist()
    }

    func setLanguage(_ code: String) {
        language = code
        L10n.apply(code)
        persist()
    }

    func setScreenshotNotice(_ enabled: Bool) {
        screenshotNotice = enabled
        persist()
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

    /// Chiave dei preferiti per una carta: il coinID per gli asset, una chiave fissa per la liquidità.
    func cardFavoriteKey(_ cardID: UUID) -> String {
        if cardID == LiquidityCard.id { return "abt.cash" }
        return positions.first { $0.id == cardID }?.coinID ?? cardID.uuidString
    }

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
        Fmt.maskBalances = hideBalances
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

    func checkMoveAlerts() {
        guard !moveAlerts.isEmpty else { return }
        var changed = false
        for alert in moveAlerts where alert.enabled {
            guard let coin = coins.first(where: { $0.id == alert.coinID }),
                  let change = coin.priceChange24h,
                  abs(change) >= alert.percent else { continue }
            NotificationService.shared.notifyMove(alert: alert, change: change)
            if let index = moveAlerts.firstIndex(where: { $0.id == alert.id }) {
                moveAlerts[index].enabled = false
                changed = true
            }
        }
        if changed { persist() }
    }

    func addMoveAlert(coin: Coin, percent: Double) {
        moveAlerts.insert(MoveAlert(coinID: coin.id, symbol: coin.symbolUpper, percent: percent), at: 0)
        persist()
        NotificationService.shared.requestPermission()
    }

    func removeMoveAlert(_ id: UUID) {
        moveAlerts.removeAll { $0.id == id }
        persist()
    }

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

    /// Unisce le posizioni duplicate dello stesso asset (es. dopo un import CSV
    /// che ha creato più card per lo stesso symbol con valori diversi).
    /// Il confronto è per simbolo, così una sola card rappresenta l'asset.
    func mergeDuplicatePositions() {
        let unique = Self.mergedBySymbol(positions)
        guard unique.count != positions.count else { return }
        positions = unique
        persist()
    }

    /// Consolida le posizioni per simbolo senza toccare il disco.
    /// Somma quantità e costi, tiene data e prezzo più recenti.
    static func mergedBySymbol(_ list: [Position]) -> [Position] {
        var unique: [Position] = []
        var indexBySymbol: [String: Int] = [:]
        for position in list {
            let key = position.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard let existing = indexBySymbol[key] else {
                indexBySymbol[key] = unique.count
                unique.append(position)
                continue
            }
            let previous = unique[existing]
            unique[existing].amount = previous.amount + position.amount
            unique[existing].costBasis = previous.costBasis + position.costBasis
            unique[existing].lastPrice = max(previous.lastPrice, position.lastPrice)
            if position.date > previous.date { unique[existing].date = position.date }
            if !position.note.isEmpty, position.note != "Import CSV" {
                unique[existing].note = previous.note.isEmpty ? position.note : previous.note + " · " + position.note
            }
        }
        return unique
    }

    /// Svuota completamente il portafoglio: asset, liquidità e dati collegati.
    /// Non tocca profilo, carte, impostazioni o storico pagamenti.
    func clearAssetsAndLiquidity() {
        positions = []
        cashEntries = []
        archivedPositions = []
        stakingPositions = []
        realizedGains = []
        limitOrders = []
        conversionRules = []
        roundUpJarUSD = 0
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
        NotificationService.shared.scheduleWeeklySummary(enabled: enabled)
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
        ownerTag = "OWNER"
        hasProfile = false
        isUnlocked = false
        savedCardLast4 = ""
        savedCardHolder = ""
        savedCardExpiry = ""
        savedCardBIN = ""
        sessionCardLast4 = ""
        sessionCardHolder = ""
        sessionCardExpiry = ""
        sessionCardBIN = ""
        recurringPayments = []
        savingsGoals = []
        archivedPositions = []
        positionTags = [:]
        receiptFiles = [:]
        stakingPositions = []
        limitOrders = []
        conversionRules = []
        advancedAlerts = []
        followedEmails = []
        profileNotes = [:]
        roundUpJarUSD = 0
        reconciledIDs = []
        Keychain.deletePassword(for: "primary")
        UserDefaults.standard.set(false, forKey: "abt.code.configured")
        try? FileManager.default.removeItem(at: avatarURL)
        avatar = nil
        persist()
    }

    // MARK: Strumenti avanzati

    private var documentsDirectory: URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var hasPaymentPIN: Bool {
        return Keychain.hasPassword(for: "payment-pin")
    }

    func setPaymentPIN(_ pin: String) {
        Keychain.savePassword(pin, for: "payment-pin")
        objectWillChange.send()
    }

    func removePaymentPIN() {
        Keychain.deletePassword(for: "payment-pin")
        objectWillChange.send()
    }

    func verifyPaymentPIN(_ pin: String) -> Bool {
        return Keychain.verify(pin, for: "payment-pin")
    }

    func addRecurringPayment(_ item: RecurringPayment) {
        recurringPayments.insert(item, at: 0)
        persist()
        NotificationService.shared.scheduleRecurringReminders(recurringPayments)
    }

    func removeRecurringPayment(_ id: UUID) {
        recurringPayments.removeAll { $0.id == id }
        persist()
        NotificationService.shared.scheduleRecurringReminders(recurringPayments)
    }

    func toggleRecurringPayment(_ id: UUID) {
        guard let index = recurringPayments.firstIndex(where: { $0.id == id }) else { return }
        recurringPayments[index].enabled.toggle()
        persist()
        NotificationService.shared.scheduleRecurringReminders(recurringPayments)
    }

    func runRecurringPayment(_ id: UUID) {
        guard let index = recurringPayments.firstIndex(where: { $0.id == id }) else { return }
        let item = recurringPayments[index]
        recordPayment(
            symbol: "ABT",
            image: "",
            amount: item.amount,
            currency: item.currency,
            last4: item.last4,
            merchant: item.merchant,
            category: item.category
        )
        recurringPayments[index].lastRun = Date()
        persist()
    }

    func addSavingsGoal(_ goal: SavingsGoal) {
        savingsGoals.append(goal)
        persist()
    }

    func removeSavingsGoal(_ id: UUID) {
        savingsGoals.removeAll { $0.id == id }
        persist()
    }

    func addToGoal(_ id: UUID, amount: Double) {
        guard let index = savingsGoals.firstIndex(where: { $0.id == id }) else { return }
        savingsGoals[index].savedUSD = max(0, savingsGoals[index].savedUSD + amount)
        persist()
    }

    func addStaking(_ item: StakingPosition) {
        stakingPositions.insert(item, at: 0)
        persist()
    }

    func removeStaking(_ id: UUID) {
        stakingPositions.removeAll { $0.id == id }
        persist()
    }

    func addLimitOrder(_ order: LimitOrder) {
        limitOrders.insert(order, at: 0)
        persist()
    }

    func removeLimitOrder(_ id: UUID) {
        limitOrders.removeAll { $0.id == id }
        persist()
    }

    func toggleLimitOrder(_ id: UUID) {
        guard let index = limitOrders.firstIndex(where: { $0.id == id }) else { return }
        limitOrders[index].enabled.toggle()
        persist()
    }

    func addConversionRule(_ rule: ConversionRule) {
        conversionRules.insert(rule, at: 0)
        persist()
    }

    func removeConversionRule(_ id: UUID) {
        conversionRules.removeAll { $0.id == id }
        persist()
    }

    func toggleConversionRule(_ id: UUID) {
        guard let index = conversionRules.firstIndex(where: { $0.id == id }) else { return }
        conversionRules[index].enabled.toggle()
        persist()
    }

    func addAdvancedAlert(_ alert: AdvancedAlert) {
        advancedAlerts.insert(alert, at: 0)
        persist()
    }

    func removeAdvancedAlert(_ id: UUID) {
        advancedAlerts.removeAll { $0.id == id }
        persist()
    }

    func toggleFollow(_ email: String) {
        let key = email.lowercased()
        if let index = followedEmails.firstIndex(of: key) {
            followedEmails.remove(at: index)
        } else if !key.isEmpty {
            followedEmails.append(key)
        }
        persist()
    }

    func isFollowing(_ email: String) -> Bool {
        return followedEmails.contains(email.lowercased())
    }

    func setProfileNote(_ note: String, for email: String) {
        let key = email.lowercased()
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            profileNotes.removeValue(forKey: key)
        } else {
            profileNotes[key] = String(trimmed.prefix(140))
        }
        persist()
    }

    func note(for email: String) -> String {
        return profileNotes[email.lowercased()] ?? ""
    }

    func setRoundUpEnabled(_ enabled: Bool) {
        roundUpEnabled = enabled
        persist()
    }

    func emptyRoundUpJar() {
        guard roundUpJarUSD > 0 else { return }
        cashEntries.insert(CashEntry(amount: roundUpJarUSD, note: "Salvadanaio arrotondamenti"), at: 0)
        roundUpJarUSD = 0
        persist()
    }

    func setSlippage(_ percent: Double) {
        slippagePercent = min(max(percent, 0), 5)
        persist()
    }

    func setDrawdownAlert(_ percent: Double) {
        drawdownAlertPercent = min(max(percent, 1), 90)
        persist()
    }

    func setProjectionRate(_ percent: Double) {
        projectionRatePercent = min(max(percent, -20), 50)
        persist()
    }

    func isReconciled(_ key: String) -> Bool {
        return reconciledIDs.contains(key)
    }

    func toggleReconciled(_ key: String) {
        if let index = reconciledIDs.firstIndex(of: key) {
            reconciledIDs.remove(at: index)
        } else {
            reconciledIDs.append(key)
        }
        persist()
    }

    func tags(for coinID: String) -> [String] {
        return positionTags[coinID] ?? []
    }

    func addTag(_ tag: String, coinID: String) {
        let clean = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else { return }
        var list = positionTags[coinID] ?? []
        guard !list.contains(clean) else { return }
        list.append(String(clean.prefix(16)))
        positionTags[coinID] = list
        persist()
    }

    func removeTag(_ tag: String, coinID: String) {
        var list = positionTags[coinID] ?? []
        list.removeAll { $0 == tag }
        if list.isEmpty {
            positionTags.removeValue(forKey: coinID)
        } else {
            positionTags[coinID] = list
        }
        persist()
    }

    func archivePosition(_ position: Position, proceeds: Double) {
        guard let index = positions.firstIndex(where: { $0.id == position.id }) else { return }
        let removed = positions.remove(at: index)
        archivedPositions.insert(
            ArchivedPosition(
                coinID: removed.coinID,
                symbol: removed.symbol,
                name: removed.name,
                image: removed.image,
                amount: removed.amount,
                costBasis: removed.costBasis,
                proceedsUSD: max(0, proceeds),
                closedAt: Date()
            ),
            at: 0
        )
        if proceeds > 0 {
            cashEntries.insert(CashEntry(amount: proceeds, note: "Chiusura \(removed.symbol)"), at: 0)
        }
        persist()
    }

    func removeArchived(_ id: UUID) {
        archivedPositions.removeAll { $0.id == id }
        persist()
    }

    func saveReceipt(_ image: UIImage, for id: UUID) {
        guard let data = image.jpegData(compressionQuality: 0.7) else { return }
        let name = id.uuidString + ".jpg"
        let url = documentsDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            receiptFiles[id.uuidString] = name
            persist()
        } catch {
            print("ABT: ricevuta non salvata - \(error.localizedDescription)")
        }
    }

    func receiptImage(for id: UUID) -> UIImage? {
        guard let name = receiptFiles[id.uuidString] else { return nil }
        let url = documentsDirectory.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func removeReceipt(for id: UUID) {
        guard let name = receiptFiles.removeValue(forKey: id.uuidString) else { return }
        try? FileManager.default.removeItem(at: documentsDirectory.appendingPathComponent(name))
        persist()
    }

    /// Ordini limite valutati con i prezzi correnti: se la soglia è raggiunta l'ordine viene eseguito.
    func evaluateLimitOrders() {
        guard !limitOrders.isEmpty else { return }
        var executed = 0
        for order in limitOrders where order.enabled {
            guard order.fromKey.hasPrefix("coin:") else { continue }
            let coinID = String(order.fromKey.dropFirst(5))
            guard let price = marketPrice(for: coinID) else { continue }
            let hit = order.above ? price >= order.targetPriceUSD : price <= order.targetPriceUSD
            guard hit else { continue }
            if (try? convertCurrency(from: order.fromKey, to: order.toKey, amount: order.amount)) != nil {
                executed += 1
                if let index = limitOrders.firstIndex(where: { $0.id == order.id }) {
                    limitOrders[index].enabled = false
                }
            }
        }
        if executed > 0 { persist() }
    }

    /// Regole automatiche: convertono quando il prezzo supera la soglia impostata.
    func evaluateConversionRules() {
        guard !conversionRules.isEmpty else { return }
        var executed = 0
        for rule in conversionRules where rule.enabled {
            guard let price = marketPrice(for: rule.coinID), price >= rule.triggerUSD else { continue }
            guard rule.amountUSD > 0 else { continue }
            let amount = rule.amountUSD / price
            if (try? convertCurrency(from: "coin:" + rule.coinID, to: rule.toKey, amount: amount)) != nil {
                executed += 1
                if let index = conversionRules.firstIndex(where: { $0.id == rule.id }) {
                    conversionRules[index].enabled = false
                }
            }
        }
        if executed > 0 { persist() }
    }

    func averageCost(for coinID: String) -> Double {
        let lots = positions.filter { $0.coinID == coinID }
        let units = lots.reduce(0) { $0 + $1.amount }
        guard units > 0 else { return 0 }
        return lots.reduce(0) { $0 + $1.costBasis } / units
    }

    var netInvestedUSD: Double {
        return cashEntries.reduce(0) { $0 - $1.amount }
    }

    var maxDrawdownPercent: Double {
        guard history.count > 1 else { return 0 }
        var peak = history[0].valueUSD
        var worst = 0.0
        for point in history {
            peak = max(peak, point.valueUSD)
            guard peak > 0 else { continue }
            worst = min(worst, (point.valueUSD - peak) / peak * 100)
        }
        return worst
    }

    /// Rendimento ponderato per il tempo calcolato sulle fotografie giornaliere del portafoglio.
    var timeWeightedReturnPercent: Double {
        guard history.count > 1 else { return 0 }
        var factor = 1.0
        for index in 1..<history.count {
            let previous = history[index - 1].valueUSD
            guard previous > 0 else { continue }
            factor *= history[index].valueUSD / previous
        }
        return (factor - 1) * 100
    }

    var moneyWeightedReturnPercent: Double {
        let invested = netInvestedUSD
        guard invested > 0 else { return 0 }
        return (totalValue - invested) / invested * 100
    }

    // MARK: Persistence

    private static let databaseMagic = Data("ABTD1".utf8)

    /// Chiave del database nel Portachiavi, disponibile anche dopo il primo
    /// sblocco così il refresh in background non resta senza dati.
    private static func databaseKey() -> SymmetricKey {
        if let saved = Keychain.readSecret(for: "database.key"),
           let data = Data(base64Encoded: saved), data.count == 32 {
            return SymmetricKey(data: data)
        }
        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        Keychain.saveSecret(data.base64EncodedString(), for: "database.key", accessibleAfterFirstUnlock: true)
        return key
    }

    func persist() {
        guard let data = encodedSnapshot() else { return }
        do {
            let sealed = try AES.GCM.seal(data, using: Self.databaseKey())
            guard let combined = sealed.combined else { return }
            try (Self.databaseMagic + combined).write(
                to: dataURL,
                options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
            )
        } catch {
            print("ABT: salvataggio fallito - \(error.localizedDescription)")
        }
    }

    private func encodedSnapshot() -> Data? {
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
            newsSeenIDs: newsSeenIDs,
            savedCardLast4: savedCardLast4,
            savedCardHolder: savedCardHolder,
            savedCardExpiry: savedCardExpiry,
            savedCardBIN: savedCardBIN,
            ownerTag: ownerTag,
            ownerTagColorHex: ownerTagColorHex,
            payments: payments,
            conversions: conversions,
            cardOrder: cardOrder,
            conversionFeePercent: conversionFeePercent,
            allocationTargets: allocationTargets,
            moveAlerts: moveAlerts,
            language: language,
            screenshotNotice: screenshotNotice,
            cardNicknames: cardNicknames,
            cardColors: cardColors,
            frozenCardIDs: frozenCardIDs,
            cardLimits: cardLimits,
            defaultCardID: defaultCardID,
            savedNewsIDs: savedNewsIDs,
            recurringPayments: recurringPayments,
            savingsGoals: savingsGoals,
            archivedPositions: archivedPositions,
            positionTags: positionTags,
            receiptFiles: receiptFiles,
            stakingPositions: stakingPositions,
            limitOrders: limitOrders,
            conversionRules: conversionRules,
            advancedAlerts: advancedAlerts,
            followedEmails: followedEmails,
            profileNotes: profileNotes,
            roundUpEnabled: roundUpEnabled,
            roundUpJarUSD: roundUpJarUSD,
            slippagePercent: slippagePercent,
            drawdownAlertPercent: drawdownAlertPercent,
            projectionRatePercent: projectionRatePercent,
            reconciledIDs: reconciledIDs,
            holdingsNewsOnly: holdingsNewsOnly,
            liquidityCurrency: liquidityCurrency,
            categoryBudgets: categoryBudgets,
            liquidityCardDesignID: liquidityCardDesignID
        )
        do {
            return try JSONEncoder().encode(snapshot)
        } catch {
            print("ABT: salvataggio fallito - \(error.localizedDescription)")
            return nil
        }
    }

    private func load() {
        guard let raw = try? Data(contentsOf: dataURL) else {
            Fmt.code = currency
            // iOS conserva il Portachiavi anche dopo la disinstallazione: senza dati salvati
            // una password orfana bloccherebbe l'app chiedendone una che non esiste più.
            Keychain.deletePassword(for: "primary")
            UserDefaults.standard.set(false, forKey: "abt.code.configured")
            hasProfile = false
            return
        }
        let legacy = Data(raw.prefix(Self.databaseMagic.count)) != Self.databaseMagic
        let clear: Data?
        if legacy {
            clear = raw
        } else {
            let body = raw.dropFirst(Self.databaseMagic.count)
            if let box = try? AES.GCM.SealedBox(combined: Data(body)),
               let opened = try? AES.GCM.open(box, using: Self.databaseKey()) {
                clear = opened
            } else {
                clear = nil
            }
        }
        guard let data = clear,
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            Fmt.code = currency
            print("ABT: database illeggibile, nessun dato sovrascritto")
            return
        }
        profile = snapshot.profile
        positions = snapshot.positions
        // Consolida i duplicati salvati da versioni precedenti: una sola card per asset.
        positions = Self.mergedBySymbol(positions)
        cashEntries = snapshot.cashEntries ?? []
        watchAddresses = snapshot.watchAddresses
        watchHoldings = snapshot.watchHoldings
        favoriteIDs = snapshot.favoriteIDs ?? []
        faceIDEnabled = snapshot.faceIDEnabled
        hideBalances = snapshot.hideBalances
        Fmt.maskBalances = hideBalances
        ownerTag = snapshot.ownerTag ?? "OWNER"
        ownerTagColorHex = snapshot.ownerTagColorHex ?? 0xFF3B30
        payments = snapshot.payments ?? []
        conversions = snapshot.conversions ?? []
        cardOrder = snapshot.cardOrder ?? []
        conversionFeePercent = snapshot.conversionFeePercent ?? 0
        allocationTargets = snapshot.allocationTargets ?? [:]
        moveAlerts = snapshot.moveAlerts ?? []
        language = snapshot.language ?? "system"
        screenshotNotice = snapshot.screenshotNotice ?? true
        cardNicknames = snapshot.cardNicknames ?? [:]
        cardColors = snapshot.cardColors ?? [:]
        frozenCardIDs = snapshot.frozenCardIDs ?? []
        cardLimits = snapshot.cardLimits ?? [:]
        defaultCardID = snapshot.defaultCardID ?? ""
        savedNewsIDs = snapshot.savedNewsIDs ?? []
        recurringPayments = snapshot.recurringPayments ?? []
        savingsGoals = snapshot.savingsGoals ?? []
        archivedPositions = snapshot.archivedPositions ?? []
        positionTags = snapshot.positionTags ?? [:]
        receiptFiles = snapshot.receiptFiles ?? [:]
        stakingPositions = snapshot.stakingPositions ?? []
        limitOrders = snapshot.limitOrders ?? []
        conversionRules = snapshot.conversionRules ?? []
        advancedAlerts = snapshot.advancedAlerts ?? []
        followedEmails = snapshot.followedEmails ?? []
        profileNotes = snapshot.profileNotes ?? [:]
        roundUpEnabled = snapshot.roundUpEnabled ?? false
        roundUpJarUSD = snapshot.roundUpJarUSD ?? 0
        slippagePercent = snapshot.slippagePercent ?? 0.5
        drawdownAlertPercent = snapshot.drawdownAlertPercent ?? 15
        projectionRatePercent = snapshot.projectionRatePercent ?? 10
        reconciledIDs = snapshot.reconciledIDs ?? []
        holdingsNewsOnly = snapshot.holdingsNewsOnly ?? false
        liquidityCurrency = snapshot.liquidityCurrency ?? ""
        categoryBudgets = snapshot.categoryBudgets ?? [:]
        liquidityCardDesignID = snapshot.liquidityCardDesignID ?? "visa-classic"
        L10n.apply(language)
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
        savedCardLast4 = snapshot.savedCardLast4 ?? ""
        savedCardHolder = snapshot.savedCardHolder ?? ""
        savedCardExpiry = snapshot.savedCardExpiry ?? ""
        savedCardBIN = snapshot.savedCardBIN ?? ""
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
        // Migrazione una tantum: il vecchio JSON in chiaro diventa cifrato.
        if legacy { persist() }
    }

    // MARK: Liquidità multi-valuta

    /// Valuta in cui la carta liquidità spende di default.
    var liquidityCode: String {
        let code = liquidityCurrency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return code.isEmpty ? Fmt.code.uppercased() : code
    }

    var liquidityRate: Double {
        let rate = CurrencyService.shared.rate(for: liquidityCode)
        return rate > 0 ? rate : 1
    }

    /// Saldo di liquidità espresso nella valuta della carta.
    var liquidityBalance: Double {
        return cashBalance * liquidityRate
    }

    /// Design scelto dal catalogo per la carta multivaluta.
    var liquidityCardDesign: CardDesign {
        return CardDesign.find(liquidityCardDesignID) ?? CardCatalog.default
    }

    func setLiquidityCardDesign(_ id: String) {
        guard CardDesign.find(id) != nil else { return }
        liquidityCardDesignID = id
        persist()
    }

    func setLiquidityCurrency(_ code: String) {
        let clean = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        liquidityCurrency = clean.count == 3 ? clean : ""
        persist()
    }

    /// Controvalore in dollari di un importo espresso in una qualsiasi valuta.
    func usdValue(of amount: Double, in currency: String) -> Double {
        let code = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if code == "USD" || code.isEmpty { return amount }
        let rate = CurrencyService.shared.rate(for: code)
        return rate > 0 ? amount / rate : amount
    }

    /// La carta liquidità ha un unico saldo, quindi si paga nella sua valuta:
    /// non ha senso offrire tutte le valute per cui esiste un cambio.
    var liquidityCurrencies: [String] {
        return [liquidityCode]
    }

    // MARK: Budget per categoria

    func budgetUSD(for category: String) -> Double {
        return categoryBudgets[category] ?? 0
    }

    func setBudgetUSD(_ value: Double, for category: String) {
        if value > 0 {
            categoryBudgets[category] = value
        } else {
            categoryBudgets.removeValue(forKey: category)
        }
        persist()
    }

    var monthlyBudgetUSD: Double {
        return categoryBudgets.values.reduce(0, +)
    }

    /// Speso nel mese corrente per categoria, convertito in dollari.
    func spentUSD(category: String, monthOf date: Date = Date()) -> Double {
        let calendar = Calendar.current
        return payments
            .filter {
                PaymentCategory.from($0.category).rawValue == category
                    && $0.refunded != true
                    && calendar.isDate($0.date, equalTo: date, toGranularity: .month)
            }
            .reduce(0) { $0 + usdValue(of: $1.amount, in: $1.currency) }
    }

    var monthSpentUSD: Double {
        return PaymentCategory.allCases.reduce(0) { $0 + spentUSD(category: $1.rawValue) }
    }

    /// Quanto del budget dovrebbe essere speso oggi per restare in linea.
    func budgetPaceUSD(_ budget: Double, on date: Date = Date()) -> Double {
        let calendar = Calendar.current
        guard budget > 0,
              let range = calendar.range(of: .day, in: .month, for: date) else { return 0 }
        let day = calendar.component(.day, from: date)
        return budget * Double(day) / Double(max(range.count, 1))
    }

    /// Abbonamenti e spese ricorrenti riconosciuti dallo storico pagamenti.
    var detectedRecurringSpends: [RecurringSpend] {
        var groups: [String: [PaymentRecord]] = [:]
        for payment in payments where payment.refunded != true {
            let name = (payment.merchant ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard name.count >= 2 else { continue }
            groups[name, default: []].append(payment)
        }
        var result: [RecurringSpend] = []
        for (name, items) in groups where items.count >= 2 {
            let sorted = items.sorted { $0.date < $1.date }
            var gaps: [Double] = []
            for index in 1..<sorted.count {
                gaps.append(sorted[index].date.timeIntervalSince(sorted[index - 1].date) / 86_400)
            }
            guard !gaps.isEmpty else { continue }
            let averageGap = gaps.reduce(0, +) / Double(gaps.count)
            guard averageGap >= 12, averageGap <= 45, let last = sorted.last else { continue }
            let average = sorted.reduce(0.0) { $0 + usdValue(of: $1.amount, in: $1.currency) } / Double(sorted.count)
            result.append(
                RecurringSpend(
                    merchant: name,
                    amountUSD: average,
                    count: sorted.count,
                    cadenceDays: Int(averageGap.rounded()),
                    lastDate: last.date
                )
            )
        }
        return result.sorted { $0.amountUSD > $1.amountUSD }
    }

    // MARK: Account locale
}

// MARK: - Spese ricorrenti

/// Abbonamento o spesa ripetuta riconosciuta dallo storico dei pagamenti.
struct RecurringSpend: Identifiable, Hashable {
    var id: String { merchant.lowercased() }
    let merchant: String
    let amountUSD: Double
    let count: Int
    let cadenceDays: Int
    let lastDate: Date
}
