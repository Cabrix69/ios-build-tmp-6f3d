import Foundation

// MARK: - Errors

enum ServiceError: LocalizedError {
    case badURL
    case http(Int)
    case decoding
    case network(String)
    case invalidAddress
    case cancelled

    var errorDescription: String? {
        switch self {
        case .badURL: return "URL non valido."
        case .http(let code):
            if code == 429 { return "Troppe richieste ai server di prezzo. Riprova tra poco." }
            if code == 404 { return "Dati non trovati." }
            return "Il server ha risposto \(code)."
        case .decoding: return "Risposta del server non leggibile."
        case .network(let message): return message
        case .invalidAddress: return "Indirizzo non valido per questa rete."
        case .cancelled: return "Richiesta annullata."
        }
    }
}

extension Error {
    /// Un annullamento (cambio schermata, refresh sovrapposto) non è un errore da mostrare.
    var isCancellation: Bool {
        if self is CancellationError { return true }
        if let service = self as? ServiceError, case .cancelled = service { return true }
        if let url = self as? URLError, url.code == .cancelled { return true }
        return false
    }
}

// MARK: - Flexible number

struct FlexibleNumber: Decodable {
    let value: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let double = try? container.decode(Double.self) {
            value = double
            return
        }
        if let string = try? container.decode(String.self), let double = Double(string) {
            value = double
            return
        }
        value = 0
    }
}

// MARK: - CoinGecko

struct CoinListItem: Codable, Identifiable, Hashable {
    let id: String
    let symbol: String
    let name: String
}

final class MarketService {
    static let shared = MarketService()

    private let session: URLSession
    private var coinList: [CoinListItem]?
    private var coinListDate: Date?
    private var chartCache: [String: [Double]] = [:]
    private var chartDates: [String: Date] = [:]

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    private func fetch<T: Decodable>(_ urlString: String, as type: T.Type) async throws -> T {
        guard let url = URL(string: urlString) else { throw ServiceError.badURL }
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                throw ServiceError.http(http.statusCode)
            }
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                throw ServiceError.decoding
            }
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw ServiceError.cancelled
        } catch is CancellationError {
            throw ServiceError.cancelled
        } catch let error as ServiceError {
            throw error
        } catch {
            throw ServiceError.network(error.localizedDescription)
        }
    }

    func markets(currency: String, page: Int = 1, perPage: Int = 100) async throws -> [Coin] {
        let url = "https://api.coingecko.com/api/v3/coins/markets?vs_currency=\(currency)&order=market_cap_desc&per_page=\(perPage)&page=\(page)&sparkline=true&price_change_percentage=24h,7d"
        return try await fetch(url, as: [Coin].self)
    }

    func markets(ids: [String], currency: String) async throws -> [Coin] {
        let joined = ids.joined(separator: ",")
        let url = "https://api.coingecko.com/api/v3/coins/markets?vs_currency=\(currency)&ids=\(joined)&sparkline=true&price_change_percentage=24h,7d"
        return try await fetch(url, as: [Coin].self)
    }

    func chart(coinID: String, range: ChartRange, currency: String) async throws -> [Double] {
        let key = "\(coinID)-\(range.rawValue)-\(currency)"
        if let cached = chartCache[key], let date = chartDates[key], Date().timeIntervalSince(date) < 300 {
            return cached
        }
        struct Response: Decodable {
            let prices: [[Double]]
        }
        let url = "https://api.coingecko.com/api/v3/coins/\(coinID)/market_chart?vs_currency=\(currency)&days=\(range.days)"
        let response = try await fetch(url, as: Response.self)
        let values = response.prices.compactMap { row in row.count > 1 ? row[1] : nil }
        chartCache[key] = values
        chartDates[key] = Date()
        return values
    }

    func coinList() async throws -> [CoinListItem] {
        if let cached = coinList, let date = coinListDate, Date().timeIntervalSince(date) < 3600 {
            return cached
        }
        let items = try await fetch("https://api.coingecko.com/api/v3/coins/list", as: [CoinListItem].self)
        coinList = items
        coinListDate = Date()
        return items
    }

    func simplePrices(ids: [String], currency: String) async throws -> [String: Double] {
        guard !ids.isEmpty else { return [:] }
        let joined = ids.joined(separator: ",")
        let url = "https://api.coingecko.com/api/v3/simple/price?ids=\(joined)&vs_currencies=\(currency)"
        let response = try await fetch(url, as: [String: [String: Double]].self)
        var result: [String: Double] = [:]
        for (key, value) in response {
            result[key] = value[currency] ?? 0
        }
        return result
    }

    func tokenPrices(contracts: [String], currency: String) async throws -> [String: Double] {
        guard !contracts.isEmpty else { return [:] }
        let joined = contracts.map { $0.lowercased() }.joined(separator: ",")
        let url = "https://api.coingecko.com/api/v3/simple/token_price/ethereum?contract_addresses=\(joined)&vs_currencies=\(currency)"
        let response = try await fetch(url, as: [String: [String: Double]].self)
        var result: [String: Double] = [:]
        for (key, value) in response {
            result[key.lowercased()] = value[currency] ?? 0
        }
        return result
    }
}

// MARK: - On-chain lookups (read only)

struct ChainService {
    static let shared = ChainService()

    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    func holdings(for watch: WatchAddress) async throws -> [WatchedHolding] {
        switch watch.chain {
        case .bitcoin:
            return try await bitcoinHoldings(watch)
        case .ethereum:
            return try await ethereumHoldings(watch)
        case .polygon, .arbitrum, .base, .optimism:
            return try await evmNativeHoldings(watch)
        case .solana:
            return try await solanaHoldings(watch)
        }
    }

    // MARK: EVM L2 (solo saldo nativo via RPC pubblico)

    private struct EVMRPCResponse: Decodable {
        struct RPCError: Decodable {
            let message: String?
        }
        let result: String?
        let error: RPCError?
    }

    private func evmNativeHoldings(_ watch: WatchAddress) async throws -> [WatchedHolding] {
        let address = watch.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard address.lowercased().hasPrefix("0x"), address.count == 42 else {
            throw ServiceError.invalidAddress
        }
        guard let rpc = watch.chain.rpcURL, let url = URL(string: rpc) else {
            throw ServiceError.badURL
        }
        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": 1,
            "method": "eth_getBalance",
            "params": [address, "latest"]
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw ServiceError.http(http.statusCode)
        }
        guard let decoded = try? JSONDecoder().decode(EVMRPCResponse.self, from: data) else {
            throw ServiceError.decoding
        }
        if let error = decoded.error {
            throw ServiceError.network(error.message ?? "Errore RPC \(watch.chain.label).")
        }
        guard let hex = decoded.result else { throw ServiceError.decoding }
        let amount = Self.hexDouble(hex) / 1_000_000_000_000_000_000
        if amount <= 0 { return [] }
        return [
            WatchedHolding(
                id: watch.chain.rawValue,
                coinID: watch.chain.nativeCoinID,
                symbol: watch.chain.nativeSymbol,
                name: watch.chain.nativeName,
                amount: amount,
                price: nil,
                sourceChain: watch.chain,
                contract: nil
            )
        ]
    }

    static func hexDouble(_ hex: String) -> Double {
        let clean = hex.lowercased().hasPrefix("0x") ? String(hex.dropFirst(2)) : hex
        var value = 0.0
        for character in clean {
            guard let digit = character.hexDigitValue else { continue }
            value = value * 16 + Double(digit)
        }
        return value
    }

    func resolveENS(_ name: String) async -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.hasSuffix(".eth") else { return nil }
        guard let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://api.ensideas.com/ens/resolve/\(encoded)") else {
            return nil
        }
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200 else {
            return nil
        }
        struct ENSResponse: Decodable {
            let address: String?
        }
        guard let decoded = try? JSONDecoder().decode(ENSResponse.self, from: data),
              let address = decoded.address,
              address.lowercased().hasPrefix("0x"),
              address.count == 42 else {
            return nil
        }
        return address
    }

    // MARK: Bitcoin

    private struct BlockstreamAddress: Decodable {
        struct Stats: Decodable {
            let funded_txo_sum: Double
            let spent_txo_sum: Double
            let tx_count: Int
        }
        let chain_stats: Stats
    }

    private func bitcoinHoldings(_ watch: WatchAddress) async throws -> [WatchedHolding] {
        let address = watch.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty else { throw ServiceError.invalidAddress }
        guard let url = URL(string: "https://blockstream.info/api/address/\(address)") else {
            throw ServiceError.invalidAddress
        }
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode == 400 || http.statusCode == 404 {
            throw ServiceError.invalidAddress
        }
        guard let decoded = try? JSONDecoder().decode(BlockstreamAddress.self, from: data) else {
            throw ServiceError.decoding
        }
        let sats = decoded.chain_stats.funded_txo_sum - decoded.chain_stats.spent_txo_sum
        let amount = max(sats, 0) / 100_000_000
        if amount <= 0 { return [] }
        return [
            WatchedHolding(
                id: "bitcoin",
                coinID: "bitcoin",
                symbol: "BTC",
                name: "Bitcoin",
                amount: amount,
                price: nil,
                sourceChain: .bitcoin,
                contract: nil
            )
        ]
    }

    // MARK: Ethereum

    private struct BlockscoutAddress: Decodable {
        let coin_balance: FlexibleNumber?
    }

    private struct BlockscoutTokenBalance: Decodable {
        struct Token: Decodable {
            let address: String?
            let address_hash: String?
            let decimals: FlexibleNumber?
            let symbol: String?
            let name: String?
            let exchange_rate: FlexibleNumber?
        }
        let token: Token
        let value: FlexibleNumber?
    }

    private func ethereumHoldings(_ watch: WatchAddress) async throws -> [WatchedHolding] {
        let address = watch.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard address.lowercased().hasPrefix("0x"), address.count == 42 else {
            throw ServiceError.invalidAddress
        }
        var holdings: [WatchedHolding] = []

        if let url = URL(string: "https://eth.blockscout.com/api/v2/addresses/\(address)") {
            var request = URLRequest(url: url)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            if let (data, response) = try? await session.data(for: request),
               let http = response as? HTTPURLResponse, http.statusCode == 200,
               let decoded = try? JSONDecoder().decode(BlockscoutAddress.self, from: data) {
                let wei = decoded.coin_balance?.value ?? 0
                let amount = wei / 1_000_000_000_000_000_000
                if amount > 0 {
                    holdings.append(
                        WatchedHolding(
                            id: "ethereum",
                            coinID: "ethereum",
                            symbol: "ETH",
                            name: "Ethereum",
                            amount: amount,
                            price: nil,
                            sourceChain: .ethereum,
                            contract: nil
                        )
                    )
                }
            }
        }

        if let url = URL(string: "https://eth.blockscout.com/api/v2/addresses/\(address)/token-balances") {
            var request = URLRequest(url: url)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            if let (data, response) = try? await session.data(for: request),
               let http = response as? HTTPURLResponse, http.statusCode == 200,
               let decoded = try? JSONDecoder().decode([BlockscoutTokenBalance].self, from: data) {
                for item in decoded.prefix(30) {
                    guard let contract = item.token.address ?? item.token.address_hash,
                          let decimals = item.token.decimals?.value,
                          let rawValue = item.value?.value else { continue }
                    let amount = rawValue / pow(10, decimals)
                    guard amount > 0 else { continue }
                    let symbol = (item.token.symbol ?? "TOKEN").uppercased()
                    holdings.append(
                        WatchedHolding(
                            id: "eth:" + contract.lowercased(),
                            coinID: "eth:" + contract.lowercased(),
                            symbol: symbol,
                            name: item.token.name ?? symbol,
                            amount: amount,
                            price: item.token.exchange_rate?.value,
                            sourceChain: .ethereum,
                            contract: contract.lowercased()
                        )
                    )
                }
            }
        }

        return holdings
    }

    // MARK: Solana

    private struct SolanaRPCResponse: Decodable {
        struct Value: Decodable {
            let value: Double?
        }
        let result: Value?
        let error: SolanaRPCError?
    }

    private struct SolanaRPCError: Decodable {
        let message: String?
    }

    private func solanaHoldings(_ watch: WatchAddress) async throws -> [WatchedHolding] {
        let address = watch.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard address.count >= 32, address.count <= 44 else { throw ServiceError.invalidAddress }
        guard let url = URL(string: "https://api.mainnet-beta.solana.com") else { throw ServiceError.badURL }

        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": 1,
            "method": "getBalance",
            "params": [address]
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw ServiceError.http(http.statusCode)
        }
        guard let decoded = try? JSONDecoder().decode(SolanaRPCResponse.self, from: data) else {
            throw ServiceError.decoding
        }
        if let error = decoded.error {
            throw ServiceError.network(error.message ?? "Errore RPC Solana.")
        }
        let lamports = decoded.result?.value ?? 0
        let amount = lamports / 1_000_000_000
        if amount <= 0 { return [] }
        return [
            WatchedHolding(
                id: "solana",
                coinID: "solana",
                symbol: "SOL",
                name: "Solana",
                amount: amount,
                price: nil,
                sourceChain: .solana,
                contract: nil
            )
        ]
    }
}
