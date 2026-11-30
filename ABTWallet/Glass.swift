import SwiftUI
import UIKit

// MARK: - Blur UIKit reale (fallback di Liquid Glass)

/// Su iOS 17–25 il vetro usa un vero UIVisualEffectView, non un gradiente.
struct GlassBlurView: UIViewRepresentable {
    var style: UIBlurEffect.Style = .systemUltraThinMaterial

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: style))
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIVisualEffectView, context: Context) {
        view.effect = UIBlurEffect(style: style)
    }
}

// MARK: - Liquid Glass

/// Applica Liquid Glass quando l'SDK lo supporta, con un materiale di riserva
/// per le versioni precedenti di iOS.
extension View {
    @ViewBuilder
    func abtGlass<S: Shape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            Group {
                if let tint {
                    self.glassEffect(.regular.tint(tint).interactive(interactive), in: shape)
                } else {
                    self.glassEffect(.regular.interactive(interactive), in: shape)
                }
            }
        } else {
            self
                .background {
                    ZStack {
                        GlassBlurView()
                        // Il tint deve restare visibile anche senza Liquid Glass:
                        // altrimenti i bottoni colorati (es. paga) perdono il colore.
                        if let tint {
                            tint.opacity(0.82)
                        }
                    }
                    .clipShape(shape)
                }
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [.white.opacity(0.20), .white.opacity(0.04), .clear, .white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)
                }
                .overlay {
                    shape.stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.42), .white.opacity(0.08), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
                }
                .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
        }
    }
}

/// Raggruppa più superfici in vetro perché si fondano tra loro.
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

// MARK: - Ricerca asset in basso

struct AssetSearchBar: View {
    @EnvironmentObject private var store: AppStore
    var onTap: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            onTap()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                Text(L10n.t("Cerca un asset", "Search an asset"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Spacer(minLength: 0)
                if !store.positions.isEmpty {
                    Text("\(store.positions.count)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .contentShape(Capsule())
            .abtGlass(Capsule(), interactive: true)
        }
        .buttonStyle(ABTPressableStyle())
        .background(Color.clear)
        .accessibilityLabel(L10n.t("Cerca un asset", "Search an asset"))
    }
}

/// Ricerca unica: tutte le cripto del catalogo e tutti i mercati del desk.
struct AssetSearchView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var catalog: [CoinListItem] = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?

    private var trimmed: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var coinResults: [CoinListItem] {
        if trimmed.isEmpty {
            return store.coins
                .sorted { ($0.marketCapRank ?? 9_999) < ($1.marketCapRank ?? 9_999) }
                .prefix(12)
                .map { CoinListItem(id: $0.id, symbol: $0.symbol, name: $0.name) }
        }
        if !catalog.isEmpty { return catalog }
        let needle = trimmed.lowercased()
        return store.coins
            .filter {
                $0.symbol.lowercased().contains(needle)
                    || $0.name.lowercased().contains(needle)
                    || $0.id.lowercased().contains(needle)
            }
            .prefix(20)
            .map { CoinListItem(id: $0.id, symbol: $0.symbol, name: $0.name) }
    }

    private var marketResults: [TradeInstrument] {
        let needle = trimmed.lowercased()
        let all = TradeUniverse.all
        if needle.isEmpty {
            return Array(all.filter { $0.klass == .index }.prefix(10))
        }
        let matches = all.filter { item in
            item.id.lowercased().contains(needle)
                || item.name.lowercased().contains(needle)
                || item.klass.label.lowercased().contains(needle)
                || (item.exchange?.city.lowercased().contains(needle) ?? false)
                || (item.exchange?.name.lowercased().contains(needle) ?? false)
                || (item.exchange?.id.lowercased().contains(needle) ?? false)
        }
        return Array(matches.prefix(40))
    }

    private var hasResults: Bool { !coinResults.isEmpty || !marketResults.isEmpty }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchField(text: $query, placeholder: L10n.t("Cerca un asset", "Search an asset"))
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 8)

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if isSearching {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small).tint(Palette.accentBright)
                                Text(L10n.t("Ricerca in corso…", "Searching…"))
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                        }

                        if !hasResults && !isSearching {
                            VStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(Palette.textTertiary)
                                Text(L10n.t("Nessun asset per “\(query)”", "No asset for “\(query)”"))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 44)
                        }

                        if !coinResults.isEmpty {
                            sectionHeader(L10n.t("Cripto", "Crypto"), icon: "bitcoinsign.circle.fill", count: coinResults.count)
                            ForEach(coinResults) { item in
                                coinRow(item)
                            }
                        }

                        if !marketResults.isEmpty {
                            sectionHeader(L10n.t("Mercati", "Markets"), icon: "chart.xyaxis.line", count: marketResults.count)
                            ForEach(marketResults) { instrument in
                                NavigationLink(value: instrument) {
                                    TradeInstrumentRow(instrument: instrument)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 7)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }

                        if trimmed.isEmpty {
                            Text(L10n.t(
                                "Cerca tra tutte le cripto e tutti i mercati: azioni, ETF, obbligazioni, valute, materie prime, indici, future e opzioni.",
                                "Search every crypto and every market: stocks, ETFs, bonds, FX, commodities, indices, futures and options."
                            ))
                            .font(.system(size: 9.5))
                            .foregroundStyle(Palette.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 18)
                            .padding(.top, 18)
                            .padding(.bottom, 24)
                        }
                    }
                    .padding(.bottom, 20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .abtScreen()
            .navigationDestination(for: Coin.self) { coin in
                CoinDetailView(coin: coin, coinID: coin.id)
            }
            .navigationDestination(for: CoinRoute.self) { route in
                CoinDetailView(coin: nil, coinID: route.id)
            }
            .navigationDestination(for: TradeInstrument.self) { instrument in
                TradeInstrumentView(instrument: instrument)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .tint(Palette.accentBright)
        .onChange(of: query) { _, value in
            searchTask?.cancel()
            let needle = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !needle.isEmpty else {
                catalog = []
                isSearching = false
                return
            }
            isSearching = true
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 300_000_000)
                guard !Task.isCancelled else { return }
                let found = await store.searchCatalog(needle)
                guard !Task.isCancelled else { return }
                catalog = found
                isSearching = false
            }
        }
    }

    private func sectionHeader(_ title: String, icon: String, count: Int) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Palette.accentBright)
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(Palette.textTertiary)
            Spacer()
            Text("\(count)")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
                .monospacedDigit()
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 6)
    }

    private func coinRow(_ item: CoinListItem) -> some View {
        let coin = store.coins.first { $0.id == item.id }
        let units = store.positions.filter { $0.coinID == item.id }.reduce(0) { $0 + $1.amount }
        return NavigationLink(value: CoinRoute(id: item.id)) {
            HStack(spacing: 12) {
                CoinBadge(symbol: item.symbol, imageURL: coin?.image ?? "", size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.symbol.uppercased())
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text(item.name)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                        .lineLimit(1)
                }
                Spacer()
                if units > 0 {
                    Text(Fmt.amount(units) + " " + item.symbol.uppercased())
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
                if let price = coin?.currentPrice {
                    Text(Fmt.price(price))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(ABTPressableStyle())
    }
}
