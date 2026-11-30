import Foundation

// MARK: - Intervalli temporali

enum ChartTimeframe: String, CaseIterable, Identifiable, Hashable {
    case m1 = "1m"
    case m5 = "5m"
    case m15 = "15m"
    case h1 = "1h"
    case h4 = "4h"
    case d1 = "1D"
    case w1 = "1W"

    var id: String { rawValue }
    var label: String { rawValue }

    var seconds: TimeInterval {
        switch self {
        case .m1: return 60
        case .m5: return 300
        case .m15: return 900
        case .h1: return 3_600
        case .h4: return 14_400
        case .d1: return 86_400
        case .w1: return 604_800
        }
    }

    var title: String {
        switch self {
        case .m1: return "1 minuto"
        case .m5: return "5 minuti"
        case .m15: return "15 minuti"
        case .h1: return "1 ora"
        case .h4: return "4 ore"
        case .d1: return "1 giorno"
        case .w1: return "1 settimana"
        }
    }

    var dateFormat: String {
        switch self {
        case .m1, .m5, .m15: return "HH:mm"
        case .h1, .h4: return "dd/MM HH:mm"
        case .d1, .w1: return "dd/MM/yy"
        }
    }
}

// MARK: - Candela

struct ChartCandle: Identifiable, Hashable {
    let index: Int
    let time: Date
    let open: Double
    let high: Double
    let low: Double
    let close: Double
    let volume: Double

    var id: Int { index }
    var isUp: Bool { close >= open }
    var body: Double { abs(close - open) }
    var typical: Double { (high + low + close) / 3 }
    var changePercent: Double {
        guard open != 0 else { return 0 }
        return (close / open - 1) * 100
    }
}

// MARK: - Serie

struct ChartSeriesData {
    let instrument: TradeInstrument
    let timeframe: ChartTimeframe
    let candles: [ChartCandle]

    static func make(instrument: TradeInstrument, timeframe: ChartTimeframe, count: Int = 120, now: Date = Date()) -> ChartSeriesData {
        let total = max(10, min(320, count))
        let step = timeframe.seconds
        let current = instrument.price(now: now)
        let swing = max(0.0015, abs(instrument.klass.dailySwing))
        let perCandle = swing * (step / 86_400).squareRoot() * 1.9
        let baseVolume = instrument.marketCap > 0 ? max(40_000, instrument.marketCap / 900_000) : 260_000

        var closes: [Double] = []
        var level = current * (1 - perCandle * 3)
        for index in 0..<total {
            let noise = unit("\(instrument.id)-\(timeframe.rawValue)-close-\(index)") - 0.5
            level = max(current * 0.2, level * (1 + noise * perCandle))
            closes.append(level)
        }
        if let last = closes.last, last > 0 {
            let factor = current / last
            closes = closes.map { $0 * factor }
        }

        var candles: [ChartCandle] = []
        for (index, close) in closes.enumerated() {
            let open = index == 0 ? close * (1 - perCandle * 0.4) : closes[index - 1]
            let wick = perCandle * (0.35 + unit("\(instrument.id)-\(timeframe.rawValue)-wick-\(index)"))
            let high = max(open, close) * (1 + wick * 0.85)
            let low = min(open, close) * (1 - wick * 0.85)
            let volume = baseVolume * (0.35 + 1.6 * unit("\(instrument.id)-\(timeframe.rawValue)-vol-\(index)"))
            let time = now.addingTimeInterval(-Double(total - 1 - index) * step)
            candles.append(
                ChartCandle(
                    index: index,
                    time: time,
                    open: open,
                    high: max(high, max(open, close)),
                    low: min(low, min(open, close)),
                    close: close,
                    volume: volume
                )
            )
        }
        return ChartSeriesData(instrument: instrument, timeframe: timeframe, candles: candles)
    }

    /// Candele Heikin-Ashi: media dei prezzi per smussare il rumore.
    var heikinAshi: [ChartCandle] {
        var result: [ChartCandle] = []
        var previousOpen = candles.first?.open ?? 0
        var previousClose = candles.first?.close ?? 0
        for candle in candles {
            let close = (candle.open + candle.high + candle.low + candle.close) / 4
            let open = (previousOpen + previousClose) / 2
            let high = max(candle.high, max(open, close))
            let low = min(candle.low, min(open, close))
            result.append(
                ChartCandle(
                    index: candle.index,
                    time: candle.time,
                    open: open,
                    high: high,
                    low: low,
                    close: close,
                    volume: candle.volume
                )
            )
            previousOpen = open
            previousClose = close
        }
        return result
    }

    private static func hash(_ text: String) -> UInt64 {
        var value: UInt64 = 14_695_981_039_346_656_037
        for byte in text.utf8 {
            value = (value ^ UInt64(byte)) &* 1_099_511_628_211
        }
        return value
    }

    private static func unit(_ seed: String) -> Double {
        Double(hash(seed) % 10_000) / 10_000
    }
}

// MARK: - Tipi di grafico

enum ChartStyleKind: String, CaseIterable, Identifiable, Hashable {
    case candles
    case bars
    case line
    case area
    case heikinAshi
    case baseline

    var id: String { rawValue }

    var title: String {
        switch self {
        case .candles: return "Candele"
        case .bars: return "Barre OHLC"
        case .line: return "Linea"
        case .area: return "Area"
        case .heikinAshi: return "Heikin-Ashi"
        case .baseline: return "Baseline"
        }
    }

    var icon: String {
        switch self {
        case .candles: return "chart.bar.fill"
        case .bars: return "chart.bar.doc.horizontal"
        case .line: return "chart.line.uptrend.xyaxis"
        case .area: return "chart.line.flattrend.xyaxis"
        case .heikinAshi: return "chart.xyaxis.line"
        case .baseline: return "chart.bar.xaxis"
        }
    }
}

// MARK: - Indicatori

struct ChartPlot {
    let name: String
    let values: [Double?]
    var style: ChartPlotStyle = .line
}

enum ChartPlotStyle {
    case line
    case histogram
    case dots
    case area
}

struct ChartIndicatorResult {
    let indicator: ChartIndicator
    let plots: [ChartPlot]
    var references: [Double] = []
    var fixedLow: Double? = nil
    var fixedHigh: Double? = nil
}

enum ChartIndicator: String, CaseIterable, Identifiable, Hashable {
    case sma20
    case ema50
    case ema200
    case vwap
    case bollinger
    case donchian
    case rsi
    case macd
    case stochastic
    case atr
    case obv
    case momentum
    case cci
    case williams
    case roc
    case volumeSma

    var id: String { rawValue }

    var isOverlay: Bool {
        switch self {
        case .sma20, .ema50, .ema200, .vwap, .bollinger, .donchian: return true
        default: return false
        }
    }

    var title: String {
        switch self {
        case .sma20: return "Media semplice 20"
        case .ema50: return "Media esponenziale 50"
        case .ema200: return "Media esponenziale 200"
        case .vwap: return "VWAP (prezzo medio ponderato)"
        case .bollinger: return "Bande di Bollinger 20 · 2"
        case .donchian: return "Canali di Donchian 20"
        case .rsi: return "RSI 14"
        case .macd: return "MACD 12 · 26 · 9"
        case .stochastic: return "Stocastico 14 · 3"
        case .atr: return "ATR 14"
        case .obv: return "On Balance Volume"
        case .momentum: return "Momentum 10"
        case .cci: return "CCI 20"
        case .williams: return "%R di Williams 14"
        case .roc: return "Rate of change 12"
        case .volumeSma: return "Volumi medi 20"
        }
    }

    var shortTitle: String {
        switch self {
        case .sma20: return "SMA 20"
        case .ema50: return "EMA 50"
        case .ema200: return "EMA 200"
        case .vwap: return "VWAP"
        case .bollinger: return "BOLL 20"
        case .donchian: return "DC 20"
        case .rsi: return "RSI 14"
        case .macd: return "MACD"
        case .stochastic: return "STOCH"
        case .atr: return "ATR 14"
        case .obv: return "OBV"
        case .momentum: return "MOM 10"
        case .cci: return "CCI 20"
        case .williams: return "%R 14"
        case .roc: return "ROC 12"
        case .volumeSma: return "VOL 20"
        }
    }

    var note: String {
        switch self {
        case .sma20: return "Tendenza di breve: prezzo sopra la media, compratori in controllo."
        case .ema50: return "Tendenza intermedia, reagisce più in fretta della semplice."
        case .ema200: return "Lo spartiacque tra mercato toro e orso."
        case .vwap: return "Prezzo medio ponderato per i volumi della sessione."
        case .bollinger: return "Volatilità: bande larghe, mercato agitato; strette, calma."
        case .donchian: return "Massimi e minimi degli ultimi 20 periodi, come un canale."
        case .rsi: return "Sopra 70 ipercomprato, sotto 30 ipervenduto."
        case .macd: return "Incrocio tra linea veloce e segnale: cambio di slancio."
        case .stochastic: return "Dove sta il prezzo dentro il range recente."
        case .atr: return "Quanto si muove in media: serve per stop e size."
        case .obv: return "Volume cumulato: conferma o smentisce il prezzo."
        case .momentum: return "Differenza di prezzo su 10 periodi."
        case .cci: return "Scostamento dalla media: oltre 100, trend acceso."
        case .williams: return "Ipercomprato sopra -20, ipervenduto sotto -80."
        case .roc: return "Variazione percentuale su 12 periodi."
        case .volumeSma: return "Volumi medi: un picco sopra la media conferma il movimento."
        }
    }

    func compute(_ candles: [ChartCandle]) -> ChartIndicatorResult {
        let closes = candles.map { $0.close }
        switch self {
        case .sma20:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "SMA 20", values: ChartMath.sma(closes, 20))])
        case .ema50:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "EMA 50", values: ChartMath.ema(closes, 50))])
        case .ema200:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "EMA 200", values: ChartMath.ema(closes, 200))])
        case .vwap:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "VWAP", values: ChartMath.vwap(candles))])
        case .bollinger:
            let middle = ChartMath.sma(closes, 20)
            let deviation = ChartMath.stdev(closes, 20)
            var upper = [Double?](repeating: nil, count: closes.count)
            var lower = [Double?](repeating: nil, count: closes.count)
            for index in closes.indices {
                if let m = middle[index], let d = deviation[index] {
                    upper[index] = m + d * 2
                    lower[index] = m - d * 2
                }
            }
            return ChartIndicatorResult(
                indicator: self,
                plots: [
                    ChartPlot(name: "Alta", values: upper),
                    ChartPlot(name: "Media", values: middle),
                    ChartPlot(name: "Bassa", values: lower),
                ]
            )
        case .donchian:
            let upper = ChartMath.highest(candles.map { $0.high }, 20)
            let lower = ChartMath.lowest(candles.map { $0.low }, 20)
            var middle = [Double?](repeating: nil, count: candles.count)
            for index in candles.indices {
                if let u = upper[index], let l = lower[index] { middle[index] = (u + l) / 2 }
            }
            return ChartIndicatorResult(
                indicator: self,
                plots: [
                    ChartPlot(name: "Alta 20", values: upper),
                    ChartPlot(name: "Bassa 20", values: lower),
                    ChartPlot(name: "Centro", values: middle),
                ]
            )
        case .rsi:
            return ChartIndicatorResult(
                indicator: self,
                plots: [ChartPlot(name: "RSI", values: ChartMath.rsi(closes, 14))],
                references: [30, 70],
                fixedLow: 0,
                fixedHigh: 100
            )
        case .macd:
            let result = ChartMath.macd(closes)
            return ChartIndicatorResult(
                indicator: self,
                plots: [
                    ChartPlot(name: "MACD", values: result.line),
                    ChartPlot(name: "Segnale", values: result.signal),
                    ChartPlot(name: "Istogramma", values: result.histogram, style: .histogram),
                ],
                references: [0]
            )
        case .stochastic:
            let result = ChartMath.stochastic(candles, period: 14, smoothing: 3)
            return ChartIndicatorResult(
                indicator: self,
                plots: [
                    ChartPlot(name: "%K", values: result.k),
                    ChartPlot(name: "%D", values: result.d),
                ],
                references: [20, 80],
                fixedLow: 0,
                fixedHigh: 100
            )
        case .atr:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "ATR", values: ChartMath.atr(candles, 14))])
        case .obv:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "OBV", values: ChartMath.obv(candles))])
        case .momentum:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "Momentum", values: ChartMath.momentum(closes, 10))], references: [0])
        case .cci:
            return ChartIndicatorResult(
                indicator: self,
                plots: [ChartPlot(name: "CCI", values: ChartMath.cci(candles, 20))],
                references: [-100, 100]
            )
        case .williams:
            return ChartIndicatorResult(
                indicator: self,
                plots: [ChartPlot(name: "%R", values: ChartMath.williams(candles, 14))],
                references: [-80, -20],
                fixedLow: -100,
                fixedHigh: 0
            )
        case .roc:
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "ROC", values: ChartMath.roc(closes, 12))], references: [0])
        case .volumeSma:
            let volumes = candles.map { $0.volume }
            return ChartIndicatorResult(indicator: self, plots: [ChartPlot(name: "Volumi medi", values: ChartMath.sma(volumes, 20))])
        }
    }
}

// MARK: - Matematica degli indicatori

enum ChartMath {
    static func sma(_ values: [Double], _ period: Int) -> [Double?] {
        guard period > 0, values.count >= period else { return values.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: values.count)
        var sum = 0.0
        for index in values.indices {
            sum += values[index]
            if index >= period { sum -= values[index - period] }
            if index >= period - 1 { output[index] = sum / Double(period) }
        }
        return output
    }

    static func ema(_ values: [Double], _ period: Int) -> [Double?] {
        guard period > 0, !values.isEmpty else { return values.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: values.count)
        let factor = 2.0 / (Double(period) + 1)
        var previous: Double?
        for index in values.indices {
            if let last = previous {
                let next = (values[index] - last) * factor + last
                output[index] = next
                previous = next
            } else if index == period - 1 {
                let seed = values[0...index].reduce(0, +) / Double(period)
                output[index] = seed
                previous = seed
            }
        }
        return output
    }

    static func stdev(_ values: [Double], _ period: Int) -> [Double?] {
        guard period > 0, values.count >= period else { return values.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: values.count)
        for index in (period - 1)..<values.count {
            let window = values[(index - period + 1)...index]
            let mean = window.reduce(0, +) / Double(period)
            let variance = window.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(period)
            output[index] = variance.squareRoot()
        }
        return output
    }

    static func highest(_ values: [Double], _ period: Int) -> [Double?] {
        guard period > 0, values.count >= period else { return values.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: values.count)
        for index in (period - 1)..<values.count {
            output[index] = values[(index - period + 1)...index].max()
        }
        return output
    }

    static func lowest(_ values: [Double], _ period: Int) -> [Double?] {
        guard period > 0, values.count >= period else { return values.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: values.count)
        for index in (period - 1)..<values.count {
            output[index] = values[(index - period + 1)...index].min()
        }
        return output
    }

    static func vwap(_ candles: [ChartCandle]) -> [Double?] {
        var output = [Double?](repeating: nil, count: candles.count)
        var runningValue = 0.0
        var runningVolume = 0.0
        for index in candles.indices {
            runningValue += candles[index].typical * candles[index].volume
            runningVolume += candles[index].volume
            if runningVolume > 0 { output[index] = runningValue / runningVolume }
        }
        return output
    }

    static func rsi(_ closes: [Double], _ period: Int) -> [Double?] {
        guard period > 0, closes.count > period else { return closes.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: closes.count)
        var gain = 0.0
        var loss = 0.0
        for index in 1...period {
            let difference = closes[index] - closes[index - 1]
            if difference >= 0 { gain += difference } else { loss -= difference }
        }
        var averageGain = gain / Double(period)
        var averageLoss = loss / Double(period)
        output[period] = averageLoss == 0 ? 100 : 100 - 100 / (1 + averageGain / averageLoss)
        for index in (period + 1)..<closes.count {
            let difference = closes[index] - closes[index - 1]
            let up = difference > 0 ? difference : 0
            let down = difference < 0 ? -difference : 0
            averageGain = (averageGain * Double(period - 1) + up) / Double(period)
            averageLoss = (averageLoss * Double(period - 1) + down) / Double(period)
            output[index] = averageLoss == 0 ? 100 : 100 - 100 / (1 + averageGain / averageLoss)
        }
        return output
    }

    static func atr(_ candles: [ChartCandle], _ period: Int) -> [Double?] {
        guard !candles.isEmpty else { return [] }
        var ranges: [Double] = []
        for index in candles.indices {
            let previousClose = index > 0 ? candles[index - 1].close : candles[index].close
            let range = max(
                candles[index].high - candles[index].low,
                max(abs(candles[index].high - previousClose), abs(candles[index].low - previousClose))
            )
            ranges.append(range)
        }
        return sma(ranges, period)
    }

    static func macd(_ closes: [Double], fast: Int = 12, slow: Int = 26, signal: Int = 9) -> (line: [Double?], signal: [Double?], histogram: [Double?]) {
        let fastAverage = ema(closes, fast)
        let slowAverage = ema(closes, slow)
        var line = [Double?](repeating: nil, count: closes.count)
        for index in closes.indices {
            if let f = fastAverage[index], let s = slowAverage[index] { line[index] = f - s }
        }
        var compact: [Double] = []
        var positions: [Int] = []
        for index in line.indices {
            if let value = line[index] {
                compact.append(value)
                positions.append(index)
            }
        }
        let signalCompact = ema(compact, signal)
        var signalLine = [Double?](repeating: nil, count: closes.count)
        for (offset, original) in positions.enumerated() {
            signalLine[original] = signalCompact[offset]
        }
        var histogram = [Double?](repeating: nil, count: closes.count)
        for index in closes.indices {
            if let l = line[index], let s = signalLine[index] { histogram[index] = l - s }
        }
        return (line, signalLine, histogram)
    }

    static func stochastic(_ candles: [ChartCandle], period: Int, smoothing: Int) -> (k: [Double?], d: [Double?]) {
        let highs = highest(candles.map { $0.high }, period)
        let lows = lowest(candles.map { $0.low }, period)
        var raw = [Double?](repeating: nil, count: candles.count)
        for index in candles.indices {
            if let h = highs[index], let l = lows[index], h > l {
                raw[index] = (candles[index].close - l) / (h - l) * 100
            }
        }
        var compact: [Double] = []
        var positions: [Int] = []
        for index in raw.indices {
            if let value = raw[index] {
                compact.append(value)
                positions.append(index)
            }
        }
        let smoothed = sma(compact, smoothing)
        var percentageD = [Double?](repeating: nil, count: candles.count)
        for (offset, original) in positions.enumerated() {
            percentageD[original] = smoothed[offset]
        }
        return (raw, percentageD)
    }

    static func obv(_ candles: [ChartCandle]) -> [Double?] {
        var output = [Double?](repeating: nil, count: candles.count)
        var running = 0.0
        for index in candles.indices {
            if index > 0 {
                let previous = candles[index - 1].close
                if candles[index].close > previous { running += candles[index].volume }
                else if candles[index].close < previous { running -= candles[index].volume }
            }
            output[index] = running
        }
        return output
    }

    static func momentum(_ closes: [Double], _ period: Int) -> [Double?] {
        guard period > 0, closes.count > period else { return closes.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: closes.count)
        for index in period..<closes.count {
            output[index] = closes[index] - closes[index - period]
        }
        return output
    }

    static func roc(_ closes: [Double], _ period: Int) -> [Double?] {
        guard period > 0, closes.count > period else { return closes.map { _ -> Double? in nil } }
        var output = [Double?](repeating: nil, count: closes.count)
        for index in period..<closes.count {
            let base = closes[index - period]
            if base != 0 { output[index] = (closes[index] / base - 1) * 100 }
        }
        return output
    }

    static func cci(_ candles: [ChartCandle], _ period: Int) -> [Double?] {
        guard period > 0, candles.count >= period else { return candles.map { _ -> Double? in nil } }
        let typical = candles.map { $0.typical }
        let average = sma(typical, period)
        var output = [Double?](repeating: nil, count: candles.count)
        for index in (period - 1)..<candles.count {
            guard let mean = average[index] else { continue }
            let window = typical[(index - period + 1)...index]
            let deviation = window.reduce(0) { $0 + abs($1 - mean) } / Double(period)
            if deviation > 0 { output[index] = (typical[index] - mean) / (0.015 * deviation) }
        }
        return output
    }

    static func williams(_ candles: [ChartCandle], _ period: Int) -> [Double?] {
        let highs = highest(candles.map { $0.high }, period)
        let lows = lowest(candles.map { $0.low }, period)
        var output = [Double?](repeating: nil, count: candles.count)
        for index in candles.indices {
            if let h = highs[index], let l = lows[index], h > l {
                output[index] = -100 * (h - candles[index].close) / (h - l)
            }
        }
        return output
    }
}
