import Foundation
import SwiftUI

// MARK: - Token catalog

struct TokenInfo: Identifiable, Hashable {
    let id: String
    let symbol: String
    let name: String
    let colorHex: UInt32
    let glyph: String
    let price: Double
    let change24h: Double
    let decimals: Int
    let chain: String

    var color: Color { Color(hex: colorHex) }
}

enum Catalog {
    static let tokens: [TokenInfo] = [
        TokenInfo(id: "abt", symbol: "ABT", name: "ABT Wallet", colorHex: 0x2E7BFF, glyph: "A", price: 0.1284, change24h: 4.36, decimals: 2, chain: "Solana"),
        TokenInfo(id: "sol", symbol: "SOL", name: "Solana", colorHex: 0x14C8A0, glyph: "S", price: 106.53, change24h: 4.49, decimals: 4, chain: "Solana"),
        TokenInfo(id: "usdc", symbol: "USDC", name: "USD Coin", colorHex: 0x2775CA, glyph: "$", price: 1.0, change24h: 0.01, decimals: 2, chain: "Solana"),
        TokenInfo(id: "wif", symbol: "WIF", name: "dogwifhat", colorHex: 0x8B5CF6, glyph: "W", price: 0.95, change24h: 4.88, decimals: 2, chain: "Solana"),
        TokenInfo(id: "bonk", symbol: "BONK", name: "Bonk", colorHex: 0xF7931A, glyph: "B", price: 0.000084, change24h: 1.08, decimals: 0, chain: "Solana"),
        TokenInfo(id: "jup", symbol: "JUP", name: "Jupiter", colorHex: 0x1FC7B5, glyph: "J", price: 0.3158, change24h: 6.82, decimals: 2, chain: "Solana"),
        TokenInfo(id: "eth", symbol: "ETH", name: "Ethereum", colorHex: 0x627EEA, glyph: "E", price: 3420.1, change24h: -1.24, decimals: 4, chain: "Ethereum"),
        TokenInfo(id: "btc", symbol: "BTC", name: "Bitcoin", colorHex: 0xF7931A, glyph: "₿", price: 96412.0, change24h: 2.11, decimals: 5, chain: "Bitcoin")
    ]

    static func info(_ id: String) -> TokenInfo {
        return tokens.first { $0.id == id } ?? tokens[0]
    }
}

// MARK: - Records

struct TxRecord: Codable, Identifiable, Hashable {
    enum Kind: String, Codable {
        case send, receive, swap, cash, buy
    }

    var id: UUID = UUID()
    var kind: Kind
    var tokenID: String
    var amount: Double
    var fiat: Double
    var counterparty: String
    var date: Date
}

struct WalletAccount: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var hue: Double
    var address: String
    var holdings: [String: Double]
    var cash: Double
    var history: [TxRecord]

    func amount(_ tokenID: String) -> Double {
        return holdings[tokenID] ?? 0
    }

    var tokensValue: Double {
        var total = 0.0
        for (id, amount) in holdings {
            total += amount * Catalog.info(id).price
        }
        return total
    }

    var totalValue: Double { tokensValue + cash }

    var changeValue: Double {
        var previous = 0.0
        for (id, amount) in holdings {
            let info = Catalog.info(id)
            let current = amount * info.price
            previous += current / (1 + info.change24h / 100.0)
        }
        return tokensValue - previous
    }

    var changePercent: Double {
        let previous = tokensValue - changeValue
        guard previous > 0 else { return 0 }
        return (changeValue / previous) * 100
    }
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system, dark, light
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .dark: return "Dark"
        case .light: return "Light"
        }
    }
}

struct WalletSettings: Codable {
    var hideBalances: Bool = false
    var currencyCode: String = "USD"
    var pin: String = ""
    var biometricsEnabled: Bool = false
    var recoveryPhrase: [String] = []
    var walletCreatedAt: Date = Date()
}

// MARK: - Price series

enum TimeRange: String, CaseIterable, Identifiable {
    case h1 = "1H"
    case d1 = "1D"
    case w1 = "1W"
    case m1 = "1M"
    case y1 = "1Y"
    case all = "ALL"

    var id: String { rawValue }

    var points: Int {
        switch self {
        case .h1: return 60
        case .d1: return 96
        case .w1: return 84
        case .m1: return 90
        case .y1: return 120
        case .all: return 160
        }
    }

    var volatility: Double {
        switch self {
        case .h1: return 0.0022
        case .d1: return 0.005
        case .w1: return 0.012
        case .m1: return 0.022
        case .y1: return 0.045
        case .all: return 0.075
        }
    }

    var trendMultiplier: Double {
        switch self {
        case .h1: return 0.06
        case .d1: return 1
        case .w1: return 4
        case .m1: return 8
        case .y1: return 24
        case .all: return 55
        }
    }
}

struct SplitMix64 {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextDouble() -> Double {
        return Double(next() >> 11) / Double(1 << 53)
    }
}

enum PriceSeries {
    static func values(for token: TokenInfo, range: TimeRange) -> [Double] {
        var rng = SplitMix64(seed: seed(token.id + "-" + range.rawValue))
        var raw: [Double] = []
        var level = 1.0
        let count = max(range.points, 2)
        let drift = (token.change24h / 100.0) * range.trendMultiplier / Double(count)
        for _ in 0..<count {
            let noise = (rng.nextDouble() - 0.5) * 2 * range.volatility
            level = level * (1 + noise + drift)
            raw.append(level)
        }
        let last = raw.last ?? 1
        guard last != 0 else { return Array(repeating: token.price, count: count) }
        return raw.map { token.price * ($0 / last) }
    }

    private static func seed(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xCBF29CE484222325
        for byte in text.utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x100000001B3
        }
        return hash
    }
}

// MARK: - Store

final class WalletStore: ObservableObject {

    @Published var accounts: [WalletAccount] = []
    @Published var selectedAccountID: UUID = UUID()
    @Published var settings = WalletSettings()
    @Published var hasWallet = false
    @Published var isUnlocked = false

    private let fileURL: URL

    private struct Snapshot: Codable {
        var accounts: [WalletAccount]
        var selectedAccountID: UUID
        var settings: WalletSettings
        var hasWallet: Bool
    }

    init() {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = directory.appendingPathComponent("abt-wallet.json")
        load()
    }

    // MARK: Derived

    var account: WalletAccount {
        return accounts.first(where: { $0.id == selectedAccountID }) ?? accounts.first ?? Self.emptyAccount
    }

    var totalBalance: Double { account.totalValue }
    var totalChangeValue: Double { account.changeValue }
    var totalChangePercent: Double { account.changePercent }

    var displayTotal: String {
        settings.hideBalances ? "••••••" : Fmt.fiat(totalBalance)
    }

    var displayChange: String {
        settings.hideBalances ? "••••" : Fmt.fiat(totalChangeValue)
    }

    var sortedTokens: [TokenInfo] {
        return Catalog.tokens.sorted { lhs, rhs in
            let l = account.amount(lhs.id) * lhs.price
            let r = account.amount(rhs.id) * rhs.price
            return l > r
        }
    }

    var nonEmptyTokens: [TokenInfo] {
        return sortedTokens.filter { account.amount($0.id) > 0 }
    }

    var portfolioHistory: [TxRecord] {
        return account.history.sorted { $0.date > $1.date }
    }

    // MARK: Mutations

    func selectAccount(_ id: UUID) {
        selectedAccountID = id
        persist()
    }

    func addAccount(name: String) {
        let account = WalletAccount(
            name: name,
            hue: Double(accounts.count) * 0.17 + 0.55,
            address: Self.makeAddress(),
            holdings: [:],
            cash: 0,
            history: []
        )
        accounts.append(account)
        selectedAccountID = account.id
        persist()
    }

    func renameAccount(_ id: UUID, to name: String) {
        guard let index = accounts.firstIndex(where: { $0.id == id }) else { return }
        accounts[index].name = name
        persist()
    }

    func deleteAccount(_ id: UUID) {
        guard accounts.count > 1 else { return }
        accounts.removeAll { $0.id == id }
        if selectedAccountID == id, let first = accounts.first {
            selectedAccountID = first.id
        }
        persist()
    }

    func toggleHidden() {
        settings.hideBalances.toggle()
        persist()
    }

    func setCurrency(_ code: String) {
        settings.currencyCode = code
        Self.applyCurrency(code)
        persist()
    }

    @discardableResult
    func send(tokenID: String, amount: Double, to address: String) -> Bool {
        guard amount > 0, let index = accounts.firstIndex(where: { $0.id == selectedAccountID }) else { return false }
        guard accounts[index].amount(tokenID) >= amount else { return false }
        let info = Catalog.info(tokenID)
        accounts[index].holdings[tokenID] = accounts[index].amount(tokenID) - amount
        accounts[index].history.insert(
            TxRecord(kind: .send, tokenID: tokenID, amount: amount, fiat: amount * info.price, counterparty: address, date: Date()),
            at: 0
        )
        persist()
        return true
    }

    func receive(tokenID: String, amount: Double, from address: String) {
        guard amount > 0, let index = accounts.firstIndex(where: { $0.id == selectedAccountID }) else { return }
        let info = Catalog.info(tokenID)
        accounts[index].holdings[tokenID] = accounts[index].amount(tokenID) + amount
        accounts[index].history.insert(
            TxRecord(kind: .receive, tokenID: tokenID, amount: amount, fiat: amount * info.price, counterparty: address, date: Date()),
            at: 0
        )
        persist()
    }

    @discardableResult
    func swap(from: String, to: String, amount: Double) -> Bool {
        guard amount > 0, from != to, let index = accounts.firstIndex(where: { $0.id == selectedAccountID }) else { return false }
        guard accounts[index].amount(from) >= amount else { return false }
        let inInfo = Catalog.info(from)
        let outInfo = Catalog.info(to)
        let received = (amount * inInfo.price) / max(outInfo.price, 0.0000001)
        accounts[index].holdings[from] = accounts[index].amount(from) - amount
        accounts[index].holdings[to] = accounts[index].amount(to) + received
        accounts[index].history.insert(
            TxRecord(kind: .swap, tokenID: to, amount: received, fiat: received * outInfo.price, counterparty: "\(inInfo.symbol) → \(outInfo.symbol)", date: Date()),
            at: 0
        )
        persist()
        return true
    }

    func addCash(_ value: Double) {
        guard value != 0, let index = accounts.firstIndex(where: { $0.id == selectedAccountID }) else { return }
        accounts[index].cash += value
        accounts[index].history.insert(
            TxRecord(kind: .cash, tokenID: "usdc", amount: value, fiat: value, counterparty: value >= 0 ? "Cash deposit" : "Cash withdrawal", date: Date()),
            at: 0
        )
        persist()
    }

    // MARK: Wallet lifecycle

    func createWallet(phrase: [String], pin: String, biometrics: Bool) {
        settings = WalletSettings()
        settings.recoveryPhrase = phrase
        settings.pin = pin
        settings.biometricsEnabled = biometrics
        settings.walletCreatedAt = Date()
        Self.applyCurrency(settings.currencyCode)
        accounts = [Self.defaultAccount(), Self.savingsAccount()]
        selectedAccountID = accounts[0].id
        hasWallet = true
        isUnlocked = true
        persist()
    }

    func resetWallet() {
        hasWallet = false
        isUnlocked = false
        accounts = []
        settings = WalletSettings()
        Self.applyCurrency("USD")
        persist()
    }

    // MARK: Persistence

    private func persist() {
        let snapshot = Snapshot(accounts: accounts, selectedAccountID: selectedAccountID, settings: settings, hasWallet: hasWallet)
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("ABT Wallet: salvataggio fallito - \(error.localizedDescription)")
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            Self.applyCurrency(settings.currencyCode)
            return
        }
        accounts = snapshot.accounts
        selectedAccountID = snapshot.selectedAccountID
        settings = snapshot.settings
        hasWallet = snapshot.hasWallet
        Self.applyCurrency(settings.currencyCode)
    }

    static func applyCurrency(_ code: String) {
        Fmt.code = code
        switch code {
        case "EUR":
            Fmt.rate = 0.92
            Fmt.symbol = "€"
        case "GBP":
            Fmt.rate = 0.79
            Fmt.symbol = "£"
        default:
            Fmt.rate = 1.0
            Fmt.symbol = "$"
        }
    }

    // MARK: Demo data

    static let emptyAccount = WalletAccount(name: "Account", hue: 0.58, address: "", holdings: [:], cash: 0, history: [])

    static func makeAddress() -> String {
        let alphabet = Array("123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz")
        var rng = SplitMix64(seed: UInt64(Date().timeIntervalSince1970 * 1000))
        var result = "ABT"
        for _ in 0..<41 {
            let index = Int(rng.next() % UInt64(alphabet.count))
            result.append(alphabet[index])
        }
        return result
    }

    static func savingsAccount() -> WalletAccount {
        let now = Date()
        return WalletAccount(
            name: "Savings",
            hue: 0.72,
            address: makeAddress(),
            holdings: ["sol": 3.2, "usdc": 250, "abt": 500],
            cash: 0,
            history: [
                TxRecord(kind: .receive, tokenID: "sol", amount: 3.2, fiat: 340.9, counterparty: "ABT9mP2vL8sR4tY6wH1jD5cB3gF0aE7uK2nQ9xKq7f3kZ", date: now.addingTimeInterval(-86_400)),
                TxRecord(kind: .buy, tokenID: "abt", amount: 500, fiat: 61.2, counterparty: "Card purchase", date: now.addingTimeInterval(-172_800))
            ]
        )
    }

    func setPin(_ pin: String) {
        settings.pin = pin
        persist()
    }

    static func defaultAccount() -> WalletAccount {
        let holdings: [String: Double] = [
            "abt": 1_250,
            "sol": 24.5,
            "usdc": 1_800,
            "wif": 600,
            "bonk": 5_000_000,
            "jup": 950,
            "eth": 0.28
        ]
        let now = Date()
        let history: [TxRecord] = [
            TxRecord(kind: .receive, tokenID: "sol", amount: 2.4, fiat: 255.67, counterparty: "9xQeWvG816bUx9EPjHmaT23yvVM2ZWbrrpZb9PusVFin", date: now.addingTimeInterval(-3_400)),
            TxRecord(kind: .swap, tokenID: "bonk", amount: 1_250_000, fiat: 105.0, counterparty: "SOL → BONK", date: now.addingTimeInterval(-37_000)),
            TxRecord(kind: .send, tokenID: "usdc", amount: 120, fiat: 120, counterparty: "6QJWABT3nHhZ7wZ4gk9yYhT2qSNbmV1o7RkZqP8d4YtM", date: now.addingTimeInterval(-108_000)),
            TxRecord(kind: .receive, tokenID: "jup", amount: 150, fiat: 47.37, counterparty: "ABT4tY6wH1jD5cB3gF0aE7uK2nQ9xKq7f3kZxN9mP2vL", date: now.addingTimeInterval(-186_400)),
            TxRecord(kind: .buy, tokenID: "sol", amount: 5.0, fiat: 512.4, counterparty: "Card purchase", date: now.addingTimeInterval(-420_000))
        ]
        return WalletAccount(
            name: "Account 1",
            hue: 0.58,
            address: "ABTq7f3kZxN9mP2vL8sR4tY6wH1jD5cB3gF0aE7uK2nQ9",
            holdings: holdings,
            cash: 0,
            history: history
        )
    }
}
