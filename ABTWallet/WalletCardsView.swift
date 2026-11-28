import SwiftUI
import UIKit

// MARK: - Dati carta

/// Carta virtuale che spende la liquidità dichiarata, in una valuta scelta al pagamento.
enum LiquidityCard {
    static let id = UUID(uuidString: "A5E1D000-0000-4000-8000-000000000001")!
    static let chainLabel = "Liquidità · multi-valuta"
}

struct AssetCard: Identifiable, Hashable {
    let id: UUID
    let symbol: String
    let name: String
    let amount: Double
    let fiatValue: Double
    let priceUSD: Double
    let username: String
    let address: String
    let chainLabel: String
    let imageURL: String
    let number: String
    let ownerTag: String?
    let ownerTagColor: UInt32
    let nickname: String
    let colorOverride: UInt32?
    let isFrozen: Bool
    /// Circuito bancario (solo carta multivaluta, letto dal BIN della carta dei fondi).
    let network: CardNetwork?
    /// Design scelto dal catalogo (solo carta multivaluta).
    let design: CardDesign?

    var addressLabel: String {
        address.isEmpty ? "Nessun indirizzo" : Fmt.shortAddress(address, keep: 6)
    }

    var maskedNumber: String {
        AssetCardNumber.masked(number)
    }
}

// MARK: - Tab Carte

struct WalletCardsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var order: [UUID] = []
    @State private var expandedID: UUID?
    @State private var dragOffset: CGFloat = 0
    @State private var passCard: AssetCard?
    @State private var query = ""
    @State private var onlyFavorites = false
    @State private var cardLimit = 0
    @State private var sort: CardSort = .manual

    private enum CardSort: String, CaseIterable, Identifiable {
        case manual, quantityAsc, quantityDesc, valueAsc, valueDesc

        var id: String { rawValue }

        var label: String {
            switch self {
            case .manual: return L10n.t("Ordine manuale")
            case .quantityAsc: return L10n.t("Quantità: dalla più piccola")
            case .quantityDesc: return L10n.t("Quantità: dalla più grande")
            case .valueAsc: return L10n.t("Valore: dal più piccolo")
            case .valueDesc: return L10n.t("Valore: dal più grande")
            }
        }

        var shortLabel: String {
            switch self {
            case .manual: return L10n.t("manuale")
            case .quantityAsc: return L10n.t("quantità ↑")
            case .quantityDesc: return L10n.t("quantità ↓")
            case .valueAsc: return L10n.t("valore ↑")
            case .valueDesc: return L10n.t("valore ↓")
            }
        }
    }

    private var cards: [AssetCard] {
        let username = store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username
        var list: [AssetCard] = []
        if abs(store.cashBalance) > 0.005 || !store.cashEntries.isEmpty {
            let code = store.liquidityCode
            list.append(AssetCard(
                id: LiquidityCard.id,
                symbol: code,
                name: L10n.t("Liquidità"),
                amount: store.liquidityBalance,
                fiatValue: store.cashBalance,
                priceUSD: store.liquidityRate > 0 ? 1 / store.liquidityRate : 1,
                username: username,
                address: "",
                chainLabel: LiquidityCard.chainLabel,
                imageURL: "",
                number: AssetCardNumber.number(for: LiquidityCard.id),
                ownerTag: store.displayOwnerTag,
                ownerTagColor: store.ownerTagColorHex,
                nickname: store.nickname(for: LiquidityCard.id),
                colorOverride: store.cardColor(LiquidityCard.id),
                isFrozen: store.isCardFrozen(LiquidityCard.id),
                network: store.activeCardNetwork,
                design: store.liquidityCardDesign
            ))
        }
        list.append(contentsOf: store.positions.map { position in
            let watch = store.watchAddresses.first { $0.chain.nativeCoinID == position.coinID }
                ?? store.watchAddresses.first
            return AssetCard(
                id: position.id,
                symbol: position.symbol,
                name: position.name,
                amount: position.amount,
                fiatValue: store.value(of: position),
                priceUSD: store.livePrice(for: position.coinID) ?? position.lastPrice,
                username: username,
                address: watch?.address ?? AssetCardAddress.random(for: position.id),
                chainLabel: watch?.chain.label ?? "Asset pass",
                imageURL: position.image,
                number: AssetCardNumber.number(for: position.id),
                ownerTag: store.displayOwnerTag,
                ownerTagColor: store.ownerTagColorHex,
                nickname: store.nickname(for: position.id),
                colorOverride: store.cardColor(position.id),
                isFrozen: store.isCardFrozen(position.id),
                network: nil,
                design: nil
            )
        })
        return list
    }

    private var orderedCards: [AssetCard] {
        let map = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
        let known = order.compactMap { map[$0] }
        let missing = cards.filter { !order.contains($0.id) }
        return known + missing
    }

    private var filteredCards: [AssetCard] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var list = orderedCards
        if !needle.isEmpty {
            list = list.filter {
                $0.symbol.lowercased().contains(needle)
                    || $0.name.lowercased().contains(needle)
                    || $0.chainLabel.lowercased().contains(needle)
            }
        }
        if onlyFavorites {
            list = list.filter { store.isFavorite(store.cardFavoriteKey($0.id)) }
        }
        switch sort {
        case .manual:
            break
        case .quantityAsc:
            list.sort { $0.amount < $1.amount }
        case .quantityDesc:
            list.sort { $0.amount > $1.amount }
        case .valueAsc:
            list.sort { $0.fiatValue < $1.fiatValue }
        case .valueDesc:
            list.sort { $0.fiatValue > $1.fiatValue }
        }
        if cardLimit > 0 {
            list = Array(list.prefix(cardLimit))
        }
        return list
    }

    private var showsList: Bool {
        return !query.trimmingCharacters(in: .whitespaces).isEmpty || onlyFavorites || cardLimit > 0 || sort != .manual
    }

    private func coinID(for cardID: UUID) -> String {
        return store.positions.first(where: { $0.id == cardID })?.coinID ?? ""
    }

    private var totalValueUSD: Double {
        cards.reduce(0) { $0 + $1.fiatValue }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if !cards.isEmpty {
                    SearchField(text: $query, placeholder: "Cerca valuta o asset")
                    filtersBar
                }

                if cards.isEmpty {
                    EmptyStateView(
                        icon: "creditcard",
                        title: "Nessuna carta",
                        message: "Aggiungi una posizione dalla Home: ogni asset diventa una carta con quantità, valore nella valuta scelta, titolare e indirizzo del wallet."
                    )
                    .padding(.top, 10)
                } else if let expanded = filteredCards.first(where: { $0.id == expandedID }) {
                    ExpandedAssetCard(
                        card: expanded,
                        cards: filteredCards,
                        onClose: {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                expandedID = nil
                            }
                        },
                        onPass: { passCard = expanded }
                    )
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                } else if filteredCards.isEmpty {
                    noResults
                } else if showsList {
                    cardList
                } else {
                    cardStack
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .onAppear { syncOrder() }
        .onChange(of: store.positions.map(\.id)) { _, _ in syncOrder() }
        .onChange(of: query) { _, _ in
            withAnimation(.easeInOut(duration: 0.2)) { expandedID = nil }
        }
        .sheet(item: $passCard) { card in
            AssetPassPreview(card: card).environmentObject(store)
        }
    }

    private var filtersBar: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: 7) {
                    Button {
                        withAnimation(Motion.quick) { onlyFavorites.toggle() }
                        Haptics.tap()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: onlyFavorites ? "star.fill" : "star")
                                .font(.system(size: 10, weight: .bold))
                            Text(L10n.t("Preferiti"))
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(onlyFavorites ? .white : Palette.textSecondary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(onlyFavorites ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.cardAlt), in: Capsule())
                    }
                    .buttonStyle(ABTPressableStyle())

                    Menu {
                        Button(L10n.t("Tutte le carte")) { withAnimation(Motion.smooth) { cardLimit = 0 } }
                        Button(L10n.t("Prime 5")) { withAnimation(Motion.smooth) { cardLimit = 5 } }
                        Button(L10n.t("Prime 10")) { withAnimation(Motion.smooth) { cardLimit = 10 } }
                        Button(L10n.t("Prime 20")) { withAnimation(Motion.smooth) { cardLimit = 20 } }
                    } label: {
                        filterChip(L10n.t("Mostra") + ": " + (cardLimit == 0 ? L10n.t("Tutte") : "\(cardLimit)"), active: cardLimit > 0)
                    }

                    Menu {
                        ForEach(CardSort.allCases) { option in
                            Button {
                                withAnimation(Motion.smooth) { sort = option }
                                Haptics.tap()
                            } label: {
                                if sort == option {
                                    Label(option.label, systemImage: "checkmark")
                                } else {
                                    Text(option.label)
                                }
                            }
                        }
                    } label: {
                        filterChip(L10n.t("Ordina") + ": " + sort.shortLabel, active: sort != .manual)
                    }

                    if onlyFavorites || cardLimit > 0 || sort != .manual {
                        Button {
                            withAnimation(Motion.smooth) {
                                onlyFavorites = false
                                cardLimit = 0
                                sort = .manual
                            }
                            Haptics.tap()
                        } label: {
                            filterChip(L10n.t("Azzera"), active: false)
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    private func filterChip(_ title: String, active: Bool) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(active ? Palette.accentBright : Palette.textSecondary)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(active ? AnyShapeStyle(Palette.accentDim) : AnyShapeStyle(Palette.cardAlt), in: Capsule())
            .overlay(Capsule().stroke(active ? Palette.accent.opacity(0.5) : Color.clear, lineWidth: 1))
    }

    private var cardList: some View {
        LazyVStack(spacing: 14) {
            ForEach(filteredCards) { card in
                VStack(spacing: 10) {
                    AssetCardFace(card: card)
                        .frame(height: 190)
                        .shadow(color: Color.black.opacity(0.3), radius: 14, y: 8)
                        .overlay(alignment: .topTrailing) {
                            CardFavoriteButton(isOn: store.isFavorite(store.cardFavoriteKey(card.id))) {
                                store.toggleFavorite(store.cardFavoriteKey(card.id))
                                Haptics.tap()
                            }
                            .offset(x: 6, y: -8)
                        }
                        .onTapGesture {
                            Haptics.tap()
                            withAnimation(.easeOut(duration: 0.18)) { expandedID = card.id }
                        }
                        .contextMenu {
                            Button {
                                store.toggleFavorite(store.cardFavoriteKey(card.id))
                                Haptics.tap()
                            } label: {
                                Label(store.isFavorite(store.cardFavoriteKey(card.id)) ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti", systemImage: "star")
                            }
                            Button {
                                withAnimation(Motion.smooth) {
                                    order.removeAll { $0 == card.id }
                                    order.insert(card.id, at: 0)
                                    persistOrder()
                                }
                            } label: {
                                Label("Porta in cima", systemImage: "arrow.up.to.line")
                            }
                            Button {
                                store.mergeDuplicatePositions()
                                Haptics.success()
                            } label: {
                                Label("Consolida posizioni duplicate", systemImage: "square.grid.2x2")
                            }
                        }

                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("CARTE"))
                    .font(.system(size: 22, weight: .heavy))
                    .tracking(1.6)
                    .foregroundStyle(Palette.text)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(L10n.t("TOTALE"))
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(Palette.textTertiary)
                Text(store.hideBalances ? "••••" : Fmt.fiat(totalValueUSD))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(Motion.gentle, value: totalValueUSD)
            }
        }
    }

    private var subtitle: String {
        guard !cards.isEmpty else { return L10n.t("Pass portafoglio") }
        if query.trimmingCharacters(in: .whitespaces).isEmpty {
            return cards.count == 1
                ? "1 " + L10n.t("asset · tocca per espandere")
                : "\(cards.count) " + L10n.t("asset · trascina per riordinare")
        }
        return "\(filteredCards.count) di \(cards.count) asset"
    }

    private var noResults: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
            Text("Nessuna carta per “\(query)”")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }

    private var cardStack: some View {
        // Solo tre carte disegnate insieme: meno ombre e sfocature, quindi meno lag.
        let visible = Array(filteredCards.prefix(3))
        return ZStack(alignment: .top) {
            ForEach(Array(visible.enumerated()).reversed(), id: \.element.id) { index, card in
                AssetCardFace(card: card)
                    .frame(height: 230)
                    .cardTilt(index == 0 ? 16 : 0)
                    .scaleEffect(index == 0 ? 1 : 1 - CGFloat(index) * 0.045, anchor: .top)
                    .rotation3DEffect(
                        .degrees(index == 0 ? Double(dragOffset / 14) : 9),
                        axis: (x: 1, y: 0, z: 0),
                        perspective: 0.62
                    )
                    .offset(
                        x: CGFloat(index) * 3,
                        y: CGFloat(index) * 46 + (index == 0 ? dragOffset : 0)
                    )
                    .zIndex(Double(100 - index))
                    .shadow(color: Color.black.opacity(index == 0 ? 0.34 : 0.18), radius: 16, y: 10)
                    .overlay(alignment: .topTrailing) {
                        if index == 0 {
                            CardFavoriteButton(isOn: store.isFavorite(store.cardFavoriteKey(card.id))) {
                                store.toggleFavorite(store.cardFavoriteKey(card.id))
                                Haptics.tap()
                            }
                            .padding(.top, 10)
                            .padding(.trailing, 10)
                        }
                    }
                    .onTapGesture {
                        if index == 0 {
                            Haptics.tap()
                            withAnimation(.spring(response: 0.46, dampingFraction: 0.78)) {
                                expandedID = card.id
                            }
                        } else {
                            Haptics.tap()
                            // La carta sale in cima ruotando su se stessa: movimento nuovo, più fluido.
                            withAnimation(.spring(response: 0.58, dampingFraction: 0.7)) {
                                order.removeAll { $0 == card.id }
                                order.insert(card.id, at: 0)
                                persistOrder()
                            }
                        }
                    }
                    .gesture(dragGesture(for: card, isTop: index == 0), including: index == 0 ? .all : .none)
            }
        }
        .frame(height: 230 + 46 * CGFloat(max(visible.count - 1, 0)) + 16)
    }

    private func syncOrder() {
        let ids = store.positions.map(\.id)
        if order.isEmpty {
            order = store.cardOrder.compactMap { UUID(uuidString: $0) }.filter { ids.contains($0) }
        }
        order = order.filter { ids.contains($0) }
        for id in ids where !order.contains(id) {
            order.append(id)
        }
    }

    private func persistOrder() {
        store.setCardOrder(order)
    }

    private func dragGesture(for card: AssetCard, isTop: Bool) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard isTop, expandedID == nil else { return }
                dragOffset = value.translation.height
            }
            .onEnded { value in
                guard isTop, expandedID == nil else { return }
                if value.translation.height < -60 {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.52, dampingFraction: 0.68)) {
                        order.removeAll { $0 == card.id }
                        order.append(card.id)
                        dragOffset = 0
                        persistOrder()
                    }
                } else {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        dragOffset = 0
                    }
                }
            }
    }
}

// MARK: - Fronte carta

struct AssetCardFace: View {
    let card: AssetCard
    @ObservedObject private var logos = AssetLogoStore.shared

    private var design: CardDesign? { card.design }
    private var ink: Color { design?.ink ?? theme.ink }
    private var secondaryInk: Color { design?.secondaryInk ?? ink.opacity(0.66) }
    private var gradient: LinearGradient { design?.gradient ?? theme.gradient }
    private var layout: CardDesign.Layout { design?.layout ?? .classic }

    private var theme: AssetCardTheme {
        AssetCardTheme(
            base: card.colorOverride.map { Color(hex: $0) }
                ?? logos.color(for: card.imageURL)
                ?? BrandColor.fallback(for: card.symbol),
            seed: card.symbol
        )
    }

    var body: some View {
        let theme = self.theme
        ZStack {
            CardBackdrop(gradient: gradient,
                         backdrop: design?.backdrop ?? .mesh,
                         ink: ink)

            logo(theme)

            content(theme)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.24), lineWidth: 1)
        )
        .task { logos.load(card.imageURL) }
    }

    // MARK: Trama diversa per asset

    @ViewBuilder
    private func pattern(_ theme: AssetCardTheme) -> some View {
        switch theme.pattern {
        case .diagonal:
            GeometryReader { proxy in
                Path { path in
                    var x: CGFloat = -proxy.size.height
                    while x < proxy.size.width + proxy.size.height {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x + proxy.size.height, y: proxy.size.height))
                        x += 34
                    }
                }
                .stroke(theme.ink.opacity(0.10), lineWidth: 1)
            }
        case .glow:
            RadialGradient(
                colors: [Color.white.opacity(0.26), Color.clear],
                center: UnitPoint(x: 0.18, y: 0.12),
                startRadius: 4,
                endRadius: 250
            )
        case .arcs:
            GeometryReader { proxy in
                Path { path in
                    let center = CGPoint(x: proxy.size.width * 0.92, y: proxy.size.height * 0.10)
                    for step in 0..<6 {
                        path.addArc(
                            center: center,
                            radius: CGFloat(26 + step * 30),
                            startAngle: .degrees(25),
                            endAngle: .degrees(255),
                            clockwise: false
                        )
                    }
                }
                .stroke(theme.ink.opacity(0.11), lineWidth: 1.2)
            }
        case .orbit:
            GeometryReader { proxy in
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.09))
                        .frame(width: proxy.size.width * 0.52)
                    Circle()
                        .stroke(theme.ink.opacity(0.13), lineWidth: 1)
                        .frame(width: proxy.size.width * 0.74)
                }
                .position(x: proxy.size.width * 0.12, y: proxy.size.height * 0.14)
            }
        }
    }

    // MARK: Logo dell'asset che si dissolve nel colore della carta

    @ViewBuilder
    private func logo(_ theme: AssetCardTheme) -> some View {
        GeometryReader { proxy in
            if let image = logos.image(for: card.imageURL) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: proxy.size.width * 0.92)
                    .rotationEffect(.degrees(-8))
                    .position(x: proxy.size.width * 0.96, y: proxy.size.height * 0.45)
                    .opacity(0.7)
                    .blur(radius: 0.6)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.02),
                                .init(color: .white.opacity(0.35), location: 0.34),
                                .init(color: .white.opacity(0.85), location: 0.72),
                                .init(color: .white, location: 1)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            } else if card.id == LiquidityCard.id {
                // La carta della liquidità non ha un logo remoto: usa la sigla della valuta.
                Text(card.symbol)
                    .font(.system(size: proxy.size.height * 0.9, weight: .black, design: .rounded))
                    .foregroundStyle(ink)
                    .opacity(0.14)
                    .blur(radius: 1.2)
                    .position(x: proxy.size.width * 0.9, y: proxy.size.height * 0.5)
            }
        }
        .allowsHitTesting(false)
    }

    private func content(_ theme: AssetCardTheme) -> some View {
        let letterColor = design.map { Color(hex: $0.topHex) } ?? theme.base
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                ZStack {
                    Circle().fill(ink.opacity(0.9)).frame(width: 30, height: 30)
                    Text("A")
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundStyle(letterColor)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("ABT WALLET")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(2.2)
                        .foregroundStyle(ink)
                    Text((card.nickname.isEmpty ? (design?.name ?? card.chainLabel) : card.nickname).uppercased())
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(secondaryInk)
                }
                Spacer()
                if let network = card.network {
                    Text(network.badge)
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .foregroundStyle(ink)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(ink.opacity(0.14), in: Capsule())
                        .overlay(Capsule().stroke(ink.opacity(0.24), lineWidth: 1))
                        .padding(.trailing, 4)
                }
                if card.isFrozen {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ink.opacity(0.8))
                        .padding(5)
                        .background(ink.opacity(0.14), in: Circle())
                }
                Text(card.symbol)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(ink.opacity(0.14), in: Capsule())
                    .overlay(Capsule().stroke(ink.opacity(0.22), lineWidth: 1))
            }

            Spacer(minLength: layout == .minimal ? 4 : 8)

            if layout != .minimal {
                Text(card.id == LiquidityCard.id ? "SALDO" : "QUANTITÀ EFFETTIVA")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(secondaryInk)
                    .padding(.bottom, 3)
                Text(Fmt.amount(card.amount, decimals: 3) + " " + card.symbol)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(ink)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .allowsTightening(true)
                Text(Fmt.fiat(card.fiatValue))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ink.opacity(0.84))
                    .monospacedDigit()
                    .padding(.top, 1)
            }

            HStack(spacing: 6) {
                Image(systemName: "creditcard")
                    .font(.system(size: 9, weight: .semibold))
                Text(card.maskedNumber)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .tracking(1.2)
            }
            .foregroundStyle(ink.opacity(0.8))
            .padding(.top, layout == .minimal ? 10 : 7)

            Spacer(minLength: 8)

            Rectangle()
                .fill(ink.opacity(0.18))
                .frame(height: 1)
                .padding(.bottom, 9)

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TITOLARE")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(secondaryInk)
                    HStack(spacing: 5) {
                        Text(card.username)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ink)
                            .lineLimit(1)
                        if let tag = card.ownerTag {
                            OwnerTagBadge(text: tag, color: Color(hex: card.ownerTagColor))
                        }
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(design == nil ? "INDIRIZZO WALLET" : "CIRCUITO")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(secondaryInk)
                    Text(design == nil ? card.addressLabel : (card.network?.name ?? "ABT Pay"))
                        .font(.system(size: 11, weight: .medium, design: design == nil ? .monospaced : .default))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: layout == .centered ? .center : .leading)
        .multilineTextAlignment(layout == .centered ? .center : .leading)
        .padding(18)
    }
}

// MARK: - Carta espansa

struct ExpandedAssetCard: View {
    @EnvironmentObject private var store: AppStore
    let card: AssetCard
    var cards: [AssetCard]
    var onClose: () -> Void
    var onPass: () -> Void

    @State private var showPayment = false
    @State private var shareImage: UIImage?
    @State private var showShareCard = false
    @State private var showCardSettings = false

    var body: some View {
        VStack(spacing: 14) {
            Group {
                // Il design del catalogo (con la carta girevole) vale solo per la multivaluta:
                // le altre carte restano con il loro logo e il loro colore.
                if card.id == LiquidityCard.id {
                    FlippableCardFace(card: card)
                } else {
                    AssetCardFace(card: card)
                }
            }
            .frame(height: 230)
            .overlay(alignment: .trailing) { contactlessButton }
            .overlay(alignment: .topTrailing) {
                CardFavoriteButton(isOn: store.isFavorite(store.cardFavoriteKey(card.id))) {
                    store.toggleFavorite(store.cardFavoriteKey(card.id))
                    Haptics.tap()
                }
                .offset(x: 6, y: -8)
                .padding(.top, 4)
            }
            .shadow(color: Color.black.opacity(0.35), radius: 18, y: 12)

            VStack(spacing: 0) {
                detailRow("Quantità", Fmt.amount(card.amount, decimals: 8) + " " + card.symbol)
                divider
                detailRow("Valore", store.hideBalances ? "••••" : Fmt.fiat(card.fiatValue))
                divider
                detailRow("Prezzo", Fmt.price(card.priceUSD))
                divider
                detailRow("Numero carta", card.number)
                divider
                detailRow("Titolare", card.username)
                divider
                detailRow("Soprannome", card.nickname.isEmpty ? "—" : card.nickname)
                divider
                detailRow("Stato", card.isFrozen ? "Bloccata" : "Attiva")
                divider
                addressRow
                divider
                Button {
                    UIPasteboard.general.string = card.number
                    Haptics.success()
                } label: {
                    HStack {
                        Text("Numero carta")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        Text(card.number)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(Palette.text)
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(ABTPressableStyle())
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 2)
            .abtCard()

            HStack(spacing: 8) {
                Button {
                    shareImage = renderCardImage()
                    showShareCard = shareImage != nil
                    Haptics.tap()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .frame(width: 48, height: 50)
                        .abtGlass(RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: true)
                }
                .buttonStyle(ABTPressableStyle())

                Button {
                    Haptics.tap()
                    onPass()
                } label: {
                    Label(L10n.t("Pass", "Pass"), systemImage: "wallet.pass")
                }
                .buttonStyle(ABTPrimaryButtonStyle())

                Button {
                    showCardSettings = true
                    Haptics.tap()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .frame(width: 48, height: 50)
                        .abtGlass(RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: true)
                }
                .buttonStyle(ABTPressableStyle())

                Button {
                    onClose()
                } label: {
                    Text("Chiudi")
                }
                .buttonStyle(ABTSecondaryButtonStyle())
                .frame(width: 84)
            }

            CardTransactionsView(cardID: card.id, limit: 5)
                .environmentObject(store)
        }
        .fullScreenCover(isPresented: $showPayment) {
            ContactlessPayView(card: card, cards: cards)
                .environmentObject(store)
        }
        .sheet(isPresented: $showShareCard) {
            if let image = shareImage {
                ShareSheet(items: [image]).ignoresSafeArea()
            }
        }
        .sheet(isPresented: $showCardSettings) {
            CardSettingsView(card: card).environmentObject(store)
        }
    }

    private func renderCardImage() -> UIImage? {
        let renderer = ImageRenderer(content: AssetCardFace(card: card).frame(width: 380, height: 240))
        renderer.scale = 3
        return renderer.uiImage
    }

    private var contactlessButton: some View {
        Button {
            Haptics.tap()
            showPayment = true
        } label: {
            ZStack {
                Circle()
                    .fill(Color(hex: 0x0A84FF))
                    .frame(width: 54, height: 54)
                Circle()
                    .stroke(Color.white.opacity(0.32), lineWidth: 1)
                    .frame(width: 54, height: 54)
                Image(systemName: "wave.3.right")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
            }
            .abtGlass(Circle(), tint: Color(hex: 0x0A84FF), interactive: true)
            .shadow(color: Color(hex: 0x0A84FF).opacity(0.5), radius: 14, y: 6)
        }
        .buttonStyle(ABTPressableStyle())
        .accessibilityLabel(L10n.t("Paga contactless", "Pay contactless"))
        .padding(.trailing, 16)
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.text)
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 12)
    }

    private var addressRow: some View {
        Button {
            guard !card.address.isEmpty else { return }
            UIPasteboard.general.string = card.address
            Haptics.success()
        } label: {
            HStack(alignment: .top) {
                Text("Indirizzo")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(card.address.isEmpty ? "Nessun wallet collegato" : card.address)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(Palette.text)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(2)
                        .textSelection(.enabled)
                    if !card.address.isEmpty {
                        Text("Tocca per copiare")
                            .font(.system(size: 9))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
                .frame(maxWidth: 190, alignment: .trailing)
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(ABTPressableStyle())
    }
}

// MARK: - Anteprima pass

struct AssetPassPreview: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var logos = AssetLogoStore.shared
    let card: AssetCard

    private var theme: AssetCardTheme {
        AssetCardTheme(
            base: logos.color(for: card.imageURL) ?? BrandColor.fallback(for: card.symbol),
            seed: card.symbol
        )
    }

    private var ink: Color { theme.ink }

    var body: some View {
        SheetShell(title: "Pass portafoglio", subtitle: "Dettagli del pass asset") {
            ScrollView {
                VStack(spacing: 16) {
                    passCard

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Dati inclusi nel pass", systemImage: "checklist")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("Quantità di \(card.symbol), controvalore in \(Fmt.code.uppercased()), titolare, numero carta, indirizzo del wallet e codice QR.")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .abtCard()

                    HStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = summary
                            Haptics.success()
                        } label: {
                            Label("Copia riepilogo", systemImage: "doc.on.doc")
                        }
                        .buttonStyle(ABTSecondaryButtonStyle())

                        ShareLink(item: summary) {
                            Label("Condividi", systemImage: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Palette.stroke, lineWidth: 1)
                                )
                        }
                    }

                    Button("Chiudi") { dismiss() }
                        .buttonStyle(ABTPrimaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 26)
            }
        }
    }

    private var passCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                ZStack {
                    Circle().fill(ink.opacity(0.9)).frame(width: 28, height: 28)
                    Text("A")
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundStyle(theme.base)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("ABT WALLET")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(2)
                        .foregroundStyle(ink)
                    Text("ASSET PASS")
                        .font(.system(size: 8, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(ink.opacity(0.62))
                }
                Spacer()
                Text(card.symbol)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(ink.opacity(0.14), in: Capsule())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(theme.gradient)

            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("QUANTITÀ")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(Palette.textTertiary)
                    Text(Fmt.amount(card.amount, decimals: card.amount < 1 ? 8 : 4) + " " + card.symbol)
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(store.hideBalances ? "••••" : Fmt.fiat(card.fiatValue))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                        .monospacedDigit()

                    VStack(alignment: .leading, spacing: 2) {
                        Text("TITOLARE")
                            .font(.system(size: 8, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(Palette.textTertiary)
                        Text(card.username)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                    }
                    .padding(.top, 6)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("NUMERO CARTA")
                            .font(.system(size: 8, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(Palette.textTertiary)
                        Text(card.number)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("WALLET")
                            .font(.system(size: 8, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(Palette.textTertiary)
                        Text(card.address.isEmpty ? "Nessun indirizzo" : Fmt.shortAddress(card.address, keep: 8))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                QRCodeView(text: card.address.isEmpty ? "ABT Wallet · \(card.symbol)" : card.address, size: 96)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Palette.stroke, lineWidth: 1)
                    )
            }
            .padding(16)
        }
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Palette.stroke, lineWidth: 1)
        )
    }

    private var summary: String {
        """
        ABT Wallet · Pass \(card.symbol)
        Quantità: \(Fmt.amount(card.amount, decimals: 8)) \(card.symbol)
        Valore: \(Fmt.fiat(card.fiatValue))
        Numero carta: \(card.number)
        Titolare: \(card.username)
        Wallet: \(card.address.isEmpty ? "non collegato" : card.address)
        """
    }
}
