import Foundation

/// Cambi USD -> valuta, aggiornati dal servizio pubblico di Coinbase
/// (copertura ampia e aggiornamento continuo) con fallback su open.er-api.
/// Tutti gli importi dell'app sono salvati in USD e convertiti solo per la visualizzazione.
final class CurrencyService {
    static let shared = CurrencyService()

    private(set) var rates: [String: Double] = ["USD": 1]
    private(set) var lastUpdate: Date?
    private(set) var source = ""

    private var blockedUntil: Date?
    private var lastAttempt: Date?
    private let session: URLSession

    private struct CoinbaseResponse: Decodable {
        struct Payload: Decodable {
            let rates: [String: FlexibleNumber]
        }
        let data: Payload
    }

    private struct ErApiResponse: Decodable {
        let result: String?
        let rates: [String: FlexibleNumber]?
    }

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 20
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    func restore(rates: [String: Double], date: Date?) {
        guard !rates.isEmpty else { return }
        self.rates = rates
        lastUpdate = date
        source = "cache"
    }

    func rate(for code: String) -> Double {
        let key = code.uppercased()
        if let value = rates[key], value > 0 { return value }
        return 1
    }

    /// Solo le valute fiat correnti (ISO 4217), ordinate per codice.
    func fiatCodes() -> [String] {
        let iso = Set(Locale.Currency.isoCurrencies.map { $0.identifier.uppercased() })
        let available = rates.keys.filter { iso.contains($0) }
        return available.sorted()
    }

    @discardableResult
    func refresh() async -> Bool {
        if let blockedUntil = blockedUntil, Date() < blockedUntil { return false }
        if let lastAttempt = lastAttempt, Date().timeIntervalSince(lastAttempt) < 30 { return false }
        if let last = lastUpdate, Date().timeIntervalSince(last) < 45 { return false }
        lastAttempt = Date()

        var merged: [String: Double] = [:]
        if let coinbase = try? await coinbaseRates(), coinbase.count > 100 {
            merged = coinbase
        }
        if let er = try? await erApiRates(), er.count > 50 {
            if merged.isEmpty {
                merged = er
            } else {
                for (key, value) in er where merged[key] == nil {
                    merged[key] = value
                }
            }
        }

        guard merged.count > 50 else {
            blockedUntil = Date().addingTimeInterval(120)
            return false
        }
        rates = merged
        lastUpdate = Date()
        source = "Coinbase · open.er-api"
        blockedUntil = nil
        return true
    }

    private func coinbaseRates() async throws -> [String: Double] {
        guard let url = URL(string: "https://api.coinbase.com/v2/exchange-rates?currency=USD") else {
            throw ServiceError.badURL
        }
        let response = try await load(url, as: CoinbaseResponse.self)
        var result: [String: Double] = ["USD": 1]
        for (key, value) in response.data.rates where value.value > 0 {
            result[key.uppercased()] = value.value
        }
        return result
    }

    private func erApiRates() async throws -> [String: Double] {
        guard let url = URL(string: "https://open.er-api.com/v6/latest/USD") else {
            throw ServiceError.badURL
        }
        let response = try await load(url, as: ErApiResponse.self)
        var result: [String: Double] = ["USD": 1]
        for (key, value) in (response.rates ?? [:]) where value.value > 0 {
            result[key.uppercased()] = value.value
        }
        return result
    }

    private func load<T: Decodable>(_ url: URL, as type: T.Type) async throws -> T {
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw ServiceError.http(http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
