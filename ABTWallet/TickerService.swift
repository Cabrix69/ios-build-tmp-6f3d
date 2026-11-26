import Foundation

/// Prezzi spot quasi in tempo reale dalle coppie USDT pubbliche di Binance.
/// Una richiesta al secondo è ampiamente entro i limiti dell'API (peso 2 su 6000 al minuto),
/// a differenza di CoinGecko che consente poche richieste al minuto.
final class TickerService {
    static let shared = TickerService()

    private let session: URLSession
    private var knownPairs: Set<String>?
    private var knownPairsDate: Date?
    private var blockedUntil: Date?

    private struct Ticker: Decodable {
        let symbol: String
        let price: String
    }

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 10
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    /// Restituisce i prezzi indicizzati per simbolo minuscolo (es. "btc" -> 60480.6).
    func prices(forSymbols symbols: [String]) async -> [String: Double] {
        let unique = Array(Set(symbols.map { $0.uppercased() })).filter { !$0.isEmpty }
        guard !unique.isEmpty else { return [:] }
        if let blockedUntil = blockedUntil, Date() < blockedUntil { return [:] }

        if knownPairs == nil || Date().timeIntervalSince(knownPairsDate ?? .distantPast) > 21_600 {
            do {
                let all = try await allTickers()
                guard !all.isEmpty else { return [:] }
                knownPairs = Set(all.map { $0.symbol })
                knownPairsDate = Date()
                blockedUntil = nil
                return map(all)
            } catch {
                blockedUntil = Date().addingTimeInterval(60)
                return [:]
            }
        }

        var pairs: [String] = []
        for symbol in unique {
            let pair = symbol + "USDT"
            if knownPairs?.contains(pair) == true {
                pairs.append(pair)
            }
        }
        pairs.sort()
        pairs = Array(pairs.prefix(120))
        guard !pairs.isEmpty else { return [:] }

        do {
            let tickers = try await tickers(pairs: pairs)
            return map(tickers)
        } catch {
            knownPairs = nil
            blockedUntil = Date().addingTimeInterval(30)
            return [:]
        }
    }

    private func map(_ tickers: [Ticker]) -> [String: Double] {
        var result: [String: Double] = [:]
        for ticker in tickers where ticker.symbol.hasSuffix("USDT") {
            guard let price = Double(ticker.price), price > 0 else { continue }
            let base = String(ticker.symbol.dropLast(4)).lowercased()
            result[base] = price
        }
        return result
    }

    private func allTickers() async throws -> [Ticker] {
        guard let url = URL(string: "https://api.binance.com/api/v3/ticker/price") else { return [] }
        return try await load(url)
    }

    private func tickers(pairs: [String]) async throws -> [Ticker] {
        guard var components = URLComponents(string: "https://api.binance.com/api/v3/ticker/price") else {
            return []
        }
        let json = "[" + pairs.map { "\"\($0)\"" }.joined(separator: ",") + "]"
        components.queryItems = [URLQueryItem(name: "symbols", value: json)]
        guard let url = components.url else { return [] }
        return try await load(url)
    }

    private func load(_ url: URL) async throws -> [Ticker] {
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return [] }
        return try JSONDecoder().decode([Ticker].self, from: data)
    }
}
