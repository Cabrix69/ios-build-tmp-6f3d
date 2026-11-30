import SwiftUI

// MARK: - Elementi condivisi

/// Grafico a linea compatto, disegnato con un Path: niente dipendenze esterne.
struct TradeChart: View {
    let values: [Double]
    var tint: Color = Palette.accentBright

    var body: some View {
        GeometryReader { proxy in
            let points = normalized(in: proxy.size)
            ZStack {
                if points.count > 1 {
                    Path { path in
                        path.move(to: points[0])
                        for point in points.dropFirst() { path.addLine(to: point) }
                    }
                    .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                    Path { path in
                        path.move(to: CGPoint(x: points[0].x, y: proxy.size.height))
                        for point in points { path.addLine(to: point) }
                        path.addLine(to: CGPoint(x: points[points.count - 1].x, y: proxy.size.height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.28), tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
            }
        }
    }

    private func normalized(in size: CGSize) -> [CGPoint] {
        guard values.count > 1, let low = values.min(), let high = values.max() else { return [] }
        let span = max(0.000_000_1, high - low)
        let step = size.width / CGFloat(values.count - 1)
        return values.enumerated().map { pair in
            let ratio = (pair.element - low) / span
            return CGPoint(x: CGFloat(pair.offset) * step, y: size.height - CGFloat(ratio) * size.height)
        }
    }
}

struct TradeChip: View {
    let title: String
    var selected: Bool = false
    var tint: Color = Palette.accent
    var action: () -> Void

    var body: some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(selected ? Color.white : Palette.textSecondary)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(selected ? tint.opacity(0.85) : Palette.card.opacity(0.75))
                )
                .overlay(Capsule().stroke(selected ? tint.opacity(0.9) : Palette.stroke, lineWidth: 1))
        }
        .buttonStyle(ABTPressableStyle())
    }
}

struct TradeInstrumentRow: View {
    @ObservedObject private var trading = TradingStore.shared
    let instrument: TradeInstrument
    @State private var tick = 0

    var body: some View {
        let price = instrument.price()
        let change = instrument.changePercent()
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Palette.accent.opacity(0.16))
                Text(instrument.klass.short)
                    .font(.system(size: 8.5, weight: .black))
                    .foregroundStyle(Palette.accentBright)
                    .minimumScaleFactor(0.6)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(instrument.id)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Palette.text)
                    if trading.isWatched(instrument) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8))
                            .foregroundStyle(Palette.accentBright)
                    }
                }
                Text(instrument.name)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            TradeChart(values: TradeMarketData.series(for: instrument, points: 24), tint: change >= 0 ? Palette.positive : Palette.negative)
                .frame(width: 46, height: 22)

            VStack(alignment: .trailing, spacing: 2) {
                Text(instrument.isYield ? TradeFmt.num(price, 3) + "%" : TradeFmt.num(price, price >= 100 ? 2 : 4))
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(TradeFmt.percent(change))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(change >= 0 ? Palette.positive : Palette.negative)
                    .monospacedDigit()
            }
            .frame(width: 78, alignment: .trailing)
        }
    }
}

// MARK: - Desk

struct TradingDeskView: View {
    @ObservedObject private var trading = TradingStore.shared
    @State private var klass: TradeClass? = nil
    @State private var region: TradeRegion? = nil
    @State private var query = ""
    @State private var tick = 0
    @State private var showDeposit = false

    private var universe: [TradeInstrument] {
        var list = TradeUniverse.all
        if let klass { list = list.filter { $0.klass == klass } }
        if let region { list = list.filter { $0.exchange?.region == region } }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !trimmed.isEmpty {
            list = list.filter {
                $0.id.lowercased().contains(trimmed)
                    || $0.name.lowercased().contains(trimmed)
                    || ($0.exchange?.city.lowercased().contains(trimmed) ?? false)
            }
        }
        return list
    }

    private var movers: [TradeInstrument] {
        Array(universe.sorted { $0.changePercent() > $1.changePercent() }.prefix(4))
    }

    private var laggards: [TradeInstrument] {
        Array(universe.sorted { $0.changePercent() < $1.changePercent() }.prefix(4))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                accountCard
                quickActions

                HStack(spacing: 7) {
                    TradeChip(title: L10n.t("Tutti", "All"), selected: klass == nil) { klass = nil }
                    ForEach(TradeClass.allCases) { item in
                        TradeChip(title: item.label, selected: klass == item, tint: Palette.accent) {
                            klass = klass == item ? nil : item
                        }
                    }
                }
                .frame(height: 32)
                .horizontalScrollCompat()

                HStack(spacing: 7) {
                    TradeChip(title: L10n.t("Mondo", "World"), selected: region == nil) { region = nil }
                    ForEach(TradeRegion.allCases) { item in
                        TradeChip(title: item.label, selected: region == item) { region = region == item ? nil : item }
                    }
                }
                .frame(height: 30)
                .horizontalScrollCompat()

                SearchField(text: $query, placeholder: L10n.t("Cerca azioni, indici, valute, borse", "Search stocks, indices, FX, exchanges"))

                if query.isEmpty {
                    sectionTitle(L10n.t("Indici del mondo", "World indices"), icon: "globe.europe.africa.fill")
                    indicesStrip

                    HStack(alignment: .top, spacing: 12) {
                        moversCard
                        laggardsCard
                    }
                }

                sectionTitle(
                    klass?.label ?? (query.isEmpty ? L10n.t("Tutti i mercati", "All markets") : L10n.t("Risultati", "Results")),
                    icon: "list.bullet"
                )

                VStack(spacing: 0) {
                    ForEach(universe) { instrument in
                        NavigationLink {
                            TradeInstrumentView(instrument: instrument)
                        } label: {
                            TradeInstrumentRow(instrument: instrument)
                                .padding(.vertical, 9)
                        }
                        .buttonStyle(.plain)
                        if instrument.id != universe.last?.id { divider }
                    }
                    if universe.isEmpty {
                        Text(L10n.t("Nessuno strumento con questi filtri.", "No instrument matches these filters."))
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                            .padding(.vertical, 18)
                    }
                }
                .padding(.horizontal, 12)
                .abtCard()

                Text(L10n.t("Prezzi simulati a scopo didattico: nessun ordine reale lascia il dispositivo.", "Simulated prices for learning: no real order ever leaves the device."))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .sheet(isPresented: $showDeposit) {
            TradeDepositSheet()
        }
        .task {
            trading.refreshOpenOrders()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                if Task.isCancelled { break }
                trading.refreshOpenOrders()
                tick += 1
            }
        }
    }

    private var accountCard: some View {
        let equity = trading.equityUSD
        let profit = trading.dayProfitUSD
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("CONTO TRADING", "TRADING ACCOUNT"))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(Palette.textTertiary)
                    Text(trading.displayValue(equity))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(L10n.t("Oggi", "Today"))
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                    Text(TradeFmt.percent(profit / max(1, equity) * 100))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(profit >= 0 ? Palette.positive : Palette.negative)
                }
            }
            HStack(spacing: 16) {
                miniStat(L10n.t("Liquidità", "Cash"), trading.displayValue(trading.cash))
                miniStat(L10n.t("Investito", "Invested"), trading.displayValue(trading.investedUSD))
                miniStat(L10n.t("Posizioni", "Positions"), "\(trading.positions.count)")
            }
            if trading.needsFunding {
                Button {
                    showDeposit = true
                    Haptics.tap()
                } label: {
                    Label(L10n.t("Aggiungi liquidità con la carta", "Add cash with your card"), systemImage: "creditcard.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .padding(14)
        .abtCard()
    }

    private func miniStat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 8.5, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var quickActions: some View {
        HStack(spacing: 8) {
            quickLink(L10n.t("Portafoglio", "Portfolio"), icon: "briefcase.fill") { TradePortfolioView() }
            quickLink(L10n.t("Ordini", "Orders"), icon: "list.bullet.rectangle") { TradeOrdersView() }
            quickLink(L10n.t("Watchlist", "Watchlist"), icon: "star.fill") { TradeWatchlistView() }
            quickLink(L10n.t("Screener", "Screener"), icon: "line.3.horizontal.decrease.circle") { TradeScreenerView() }
            quickLink(L10n.t("Borse", "Exchanges"), icon: "building.2.fill") { TradeExchangesView() }
            quickLink(L10n.t("Grafici", "Charts"), icon: "chart.xyaxis.line") { TradeChartsHubView() }
        }
    }

    private func quickLink<Destination: View>(_ title: String, icon: String, @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                Text(title)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Palette.card.opacity(0.75), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(Palette.stroke, lineWidth: 1)
            )
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var indicesStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(TradeUniverse.indices) { index in
                    NavigationLink {
                        TradeInstrumentView(instrument: index)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(index.id)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Palette.textSecondary)
                            Text(TradeFmt.num(index.price(), 0))
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(Palette.text)
                                .monospacedDigit()
                            Text(TradeFmt.percent(index.changePercent()))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(index.changePercent() >= 0 ? Palette.positive : Palette.negative)
                            TradeChart(values: TradeMarketData.series(for: index, points: 20), tint: index.changePercent() >= 0 ? Palette.positive : Palette.negative)
                                .frame(width: 92, height: 26)
                        }
                        .padding(11)
                        .frame(width: 118, alignment: .leading)
                        .abtCard(radius: 15)
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.horizontal, 1)
        }
    }

    private var moversCard: some View {
        moversList(L10n.t("In rialzo", "Gainers"), list: movers, tint: Palette.positive)
    }

    private var laggardsCard: some View {
        moversList(L10n.t("In calo", "Losers"), list: laggards, tint: Palette.negative)
    }

    private func moversList(_ title: String, list: [TradeInstrument], tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(tint)
            ForEach(list) { instrument in
                NavigationLink {
                    TradeInstrumentView(instrument: instrument)
                } label: {
                    HStack(spacing: 6) {
                        Text(instrument.id)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Text(TradeFmt.percent(instrument.changePercent(), 1))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(tint)
                            .monospacedDigit()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard(radius: 15)
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Palette.accentBright)
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(Palette.textTertiary)
            Spacer()
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Palette.stroke.opacity(0.45))
            .frame(height: 1)
    }
}

// MARK: - Dettaglio strumento e ticket

struct TradeInstrumentView: View {
    @ObservedObject private var trading = TradingStore.shared
    let instrument: TradeInstrument

    @State private var side: TradeSide = .buy
    @State private var type: TradeOrderType = .market
    @State private var quantityText = "1"
    @State private var limitText = ""
    @State private var message: String?
    @State private var messageOK = true
    @State private var tick = 0

    private var price: Double { instrument.price() }
    private var change: Double { instrument.changePercent() }
    private var quantity: Double { Self.parseAmount(quantityText) }
    private var limit: Double { Self.parseAmount(limitText) }
    private var lot: Double { max(1, instrument.lot) }
    private var units: Double { quantity * lot }
    private var execution: Double { type == .market ? price : limit }
    private var notionalUSD: Double { trading.usd(units * max(0, execution), instrument.currency) }
    private var commission: Double { trading.fee(for: notionalUSD) }
    private var total: Double { side == .buy ? notionalUSD + commission : notionalUSD - commission }
    private var maxContracts: Double { trading.maxBuyContracts(instrument) }
    private var heldContracts: Double { (position?.quantity ?? 0) / lot }
    private var position: TradePosition? { trading.position(for: instrument) }

    private var ticketError: String? {
        if quantity <= 0 {
            return L10n.t("Inserisci una quantità maggiore di zero.", "Enter a quantity greater than zero.")
        }
        if type != .market, limit <= 0 {
            return L10n.t("Inserisci un prezzo valido per l'ordine.", "Enter a valid price for the order.")
        }
        if side == .buy, total > trading.cash + 0.01 {
            return L10n.t(
                "Servono \(trading.displayValue(total)) ma hai \(trading.displayValue(trading.cash)).",
                "You need \(trading.displayValue(total)) but have \(trading.displayValue(trading.cash))."
            )
        }
        if side == .sell, quantity > heldContracts + 0.000_000_1 {
            return L10n.t(
                "Puoi vendere al massimo \(TradeFmt.quantity(heldContracts)) \(instrument.id).",
                "You can sell at most \(TradeFmt.quantity(heldContracts)) \(instrument.id)."
            )
        }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                headerCard
                statsCard
                ticketCard
                if let position {
                    positionCard(position)
                }
                openOrdersCard
                Text(instrument.summary)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: quantityText) { _, _ in message = nil }
        .onChange(of: limitText) { _, _ in message = nil }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(instrument.id)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    trading.toggleWatch(instrument)
                    Haptics.tap()
                } label: {
                    Image(systemName: trading.isWatched(instrument) ? "star.fill" : "star")
                        .foregroundStyle(Palette.accentBright)
                }
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                tick += 1
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(instrument.name)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Text(instrument.isYield ? TradeFmt.num(price, 3) + "%" : TradeFmt.money(price, instrument.unit))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(TradeFmt.percent(change))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(change >= 0 ? Palette.positive : Palette.negative)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background((change >= 0 ? Palette.positive : Palette.negative).opacity(0.14), in: Capsule())
                    Text(instrument.exchange?.id ?? "—")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            TradeChart(values: TradeMarketData.series(for: instrument, points: 60), tint: change >= 0 ? Palette.positive : Palette.negative)
                .frame(height: 96)
            NavigationLink {
                TradingChartView(instrument: instrument)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chart.xyaxis.line")
                    Text(L10n.t("Grafico avanzato · indicatori e timeframe", "Advanced chart · indicators and timeframes"))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
                .padding(.vertical, 3)
            }
            .buttonStyle(ABTPressableStyle())
            HStack(spacing: 10) {
                Text(instrument.exchange?.name ?? "")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
                Spacer()
                Text(instrument.exchange?.sessionLabel ?? "")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .padding(14)
        .abtCard()
    }

    private var statsCard: some View {
        VStack(spacing: 9) {
            statRow(L10n.t("Apertura", "Open"), instrument.unit == "%" ? TradeFmt.num(instrument.basePrice, 3) + "%" : TradeFmt.num(instrument.basePrice))
            statRow(L10n.t("Massimo di giornata", "Day high"), TradeFmt.num(TradeMarketData.series(for: instrument, points: 40).max() ?? price))
            statRow(L10n.t("Minimo di giornata", "Day low"), TradeFmt.num(TradeMarketData.series(for: instrument, points: 40).min() ?? price))
            statRow(L10n.t("Valuta di quotazione", "Quote currency"), instrument.currency)
            statRow(L10n.t("Contratto", "Contract"), TradeFmt.num(instrument.lot, 0) + " ×")
            if instrument.marketCap > 0 {
                statRow(L10n.t("Capitalizzazione", "Market cap"), TradeFmt.compact(instrument.marketCap) + " USD")
            }
            if let strike = instrument.strike {
                statRow(L10n.t("Strike", "Strike"), TradeFmt.num(strike) + (instrument.isCall == true ? " call" : " put"))
            }
        }
        .padding(14)
        .abtCard()
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
        }
    }

    private var ticketCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L10n.t("NUOVO ORDINE", "NEW ORDER"))
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(instrument.klass.label + " · " + instrument.id)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }

            sideSelector
            typeSelector
            if type != .market { priceEditor }
            quantityEditor
            orderSummary

            if let message {
                InlineBanner(kind: messageOK ? .success : .error, message: message)
            } else if let error = ticketError {
                InlineBanner(kind: .error, message: error)
            }

            submitButton

            Text(L10n.t(
                "Ordini simulati: nessun ordine reale lascia il dispositivo. Il prezzo di esecuzione è quello mostrato qui sopra.",
                "Simulated orders: nothing leaves this device. The execution price is the one shown above."
            ))
            .font(.system(size: 9.5))
            .foregroundStyle(Palette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .abtCard()
    }

    private var sideSelector: some View {
        HStack(spacing: 8) {
            ForEach(TradeSide.allCases) { item in
                Button {
                    side = item
                    message = nil
                    Haptics.selection()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item == .buy ? "arrow.down.left" : "arrow.up.right")
                            .font(.system(size: 12, weight: .bold))
                        Text(item.label)
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(side == item ? Color.white : Palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(side == item ? item.tint.opacity(0.9) : Palette.cardAlt.opacity(0.55))
                    )
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
    }

    private var typeSelector: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 4) {
                ForEach(TradeOrderType.allCases) { item in
                    Button {
                        type = item
                        message = nil
                        if item != .market, limit <= 0 {
                            limitText = editable(price)
                        }
                        Haptics.tap()
                    } label: {
                        Text(item.label)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(type == item ? Palette.text : Palette.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(type == item ? Palette.card : Color.clear))
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(4)
            .abtFlat(Capsule())

            Text(typeExplanation)
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var typeExplanation: String {
        switch type {
        case .market:
            return L10n.t("Eseguito subito al prezzo di mercato.", "Filled immediately at the market price.")
        case .limit:
            return L10n.t(
                "Si esegue al prezzo scelto o a uno migliore; altrimenti resta in attesa finché il mercato non lo raggiunge.",
                "Fills at your price or better; otherwise it waits until the market reaches it."
            )
        case .stop:
            return L10n.t(
                "Resta armato e si attiva solo quando il prezzo supera la soglia scelta, poi entra a mercato.",
                "Stays armed and triggers only when the price crosses your level, then goes to market."
            )
        }
    }

    private var priceEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(type == .limit ? L10n.t("Prezzo limite", "Limit price") : L10n.t("Prezzo di stop", "Stop price"))
                Spacer()
                Text(L10n.t("Mercato", "Market") + " " + TradeFmt.num(price, price >= 100 ? 2 : 4))
                    .monospacedDigit()
            }
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Palette.textTertiary)

            HStack(spacing: 8) {
                TextField("0", text: $limitText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(Palette.cardAlt.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    limitText = editable(price)
                    Haptics.tap()
                } label: {
                    Text(L10n.t("Usa mercato", "Use market"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(ABTPressableStyle())
            }

            HStack(spacing: 6) {
                ForEach([-2.0, -1.0, 1.0, 2.0], id: \.self) { percent in
                    Button {
                        limitText = editable(price * (1 + percent / 100))
                        Haptics.tap()
                    } label: {
                        Text(percent > 0 ? "+\(Int(percent))%" : "\(Int(percent))%")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(Palette.cardAlt.opacity(0.55), in: Capsule())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
    }

    private var quantityEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("Quantità (contratti)", "Quantity (contracts)"))
                Spacer()
                Text(side == .buy
                     ? L10n.t("Max \(TradeFmt.quantity(maxContracts))", "Max \(TradeFmt.quantity(maxContracts))")
                     : L10n.t("Disponibili \(TradeFmt.quantity(heldContracts))", "Available \(TradeFmt.quantity(heldContracts))"))
                    .monospacedDigit()
            }
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Palette.textTertiary)

            HStack(spacing: 8) {
                stepButton("minus", action: { adjustQuantity(-1) })
                TextField("1", text: $quantityText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(Palette.cardAlt.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                stepButton("plus", action: { adjustQuantity(1) })
            }

            HStack(spacing: 6) {
                ForEach([1.0, 2.0, 5.0], id: \.self) { value in
                    quickChip(TradeFmt.quantity(value)) { setQuantity(value) }
                }
                quickChip(L10n.t("50%", "50%")) {
                    setQuantity((side == .buy ? maxContracts : heldContracts) * 0.5)
                }
                quickChip(L10n.t("Max", "Max")) {
                    setQuantity(side == .buy ? maxContracts : heldContracts)
                }
            }

            if lot > 1 {
                Text(L10n.t(
                    "1 contratto = \(TradeFmt.num(lot, 0)) unità: il controvalore usa il prezzo per unità.",
                    "1 contract = \(TradeFmt.num(lot, 0)) units: notional uses the unit price."
                ))
                .font(.system(size: 9.5))
                .foregroundStyle(Palette.textTertiary)
            }
        }
    }

    private var orderSummary: some View {
        VStack(spacing: 7) {
            summaryRow(L10n.t("Prezzo d'ordine", "Order price"), TradeFmt.num(type == .market ? price : limit, price >= 100 ? 2 : 4))
            summaryRow(L10n.t("Controvalore", "Notional"), trading.displayValue(notionalUSD))
            summaryRow(L10n.t("Commissione", "Fee"), trading.displayValue(commission))
            Rectangle().fill(Palette.stroke.opacity(0.4)).frame(height: 1).padding(.vertical, 2)
            HStack {
                Text(side == .buy ? L10n.t("Totale", "Total") : L10n.t("Incasso", "Proceeds"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text(trading.displayValue(max(0, total)))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(side == .buy ? Palette.text : Palette.positive)
                    .monospacedDigit()
            }
            HStack {
                Text(L10n.t("Liquidità dopo", "Cash after"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Text(trading.displayValue(max(0, side == .buy ? trading.cash - total : trading.cash + total)))
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.textSecondary)
                    .monospacedDigit()
            }
        }
        .padding(12)
        .background(Palette.cardAlt.opacity(0.5), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private var submitButton: some View {
        Button {
            let result = trading.submit(instrument: instrument, side: side, type: type, quantity: quantity, limit: limit)
            message = result.message
            messageOK = result.ok
            if result.ok {
                Haptics.success()
            } else {
                Haptics.error()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: side == .buy ? "arrow.down.left.circle.fill" : "arrow.up.right.circle.fill")
                    .font(.system(size: 16, weight: .bold))
                Text(orderButtonTitle)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 6)
                if type == .market {
                    Text(trading.displayValue(max(0, total)))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [side.tint.opacity(0.95), side.tint.opacity(0.68)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .shadow(color: side.tint.opacity(0.35), radius: 12, y: 6)
        }
        .buttonStyle(ABTPressableStyle())
        .disabled(quantity <= 0)
        .opacity(quantity > 0 ? 1 : 0.45)
    }

    private var orderButtonTitle: String {
        let amount = TradeFmt.quantity(quantity) + " " + instrument.id
        switch type {
        case .market:
            return side == .buy ? L10n.t("Compra \(amount)", "Buy \(amount)") : L10n.t("Vendi \(amount)", "Sell \(amount)")
        case .limit:
            return side == .buy ? L10n.t("Limite acquisto \(amount)", "Buy limit \(amount)") : L10n.t("Limite vendita \(amount)", "Sell limit \(amount)")
        case .stop:
            return side == .buy ? L10n.t("Stop acquisto \(amount)", "Buy stop \(amount)") : L10n.t("Stop vendita \(amount)", "Sell stop \(amount)")
        }
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Palette.text)
                .frame(width: 46, height: 44)
                .background(Palette.cardAlt.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(ABTPressableStyle())
    }

    private func quickChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(Palette.cardAlt.opacity(0.55), in: Capsule())
        }
        .buttonStyle(ABTPressableStyle())
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
        }
    }

    private func adjustQuantity(_ delta: Double) {
        setQuantity(max(0, quantity + delta))
    }

    private func setQuantity(_ value: Double) {
        quantityText = editable(max(0, min(1_000_000, value)))
        message = nil
    }

    /// Numero modificabile senza separatori di migliaia: il campo resta parsabile.
    private func editable(_ value: Double) -> String {
        guard value.isFinite else { return "" }
        if abs(value.rounded() - value) < 0.000_000_1 {
            return String(format: "%.0f", value)
        }
        var text = String(format: "%.6f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    private static func parseAmount(_ text: String) -> Double {
        let cleaned = text.replacingOccurrences(of: " ", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return 0 }
        if cleaned.contains(",") && cleaned.contains(".") {
            return Double(cleaned.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")) ?? 0
        }
        if cleaned.contains(",") {
            return Double(cleaned.replacingOccurrences(of: ",", with: ".")) ?? 0
        }
        return Double(cleaned) ?? 0
    }

    private func positionCard(_ position: TradePosition) -> some View {
        let value = position.value(at: price)
        let profit = position.profit(at: price)
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(L10n.t("LA TUA POSIZIONE", "YOUR POSITION"))
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(TradeFmt.percent(position.profitPercent(at: price)))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(profit >= 0 ? Palette.positive : Palette.negative)
            }
            HStack(spacing: 14) {
                miniBlock(L10n.t("Contratti", "Contracts"), TradeFmt.quantity(position.quantity / max(1, instrument.lot)))
                miniBlock(L10n.t("Prezzo medio", "Avg price"), TradeFmt.num(position.averagePrice, 2))
                miniBlock(L10n.t("Valore", "Value"), TradeFmt.num(value, 0) + " " + position.currency)
                miniBlock(L10n.t("P&L", "P&L"), TradeFmt.num(profit, 0), tint: profit >= 0 ? Palette.positive : Palette.negative)
            }
            HStack(spacing: 8) {
                Button {
                    let result = trading.closePosition(position, quantity: position.quantity / (2 * max(1, instrument.lot)))
                    if result.ok { Haptics.success() } else { Haptics.error() }
                } label: {
                    Text(L10n.t("Chiudi metà", "Close half"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Palette.cardAlt.opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(ABTPressableStyle())

                Button {
                    let result = trading.closePosition(position)
                    if result.ok { Haptics.success() } else { Haptics.error() }
                } label: {
                    Text(L10n.t("Chiudi tutto", "Close all"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Palette.negative.opacity(0.8), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .padding(14)
        .abtCard()
    }

    private func miniBlock(_ title: String, _ value: String, tint: Color = Palette.text) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var openOrdersCard: some View {
        let list = trading.orders.filter { $0.instrumentID == instrument.id && $0.status == .open }
        return Group {
            if list.isEmpty {
                EmptyView()
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.t("ORDINI IN ATTESA", "PENDING ORDERS"))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(Palette.textTertiary)
                    ForEach(list) { order in
                        HStack {
                            Text("\(order.side.label) \(TradeFmt.quantity(order.quantity))")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(order.type.label + " " + TradeFmt.num(order.limit))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                            Spacer()
                            Button(L10n.t("Annulla", "Cancel")) {
                                trading.cancel(order)
                                Haptics.tap()
                            }
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Palette.negative)
                        }
                    }
                }
                .padding(14)
                .abtCard()
            }
        }
    }
}

// MARK: - Portafoglio

struct TradePortfolioView: View {
    @ObservedObject private var trading = TradingStore.shared
    @State private var showDeposit = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("Patrimonio", "Equity"))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Palette.textTertiary)
                    Text(trading.displayValue(trading.equityUSD))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                    Text(TradeFmt.percent(trading.dayProfitUSD / max(1, trading.equityUSD) * 100) + " " + L10n.t("oggi", "today"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(trading.dayProfitUSD >= 0 ? Palette.positive : Palette.negative)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .abtCard()

                Button {
                    showDeposit = true
                    Haptics.tap()
                } label: {
                    Label(L10n.t("Aggiungi liquidità", "Add cash"), systemImage: "creditcard.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(ABTPressableStyle())
                .sheet(isPresented: $showDeposit) {
                    TradeDepositSheet()
                }

                if trading.positions.isEmpty {
                    Text(trading.needsFunding
                         ? L10n.t("Il conto parte da zero. Aggiungi liquidità con la carta per iniziare a operare.", "The account starts at zero. Add cash with your card to start trading.")
                         : L10n.t("Nessuna posizione aperta. Apri un mercato dal desk e invia un ordine.", "No open positions. Open a market from the desk and send an order."))
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .abtCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(trading.positions) { position in
                            positionRow(position)
                            if position.id != trading.positions.last?.id {
                                Rectangle().fill(Palette.stroke.opacity(0.45)).frame(height: 1)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .abtCard()

                    Button {
                        trading.closeAll()
                        Haptics.success()
                    } label: {
                        Text(L10n.t("Chiudi tutte le posizioni", "Close every position"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.negative)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Palette.negative.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Portafoglio trading", "Trading portfolio"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func positionRow(_ position: TradePosition) -> some View {
        let instrument = trading.positionInstrument(position)
        let price = instrument?.price() ?? position.averagePrice
        let profit = position.profit(at: price)
        let lot = max(1, instrument?.lot ?? 1)

        let content = HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(position.symbol)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Text(position.klass.label)
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                }
                Text(TradeFmt.quantity(position.quantity / lot) + " × " + TradeFmt.num(position.averagePrice, 2))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
                    .monospacedDigit()
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(TradeFmt.num(position.value(at: price), 0) + " " + position.currency)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(TradeFmt.percent(position.profitPercent(at: price)))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(profit >= 0 ? Palette.positive : Palette.negative)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())

        return HStack(spacing: 10) {
            if let instrument {
                NavigationLink {
                    TradeInstrumentView(instrument: instrument)
                } label: {
                    content
                }
                .buttonStyle(ABTPressableStyle())
            } else {
                content
            }
            Button {
                let result = trading.closePosition(position)
                if result.ok { Haptics.success() } else { Haptics.error() }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(Palette.textTertiary)
            }
            .buttonStyle(ABTPressableStyle())
        }
    }
}

// MARK: - Ordini

struct TradeOrdersView: View {
    @ObservedObject private var trading = TradingStore.shared

    private var open: [TradeOrder] { trading.orders.filter { $0.status == .open } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                section(L10n.t("In attesa", "Pending"))
                if open.isEmpty {
                    emptyRow(L10n.t("Nessun ordine in attesa.", "No pending orders."))
                } else {
                    VStack(spacing: 0) {
                        ForEach(open) { order in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(order.side.label) \(order.symbol)")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text(order.type.label + " · " + TradeFmt.quantity(order.quantity) + " @ " + TradeFmt.num(order.limit))
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Button(L10n.t("Annulla", "Cancel")) {
                                    trading.cancel(order)
                                    Haptics.tap()
                                }
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.negative)
                            }
                            .padding(.vertical, 10)
                            if order.id != open.last?.id {
                                Rectangle().fill(Palette.stroke.opacity(0.45)).frame(height: 1)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .abtCard()
                }

                section(L10n.t("Esecuzioni", "Fills"))
                if trading.fills.isEmpty {
                    emptyRow(L10n.t("Nessuna esecuzione registrata.", "No fills recorded."))
                } else {
                    VStack(spacing: 0) {
                        ForEach(trading.fills.prefix(40)) { fill in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(fill.side.label) \(fill.symbol)")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(fill.side.tint)
                                    Text(Fmt.dateGroup(fill.date) + " · " + Fmt.time(fill.date))
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(TradeFmt.quantity(fill.quantity)) @ \(TradeFmt.num(fill.price))")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Palette.text)
                                    Text(L10n.t("fee", "fee") + " " + TradeFmt.num(fill.fee))
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                            }
                            .padding(.vertical, 10)
                            if fill.id != trading.fills.prefix(40).last?.id {
                                Rectangle().fill(Palette.stroke.opacity(0.45)).frame(height: 1)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .abtCard()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Ordini", "Orders"))
        .navigationBarTitleDisplayMode(.inline)
        .task { trading.refreshOpenOrders() }
    }

    private func section(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 9, weight: .bold))
            .tracking(1.1)
            .foregroundStyle(Palette.textTertiary)
    }

    private func emptyRow(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(Palette.textSecondary)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .abtCard()
    }
}

// MARK: - Watchlist

struct TradeWatchlistView: View {
    @ObservedObject private var trading = TradingStore.shared

    private var instruments: [TradeInstrument] {
        trading.watchlist.compactMap { TradeUniverse.instrument($0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if instruments.isEmpty {
                    Text(L10n.t("Aggiungi strumenti dalla stella in alto nel dettaglio.", "Add instruments with the star in the detail screen."))
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .abtCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(instruments) { instrument in
                            NavigationLink {
                                TradeInstrumentView(instrument: instrument)
                            } label: {
                                TradeInstrumentRow(instrument: instrument)
                                    .padding(.vertical, 9)
                            }
                            .buttonStyle(.plain)
                            if instrument.id != instruments.last?.id {
                                Rectangle().fill(Palette.stroke.opacity(0.45)).frame(height: 1)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .abtCard()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Watchlist", "Watchlist"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Screener

struct TradeScreenerView: View {
    @State private var klass: TradeClass = .equity
    @State private var region: TradeRegion? = nil
    @State private var sort: SortOption = .change
    @State private var minimumPrice = ""

    private enum SortOption: String, CaseIterable, Identifiable {
        case change, price, name, cap
        var id: String { rawValue }
        var label: String {
            switch self {
            case .change: return L10n.t("Variazione", "Change")
            case .price: return L10n.t("Prezzo", "Price")
            case .name: return L10n.t("Nome", "Name")
            case .cap: return L10n.t("Capitalizzazione", "Market cap")
            }
        }
    }

    private var results: [TradeInstrument] {
        var list = TradeUniverse.instruments(klass)
        if let region { list = list.filter { $0.exchange?.region == region } }
        if let minimum = Double(minimumPrice.replacingOccurrences(of: ",", with: ".")) {
            list = list.filter { $0.price() >= minimum }
        }
        switch sort {
        case .change: list.sort { $0.changePercent() > $1.changePercent() }
        case .price: list.sort { $0.price() > $1.price() }
        case .name: list.sort { $0.name < $1.name }
        case .cap: list.sort { $0.marketCap > $1.marketCap }
        }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 7) {
                    ForEach(TradeClass.allCases) { item in
                        TradeChip(title: item.label, selected: klass == item) { klass = item }
                    }
                }
                .frame(height: 32)
                .horizontalScrollCompat()

                HStack(spacing: 7) {
                    TradeChip(title: L10n.t("Ovunque", "Anywhere"), selected: region == nil) { region = nil }
                    ForEach(TradeRegion.allCases) { item in
                        TradeChip(title: item.label, selected: region == item) { region = region == item ? nil : item }
                    }
                }
                .frame(height: 30)
                .horizontalScrollCompat()

                HStack(spacing: 7) {
                    ForEach(SortOption.allCases) { option in
                        TradeChip(title: option.label, selected: sort == option) { sort = option }
                    }
                }
                .frame(height: 30)
                .horizontalScrollCompat()

                LabField(title: L10n.t("Prezzo minimo", "Minimum price"), text: $minimumPrice, placeholder: "0", keyboard: .decimalPad)

                Text(L10n.t("STRUMENTI TROVATI", "MATCHING INSTRUMENTS") + " · \(results.count)")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(Palette.textTertiary)

                VStack(spacing: 0) {
                    ForEach(results) { instrument in
                        NavigationLink {
                            TradeInstrumentView(instrument: instrument)
                        } label: {
                            TradeInstrumentRow(instrument: instrument)
                                .padding(.vertical, 9)
                        }
                        .buttonStyle(.plain)
                        if instrument.id != results.last?.id {
                            Rectangle().fill(Palette.stroke.opacity(0.45)).frame(height: 1)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .abtCard()
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Screener globale", "Global screener"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Borse del mondo

struct TradeExchangesView: View {
    @State private var region: TradeRegion? = nil

    private var exchanges: [TradeExchange] {
        guard let region else { return TradeExchanges.all }
        return TradeExchanges.exchanges(in: region)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 7) {
                    TradeChip(title: L10n.t("Tutte", "All"), selected: region == nil) { region = nil }
                    ForEach(TradeRegion.allCases) { item in
                        TradeChip(title: item.label, selected: region == item) { region = region == item ? nil : item }
                    }
                }
                .frame(height: 30)
                .horizontalScrollCompat()

                VStack(spacing: 0) {
                    ForEach(exchanges) { exchange in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exchange.name)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .lineLimit(1)
                                Text(exchange.city + " · " + exchange.country)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 3) {
                                Text(exchange.sessionLabel)
                                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(Palette.textSecondary)
                                Text(exchange.isOpen() ? L10n.t("Aperta", "Open") : L10n.t("Chiusa", "Closed"))
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(exchange.isOpen() ? Palette.positive : Palette.textTertiary)
                            }
                        }
                        .padding(.vertical, 10)
                        if exchange.id != exchanges.last?.id {
                            Rectangle().fill(Palette.stroke.opacity(0.45)).frame(height: 1)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .abtCard()

                Text(L10n.t("\(TradeExchanges.all.count) piazze in 4 regioni: orari locali indicativi, festività non incluse.", "\(TradeExchanges.all.count) venues across 4 regions: indicative local hours, holidays not included."))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Borse del mondo", "World exchanges"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Aggiunta liquidità

/// Liquidità virtuale del conto trading. La carta viene sempre richiesta prima
/// dell'accredito, anche quando i dati sono già salvati sul dispositivo.
struct TradeDepositSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var trading = TradingStore.shared

    private enum Step { case amount, card }

    @State private var step: Step = .amount
    @State private var amountText = "10000"
    @State private var useForm = false

    private var amount: Double { Self.money(amountText) }
    private var validAmount: Bool { amount >= 10 }

    var body: some View {
        SheetShell(
            title: step == .amount ? "Aggiungi liquidità" : "Richiesta carta",
            subtitle: step == .amount
                ? "Quanto vuoi depositare sul conto trading?"
                : "La carta serve sempre prima dell'accredito"
        ) {
            ScrollView {
                if step == .amount {
                    amountStep
                } else {
                    cardStep
                }
            }
        }
    }

    // MARK: Importo

    private var amountStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            InlineBanner(
                kind: .info,
                message: L10n.t("Liquidità virtuale: nessun addebito reale. Serve solo alla simulazione.", "Virtual cash: nothing is charged. It only feeds the simulation.")
            )

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("LIQUIDITÀ ATTUALE", "CURRENT CASH"))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(Palette.textTertiary)
                    Text(trading.displayValue(trading.cash))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                }
                Spacer()
            }
            .padding(14)
            .abtCard()

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.t("Importo in dollari", "Amount in dollars"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                TextField(
                    "",
                    text: $amountText,
                    prompt: Text("10000").foregroundStyle(Palette.textTertiary)
                )
                .keyboardType(.decimalPad)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            }

            HStack(spacing: 8) {
                ForEach([1_000.0, 10_000.0, 50_000.0, 100_000.0], id: \.self) { preset in
                    TradeChip(title: TradeFmt.num(preset, 0), selected: abs(amount - preset) < 0.5) {
                        amountText = String(format: "%.0f", preset)
                    }
                }
            }

            Button(L10n.t("Continua con la carta", "Continue with card")) {
                useForm = !store.hasSavedCard
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.2)) { step = .card }
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(!validAmount)
            .opacity(validAmount ? 1 : 0.45)

            if !validAmount {
                Text(L10n.t("Inserisci un importo di almeno 10 $.", "Enter at least $10."))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
    }

    // MARK: Carta

    @ViewBuilder
    private var cardStep: some View {
        if useForm {
            CardConnectForm(onConnected: { credit() }, onClose: { dismiss() })
                .environmentObject(store)
        } else {
            savedCardStep
        }
    }

    private var savedCardStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            cardFace

            InlineBanner(
                kind: .success,
                message: L10n.t(
                    "Carta pronta. Conferma per accreditare \(trading.displayValue(amount)) di liquidità.",
                    "Card ready. Confirm to credit \(trading.displayValue(amount)) in cash."
                )
            )

            Button(L10n.t("Conferma con la carta", "Confirm with card")) {
                credit()
            }
            .buttonStyle(ABTPrimaryButtonStyle())

            Button(L10n.t("Usa un'altra carta", "Use another card")) {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.2)) { useForm = true }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.textTertiary)
            .frame(maxWidth: .infinity)

            Button(L10n.t("Cambia importo", "Change amount")) {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.2)) { step = .amount }
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.accentBright)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
    }

    private var cardFace: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "wave.3.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text(store.activeCardNetwork?.badge ?? "ABT")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            Text(store.savedCardMasked)
                .font(.system(size: 18, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("INTESTATARIO", "CARDHOLDER"))
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(store.activeCardHolder.isEmpty ? "—" : store.activeCardHolder)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(L10n.t("SCADENZA", "EXPIRY"))
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(store.activeCardExpiry.isEmpty ? "—" : store.activeCardExpiry)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(16)
        .frame(height: 176)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x1B5CFF), Color(hex: 0x0B2E7A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func credit() {
        guard validAmount else { return }
        trading.deposit(amount)
        Haptics.success()
        dismiss()
    }

    private static func money(_ text: String) -> Double {
        let cleaned = text.replacingOccurrences(of: " ", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return 0 }
        if cleaned.contains(",") && cleaned.contains(".") {
            return Double(cleaned.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")) ?? 0
        }
        if cleaned.contains(",") {
            return Double(cleaned.replacingOccurrences(of: ",", with: ".")) ?? 0
        }
        return Double(cleaned) ?? 0
    }
}

// MARK: - Utility

extension View {
    /// Scroll orizzontale senza indicatore, con contenuto che non si comprime.
    func horizontalScrollCompat() -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) { self }
        }
    }
}
