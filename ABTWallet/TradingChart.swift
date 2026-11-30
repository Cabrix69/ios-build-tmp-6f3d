import SwiftUI

// MARK: - Grafico avanzato

/// Grafico in stile desk: tipi di tracciato, timeframe, indicatori, scale,
/// crosshair e pannelli. Nessuno strumento di disegno: solo analisi.
struct TradingChartView: View {
    let instrument: TradeInstrument

    @State private var timeframe: ChartTimeframe = .h1
    @State private var style: ChartStyleKind = .candles
    @State private var overlays: Set<ChartIndicator> = [.sma20]
    @State private var panes: Set<ChartIndicator> = [.rsi]
    @State private var showVolume = true
    @State private var showGrid = true
    @State private var logScale = false
    @State private var percentScale = false
    @State private var visibleCandles = 90
    @State private var panOffset = 0
    @State private var panAnchor: Int?
    @State private var pinchBase: Int?
    @State private var cursor: CGPoint?
    @State private var cursorIndex: Int?
    @State private var showPicker = false
    @State private var showSettings = false
    @State private var compareID: String?
    @State private var tick = 0

    private let historyCount = 420

    private var history: ChartSeriesData {
        ChartSeriesData.make(instrument: instrument, timeframe: timeframe, count: historyCount)
    }

    private var historyCandles: [ChartCandle] {
        style == .heikinAshi ? history.heikinAshi : history.candles
    }

    private var analysisCandles: [ChartCandle] { percentAdjusted(historyCandles) }

    private var maxPan: Int { max(0, analysisCandles.count - visibleCandles) }

    private var windowStart: Int { max(0, min(maxPan, maxPan - panOffset)) }

    private var candles: [ChartCandle] {
        let list = analysisCandles
        let end = min(list.count, windowStart + visibleCandles)
        guard windowStart < end else { return list }
        return Array(list[windowStart..<end])
    }

    /// In scala percentuale tutte le barre partono dallo stesso livello base.
    private func percentAdjusted(_ input: [ChartCandle]) -> [ChartCandle] {
        guard percentScale, let base = input.first?.close, base != 0 else { return input }
        return input.map { candle in
            ChartCandle(
                index: candle.index,
                time: candle.time,
                open: (candle.open / base - 1) * 100,
                high: (candle.high / base - 1) * 100,
                low: (candle.low / base - 1) * 100,
                close: (candle.close / base - 1) * 100,
                volume: candle.volume
            )
        }
    }

    private var overlayIndicators: [ChartIndicator] {
        ChartIndicator.allCases.filter { $0.isOverlay && overlays.contains($0) }
    }

    private var paneIndicators: [ChartIndicator] {
        Array(ChartIndicator.allCases.filter { !$0.isOverlay && panes.contains($0) }.prefix(2))
    }

    private var overlayResults: [ChartIndicatorResult] {
        overlayIndicators.map { slice($0.compute(analysisCandles)) }
    }

    private var paneResults: [ChartIndicatorResult] {
        paneIndicators.map { slice($0.compute(analysisCandles)) }
    }

    private func slice(_ result: ChartIndicatorResult) -> ChartIndicatorResult {
        let start = min(windowStart, max(0, (result.plots.first?.values.count ?? 0) - visibleCandles))
        let end = start + visibleCandles
        let plots = result.plots.map { plot -> ChartPlot in
            let limit = min(end, plot.values.count)
            guard start < limit else { return ChartPlot(name: plot.name, values: [], style: plot.style) }
            return ChartPlot(name: plot.name, values: Array(plot.values[start..<limit]), style: plot.style)
        }
        return ChartIndicatorResult(
            indicator: result.indicator,
            plots: plots,
            references: result.references,
            fixedLow: result.fixedLow,
            fixedHigh: result.fixedHigh
        )
    }

    private var compareSeries: ChartSeriesData? {
        guard let compareID, let other = TradeUniverse.instrument(compareID) else { return nil }
        return ChartSeriesData.make(instrument: other, timeframe: timeframe, count: historyCount)
    }

    private var compareWindow: [ChartCandle]? {
        guard let compareSeries else { return nil }
        let list = compareSeries.candles
        let start = min(windowStart, max(0, list.count - visibleCandles))
        let end = min(list.count, start + visibleCandles)
        guard start < end else { return nil }
        return Array(list[start..<end])
    }

    private var price: Double { instrument.price() }
    private var change: Double { instrument.changePercent() }
    private var legendCandle: ChartCandle? {
        if let index = cursorIndex, candles.indices.contains(index) { return candles[index] }
        return candles.last
    }

    private func clampPan() {
        panOffset = min(max(0, panOffset), maxPan)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                headerCard
                timeframeRow
                chartCard
                indicatorStrip
                statsCard
                Text(L10n.t(
                    "Analisi tecnica simulata: prezzi generati sul dispositivo, nessun ordine reale. Sono inclusi indicatori, scale e pannelli; gli strumenti di disegno non fanno parte di questa versione.",
                    "Simulated technical analysis: prices generated on device, no real order. Indicators, scales and panes are included; drawing tools are not part of this build."
                ))
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(instrument.id)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 14) {
                    Button {
                        showPicker = true
                        Haptics.tap()
                    } label: {
                        Image(systemName: "waveform.path.ecg.rectangle")
                            .foregroundStyle(Palette.accentBright)
                    }
                    Button {
                        showSettings = true
                        Haptics.tap()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(Palette.accentBright)
                    }
                }
            }
        }
        .sheet(isPresented: $showPicker) {
            ChartIndicatorPicker(overlays: $overlays, panes: $panes)
        }
        .sheet(isPresented: $showSettings) {
            ChartSettingsSheet(
                style: $style,
                logScale: $logScale,
                percentScale: $percentScale,
                showVolume: $showVolume,
                showGrid: $showGrid,
                compareID: $compareID
            )
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                tick += 1
            }
        }
    }

    // MARK: Testata

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(instrument.name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                    Text(instrument.id)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(instrument.isYield ? TradeFmt.num(price, 3) + "%" : TradeFmt.num(price, price >= 100 ? 2 : 4))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                    Text(TradeFmt.percent(change))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(change >= 0 ? Palette.positive : Palette.negative)
                        .monospacedDigit()
                }
            }
            HStack(spacing: 6) {
                Image(systemName: style.icon)
                    .font(.system(size: 9, weight: .bold))
                Text(style.title)
                Text("·")
                Text(timeframe.label)
                Text("·")
                Text("\(visibleCandles) barre")
                if let exchange = instrument.exchange?.id {
                    Text("·")
                    Text(exchange)
                }
                Spacer()
            }
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(Palette.textTertiary)
        }
        .padding(13)
        .frame(maxWidth: .infinity)
        .abtCard(radius: 16)
    }

    private var timeframeRow: some View {
        HStack(spacing: 6) {
            ForEach(ChartTimeframe.allCases) { item in
                TradeChip(title: item.label, selected: timeframe == item) {
                    timeframe = item
                    cursorIndex = nil
                    cursor = nil
                    panOffset = 0
                }
            }
            Spacer(minLength: 0)
        }
        .horizontalScrollCompat()
    }

    // MARK: Grafico

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            legendBar
            GeometryReader { proxy in
                let size = proxy.size
                let plotWidth = max(40, size.width - 54)
                let bounds = priceBounds(candles, overlayResults)
                let frame = ChartFrameBox(
                    candles: candles,
                    low: bounds.low,
                    high: bounds.high,
                    width: plotWidth,
                    height: size.height,
                    logScale: logScale,
                    percentScale: percentScale
                )
                ZStack(alignment: .topLeading) {
                    Canvas { context, canvasSize in
                        drawPriceChart(context, frame: frame, size: canvasSize)
                    }
                    priceAxis(frame: frame, height: size.height)
                    if let index = cursorIndex, candles.indices.contains(index) {
                        crosshairTag(frame: frame, candle: candles[index], height: size.height)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            let limited = min(max(0, value.location.x), plotWidth)
                            let index = Int(limited / max(0.0001, frame.slot))
                            cursor = value.location
                            cursorIndex = min(candles.count - 1, max(0, index))
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { value in
                            if panAnchor == nil { panAnchor = panOffset }
                            let start = panAnchor ?? 0
                            let shift = Int((value.translation.width / max(1, frame.slot)).rounded())
                            if abs(value.translation.width) > 4 {
                                panOffset = min(max(0, start + shift), maxPan)
                                cursor = nil
                                cursorIndex = nil
                            }
                        }
                        .onEnded { _ in
                            panAnchor = nil
                        }
                )
                .simultaneousGesture(
                    MagnifyGesture(minimumScaleDelta: 0.01)
                        .onChanged { value in
                            if pinchBase == nil { pinchBase = visibleCandles }
                            let base = Double(pinchBase ?? visibleCandles)
                            let next = Int(base / max(0.2, Double(value.magnification)))
                            visibleCandles = min(240, max(40, next))
                        }
                        .onEnded { _ in
                            pinchBase = nil
                            clampPan()
                        }
                )
            }
            .frame(height: 262)
            .overlay(alignment: .bottomLeading) {
                timeAxisRow
            }

            if showVolume {
                GeometryReader { proxy in
                    Canvas { context, size in
                        drawVolume(context, size: size, candles: candles)
                    }
                }
                .frame(height: 46)
                .overlay(alignment: .topLeading) {
                    Text("VOL")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                        .padding(.leading, 2)
                }
            }

            ForEach(paneResults, id: \.indicator) { result in
                oscillatorPane(result)
            }

            HStack(spacing: 12) {
                Button {
                    visibleCandles = min(240, visibleCandles + 20)
                    clampPan()
                    Haptics.tap()
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                }
                Button {
                    visibleCandles = max(40, visibleCandles - 20)
                    clampPan()
                    Haptics.tap()
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                }
                if panOffset > 0 {
                    Button {
                        panOffset = 0
                        Haptics.tap()
                    } label: {
                        Text(L10n.t("Ultima barra", "Latest bar"))
                            .font(.system(size: 9.5, weight: .semibold))
                    }
                }
                Spacer()
                Text(L10n.t("Trascina per spostarti · tocca per il crosshair", "Drag to move · tap for the crosshair"))
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(Palette.textTertiary)
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Palette.accentBright)
        }
        .padding(11)
        .abtCard(radius: 16)
    }

    private var legendBar: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Text(instrument.id)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text(timeframe.label)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                Text(style.title.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Palette.accentBright)
                Spacer()
                if let compare = compareSeries {
                    Text(compare.instrument.id)
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Palette.accentBright.opacity(0.14), in: Capsule())
                }
            }
            if let candle = legendCandle {
                HStack(spacing: 7) {
                    legendValue("O", candle.open)
                    legendValue("H", candle.high)
                    legendValue("L", candle.low)
                    legendValue("C", candle.close)
                    Text(TradeFmt.percent(candle.changePercent))
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(candle.isUp ? Palette.positive : Palette.negative)
                    Spacer(minLength: 0)
                }
            }
            if !overlayIndicators.isEmpty {
                HStack(spacing: 8) {
                    ForEach(overlayIndicators, id: \.self) { indicator in
                        Text(indicator.shortTitle)
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(plotColor(indicator, 0))
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func legendValue(_ label: String, _ value: Double) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(Palette.textTertiary)
            Text(TradeFmt.num(value, value >= 100 ? 2 : 4))
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
                .monospacedDigit()
        }
    }

    private func priceAxis(frame: ChartFrameBox, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { step in
                let ratio = Double(4 - step) / 4
                let value = frame.low + (frame.high - frame.low) * ratio
                HStack(spacing: 0) {
                    Spacer()
                    Text(percentScale ? TradeFmt.num(value, 2) + "%" : TradeFmt.num(value, value >= 1000 ? 0 : 2))
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                        .monospacedDigit()
                        .frame(width: 52, alignment: .trailing)
                }
                .frame(height: height / 5, alignment: .top)
            }
            Spacer(minLength: 0)
        }
        .allowsHitTesting(false)
    }

    private func crosshairTag(frame: ChartFrameBox, candle: ChartCandle, height: CGFloat) -> some View {
        VStack {
            HStack {
                Text(TradeFmt.num(candle.close, candle.close >= 100 ? 2 : 4))
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Palette.accent, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                Spacer()
            }
            Spacer()
        }
        .padding(.top, max(0, min(height - 18, frame.y(candle.close) - 9)))
        .padding(.leading, 2)
        .allowsHitTesting(false)
    }

    private var timeAxisRow: some View {
        HStack {
            ForEach(0..<4, id: \.self) { step in
                let position = Double(step) / 3
                let index = Int(Double(max(0, candles.count - 1)) * position)
                Text(timeLabel(index))
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                if step < 3 { Spacer() }
            }
        }
        .padding(.horizontal, 2)
        .padding(.bottom, -14)
        .allowsHitTesting(false)
    }

    private func timeLabel(_ index: Int) -> String {
        guard candles.indices.contains(index) else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = timeframe.dateFormat
        return formatter.string(from: candles[index].time)
    }

    private func oscillatorPane(_ result: ChartIndicatorResult) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(result.indicator.shortTitle)
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(Palette.textSecondary)
                ForEach(Array(result.plots.enumerated()), id: \.offset) { pair in
                    if let value = pair.element.values.compactMap({ $0 }).last {
                        Text(TradeFmt.num(value, 2))
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(plotColor(result.indicator, pair.offset))
                            .monospacedDigit()
                    }
                }
                Spacer()
            }
            GeometryReader { proxy in
                Canvas { context, size in
                    drawOscillator(context, size: size, result: result)
                }
            }
            .frame(height: 74)
        }
        .padding(.top, 2)
    }

    // MARK: Statistiche

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(L10n.t("LETTURA DEL GRAFICO", "CHART READING"))
                .font(.system(size: 9, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(Palette.textTertiary)
            if let candle = history.candles.last {
                HStack(spacing: 8) {
                    statBlock(L10n.t("Apertura", "Open"), priceText(candle.open))
                    statBlock(L10n.t("Massimo", "High"), priceText(candle.high))
                    statBlock(L10n.t("Minimo", "Low"), priceText(candle.low))
                    statBlock(L10n.t("Chiusura", "Close"), priceText(candle.close))
                }
                HStack(spacing: 8) {
                    statBlock(L10n.t("Volume", "Volume"), TradeFmt.compact(candle.volume))
                    statBlock(L10n.t("Range", "Range"), TradeFmt.num((candle.high - candle.low) / max(0.0001, candle.close) * 100) + "%")
                    statBlock("RSI", rsiValue)
                    statBlock(L10n.t("Tendenza", "Trend"), trendLabel)
                }
            }
            Text(L10n.t(
                "Trascina per spostarti nel tempo, tocca per il crosshair, pizzica per lo zoom. Gli indicatori si gestiscono dal pulsante in alto a destra.",
                "Drag to move through time, tap for the crosshair, pinch to zoom. Indicators live behind the top-right button."
            ))
            .font(.system(size: 9.5))
            .foregroundStyle(Palette.textTertiary)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard(radius: 16)
    }

    private var indicatorStrip: some View {
        Group {
            if !paneIndicators.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(paneIndicators, id: \.self) { indicator in
                        Text(indicator.note)
                            .font(.system(size: 9.5))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var rsiValue: String {
        let values = ChartMath.rsi(analysisCandles.map { $0.close }, 14).compactMap { $0 }
        guard let last = values.last else { return "—" }
        return TradeFmt.num(last, 1)
    }

    private var trendLabel: String {
        let closes = analysisCandles.map { $0.close }
        guard let last = closes.last, let average = ChartMath.ema(closes, 50).compactMap({ $0 }).last else { return "—" }
        return last >= average ? L10n.t("Rialzista", "Bullish") : L10n.t("Ribassista", "Bearish")
    }

    private func statBlock(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 7.5, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func priceText(_ value: Double) -> String {
        instrument.isYield ? TradeFmt.num(value, 3) + "%" : TradeFmt.num(value, value >= 100 ? 2 : 4)
    }

    // MARK: Limiti e colori

    private func priceBounds(_ candles: [ChartCandle], _ results: [ChartIndicatorResult]) -> (low: Double, high: Double) {
        var low = candles.map { $0.low }.min() ?? 0
        var high = candles.map { $0.high }.max() ?? 1
        for result in results {
            for plot in result.plots {
                for value in plot.values.compactMap({ $0 }) {
                    low = min(low, value)
                    high = max(high, value)
                }
            }
        }
        if high <= low { high = low + 1 }
        let padding = (high - low) * 0.07
        return (low - padding, high + padding)
    }

    private func plotColor(_ indicator: ChartIndicator, _ index: Int) -> Color {
        switch indicator {
        case .bollinger, .donchian:
            if index == 1 { return Palette.accentBright }
            return Palette.textSecondary.opacity(0.75)
        case .vwap:
            return Palette.accentBright
        case .ema200:
            return Palette.negative.opacity(0.85)
        case .macd:
            if index == 0 { return Palette.accentBright }
            if index == 1 { return Palette.positive }
            return Palette.textSecondary
        case .stochastic:
            return index == 0 ? Palette.accentBright : Palette.positive
        default:
            return index == 0 ? Palette.accentBright : (index == 1 ? Palette.positive : Palette.negative)
        }
    }

    // MARK: Disegno

    private func drawPriceChart(_ context: GraphicsContext, frame: ChartFrameBox, size: CGSize) {
        if showGrid {
            for step in 0...4 {
                let y = size.height * CGFloat(step) / 4
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: frame.width, y: y))
                context.stroke(line, with: .color(Palette.stroke.opacity(0.3)), lineWidth: 0.5)
                let x = frame.width * CGFloat(step) / 4
                var column = Path()
                column.move(to: CGPoint(x: x, y: 0))
                column.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(column, with: .color(Palette.stroke.opacity(0.18)), lineWidth: 0.5)
            }
        }

        switch style {
        case .candles, .heikinAshi:
            for candle in frame.candles {
                drawCandle(context, frame: frame, candle: candle)
            }
        case .bars:
            for candle in frame.candles {
                let x = frame.x(candle.index)
                var path = Path()
                path.move(to: CGPoint(x: x, y: frame.y(candle.high)))
                path.addLine(to: CGPoint(x: x, y: frame.y(candle.low)))
                let tick = max(1.5, frame.slot * 0.28)
                path.move(to: CGPoint(x: x - tick, y: frame.y(candle.open)))
                path.addLine(to: CGPoint(x: x, y: frame.y(candle.open)))
                path.move(to: CGPoint(x: x, y: frame.y(candle.close)))
                path.addLine(to: CGPoint(x: x + tick, y: frame.y(candle.close)))
                context.stroke(path, with: .color(candle.isUp ? Palette.positive : Palette.negative), lineWidth: 1)
            }
        case .line, .baseline:
            drawLine(context, frame: frame, style: .line)
        case .area:
            drawLine(context, frame: frame, style: .area)
        }

        if let compare = compareWindow, !compare.isEmpty {
            drawCompare(context, frame: frame, compare: compare)
        }

        for result in overlayResults {
            for (index, plot) in result.plots.enumerated() {
                drawPlot(context, frame: frame, plot: plot, color: plotColor(result.indicator, index), lineWidth: 1.2)
            }
        }

        if let cursorIndex, candles.indices.contains(cursorIndex) {
            let x = frame.x(cursorIndex)
            var line = Path()
            line.move(to: CGPoint(x: x, y: 0))
            line.addLine(to: CGPoint(x: x, y: frame.height))
            context.stroke(line, with: .color(Palette.text.opacity(0.35)), style: StrokeStyle(lineWidth: 0.7, dash: [3, 3]))
        }
        if let cursor {
            let y = min(max(0, cursor.y), frame.height)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: y))
            line.addLine(to: CGPoint(x: frame.width, y: y))
            context.stroke(line, with: .color(Palette.text.opacity(0.35)), style: StrokeStyle(lineWidth: 0.7, dash: [3, 3]))
        }

        if let last = frame.candles.last {
            let y = frame.y(last.close)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: y))
            line.addLine(to: CGPoint(x: frame.width, y: y))
            context.stroke(line, with: .color((last.isUp ? Palette.positive : Palette.negative).opacity(0.6)), style: StrokeStyle(lineWidth: 0.8, dash: [2, 3]))
        }
    }

    private func drawCandle(_ context: GraphicsContext, frame: ChartFrameBox, candle: ChartCandle) {
        let x = frame.x(candle.index)
        let color = candle.isUp ? Palette.positive : Palette.negative
        var wick = Path()
        wick.move(to: CGPoint(x: x, y: frame.y(candle.high)))
        wick.addLine(to: CGPoint(x: x, y: frame.y(candle.low)))
        context.stroke(wick, with: .color(color), lineWidth: 1)
        let top = frame.y(max(candle.open, candle.close))
        let bottom = frame.y(min(candle.open, candle.close))
        let bodyWidth = max(1.2, frame.slot * 0.62)
        let rect = CGRect(x: x - bodyWidth / 2, y: top, width: bodyWidth, height: max(1, bottom - top))
        context.fill(Path(rect), with: .color(color))
    }

    private func drawLine(_ context: GraphicsContext, frame: ChartFrameBox, style: ChartStyleKind) {
        let points = frame.candles.map { CGPoint(x: frame.x($0.index), y: frame.y($0.close)) }
        guard points.count > 1 else { return }
        var path = Path()
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        let tint = (frame.candles.last?.isUp ?? true) ? Palette.positive : Palette.negative

        if style == .area {
            var fill = path
            fill.addLine(to: CGPoint(x: points[points.count - 1].x, y: frame.height))
            fill.addLine(to: CGPoint(x: points[0].x, y: frame.height))
            fill.closeSubpath()
            context.fill(
                fill,
                with: .linearGradient(
                    Gradient(colors: [tint.opacity(0.3), tint.opacity(0.02)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: frame.height)
                )
            )
        }
        context.stroke(path, with: .color(tint), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
    }

    private func drawCompare(_ context: GraphicsContext, frame: ChartFrameBox, compare: [ChartCandle]) {
        let primary = frame.candles
        guard let primaryBase = primary.first?.close,
              let compareBase = compare.first?.close,
              compareBase != 0 else { return }
        var points: [CGPoint] = []
        for (index, candle) in compare.enumerated() {
            guard primary.indices.contains(index) else { continue }
            let ratio = candle.close / compareBase - 1
            let value = frame.percentScale ? ratio * 100 : primaryBase * (1 + ratio)
            points.append(CGPoint(x: frame.x(index), y: frame.y(value)))
        }
        guard points.count > 1 else { return }
        var path = Path()
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        context.stroke(path, with: .color(Palette.accentBright.opacity(0.6)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
    }

    private func drawPlot(_ context: GraphicsContext, frame: ChartFrameBox, plot: ChartPlot, color: Color, lineWidth: CGFloat) {
        var path = Path()
        var started = false
        for (index, value) in plot.values.enumerated() {
            guard let value, frame.candles.indices.contains(index) else {
                started = false
                continue
            }
            let point = CGPoint(x: frame.x(index), y: frame.y(value))
            if started {
                path.addLine(to: point)
            } else {
                path.move(to: point)
                started = true
            }
        }
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
    }

    private func drawVolume(_ context: GraphicsContext, size: CGSize, candles: [ChartCandle]) {
        guard let maximum = candles.map({ $0.volume }).max(), maximum > 0 else { return }
        let width = max(20, size.width - 54)
        let slot = width / CGFloat(max(1, candles.count))
        for candle in candles {
            let x = slot * (CGFloat(candle.index) + 0.5)
            let height = max(1, CGFloat(candle.volume / maximum) * size.height)
            let barWidth = max(1, slot * 0.62)
            let rect = CGRect(x: x - barWidth / 2, y: size.height - height, width: barWidth, height: height)
            context.fill(
                Path(rect),
                with: .color((candle.isUp ? Palette.positive : Palette.negative).opacity(0.5))
            )
        }
    }

    private func drawOscillator(_ context: GraphicsContext, size: CGSize, result: ChartIndicatorResult) {
        let candles = self.candles
        var low = result.fixedLow ?? 0
        var high = result.fixedHigh ?? 1
        if result.fixedLow == nil || result.fixedHigh == nil {
            let values = result.plots.flatMap { $0.values.compactMap { $0 } }
            if let minimum = values.min(), let maximum = values.max() {
                low = result.fixedLow ?? minimum
                high = result.fixedHigh ?? maximum
            }
        }
        if high <= low { high = low + 1 }
        let padding = (high - low) * 0.08
        let bottom = low - padding
        let top = high + padding
        let width = max(20, size.width - 54)
        let slot = width / CGFloat(max(1, candles.count))

        func y(_ value: Double) -> CGFloat {
            size.height - CGFloat((value - bottom) / max(0.0001, top - bottom)) * size.height
        }
        func x(_ index: Int) -> CGFloat {
            slot * (CGFloat(index) + 0.5)
        }

        for reference in result.references {
            let lineY = y(reference)
            var path = Path()
            path.move(to: CGPoint(x: 0, y: lineY))
            path.addLine(to: CGPoint(x: width, y: lineY))
            context.stroke(path, with: .color(Palette.stroke.opacity(0.5)), style: StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
        }

        for (index, plot) in result.plots.enumerated() {
            let color = plotColor(result.indicator, index)
            if plot.style == .histogram {
                let zero = y(0)
                for (position, value) in plot.values.enumerated() {
                    guard let value else { continue }
                    let barX = x(position)
                    let barTop = min(zero, y(value))
                    let barHeight = max(1, abs(y(value) - zero))
                    let barWidth = max(1, slot * 0.6)
                    let rect = CGRect(x: barX - barWidth / 2, y: barTop, width: barWidth, height: barHeight)
                    context.fill(Path(rect), with: .color((value >= 0 ? Palette.positive : Palette.negative).opacity(0.6)))
                }
            } else {
                var path = Path()
                var started = false
                for (position, value) in plot.values.enumerated() {
                    guard let value else {
                        started = false
                        continue
                    }
                    let point = CGPoint(x: x(position), y: y(value))
                    if started {
                        path.addLine(to: point)
                    } else {
                        path.move(to: point)
                        started = true
                    }
                }
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
            }
        }

        if let cursorIndex, candles.indices.contains(cursorIndex) {
            var path = Path()
            path.move(to: CGPoint(x: x(cursorIndex), y: 0))
            path.addLine(to: CGPoint(x: x(cursorIndex), y: size.height))
            context.stroke(path, with: .color(Palette.text.opacity(0.3)), style: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
        }
    }
}

// MARK: - Geometria

private struct ChartFrameBox {
    let candles: [ChartCandle]
    let low: Double
    let high: Double
    let width: CGFloat
    let height: CGFloat
    let logScale: Bool
    let percentScale: Bool

    var slot: CGFloat { width / CGFloat(max(1, candles.count)) }

    func x(_ index: Int) -> CGFloat {
        slot * (CGFloat(index) + 0.5)
    }

    func y(_ price: Double) -> CGFloat {
        let minimum = max(0.000_000_1, low)
        let maximum = max(high, minimum * 1.0001)
        if logScale {
            let logLow = log(minimum)
            let logHigh = log(maximum)
            let value = log(max(price, minimum))
            let ratio = (value - logLow) / max(0.000_000_1, logHigh - logLow)
            return height - CGFloat(ratio) * height
        }
        let ratio = (price - minimum) / max(0.000_000_1, maximum - minimum)
        return height - CGFloat(ratio) * height
    }
}

// MARK: - Selettore indicatori

struct ChartIndicatorPicker: View {
    @Binding var overlays: Set<ChartIndicator>
    @Binding var panes: Set<ChartIndicator>
    @Environment(\.dismiss) private var dismiss

    private var overlayList: [ChartIndicator] { ChartIndicator.allCases.filter { $0.isOverlay } }
    private var paneList: [ChartIndicator] { ChartIndicator.allCases.filter { !$0.isOverlay } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    section(L10n.t("Sovrapposizioni", "Overlays"), list: overlayList, selection: $overlays)
                    section(L10n.t("Oscillatori", "Oscillators"), list: paneList, selection: $panes)
                    Text(L10n.t(
                        "Fino a due oscillatori per volta: il grafico resta leggibile.",
                        "Up to two oscillators at a time keeps the chart readable."
                    ))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
                }
                .padding(16)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle(L10n.t("Indicatori", "Indicators"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("Fatto", "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func section(_ title: String, list: [ChartIndicator], selection: Binding<Set<ChartIndicator>>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(Palette.textTertiary)
            ForEach(list) { indicator in
                Button {
                    var next = selection.wrappedValue
                    if next.contains(indicator) {
                        next.remove(indicator)
                    } else {
                        next.insert(indicator)
                    }
                    selection.wrappedValue = next
                    Haptics.tap()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: selection.wrappedValue.contains(indicator) ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(selection.wrappedValue.contains(indicator) ? Palette.accentBright : Palette.textTertiary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(indicator.title)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(indicator.note)
                                .font(.system(size: 9.5))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.card.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(selection.wrappedValue.contains(indicator) ? Palette.accentBright.opacity(0.5) : Palette.stroke.opacity(0.5), lineWidth: 1)
                    )
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
    }
}

// MARK: - Impostazioni grafico

struct ChartSettingsSheet: View {
    @Binding var style: ChartStyleKind
    @Binding var logScale: Bool
    @Binding var percentScale: Bool
    @Binding var showVolume: Bool
    @Binding var showGrid: Bool
    @Binding var compareID: String?
    @Environment(\.dismiss) private var dismiss

    private var compareChoices: [TradeInstrument] {
        TradeUniverse.all.filter { $0.klass == .index || $0.klass == .equity }.prefix(24).map { $0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.t("TIPO DI GRAFICO", "CHART TYPE"))
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(Palette.textTertiary)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(ChartStyleKind.allCases) { item in
                                Button {
                                    style = item
                                    Haptics.tap()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: item.icon)
                                            .font(.system(size: 11, weight: .semibold))
                                        Text(item.title)
                                            .font(.system(size: 11, weight: .semibold))
                                        Spacer(minLength: 0)
                                    }
                                    .foregroundStyle(style == item ? Color.white : Palette.textSecondary)
                                    .padding(9)
                                    .background(style == item ? Palette.accent.opacity(0.8) : Palette.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        toggleRow(L10n.t("Scala logaritmica", "Logarithmic scale"), $logScale)
                        toggleRow(L10n.t("Variazione percentuale", "Percentage change"), $percentScale)
                        toggleRow(L10n.t("Volumi", "Volume"), $showVolume)
                        toggleRow(L10n.t("Griglia", "Grid"), $showGrid)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.t("CONFRONTA", "COMPARE"))
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(Palette.textTertiary)
                        Button {
                            compareID = nil
                            Haptics.tap()
                        } label: {
                            compareRow(L10n.t("Nessuno", "None"), selected: compareID == nil)
                        }
                        .buttonStyle(ABTPressableStyle())
                        ForEach(compareChoices) { item in
                            Button {
                                compareID = item.id
                                Haptics.tap()
                            } label: {
                                compareRow("\(item.id) · \(item.name)", selected: compareID == item.id)
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }
                }
                .padding(16)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle(L10n.t("Impostazioni grafico", "Chart settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("Fatto", "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func toggleRow(_ title: String, _ binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text)
        }
        .tint(Palette.accent)
        .padding(.vertical, 3)
    }

    private func compareRow(_ title: String, selected: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                .font(.system(size: 13))
                .foregroundStyle(selected ? Palette.accentBright : Palette.textTertiary)
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Elenco grafici

struct TradeChartsHubView: View {
    @State private var query = ""
    @State private var klass: TradeClass?

    private var list: [TradeInstrument] {
        var items = TradeUniverse.all.filter { $0.klass == .index || $0.klass == .equity || $0.klass == .etf }
        if let klass { items = items.filter { $0.klass == klass } }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !trimmed.isEmpty {
            items = items.filter { $0.id.lowercased().contains(trimmed) || $0.name.lowercased().contains(trimmed) }
        }
        return items
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                SearchField(text: $query, placeholder: L10n.t("Cerca un simbolo da graficare", "Search a symbol to chart"))
                HStack(spacing: 6) {
                    TradeChip(title: L10n.t("Tutti", "All"), selected: klass == nil) { klass = nil }
                    TradeChip(title: "Azioni", selected: klass == .equity) { klass = .equity }
                    TradeChip(title: "ETF", selected: klass == .etf) { klass = .etf }
                    TradeChip(title: "Indici", selected: klass == .index) { klass = .index }
                }
                .horizontalScrollCompat()

                ForEach(list) { instrument in
                    NavigationLink {
                        TradingChartView(instrument: instrument)
                    } label: {
                        TradeInstrumentRow(instrument: instrument)
                            .padding(11)
                            .abtCard(radius: 14)
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Grafici", "Charts"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
