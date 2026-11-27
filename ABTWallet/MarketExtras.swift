import Foundation
import SwiftUI

// MARK: - Modelli

struct FearGreed: Equatable {
    let value: Int
    let classification: String

    var color: Color {
        switch value {
        case ..<25: return Palette.negative
        case 25..<45: return Color(hex: 0xFF9F43)
        case 45..<55: return Color(hex: 0xF5C542)
        case 55..<75: return Color(hex: 0x9BD45A)
        default: return Palette.positive
        }
    }

    var italianLabel: String {
        let key = classification.lowercased()
        if key.contains("extreme fear") { return "Paura estrema" }
        if key.contains("extreme greed") { return "Avidità estrema" }
        if key.contains("fear") { return "Paura" }
        if key.contains("greed") { return "Avidità" }
        if key.contains("neutral") { return "Neutro" }
        return classification
    }
}

struct GlobalMarket: Equatable {
    let marketCapUSD: Double
    let volumeUSD: Double
    let btcDominance: Double
    let ethDominance: Double
    let change24h: Double
}

struct GasEstimate: Identifiable, Equatable {
    let chain: Chain
    let gwei: Double

    var id: String { chain.rawValue }

    var label: String { chain.label }

    var formatted: String {
        if gwei < 1 { return String(format: "%.2f gwei", gwei) }
        if gwei < 10 { return String(format: "%.1f gwei", gwei) }
        return String(format: "%.0f gwei", gwei)
    }
}

// MARK: - Servizio

/// Dati di contesto che non richiedono chiavi API: sentiment (alternative.me),
/// statistiche globali (CoinGecko) e costo del gas letto dagli RPC pubblici.
final class MarketExtrasService {
    static let shared = MarketExtrasService()

    private let session: URLSession

    private static let gasEndpoints: [(chain: Chain, url: String)] = [
        (.ethereum, "https://ethereum-rpc.publicnode.com"),
        (.base, "https://mainnet.base.org"),
        (.arbitrum, "https://arb1.arbitrum.io/rpc"),
        (.optimism, "https://mainnet.optimism.io"),
        (.polygon, "https://polygon-bor-rpc.publicnode.com")
    ]

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 20
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    // MARK: Fear & Greed

    private struct FearGreedResponse: Decodable {
        struct Item: Decodable {
            let value: String?
            let value_classification: String?
        }
        let data: [Item]?
    }

    func fearGreed() async -> FearGreed? {
        guard let url = URL(string: "https://api.alternative.me/fng/?limit=1") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(FearGreedResponse.self, from: data),
              let item = decoded.data?.first,
              let raw = item.value, let value = Int(raw) else {
            return nil
        }
        return FearGreed(value: value, classification: item.value_classification ?? "Neutral")
    }

    // MARK: Global

    private struct GlobalResponse: Decodable {
        struct Payload: Decodable {
            let total_market_cap: [String: Double]?
            let total_volume: [String: Double]?
            let market_cap_percentage: [String: Double]?
            let market_cap_change_percentage_24h_usd: Double?
        }
        let data: Payload?
    }

    func global() async -> GlobalMarket? {
        guard let url = URL(string: "https://api.coingecko.com/api/v3/global") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(GlobalResponse.self, from: data),
              let payload = decoded.data,
              let cap = payload.total_market_cap?["usd"],
              let volume = payload.total_volume?["usd"] else {
            return nil
        }
        return GlobalMarket(
            marketCapUSD: cap,
            volumeUSD: volume,
            btcDominance: payload.market_cap_percentage?["btc"] ?? 0,
            ethDominance: payload.market_cap_percentage?["eth"] ?? 0,
            change24h: payload.market_cap_change_percentage_24h_usd ?? 0
        )
    }

    // MARK: Gas

    private struct RPCResponse: Decodable {
        let result: String?
    }

    func gasEstimates() async -> [GasEstimate] {
        var results: [GasEstimate] = []
        for endpoint in Self.gasEndpoints {
            if let estimate = await gas(chain: endpoint.chain, urlString: endpoint.url) {
                results.append(estimate)
            }
        }
        return results
    }

    private func gas(chain: Chain, urlString: String) async -> GasEstimate? {
        guard let url = URL(string: urlString) else { return nil }
        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": 1,
            "method": "eth_gasPrice",
            "params": []
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        guard let (data, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(RPCResponse.self, from: data),
              let hex = decoded.result else {
            return nil
        }
        let wei = ChainService.hexDouble(hex)
        guard wei > 0 else { return nil }
        return GasEstimate(chain: chain, gwei: wei / 1_000_000_000)
    }
}

// MARK: - Card panoramica

struct MarketPulseCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text(L10n.t("PANORAMICA MERCATO"))
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(Fmt.refreshLabel(store.extrasUpdated))
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.textTertiary)
            }

            HStack(alignment: .top, spacing: 12) {
                if let fear = store.fearGreed {
                    stat(
                        title: L10n.t("Sentiment"),
                        value: "\(fear.value)",
                        note: fear.italianLabel,
                        color: fear.color
                    )
                }
                if let global = store.globalMarket {
                    stat(
                        title: L10n.t("Cap. globale"),
                        value: Fmt.compact(global.marketCapUSD),
                        note: Fmt.percent(global.change24h) + " 24h",
                        color: global.change24h >= 0 ? Palette.positive : Palette.negative
                    )
                    stat(
                        title: L10n.t("Dominanza"),
                        value: String(format: "BTC %.1f%%", global.btcDominance),
                        note: String(format: "ETH %.1f%%", global.ethDominance),
                        color: Palette.text
                    )
                }
                if store.fearGreed == nil && store.globalMarket == nil {
                    Text("Lettura del mercato…")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                }
            }

            if let coin = store.topGainer {
                NavigationLink(value: coin) {
                    HStack(spacing: 8) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xFF9F43))
                        Text(L10n.t("Migliore 24h"))
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                        Text(coin.symbolUpper)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        ChangePill(percent: coin.priceChange24h ?? 0, compact: true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .padding(14)
        .abtCard(radius: 18)
    }

    private func stat(title: String, value: String, note: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(color)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(note)
                .font(.system(size: 9))
                .foregroundStyle(Palette.textTertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Gas

struct GasCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("GAS FEE")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Button("Aggiorna") {
                    Task { await store.refreshExtras(force: true) }
                    Haptics.tap()
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
            }

            if store.gasEstimates.isEmpty {
                Text("Lettura delle tariffe dalle reti…")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            } else {
                ForEach(store.gasEstimates) { gas in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(gas.gwei < 5 ? Palette.positive : (gas.gwei < 30 ? Color(hex: 0xF5C542) : Palette.negative))
                            .frame(width: 6, height: 6)
                        Text(gas.label)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Text(gas.formatted)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(14)
        .abtCard(radius: 18)
    }
}
