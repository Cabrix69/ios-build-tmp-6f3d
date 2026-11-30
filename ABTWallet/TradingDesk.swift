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
    private var quantity: Double { Double(quantityText.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var limit: Double { Double(limitText.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var notional: Double { quantity * price * instrument.lot }
    private var commission: Double { trading.fee(for: trading.usd(notional, instrument.currency)) }
    private var position: TradePosition? { trading.position(for: instrument) }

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
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(TradeSide.allCases) { item in
                    Button {
                        side = item
                        Haptics.tap()
                    } label: {
                        Text(item.label)
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(side == item ? Color.white : Palette.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(side == item ? item.tint.opacity(0.85) : Palette.cardAlt.opacity(0.5))
                            )
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }

            HStack(spacing: 6) {
                ForEach(TradeOrderType.allCases) { item in
                    Button {
                        type = item
                        if item != .market, limitText.isEmpty { limitText = TradeFmt.num(price, price >= 100 ? 2 : 4) }
                        Haptics.tap()
                    } label: {
                        Text(item.label)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(type == item ? Palette.text : Palette.textTertiary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(type == item ? Palette.card : Color.clear))
                    }
                    .buttonStyle(ABTPressableStyle())
                }
                Spacer()
            }

            LabField(title: L10n.t("Quantità", "Quantity"), text: $quantityText, placeholder: "1", keyboard: .decimalPad)

            if type != .market {
                LabField(
                    title: type == .limit ? L10n.t("Prezzo limite", "Limit price") : L10n.t("Prezzo di stop", "Stop price"),
                    text: $limitText,
                    placeholder: TradeFmt.num(price),
                    keyboard: .decimalPad
                )
            }

            HStack {
                Text(L10n.t("Controvalore", "Notional"))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Text(trading.displayValue(trading.usd(notional, instrument.currency)))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
            }
            HStack {
                Text(L10n.t("Commissione stimata", "Estimated fee"))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Text(trading.displayValue(commission))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.textSecondary)
                    .monospacedDigit()
            }

            if let message {
                InlineBanner(kind: messageOK ? .success : .error, message: message)
            }

            Button {
                let result = trading.submit(instrument: instrument, side: side, type: type, quantity: quantity, limit: limit)
                message = result.message
                messageOK = result.ok
                Haptics.tap()
            } label: {
                Text(type == .market ? L10n.t("Invia ordine", "Send order") : L10n.t("Metti in attesa", "Queue order"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .abtGlass(RoundedRectangle(cornerRadius: 13, style: .continuous), tint: side.tint, interactive: true)
            }
            .buttonStyle(ABTPressableStyle())
            .disabled(quantity <= 0)
            .opacity(quantity > 0 ? 1 : 0.45)
        }
        .padding(14)
        .abtCard()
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
                miniBlock(L10n.t("Quantità", "Quantity"), TradeFmt.quantity(position.quantity))
                miniBlock(L10n.t("Prezzo medio", "Avg price"), TradeFmt.num(position.averagePrice, 2))
                miniBlock(L10n.t("Valore", "Value"), TradeFmt.num(value, 0) + " " + position.currency)
                miniBlock(L10n.t("P&L", "P&L"), TradeFmt.num(profit, 0), tint: profit >= 0 ? Palette.positive : Palette.negative)
            }
            HStack(spacing: 8) {
                Button {
                    _ = trading.closePosition(position, quantity: position.quantity / 2)
                    Haptics.tap()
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
                    _ = trading.closePosition(position)
                    Haptics.tap()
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

                if trading.positions.isEmpty {
                    Text(L10n.t("Nessuna posizione aperta. Apri un mercato dal desk e invia un ordine.", "No open positions. Open a market from the desk and send an order."))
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
                        Haptics.warning()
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
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(position.symbol)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text("\(TradeFmt.quantity(position.quantity)) × \(TradeFmt.num(position.averagePrice, 2))")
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
            Button {
                _ = trading.closePosition(position)
                Haptics.tap()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Palette.textTertiary)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(.vertical, 10)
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

// MARK: - Utility

extension View {
    /// Scroll orizzontale senza indicatore, con contenuto che non si comprime.
    func horizontalScrollCompat() -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) { self }
        }
    }
}
