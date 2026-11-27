import SwiftUI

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
            .overlay {
                shape.stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.30), .white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
        } else {
            self
                .background { shape.fill(.ultraThinMaterial) }
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [.white.opacity(0.16), .white.opacity(0.03), .clear],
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
                            colors: [.white.opacity(0.34), .white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
                }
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

    @State private var showSearch = false

    var body: some View {
        Button {
            Haptics.tap()
            showSearch = true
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
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .abtGlass(Capsule(), interactive: true)
            .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
            .clipShape(Capsule())
        }
        .buttonStyle(ABTPressableStyle())
        .background(Color.clear)
        .accessibilityLabel(L10n.t("Cerca un asset", "Search an asset"))
        .sheet(isPresented: $showSearch) {
            AssetSearchView().environmentObject(store)
        }
    }
}

struct AssetSearchView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""

    private var results: [Coin] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let owned = store.positions.map { $0.coinID }
        let pooled = store.coins.sorted { a, b in
            let aOwned = owned.contains(a.id)
            let bOwned = owned.contains(b.id)
            if aOwned != bOwned { return aOwned }
            return (a.marketCapRank ?? 9999) < (b.marketCapRank ?? 9999)
        }
        guard !needle.isEmpty else { return Array(pooled.prefix(40)) }
        return pooled.filter {
            $0.symbol.lowercased().contains(needle)
                || $0.name.lowercased().contains(needle)
                || $0.id.lowercased().contains(needle)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchField(text: $query, placeholder: L10n.t("Cerca un asset", "Search an asset"))
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 8)

                ScrollView {
                    if results.isEmpty {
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
                    } else {
                        VStack(spacing: 0) {
                            ForEach(results) { coin in
                                NavigationLink(value: coin) {
                                    HStack(spacing: 12) {
                                        CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 36)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(coin.symbolUpper)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(Palette.text)
                                            Text(coin.name)
                                                .font(.system(size: 11))
                                                .foregroundStyle(Palette.textTertiary)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        let units = store.positions.filter { $0.coinID == coin.id }.reduce(0) { $0 + $1.amount }
                                        if units > 0 {
                                            Text(Fmt.amount(units) + " " + coin.symbolUpper)
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundStyle(Palette.textSecondary)
                                                .lineLimit(1)
                                        }
                                        Text(Fmt.price(coin.currentPrice))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                            .monospacedDigit()
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
            }
            .abtScreen()
            .navigationDestination(for: Coin.self) { coin in
                CoinDetailView(coin: coin, coinID: coin.id)
            }
            .navigationDestination(for: CoinRoute.self) { route in
                CoinDetailView(coin: nil, coinID: route.id)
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
    }
}
