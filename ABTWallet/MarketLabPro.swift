import Foundation
import SwiftUI

// MARK: - Gruppo 5: derivati e leva

enum TradeLabDerivatives {
    static let blackScholes = TradeLabSpec(
        key: "blackScholes",
        title: "Black-Scholes",
        subtitle: "Prezzo teorico di call e put europee.",
        note: "Il modello assume volatilità costante e rendimenti log-normali: serve come riferimento, non come previsione.",
        fields: [
            tradeField("Prezzo sottostante", 235),
            tradeField("Strike", 240),
            tradeField("Tempo (anni)", 0.25, "0,25"),
            tradeField("Tasso risk-free %", 4),
            tradeField("Volatilità %", 28),
        ],
        compute: { v in
            let s = max(0.0001, v[0]), k = max(0.0001, v[1]), t = max(0.0001, v[2])
            let r = v[3] / 100, vol = max(0.0001, v[4] / 100)
            let root = t.squareRoot()
            let d1 = (log(s / k) + (r + vol * vol / 2) * t) / (vol * root)
            let d2 = d1 - vol * root
            let call = s * tradeNormalCDF(d1) - k * exp(-r * t) * tradeNormalCDF(d2)
            let put = call - s + k * exp(-r * t)
            return [
                tradeOut("Call", tradeNum(call, 3)),
                tradeOut("Put", tradeNum(put, 3)),
                tradeOut("Valore intrinseco call", tradeNum(max(0, s - k), 3)),
                tradeOut("Valore temporale", tradeNum(max(0, call - max(0, s - k)), 3)),
            ]
        }
    )

    static let optionPayoff = TradeLabSpec(
        key: "optionPayoff",
        title: "Payoff a scadenza",
        subtitle: "Quanto resta in tasca alla scadenza.",
        note: "Il premio pagato va sempre sottratto: un'opzione può finire in the money e comunque in perdita.",
        fields: [
            tradeField("Strike", 240),
            tradeField("Premio pagato", 6.2),
            tradeField("Prezzo finale", 258),
            tradeField("Contratti", 2),
            tradeField("Moltiplicatore", 100),
        ],
        compute: { v in
            let strike = v[0], premium = v[1], final = v[2], contracts = v[3], multiplier = max(1, v[4])
            let call = (max(0, final - strike) - premium) * contracts * multiplier
            let put = (max(0, strike - final) - premium) * contracts * multiplier
            return [
                tradeOut("P&L call", tradeNum(call), tint: tradeColor(call)),
                tradeOut("P&L put", tradeNum(put), tint: tradeColor(put)),
                tradeOut("Break-even call", tradeNum(strike + premium)),
                tradeOut("Break-even put", tradeNum(max(0, strike - premium))),
            ]
        }
    )

    static let optionGreeks = TradeLabSpec(
        key: "optionGreeks",
        title: "Delta e gamma",
        subtitle: "Sensibilità del premio al sottostante.",
        note: "Il delta di una call va da 0 a 1: a 0,5 l'opzione si muove di mezzo punto per ogni punto del sottostante.",
        fields: [
            tradeField("Prezzo sottostante", 235),
            tradeField("Strike", 240),
            tradeField("Tempo (anni)", 0.25, "0,25"),
            tradeField("Volatilità %", 28),
        ],
        compute: { v in
            let s = max(0.0001, v[0]), k = max(0.0001, v[1]), t = max(0.0001, v[2]), vol = max(0.0001, v[3] / 100)
            let root = t.squareRoot()
            let d1 = (log(s / k) + (vol * vol / 2) * t) / (vol * root)
            let d2 = d1 - vol * root
            let deltaCall = tradeNormalCDF(d1)
            let deltaPut = deltaCall - 1
            let gamma = exp(-d1 * d1 / 2) / (s * vol * root * (2 * Double.pi).squareRoot())
            return [
                tradeOut("Delta call", tradeNum(deltaCall, 3)),
                tradeOut("Delta put", tradeNum(deltaPut, 3)),
                tradeOut("Gamma", tradeNum(gamma, 4)),
                tradeOut("Probabilità ITM call", tradePct(tradeNormalCDF(d2) * 100, 1, signed: false)),
            ]
        }
    )

    static let leverageRisk = TradeLabSpec(
        key: "leverageRisk",
        title: "Rischio con leva",
        subtitle: "Cosa succede al conto con un movimento avverso.",
        note: "Con leva alta il movimento che azzera il conto è vicino: è il motivo per cui la size conta più della direzione.",
        fields: [
            tradeField("Capitale", 10_000),
            tradeField("Leva", 10),
            tradeField("Movimento avverso %", 4),
        ],
        compute: { v in
            let capital = v[0], leverage = max(1, v[1]), move = v[2] / 100
            let notional = capital * leverage
            let loss = notional * move
            let remaining = capital - loss
            let wipe = 100 / leverage
            return [
                tradeOut("Nozionale", tradeMoney(notional)),
                tradeOut("Perdita", tradeMoney(loss), tint: Palette.negative),
                tradeOut("Capitale residuo", tradeMoney(remaining), tint: tradeColor(remaining)),
                tradeOut("Movimento che azzera", tradePct(wipe, 2, signed: false)),
            ]
        }
    )

    static let futuresPnl = TradeLabSpec(
        key: "futuresPnl",
        title: "P&L di un future",
        subtitle: "Punti, moltiplicatore e contratti.",
        note: "Sui future il P&L è lineare: ogni punto vale esattamente il moltiplicatore, senza interessi composti.",
        fields: [
            tradeField("Prezzo di entrata", 6100),
            tradeField("Prezzo di uscita", 6142),
            tradeField("Moltiplicatore", 50),
            tradeField("Contratti", 2),
            tradeField("Margine versato", 30_000),
        ],
        compute: { v in
            let entry = v[0], exit = v[1], multiplier = v[2], contracts = v[3], margin = max(1, v[4])
            let points = exit - entry
            let pnl = points * multiplier * contracts
            return [
                tradeOut("Punti guadagnati", tradeNum(points, 2), tint: tradeColor(points)),
                tradeOut("P&L", tradeMoney(pnl, "USD"), tint: tradeColor(pnl)),
                tradeOut("Rendimento sul margine", tradePct(tradeSafe(pnl, margin) * 100), tint: tradeColor(pnl)),
                tradeOut("Valore di 1 punto", tradeMoney(multiplier * contracts, "USD")),
            ]
        }
    )

    static let stopDistance = TradeLabSpec(
        key: "stopDistance",
        title: "Distanza dello stop",
        subtitle: "Dove metterlo per rischiare una cifra fissa.",
        note: "Lo stop si calcola dal rischio, non dal grafico: se il prezzo richiesto è troppo vicino, si riduce la size.",
        fields: [
            tradeField("Capitale", 25_000),
            tradeField("Rischio %", 1),
            tradeField("Quantità", 100),
            tradeField("Prezzo di ingresso", 235),
        ],
        compute: { v in
            let capital = v[0], riskPercent = v[1] / 100, quantity = max(0.0001, v[2]), entry = v[3]
            let riskMoney = capital * riskPercent
            let perShare = tradeSafe(riskMoney, quantity)
            let stop = max(0, entry - perShare)
            return [
                tradeOut("Rischio massimo", tradeMoney(riskMoney)),
                tradeOut("Rischio per unità", tradeNum(perShare, 2)),
                tradeOut("Stop", tradeNum(stop, 2)),
                tradeOut("Distanza %", tradePct(tradeSafe(entry - stop, max(0.0001, entry)) * 100, 2, signed: false)),
            ]
        }
    )

    static let riskReward = TradeLabSpec(
        key: "riskReward",
        title: "Rischio / rendimento",
        subtitle: "Il rapporto e la probabilità minima per stare in pari.",
        note: "Con un rapporto 1:3 basta vincere una volta su quattro: il rapporto conta più della precisione.",
        fields: [
            tradeField("Prezzo di ingresso", 235),
            tradeField("Stop", 228),
            tradeField("Target", 252),
        ],
        compute: { v in
            let entry = v[0], stop = v[1], target = v[2]
            let risk = abs(entry - stop), reward = abs(target - entry)
            let ratio = tradeSafe(reward, max(0.0001, risk))
            let breakEven = tradeSafe(1, 1 + ratio) * 100
            return [
                tradeOut("Rischio per unità", tradeNum(risk, 2)),
                tradeOut("Rendimento per unità", tradeNum(reward, 2)),
                tradeOut("Rapporto", "1 : " + tradeNum(ratio, 2)),
                tradeOut("Win rate di pareggio", tradePct(breakEven, 1, signed: false)),
            ]
        }
    )

    static let kelly = TradeLabSpec(
        key: "kelly",
        title: "Kelly criterion",
        subtitle: "Quanto del capitale rischiare per trade.",
        note: "Il Kelly pieno è aggressivo: la metà del Kelly riduce la volatilità senza rinunciare a quasi tutto il rendimento.",
        fields: [
            tradeField("Probabilità di vittoria %", 55),
            tradeField("Vincita media", 1.8),
            tradeField("Perdita media", 1),
        ],
        compute: { v in
            let win = min(100, max(0, v[0])) / 100
            let averageWin = max(0.0001, v[1]), averageLoss = max(0.0001, v[2])
            let payoff = averageWin / averageLoss
            let kelly = win - tradeSafe(1 - win, payoff)
            return [
                tradeOut("Payoff", tradeNum(payoff, 2)),
                tradeOut("Kelly", tradePct(kelly * 100, 1, signed: false), tint: kelly > 0 ? Palette.positive : Palette.negative),
                tradeOut("Mezzo Kelly", tradePct(kelly * 50, 1, signed: false)),
                tradeOut("Rischio suggerito su 10.000", tradeMoney(max(0, kelly) * 10_000 * 0.5)),
            ]
        }
    )

    static let expectancy = TradeLabSpec(
        key: "expectancy",
        title: "Expectancy per trade",
        subtitle: "Quanto rende in media ogni operazione.",
        note: "L'expectancy è la bussola: se è negativa, nessuna size o leva la rende positiva.",
        fields: [
            tradeField("Probabilità di vittoria %", 48),
            tradeField("Vincita media", 320),
            tradeField("Perdita media", 210),
            tradeField("Operazioni", 100),
        ],
        compute: { v in
            let win = min(100, max(0, v[0])) / 100
            let averageWin = v[1], averageLoss = v[2], trades = v[3]
            let expectancyValue = win * averageWin - (1 - win) * averageLoss
            let profitFactor = tradeSafe(win * averageWin, max(0.0001, (1 - win) * averageLoss))
            return [
                tradeOut("Expectancy", tradeMoney(expectancyValue), tint: tradeColor(expectancyValue)),
                tradeOut("Profit factor", tradeNum(profitFactor, 2), tint: profitFactor >= 1 ? Palette.positive : Palette.negative),
                tradeOut("Su \(tradeNum(trades, 0)) operazioni", tradeMoney(expectancyValue * trades), tint: tradeColor(expectancyValue)),
                tradeOut("Rischio medio", tradeMoney(averageLoss)),
            ]
        }
    )

    static let optionChain = TradeLabSpec(
        key: "optionChain",
        title: "Catena opzioni",
        subtitle: "Strike attorno allo spot con premi teorici.",
        note: "I premi sono calcolati con Black-Scholes a 30 giorni e volatilità 20%: una catena didattica, non una quotazione.",
        rowsTitle: "S&P 500 · scadenza 30 giorni",
        rows: { _ in
            let spot = TradeUniverse.instrument("SPX")?.price() ?? 6100
            let r = 0.04, vol = 0.20, t = 30.0 / 365
            let strikeStep = 50.0
            let center = (spot / strikeStep).rounded()
            return (-3...3).map { offset in
                let strike = (center + Double(offset)) * strikeStep
                let d1 = (log(spot / strike) + (r + vol * vol / 2) * t) / (vol * t.squareRoot())
                let d2 = d1 - vol * t.squareRoot()
                let call = spot * tradeNormalCDF(d1) - strike * exp(-r * t) * tradeNormalCDF(d2)
                let put = call - spot + strike * exp(-r * t)
                return TradeLabRow(
                    left: "Strike " + TradeFmt.num(strike, 0),
                    middle: "C " + TradeFmt.num(max(0, call), 1),
                    right: "P " + TradeFmt.num(max(0, put), 1),
                    tint: strike >= spot ? Palette.positive : Palette.negative
                )
            }
        }
    )
}

// MARK: - Gruppo 6: obbligazioni e tassi

enum TradeLabBonds {
    static let bondPrice = TradeLabSpec(
        key: "bondPrice",
        title: "Prezzo di un'obbligazione",
        subtitle: "Valore attuale di cedole e rimborso.",
        note: "Quando il rendimento sale, il prezzo scende: la relazione è inversa e tanto più forte quanto è lunga la durata.",
        fields: [
            tradeField("Valore nominale", 100),
            tradeField("Cedola annua %", 4),
            tradeField("Anni", 10),
            tradeField("Rendimento richiesto %", 5),
        ],
        compute: { v in
            let face = v[0], coupon = v[1] / 100, years = max(1, min(60, v[2])), y = v[3] / 100
            var price = 0.0
            for year in 1...Int(years) {
                price += face * coupon / pow(1 + y, Double(year))
            }
            price += face / pow(1 + y, years)
            return [
                tradeOut("Prezzo", tradeNum(price, 2), tint: price >= face ? Palette.positive : Palette.negative),
                tradeOut("Cedola annua", tradeNum(face * coupon, 2)),
                tradeOut("Differenza dal nominale", tradePct(tradeSafe(price - face, face) * 100)),
                tradeOut("Rendimento corrente", tradePct(tradeSafe(face * coupon, max(0.0001, price)) * 100, 2, signed: false)),
            ]
        }
    )

    static let bondYtm = TradeLabSpec(
        key: "bondYtm",
        title: "Rendimento effettivo",
        subtitle: "Il tasso che eguaglia prezzo e flussi.",
        note: "Il YTM è calcolato per bisezione: è il tasso che, scontando cedole e rimborso, restituisce esattamente il prezzo pagato.",
        fields: [
            tradeField("Prezzo pagato", 95),
            tradeField("Cedola annua %", 4),
            tradeField("Anni", 10),
            tradeField("Valore nominale", 100),
        ],
        compute: { v in
            let price = max(0.0001, v[0]), coupon = v[1] / 100, years = max(1, min(60, v[2])), face = v[3]
            func value(_ y: Double) -> Double {
                var total = 0.0
                for year in 1...Int(years) { total += face * coupon / pow(1 + y, Double(year)) }
                return total + face / pow(1 + y, years)
            }
            var low = 0.0001, high = 1.0
            for _ in 0..<80 {
                let mid = (low + high) / 2
                if value(mid) > price { low = mid } else { high = mid }
            }
            let ytm = (low + high) / 2
            return [
                tradeOut("YTM", tradePct(ytm * 100, 2, signed: false)),
                tradeOut("Cedola corrente", tradePct(tradeSafe(coupon, tradeSafe(price, face)) * 100, 2, signed: false)),
                tradeOut("Prezzo al rendimento", tradeNum(value(ytm), 2)),
                tradeOut("Scarto dal nominale", tradePct(tradeSafe(price - face, face) * 100)),
            ]
        }
    )

    static let duration = TradeLabSpec(
        key: "duration",
        title: "Duration",
        subtitle: "Sensibilità del prezzo ai tassi.",
        note: "Una duration modificata di 8 significa che un +1% di rendimento fa scendere il prezzo di circa l'8%.",
        fields: [
            tradeField("Cedola annua %", 4),
            tradeField("Anni", 10),
            tradeField("Rendimento %", 5),
        ],
        compute: { v in
            let coupon = v[0] / 100, years = max(1, min(60, v[1])), y = v[2] / 100
            var weighted = 0.0, price = 0.0
            for year in 1...Int(years) {
                let flow = 100 * coupon + (year == Int(years) ? 100 : 0)
                let pv = flow / pow(1 + y, Double(year))
                price += pv
                weighted += pv * Double(year)
            }
            let macaulay = tradeSafe(weighted, price)
            let modified = tradeSafe(macaulay, 1 + y)
            return [
                tradeOut("Macaulay", tradeNum(macaulay, 2) + " anni"),
                tradeOut("Modificata", tradeNum(modified, 2)),
                tradeOut("Prezzo", tradeNum(price, 2)),
                tradeOut("Effetto +1% tassi", tradePct(-modified, 2)),
            ]
        }
    )

    static let convexity = TradeLabSpec(
        key: "convexity",
        title: "Convexity",
        subtitle: "La curvatura che protegge dai grandi movimenti.",
        note: "La convexity spiega perché la duration sottostima il guadagno quando i tassi scendono e sovrastima la perdita quando salgono.",
        fields: [
            tradeField("Cedola annua %", 4),
            tradeField("Anni", 10),
            tradeField("Rendimento %", 5),
        ],
        compute: { v in
            let coupon = v[0] / 100, years = max(1, min(60, v[1])), y = v[2] / 100
            var weighted = 0.0, price = 0.0
            for year in 1...Int(years) {
                let flow = 100 * coupon + (year == Int(years) ? 100 : 0)
                let pv = flow / pow(1 + y, Double(year))
                price += pv
                weighted += pv * Double(year) * Double(year + 1)
            }
            let convexityValue = tradeSafe(weighted, price * pow(1 + y, 2))
            return [
                tradeOut("Convexity", tradeNum(convexityValue, 2)),
                tradeOut("Prezzo", tradeNum(price, 2)),
                tradeOut("Effetto su +1%", tradePct(-convexityValue * 100 / price * 0.01 + 0, 2)),
                tradeOut("Effetto approssimato", tradeNum(convexityValue * 0.0001 * price, 4)),
            ]
        }
    )

    static let accruedInterest = TradeLabSpec(
        key: "accruedInterest",
        title: "Rateo cedolare",
        subtitle: "La cedola maturata ma non ancora pagata.",
        note: "Chi compra un'obbligazione paga anche il rateo maturato: il prezzo tel quel è prezzo secco più rateo.",
        fields: [
            tradeField("Cedola annua %", 4),
            tradeField("Giorni dall'ultima cedola", 120),
            tradeField("Giorni del periodo", 365),
            tradeField("Nominale", 10_000),
        ],
        compute: { v in
            let coupon = v[0] / 100, days = v[1], period = max(1, v[2]), face = v[3]
            let accrued = face * coupon * days / period
            return [
                tradeOut("Rateo", tradeNum(accrued, 2)),
                tradeOut("Quota di cedola maturata", tradePct(tradeSafe(days, period) * 100, 1, signed: false)),
                tradeOut("Cedola annua", tradeNum(face * coupon, 2)),
                tradeOut("Rateo per 100 di nominale", tradeNum(accrued / max(0.0001, face) * 100, 3)),
            ]
        }
    )

    static let creditSpread = TradeLabSpec(
        key: "creditSpread",
        title: "Spread di credito",
        subtitle: "Quanto rende in più il rischio emittente.",
        note: "Lo spread è il prezzo del rischio di default: se si allarga mentre i tassi sono fermi, il mercato teme l'emittente.",
        fields: [
            tradeField("Rendimento corporate %", 6.4),
            tradeField("Rendimento treasury %", 4.2),
        ],
        compute: { v in
            let corporate = v[0], treasury = v[1]
            let spread = (corporate - treasury) * 100
            return [
                tradeOut("Spread", tradeNum(spread, 0) + " bp", tint: tradeColor(spread)),
                tradeOut("Rapporto", tradeNum(tradeSafe(corporate, max(0.0001, treasury)), 2) + "×"),
                tradeOut("Extra su 100.000", tradeMoney((corporate - treasury) / 100 * 100_000)),
            ]
        }
    )

    static let realYield = TradeLabSpec(
        key: "realYield",
        title: "Rendimento reale",
        subtitle: "Quanto resta dopo l'inflazione.",
        note: "Un rendimento nominale del 4% con inflazione al 5% è una perdita reale dell'1%: il conto si fa sempre al netto.",
        fields: [
            tradeField("Rendimento nominale %", 4),
            tradeField("Inflazione %", 3),
        ],
        compute: { v in
            let nominal = v[0] / 100, inflation = v[1] / 100
            let real = tradeSafe(1 + nominal, 1 + inflation) - 1
            return [
                tradeOut("Rendimento reale", tradePct(real * 100), tint: tradeColor(real)),
                tradeOut("Approssimazione", tradePct((nominal - inflation) * 100), tint: tradeColor(nominal - inflation)),
                tradeOut("Potere d'acquisto su 100.000", tradeMoney(100_000 * (1 + real))),
            ]
        }
    )

    static let fisher = TradeLabSpec(
        key: "fisher",
        title: "Equazione di Fisher",
        subtitle: "Nominale, inflazione e tasso reale.",
        note: "Fisher mostra perché con inflazione alta servono rendimenti nominali molto più alti per non perdere potere d'acquisto.",
        fields: [
            tradeField("Tasso nominale %", 5),
            tradeField("Inflazione attesa %", 2.5),
        ],
        compute: { v in
            let nominal = v[0] / 100, inflation = v[1] / 100
            let exact = tradeSafe(1 + nominal, 1 + inflation) - 1
            return [
                tradeOut("Tasso reale esatto", tradePct(exact * 100), tint: tradeColor(exact)),
                tradeOut("Approssimazione di Fisher", tradePct((nominal - inflation) * 100)),
                tradeOut("Errore dell'approssimazione", tradeNum((exact - (nominal - inflation)) * 100, 3) + " pp"),
            ]
        }
    )

    static let yieldCurve = TradeLabSpec(
        key: "yieldCurve",
        title: "Curva dei rendimenti",
        subtitle: "Pendenza e inversione tra le scadenze.",
        note: "Una curva invertita (breve sopra lungo) ha anticipato quasi tutte le recessioni americane del dopoguerra.",
        fields: [
            tradeField("2 anni %", 3.9),
            tradeField("5 anni %", 4.0),
            tradeField("10 anni %", 4.2),
            tradeField("30 anni %", 4.5),
        ],
        compute: { v in
            let two = v[0], five = v[1], ten = v[2], thirty = v[3]
            let slope = ten - two
            let longSlope = thirty - ten
            return [
                tradeOut("Pendenza 10–2", tradeNum(slope * 100, 0) + " bp", tint: tradeColor(slope)),
                tradeOut("Pendenza 30–10", tradeNum(longSlope * 100, 0) + " bp", tint: tradeColor(longSlope)),
                tradeOut("Forma", slope < 0 ? "Invertita" : (slope < 0.3 ? "Piatta" : "Ripida"), tint: slope < 0 ? Palette.negative : Palette.positive),
                tradeOut("Media", tradePct((two + five + ten + thirty) / 4, 2, signed: false)),
            ]
        }
    )

    static let bondLadder = TradeLabSpec(
        key: "bondLadder",
        title: "Scala di obbligazioni",
        subtitle: "Reddito distribuito lungo le scadenze.",
        note: "La scala riduce il rischio di reinvestire tutto allo stesso tasso: ogni anno una fetta arriva a scadenza.",
        fields: [
            tradeField("Capitale", 100_000),
            tradeField("Anni della scala", 5),
            tradeField("Rendimento medio %", 4.2),
        ],
        compute: { v in
            let capital = v[0], years = max(1, min(30, v[1])), rate = v[2] / 100
            let perYear = capital / years
            return [
                tradeOut("Tranche annuale", tradeMoney(perYear)),
                tradeOut("Reddito annuo", tradeMoney(capital * rate)),
                tradeOut("Reddito mensile", tradeMoney(capital * rate / 12)),
                tradeOut("Capitale a scadenza", tradeMoney(capital)),
            ]
        }
    )
}

// MARK: - Gruppo 7: desk operativo

enum TradeLabOps {
    static let orderTicket = TradeLabSpec(
        key: "orderTicket",
        title: "Ticket d'ordine",
        subtitle: "Controvalore, commissioni e totale.",
        note: "Il totale da avere sul conto è controvalore più commissioni: dimenticarlo è il modo più comune per vedersi rifiutare un ordine.",
        fields: [
            tradeField("Quantità", 100),
            tradeField("Prezzo", 235),
            tradeField("Moltiplicatore", 1),
            tradeField("Commissione %", 0.05),
        ],
        compute: { v in
            let quantity = v[0], price = v[1], multiplier = max(0.0001, v[2]), feePercent = v[3] / 100
            let notional = quantity * price * multiplier
            let fee = max(1, notional * feePercent)
            return [
                tradeOut("Controvalore", tradeMoney(notional)),
                tradeOut("Commissione", tradeMoney(fee)),
                tradeOut("Totale da impegnare", tradeMoney(notional + fee)),
                tradeOut("Incidenza commissione", tradePct(tradeSafe(fee, notional) * 100, 3, signed: false)),
            ]
        }
    )

    static let averageDown = TradeLabSpec(
        key: "averageDown",
        title: "Prezzo medio",
        subtitle: "Come cambia mediando un acquisto.",
        note: "Mediare al ribasso riduce il prezzo medio ma aumenta l'esposizione: è una scelta di size, non di prezzo.",
        fields: [
            tradeField("Quantità posseduta", 100),
            tradeField("Prezzo medio attuale", 250),
            tradeField("Nuova quantità", 50),
            tradeField("Prezzo del nuovo acquisto", 200),
        ],
        compute: { v in
            let first = max(0, v[0]), firstPrice = v[1], second = max(0, v[2]), secondPrice = v[3]
            let totalQuantity = first + second
            let average = tradeSafe(first * firstPrice + second * secondPrice, max(0.0001, totalQuantity))
            return [
                tradeOut("Quantità totale", tradeNum(totalQuantity, 2)),
                tradeOut("Nuovo prezzo medio", tradeNum(average, 2)),
                tradeOut("Variazione del medio", tradePct(tradeSafe(average - firstPrice, max(0.0001, firstPrice)) * 100)),
                tradeOut("Capitale investito", tradeMoney(totalQuantity * average)),
            ]
        }
    )

    static let scaleOut = TradeLabSpec(
        key: "scaleOut",
        title: "Uscita parziale",
        subtitle: "Quanto realizzi vendendo una parte.",
        note: "Vendere a tranche blocca il risultato: la parte venduta non partecipa più al rialzo, ma nemmeno al ribasso.",
        fields: [
            tradeField("Quantità", 200),
            tradeField("Prezzo di ingresso", 100),
            tradeField("Prezzo di uscita", 132),
            tradeField("Quota venduta %", 40),
        ],
        compute: { v in
            let quantity = v[0], entry = v[1], exit = v[2], portion = min(100, max(0, v[3])) / 100
            let sold = quantity * portion
            let realized = (exit - entry) * sold
            let remaining = quantity - sold
            return [
                tradeOut("Quantità venduta", tradeNum(sold, 2)),
                tradeOut("Realizzato", tradeMoney(realized), tint: tradeColor(realized)),
                tradeOut("Quantità residua", tradeNum(remaining, 2)),
                tradeOut("P&L potenziale residuo", tradeMoney((exit - entry) * remaining), tint: tradeColor(exit - entry)),
            ]
        }
    )

    static let trailingStop = TradeLabSpec(
        key: "trailingStop",
        title: "Stop trailing",
        subtitle: "Proteggi il profitto senza chiudere troppo presto.",
        note: "Lo stop trailing sale con il prezzo ma non scende: è il modo più semplice per lasciar correre un trend.",
        fields: [
            tradeField("Massimo raggiunto", 258),
            tradeField("Distanza %", 8),
            tradeField("Prezzo attuale", 250),
        ],
        compute: { v in
            let high = v[0], distance = max(0, v[1]) / 100, current = v[2]
            let stop = high * (1 - distance)
            return [
                tradeOut("Stop", tradeNum(stop, 2)),
                tradeOut("Distanza dal prezzo", tradePct(tradeSafe(current - stop, max(0.0001, current)) * 100)),
                tradeOut("Profitto protetto", tradePct(distance * 100, 1, signed: false)),
                tradeOut("Rischio residuo", tradePct(-distance * 100, 1)),
            ]
        }
    )

    static let dailyLossLimit = TradeLabSpec(
        key: "dailyLossLimit",
        title: "Limite di perdita giornaliero",
        subtitle: "Quando fermarsi, deciso prima di aprire.",
        note: "Il limite serve a impedire che una giornata storta diventi un mese storto: si decide a mente fredda.",
        fields: [
            tradeField("Capitale", 50_000),
            tradeField("Limite perdita %", 2),
            tradeField("Perdita già subita", 400),
        ],
        compute: { v in
            let capital = v[0], limitPercent = v[1] / 100, already = v[2]
            let limit = capital * limitPercent
            let remaining = max(0, limit - already)
            return [
                tradeOut("Limite in denaro", tradeMoney(limit)),
                tradeOut("Già perso", tradeMoney(already), tint: Palette.negative),
                tradeOut("Margine residuo", tradeMoney(remaining), tint: remaining > 0 ? Palette.positive : Palette.negative),
                tradeOut("Stop trading", already >= limit ? "Sì" : "No", tint: already >= limit ? Palette.negative : Palette.positive),
            ]
        }
    )

    static let tradeJournal = TradeLabSpec(
        key: "tradeJournal",
        title: "Diario di trading",
        subtitle: "Statistiche di un blocco di operazioni.",
        note: "Il diario trasforma l'esperienza in numeri: senza, ogni sensazione sembra un dato.",
        fields: [
            tradeField("Operazioni", 120),
            tradeField("Vincenti", 52),
            tradeField("Vincita media", 310),
            tradeField("Perdita media", 180),
        ],
        compute: { v in
            let trades = max(1, v[0]), wins = min(v[0], max(0, v[1]))
            let averageWin = v[2], averageLoss = v[3]
            let winRate = tradeSafe(wins, trades)
            let grossProfit = wins * averageWin
            let grossLoss = max(0.0001, (trades - wins) * averageLoss)
            let expectancyValue = winRate * averageWin - (1 - winRate) * averageLoss
            return [
                tradeOut("Win rate", tradePct(winRate * 100, 1, signed: false)),
                tradeOut("Profit factor", tradeNum(grossProfit / grossLoss, 2), tint: grossProfit >= grossLoss ? Palette.positive : Palette.negative),
                tradeOut("Expectancy", tradeMoney(expectancyValue), tint: tradeColor(expectancyValue)),
                tradeOut("Risultato totale", tradeMoney(grossProfit - grossLoss), tint: tradeColor(grossProfit - grossLoss)),
            ]
        }
    )

    static let commissionTiers = TradeLabSpec(
        key: "commissionTiers",
        title: "Commissioni a scaglioni",
        subtitle: "Come un broker calcola il costo su volumi.",
        note: "Gli scaglioni premiano i volumi: sotto la soglia conviene aggregare gli ordini, sopra conviene frazionarli.",
        fields: [
            tradeField("Controvalore", 80_000),
            tradeField("Soglia scaglione", 50_000),
            tradeField("Aliquota sotto soglia %", 0.10),
            tradeField("Aliquota sopra soglia %", 0.06),
        ],
        compute: { v in
            let notional = max(0, v[0]), threshold = max(0.0001, v[1])
            let lowRate = v[2] / 100, highRate = v[3] / 100
            let lowPart = min(notional, threshold)
            let highPart = max(0, notional - threshold)
            let fee = lowPart * lowRate + highPart * highRate
            return [
                tradeOut("Commissione", tradeMoney(fee)),
                tradeOut("Aliquota effettiva", tradePct(tradeSafe(fee, notional) * 100, 3, signed: false)),
                tradeOut("Risparmio vs aliquota alta", tradeMoney(notional * lowRate - fee)),
                tradeOut("Netto", tradeMoney(notional - fee)),
            ]
        }
    )

    static let slippageCost = TradeLabSpec(
        key: "slippageCost",
        title: "Costo dello slippage",
        subtitle: "Quanto costa entrare peggio del previsto.",
        note: "Lo slippage non si vede nel prezzo medio: si vede nel P&L, ed è più alto quando la liquidità è bassa.",
        fields: [
            tradeField("Quantità", 500),
            tradeField("Prezzo teorico", 78),
            tradeField("Tick di slippage", 3),
            tradeField("Dimensione tick", 0.01),
        ],
        compute: { v in
            let quantity = v[0], price = v[1], ticks = v[2], tickSize = v[3]
            let slip = ticks * tickSize
            let cost = quantity * slip
            return [
                tradeOut("Slippage per unità", tradeNum(slip, 4)),
                tradeOut("Costo totale", tradeMoney(cost)),
                tradeOut("Prezzo eseguito", tradeNum(price + slip, 4)),
                tradeOut("In punti base", tradeNum(tradeSafe(slip, max(0.0001, price)) * 10_000, 1) + " bp"),
            ]
        }
    )

    static let marginUsage = TradeLabSpec(
        key: "marginUsage",
        title: "Utilizzo del margine",
        subtitle: "Quanto del conto è già impegnato.",
        note: "Sopra il 50% di utilizzo basta un movimento normale per ricevere un margin call: meglio restare larghi.",
        fields: [
            tradeField("Patrimonio", 50_000),
            tradeField("Margine usato", 18_000),
        ],
        compute: { v in
            let equity = max(0.0001, v[0]), used = max(0, v[1])
            let usage = tradeSafe(used, equity) * 100
            return [
                tradeOut("Utilizzo", tradePct(usage, 1, signed: false), tint: usage > 50 ? Palette.negative : Palette.positive),
                tradeOut("Margine libero", tradeMoney(max(0, equity - used))),
                tradeOut("Leva effettiva", tradeNum(tradeSafe(equity, max(0.0001, equity - used)), 2) + "×"),
                tradeOut("Stato", usage > 80 ? "Critico" : (usage > 50 ? "Alto" : "Sano"), tint: usage > 50 ? Palette.negative : Palette.positive),
            ]
        }
    )

    static let orderBookDepth = TradeLabSpec(
        key: "orderBookDepth",
        title: "Profondità del book",
        subtitle: "Squilibrio tra denaro e lettera.",
        note: "Uno squilibrio forte indica pressione, non direzione: può essere assorbito in un secondo.",
        fields: [
            tradeField("Quantità in denaro", 12_000),
            tradeField("Quantità in lettera", 8_000),
        ],
        compute: { v in
            let bid = max(0, v[0]), ask = max(0, v[1])
            let total = max(0.0001, bid + ask)
            let imbalance = (bid - ask) / total * 100
            return [
                tradeOut("Squilibrio", tradePct(imbalance, 1), tint: tradeColor(imbalance)),
                tradeOut("Rapporto bid/ask", tradeNum(tradeSafe(bid, max(0.0001, ask)), 2) + "×"),
                tradeOut("Quota denaro", tradePct(bid / total * 100, 1, signed: false)),
                tradeOut("Pressione", imbalance > 10 ? "In acquisto" : (imbalance < -10 ? "In vendita" : "Equilibrata"), tint: tradeColor(imbalance)),
            ]
        }
    )
}

// MARK: - Gruppo 8: analisi di mercato

enum TradeLabIntel {
    static let volatilityAnnual = TradeLabSpec(
        key: "volatilityAnnual",
        title: "Volatilità annualizzata",
        subtitle: "Dal movimento giornaliero all'anno.",
        note: "La radice di 252 converte la volatilità giornaliera in annuale: è la convenzione delle 252 sedute di borsa.",
        fields: [
            tradeField("Volatilità giornaliera %", 1.4),
            tradeField("Sedute per anno", 252),
        ],
        compute: { v in
            let daily = v[0] / 100, sessions = max(1, v[1])
            let annual = daily * sessions.squareRoot()
            return [
                tradeOut("Volatilità annuale", tradePct(annual * 100, 2, signed: false)),
                tradeOut("Volatilità settimanale", tradePct(daily * 5.0.squareRoot() * 100, 2, signed: false)),
                tradeOut("Movimento a 1 giorno (1σ)", tradePct(daily * 100, 2, signed: false)),
                tradeOut("Movimento a 1 mese (1σ)", tradePct(daily * 21.0.squareRoot() * 100, 2, signed: false)),
            ]
        }
    )

    static let sharpe = TradeLabSpec(
        key: "sharpe",
        title: "Sharpe ratio",
        subtitle: "Rendimento per unità di rischio.",
        note: "Uno Sharpe sopra 1 è buono, sopra 2 è raro: misura la qualità del rendimento, non la sua quantità.",
        fields: [
            tradeField("Rendimento annuo %", 12),
            tradeField("Tasso risk-free %", 4),
            tradeField("Volatilità %", 15),
        ],
        compute: { v in
            let returnValue = v[0], riskFree = v[1], vol = max(0.0001, v[2])
            let sharpeValue = (returnValue - riskFree) / vol
            return [
                tradeOut("Sharpe", tradeNum(sharpeValue, 2), tint: sharpeValue >= 1 ? Palette.positive : Palette.negative),
                tradeOut("Excess return", tradePct(returnValue - riskFree)),
                tradeOut("Valutazione", sharpeValue > 2 ? "Eccellente" : (sharpeValue > 1 ? "Buono" : "Debole"), tint: sharpeValue > 1 ? Palette.positive : Palette.textSecondary),
                tradeOut("Perdita attesa 1σ", tradePct(riskFree - vol, 1)),
            ]
        }
    )

    static let maxDrawdown = TradeLabSpec(
        key: "maxDrawdown",
        title: "Max drawdown",
        subtitle: "La perdita peggiore dal picco.",
        note: "Il drawdown è il numero che fa abbandonare un piano: va conosciuto prima, non dopo.",
        fields: [
            tradeField("Picco del portafoglio", 120_000),
            tradeField("Minimo successivo", 84_000),
        ],
        compute: { v in
            let peak = max(0.0001, v[0]), trough = v[1]
            let drawdown = tradeSafe(trough - peak, peak) * 100
            let recovery = tradeSafe(peak, max(0.0001, trough)) - 1
            return [
                tradeOut("Drawdown", tradePct(drawdown, 2), tint: Palette.negative),
                tradeOut("Perdita in denaro", tradeMoney(peak - trough)),
                tradeOut("Recupero necessario", tradePct(recovery * 100), tint: Palette.positive),
                tradeOut("Valore attuale", tradeMoney(trough)),
            ]
        }
    )

    static let beta = TradeLabSpec(
        key: "beta",
        title: "Beta di un titolo",
        subtitle: "Quanto amplifica i movimenti del mercato.",
        note: "Beta 1,3 significa che un +1% del mercato si trasforma in +1,3% atteso: vale anche al ribasso.",
        fields: [
            tradeField("Correlazione con il mercato", 0.82, "0,82"),
            tradeField("Volatilità del titolo %", 28),
            tradeField("Volatilità del mercato %", 16),
        ],
        compute: { v in
            let correlation = min(1, max(-1, v[0]))
            let assetVol = v[1], marketVol = max(0.0001, v[2])
            let betaValue = correlation * tradeSafe(assetVol, marketVol)
            return [
                tradeOut("Beta", tradeNum(betaValue, 2), tint: betaValue > 1 ? Palette.negative : Palette.positive),
                tradeOut("Rischio sistematico", tradePct(betaValue * 100, 1, signed: false)),
                tradeOut("Alpha atteso su +5% mercato", tradePct(betaValue * 5)),
                tradeOut("Tipo", betaValue > 1.2 ? "Aggressivo" : (betaValue < 0.8 ? "Difensivo" : "Neutro"), tint: Palette.textSecondary),
            ]
        }
    )

    static let correlation = TradeLabSpec(
        key: "correlation",
        title: "Correlazione",
        subtitle: "Due serie di due punti: il coefficiente.",
        note: "La correlazione non implica causalità: due asset possono muoversi insieme solo perché reagiscono allo stesso tasso.",
        fields: [
            tradeField("Asset A — periodo 1 %", 2),
            tradeField("Asset A — periodo 2 %", 3),
            tradeField("Asset B — periodo 1 %", 1),
            tradeField("Asset B — periodo 2 %", 1.5),
        ],
        compute: { v in
            let a1 = v[0], a2 = v[1], b1 = v[2], b2 = v[3]
            let meanA = (a1 + a2) / 2, meanB = (b1 + b2) / 2
            let covariance = ((a1 - meanA) * (b1 - meanB) + (a2 - meanA) * (b2 - meanB)) / 2
            let varianceA = (pow(a1 - meanA, 2) + pow(a2 - meanA, 2)) / 2
            let varianceB = (pow(b1 - meanB, 2) + pow(b2 - meanB, 2)) / 2
            let correlationValue = tradeSafe(covariance, (varianceA * varianceB).squareRoot())
            return [
                tradeOut("Correlazione", tradeNum(correlationValue, 3), tint: tradeColor(correlationValue)),
                tradeOut("Covarianza", tradeNum(covariance, 3)),
                tradeOut("Volatilità A", tradePct(varianceA.squareRoot(), 2, signed: false)),
                tradeOut("Volatilità B", tradePct(varianceB.squareRoot(), 2, signed: false)),
            ]
        }
    )

    static let valueAtRisk = TradeLabSpec(
        key: "valueAtRisk",
        title: "VaR parametrico",
        subtitle: "La perdita che non dovresti superare.",
        note: "Il VaR dice quanto si perde nel 95% dei giorni: non dice nulla sulla coda estrema, che è dove nascono le crisi.",
        fields: [
            tradeField("Capitale", 100_000),
            tradeField("Volatilità giornaliera %", 1.4),
            tradeField("Fattore di confidenza", 1.65, "1,65"),
            tradeField("Orizzonte (giorni)", 1),
        ],
        compute: { v in
            let capital = v[0], vol = v[1] / 100, z = v[2], horizon = max(1, v[3])
            let varPercent = z * vol * horizon.squareRoot()
            return [
                tradeOut("VaR in %", tradePct(varPercent * 100, 2, signed: false), tint: Palette.negative),
                tradeOut("VaR in denaro", tradeMoney(capital * varPercent), tint: Palette.negative),
                tradeOut("Su 1.000 giorni", tradeNum(1000 * (1 - tradeNormalCDF(z)), 0) + " oltre"),
                tradeOut("Capitale dopo lo shock", tradeMoney(capital * (1 - varPercent))),
            ]
        }
    )

    static let expectedMove = TradeLabSpec(
        key: "expectedMove",
        title: "Movimento atteso",
        subtitle: "Quanto prezzo il mercato dalle opzioni.",
        note: "Il movimento atteso è la deviazione standard implicita: il prezzo resta dentro quell'intervallo circa 2 volte su 3.",
        fields: [
            tradeField("Prezzo", 6100),
            tradeField("Volatilità implicita %", 20),
            tradeField("Giorni", 30),
        ],
        compute: { v in
            let price = v[0], iv = v[1] / 100, days = max(1, v[2])
            let move = price * iv * (days / 365).squareRoot()
            return [
                tradeOut("Movimento atteso", tradeNum(move, 2)),
                tradeOut("Intervallo superiore", tradeNum(price + move, 2)),
                tradeOut("Intervallo inferiore", tradeNum(max(0, price - move), 2)),
                tradeOut("In percentuale", tradePct(move / max(0.0001, price) * 100, 2, signed: false)),
            ]
        }
    )

    static let relativeStrength = TradeLabSpec(
        key: "relativeStrength",
        title: "Forza relativa",
        subtitle: "Quanto un titolo batte il suo indice.",
        note: "La forza relativa confronta rendimenti, non prezzi: serve a capire chi guida e chi insegue.",
        fields: [
            tradeField("Rendimento del titolo %", 8.5),
            tradeField("Rendimento dell'indice %", 3.2),
        ],
        compute: { v in
            let asset = v[0], index = v[1]
            let excess = asset - index
            return [
                tradeOut("Differenziale", tradePct(excess), tint: tradeColor(excess)),
                tradeOut("Rapporto di forza", tradeNum(tradeSafe(100 + asset, max(0.0001, 100 + index)), 3)),
                tradeOut("Giudizio", excess > 2 ? "Leader" : (excess < -2 ? "Ritardatario" : "In linea"), tint: tradeColor(excess)),
                tradeOut("Indice di riferimento", tradePct(index)),
            ]
        }
    )

    static let sectorRotation = TradeLabSpec(
        key: "sectorRotation",
        title: "Rotazione settoriale",
        subtitle: "Chi guida e chi resta indietro.",
        note: "La rotazione racconta dove stanno andando i flussi: i settori in testa tendono a restarci per qualche settimana.",
        fields: [
            tradeField("Tecnologia %", 2.4),
            tradeField("Energia %", -1.8),
            tradeField("Sanità %", 0.6),
            tradeField("Finanza %", 1.1),
        ],
        compute: { v in
            let names = ["Tecnologia", "Energia", "Sanità", "Finanza"]
            let values = v
            let bestIndex = values.indices.max { values[$0] < values[$1] } ?? 0
            let worstIndex = values.indices.min { values[$0] < values[$1] } ?? 0
            let spread = values[bestIndex] - values[worstIndex]
            return [
                tradeOut("Settore migliore", names[bestIndex] + " · " + tradePct(values[bestIndex]), tint: Palette.positive),
                tradeOut("Settore peggiore", names[worstIndex] + " · " + tradePct(values[worstIndex]), tint: Palette.negative),
                tradeOut("Spread", tradePct(spread)),
                tradeOut("Media", tradePct(values.reduce(0, +) / 4)),
            ]
        }
    )

    static let marketBreadth = TradeLabSpec(
        key: "marketBreadth",
        title: "Ampiezza del mercato",
        subtitle: "Quante azioni salgono davvero.",
        note: "Un indice ai massimi con ampiezza debole è fragile: sale grazie a poche big cap, non grazie al mercato.",
        fields: [
            tradeField("In rialzo", 320),
            tradeField("In calo", 180),
            tradeField("Invariate", 40),
        ],
        compute: { v in
            let advances = max(0, v[0]), declines = max(0, v[1]), unchanged = max(0, v[2])
            let total = max(0.0001, advances + declines + unchanged)
            let ratio = tradeSafe(advances, max(0.0001, declines))
            return [
                tradeOut("Titoli in rialzo", tradePct(advances / total * 100, 1, signed: false)),
                tradeOut("Rapporto advance/decline", tradeNum(ratio, 2), tint: ratio >= 1 ? Palette.positive : Palette.negative),
                tradeOut("Ampiezza", tradePct((advances - declines) / total * 100, 1), tint: tradeColor(advances - declines)),
                tradeOut("Stato", ratio > 1.5 ? "Solido" : (ratio < 0.7 ? "Debole" : "Misto"), tint: ratio > 1.5 ? Palette.positive : Palette.textSecondary),
            ]
        }
    )
}

// MARK: - Viste del catalogo (gruppi Pro)

struct LabBlackScholesView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.blackScholes) } }
struct LabOptionPayoffView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.optionPayoff) } }
struct LabOptionGreeksView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.optionGreeks) } }
struct LabLeverageRiskView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.leverageRisk) } }
struct LabFuturesPnlView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.futuresPnl) } }
struct LabStopDistanceView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.stopDistance) } }
struct LabRiskRewardView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.riskReward) } }
struct LabKellyView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.kelly) } }
struct LabExpectancyView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.expectancy) } }
struct LabOptionChainView: View { var body: some View { TradeLabScreen(spec: TradeLabDerivatives.optionChain) } }

struct LabBondPriceView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.bondPrice) } }
struct LabBondYtmView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.bondYtm) } }
struct LabBondDurationView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.duration) } }
struct LabBondConvexityView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.convexity) } }
struct LabAccruedInterestView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.accruedInterest) } }
struct LabCreditSpreadView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.creditSpread) } }
struct LabRealYieldView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.realYield) } }
struct LabFisherEquationView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.fisher) } }
struct LabYieldCurveView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.yieldCurve) } }
struct LabBondLadderView: View { var body: some View { TradeLabScreen(spec: TradeLabBonds.bondLadder) } }

struct LabOrderTicketView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.orderTicket) } }
struct LabAverageDownView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.averageDown) } }
struct LabScaleOutView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.scaleOut) } }
struct LabTrailingStopView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.trailingStop) } }
struct LabDailyLossLimitView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.dailyLossLimit) } }
struct LabTradeJournalView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.tradeJournal) } }
struct LabCommissionTiersView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.commissionTiers) } }
struct LabSlippageCostView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.slippageCost) } }
struct LabMarginUsageView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.marginUsage) } }
struct LabOrderBookDepthView: View { var body: some View { TradeLabScreen(spec: TradeLabOps.orderBookDepth) } }

struct LabVolatilityAnnualView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.volatilityAnnual) } }
struct LabSharpeView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.sharpe) } }
struct LabMaxDrawdownView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.maxDrawdown) } }
struct LabBetaView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.beta) } }
struct LabAssetCorrelationView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.correlation) } }
struct LabValueAtRiskView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.valueAtRisk) } }
struct LabExpectedMoveView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.expectedMove) } }
struct LabRelativeStrengthView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.relativeStrength) } }
struct LabSectorRotationView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.sectorRotation) } }
struct LabMarketBreadthView: View { var body: some View { TradeLabScreen(spec: TradeLabIntel.marketBreadth) } }
