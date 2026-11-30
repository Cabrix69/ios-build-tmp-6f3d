import Foundation
import SwiftUI

// MARK: - Gruppo 1: mercati del mondo

enum TradeLabWorld {
    static let worldIndices = TradeLabSpec(
        key: "worldIndices",
        title: "Indici del mondo",
        subtitle: "Tutte le principali piazze, con variazione di giornata.",
        note: "Prezzi simulati e coerenti con il desk di trading: servono a leggere il quadro globale, non a replicare un feed reale.",
        rowsTitle: "Indici",
        rows: { _ in
            TradeUniverse.indices.map { index in
                TradeLabRow(
                    left: index.id + " · " + index.name,
                    middle: TradeFmt.num(index.price(), 0),
                    right: TradeFmt.percent(index.changePercent(), 2),
                    tint: tradeColor(index.changePercent())
                )
            }
        }
    )

    static let marketHours = TradeLabSpec(
        key: "marketHours",
        title: "Orari delle borse",
        subtitle: "Quando apre e chiude ogni piazza, in ora locale.",
        note: "Gli orari sono indicativi e non tengono conto di festività, aste di chiusura o sessioni straordinarie.",
        rowsTitle: "Piazze",
        rows: { _ in
            TradeExchanges.all.map { exchange in
                TradeLabRow(
                    left: exchange.id + " · " + exchange.city,
                    middle: exchange.sessionLabel,
                    right: exchange.isOpen() ? "Aperta" : "Chiusa",
                    tint: exchange.isOpen() ? Palette.positive : Palette.textTertiary
                )
            }
        }
    )

    static let crossListing = TradeLabSpec(
        key: "crossListing",
        title: "Doppia quotazione",
        subtitle: "Confronta lo stesso titolo su due piazze con il cambio.",
        note: "Un premio positivo significa che la piazza estera costa più della locale convertita: è il segnale da controllare prima di un arbitraggio.",
        fields: [
            tradeField("Prezzo locale", 100),
            tradeField("Prezzo sulla piazza estera", 112),
            tradeField("Cambio (unità estere per 1 locale)", 1.09, "es. 1,09"),
        ],
        compute: { v in
            let local = v[0], abroad = v[1], fx = v[2]
            let converted = local * fx
            let premium = tradeSafe(abroad - converted, converted) * 100
            return [
                tradeOut("Prezzo estero convertito", tradeNum(converted)),
                tradeOut("Premio della piazza estera", tradePct(premium), tint: tradeColor(premium)),
                tradeOut("Differenza per 100 unità", tradeNum((abroad - converted) * 100 / max(0.0001, fx))),
            ]
        }
    )

    static let adrSpread = TradeLabSpec(
        key: "adrSpread",
        title: "Spread ADR / GDR",
        subtitle: "Quanto è caro un certificato rispetto all'azione locale.",
        note: "Il rapporto indica quante azioni locali rappresenta un ADR: senza quel dato il confronto non ha senso.",
        fields: [
            tradeField("Prezzo azione locale", 25),
            tradeField("Prezzo ADR", 30),
            tradeField("Azioni per ADR", 1),
            tradeField("Cambio verso valuta ADR", 1.09, "es. 1,09"),
        ],
        compute: { v in
            let local = v[0], adr = v[1], ratio = max(0.0001, v[2]), fx = v[3]
            let fair = local * ratio * fx
            let premium = tradeSafe(adr - fair, fair) * 100
            return [
                tradeOut("ADR equo", tradeNum(fair)),
                tradeOut("Premio dell'ADR", tradePct(premium), tint: tradeColor(premium)),
                tradeOut("Valore di 100 ADR", tradeNum(adr * 100)),
            ]
        }
    )

    static let indexWeight = TradeLabSpec(
        key: "indexWeight",
        title: "Peso in un indice",
        subtitle: "Quanto pesa un titolo e quanto ne compri con un budget.",
        note: "Il peso è calcolato sulla capitalizzazione: negli indici a pesi uguali il valore cambierebbe completamente.",
        fields: [
            tradeField("Capitalizzazione del titolo", 3_000_000_000_000, "miliardi"),
            tradeField("Capitalizzazione totale indice", 50_000_000_000_000),
            tradeField("Budget di investimento", 10_000),
        ],
        compute: { v in
            let cap = v[0], total = v[1], budget = v[2]
            let weight = tradeSafe(cap, total) * 100
            return [
                tradeOut("Peso nell'indice", tradePct(weight, 3, signed: false)),
                tradeOut("Quota del budget", tradeMoney(budget * weight / 100)),
                tradeOut("Resto sul resto dell'indice", tradeMoney(budget * (1 - weight / 100))),
            ]
        }
    )

    static let tradingSessions = TradeLabSpec(
        key: "tradingSessions",
        title: "Sessioni di trading",
        subtitle: "Le quattro sessioni globali e le loro sovrapposizioni.",
        note: "Le sovrapposizioni Londra–New York e Tokyo–Londra sono le finestre con più liquidità sul mercato valutario.",
        rowsTitle: "Sessioni (UTC)",
        rows: { _ in
            [
                TradeLabRow(left: "Sydney", middle: "21:00–06:00", right: "Pacifico", tint: Palette.accentBright),
                TradeLabRow(left: "Tokyo", middle: "00:00–09:00", right: "Asia", tint: Palette.accentBright),
                TradeLabRow(left: "Londra", middle: "08:00–16:30", right: "Europa", tint: Palette.accentBright),
                TradeLabRow(left: "New York", middle: "14:30–21:00", right: "Americhe", tint: Palette.accentBright),
                TradeLabRow(left: "Overlap Tokyo–Londra", middle: "08:00–09:00", right: "Alta liquidità", tint: Palette.positive),
                TradeLabRow(left: "Overlap Londra–New York", middle: "14:30–16:30", right: "Alta liquidità", tint: Palette.positive),
            ]
        }
    )

    static let exchangeHolidays = TradeLabSpec(
        key: "exchangeHolidays",
        title: "Festività di borsa",
        subtitle: "Le chiusure che contano di più nell'anno.",
        note: "Calendario indicativo: le date esatte vengono confermate dalle borse e cambiano quando la festività cade nel weekend.",
        rowsTitle: "Prossime chiusure",
        rows: { _ in
            [
                TradeLabRow(left: "Natale", middle: "25 dicembre", right: "Quasi tutte", tint: Palette.negative),
                TradeLabRow(left: "Capodanno", middle: "1 gennaio", right: "Quasi tutte", tint: Palette.negative),
                TradeLabRow(left: "Independence Day", middle: "4 luglio", right: "USA", tint: Palette.textSecondary),
                TradeLabRow(left: "Thanksgiving", middle: "4° giovedì di novembre", right: "USA", tint: Palette.textSecondary),
                TradeLabRow(left: "Pasquetta", middle: "lunedì dopo Pasqua", right: "Europa", tint: Palette.textSecondary),
                TradeLabRow(left: "Golden Week", middle: "fine aprile / inizio maggio", right: "Giappone", tint: Palette.textSecondary),
                TradeLabRow(left: "Lunar New Year", middle: "gennaio / febbraio", right: "Asia", tint: Palette.textSecondary),
            ]
        }
    )

    static let currencyExposure = TradeLabSpec(
        key: "currencyExposure",
        title: "Esposizione valutaria",
        subtitle: "Quanto del tuo patrimonio dipende da ogni valuta.",
        note: "Se una valuta supera il 50% dell'esposizione, un movimento del cambio si sente sul patrimonio più di quanto sembri.",
        fields: [
            tradeField("Valore in USD", 40_000),
            tradeField("Valore in EUR", 30_000),
            tradeField("Valore in GBP", 10_000),
            tradeField("Valore in JPY", 20_000),
        ],
        compute: { v in
            let values = v.map { max(0, $0) }
            let total = values.reduce(0, +)
            let rows = ["USD", "EUR", "GBP", "JPY"]
            var outputs: [TradeLabOutput] = [tradeOut("Totale", tradeMoney(total))]
            for (index, code) in rows.enumerated() {
                let share = tradeSafe(values[index], total) * 100
                outputs.append(tradeOut("Quota " + code, tradePct(share, 1, signed: false)))
            }
            let maxShare = values.map { tradeSafe($0, total) }.max() ?? 0
            outputs.append(tradeOut("Valuta dominante", tradePct(maxShare * 100, 1, signed: false), tint: maxShare > 0.5 ? Palette.negative : Palette.positive))
            return outputs
        }
    )

    static let listingFees = TradeLabSpec(
        key: "listingFees",
        title: "Costi di quotazione",
        subtitle: "Quanto lascia sul tavolo una raccolta di capitali.",
        note: "Le commissioni di collocamento si pagano sul lordo raccolto: il netto è ciò che entra davvero in cassa.",
        fields: [
            tradeField("Capitale raccolto", 50_000_000),
            tradeField("Commissione %", 4),
            tradeField("Spese fisse", 250_000),
        ],
        compute: { v in
            let gross = v[0], feePercent = v[1], fixed = v[2]
            let fees = gross * feePercent / 100 + fixed
            return [
                tradeOut("Commissioni", tradeMoney(fees)),
                tradeOut("Netto incassato", tradeMoney(gross - fees)),
                tradeOut("Costo effettivo", tradePct(tradeSafe(fees, gross) * 100, 2, signed: false)),
            ]
        }
    )

    static let tickValue = TradeLabSpec(
        key: "tickValue",
        title: "Tick size e valore",
        subtitle: "Quanto vale un singolo movimento minimo di prezzo.",
        note: "Il valore del tick dipende dal moltiplicatore del contratto: è il numero che trasforma i punti in denaro.",
        fields: [
            tradeField("Prezzo", 6100),
            tradeField("Tick", 0.25),
            tradeField("Moltiplicatore", 50),
            tradeField("Contratti", 2),
        ],
        compute: { v in
            let price = v[0], tick = v[1], multiplier = v[2], contracts = v[3]
            let tickValue = tick * multiplier
            return [
                tradeOut("Valore di 1 tick", tradeMoney(tickValue)),
                tradeOut("Tick in un punto", tradeNum(tradeSafe(1, tick), 2)),
                tradeOut("Valore per \(tradeNum(contracts, 0)) contratti", tradeMoney(tickValue * contracts)),
                tradeOut("Nozionale", tradeMoney(price * multiplier * contracts)),
            ]
        }
    )
}

// MARK: - Gruppo 2: valute globali

enum TradeLabFX {
    static let pipValue = TradeLabSpec(
        key: "pipValue",
        title: "Valore del pip",
        subtitle: "Quanto cambia il conto per un pip su un lotto.",
        note: "Su EUR/USD un pip vale 10 dollari per lotto standard: lo stesso pip su USD/JPY vale circa 6,70 dollari.",
        fields: [
            tradeField("Dimensione lotto", 100_000),
            tradeField("Valore del pip", 0.0001, "0,0001"),
            tradeField("Cambio della coppia", 1.09),
        ],
        compute: { v in
            let lot = v[0], pip = v[1], rate = max(0.0001, v[2])
            let valueQuote = lot * pip
            return [
                tradeOut("Valore pip in valuta quotata", tradeNum(valueQuote)),
                tradeOut("Valore pip in USD", tradeNum(tradeSafe(valueQuote, rate))),
                tradeOut("Valore di 10 pip", tradeNum(tradeSafe(valueQuote * 10, rate))),
            ]
        }
    )

    static let fxCross = TradeLabSpec(
        key: "fxCross",
        title: "Cambio incrociato",
        subtitle: "Costruisci una coppia che non esiste sul mercato.",
        note: "Se il cross calcolato differisce dal prezzo offerto dal broker, la differenza è il costo implicito della conversione.",
        fields: [
            tradeField("A / USD", 1.09),
            tradeField("B / USD", 1.28),
            tradeField("Importo in A", 10_000),
        ],
        compute: { v in
            let a = max(0.0001, v[0]), b = max(0.0001, v[1]), amount = v[2]
            let cross = tradeSafe(a, b)
            return [
                tradeOut("A / B", tradeNum(cross, 4)),
                tradeOut("B / A", tradeNum(tradeSafe(1, cross), 4)),
                tradeOut("Controvalore in B", tradeNum(amount * cross)),
            ]
        }
    )

    static let fxSwap = TradeLabSpec(
        key: "fxSwap",
        title: "Punti swap",
        subtitle: "Il costo di tenere aperta una posizione FX.",
        note: "Chi compra la valuta con il tasso più alto incassa lo swap; chi compra quella più bassa lo paga.",
        fields: [
            tradeField("Nozionale", 100_000),
            tradeField("Differenza tassi %", 1.5),
            tradeField("Giorni", 30),
        ],
        compute: { v in
            let notional = v[0], differential = v[1] / 100, days = v[2]
            let swap = notional * differential * days / 365
            return [
                tradeOut("Swap maturato", tradeNum(swap)),
                tradeOut("Swap giornaliero", tradeNum(notional * differential / 365)),
                tradeOut("Swap annualizzato", tradeNum(notional * differential)),
            ]
        }
    )

    static let fxMargin = TradeLabSpec(
        key: "fxMargin",
        title: "Margine richiesto",
        subtitle: "Quanto capitale blocca una posizione leva.",
        note: "Con leva 30 il margine è il 3,33% del nozionale: un movimento dell'1% muove il conto di oltre il 30%.",
        fields: [
            tradeField("Nozionale", 100_000),
            tradeField("Leva", 30),
        ],
        compute: { v in
            let notional = v[0], leverage = max(1, v[1])
            let margin = notional / leverage
            return [
                tradeOut("Margine richiesto", tradeMoney(margin)),
                tradeOut("Margine %", tradePct(100 / leverage, 2, signed: false)),
                tradeOut("Movimento che azzera", tradePct(-100 / leverage, 2)),
            ]
        }
    )

    static let fxSpreadCost = TradeLabSpec(
        key: "fxSpreadCost",
        title: "Costo dello spread",
        subtitle: "Quanto paghi solo per entrare e uscire.",
        note: "Lo spread si paga due volte su un giro completo: è il costo certo di ogni operazione, prima ancora del mercato.",
        fields: [
            tradeField("Spread in pip", 1.2),
            tradeField("Lotti", 2),
            tradeField("Valore pip per lotto", 10),
        ],
        compute: { v in
            let spread = v[0], lots = v[1], pip = v[2]
            let one = spread * pip * lots
            return [
                tradeOut("Costo di ingresso", tradeNum(one)),
                tradeOut("Costo andata e ritorno", tradeNum(one * 2)),
                tradeOut("In % sul nozionale (leva 30)", tradePct(tradeSafe(one * 2, 100_000 * lots / 30) * 100, 3, signed: false)),
            ]
        }
    )

    static let fxCarry = TradeLabSpec(
        key: "fxCarry",
        title: "Carry trade",
        subtitle: "Rendimento del differenziale di tassi, con leva.",
        note: "Il carry è positivo solo se il cambio resta stabile: un deprezzamento dell'1% può cancellare mesi di interessi.",
        fields: [
            tradeField("Capitale", 20_000),
            tradeField("Leva", 5),
            tradeField("Tasso valuta comprata %", 4.5),
            tradeField("Tasso valuta venduta %", 0.5),
        ],
        compute: { v in
            let capital = v[0], leverage = max(1, v[1])
            let long = v[2] / 100, short = v[3] / 100
            let notional = capital * leverage
            let carry = notional * (long - short)
            return [
                tradeOut("Nozionale", tradeMoney(notional)),
                tradeOut("Carry annuo", tradeMoney(carry)),
                tradeOut("Rendimento sul capitale", tradePct(tradeSafe(carry, capital) * 100), tint: tradeColor(carry)),
            ]
        }
    )

    static let fxHedge = TradeLabSpec(
        key: "fxHedge",
        title: "Copertura del cambio",
        subtitle: "Quanto vale l'esposizione dopo la copertura.",
        note: "Una copertura parziale lascia passare la parte scoperta: è una scelta di rischio, non un errore.",
        fields: [
            tradeField("Esposizione in valuta estera", 50_000),
            tradeField("Quota coperta %", 70),
            tradeField("Cambio attuale", 1.09),
            tradeField("Cambio atteso", 1.02),
        ],
        compute: { v in
            let exposure = v[0], hedge = min(100, max(0, v[1])) / 100
            let spot = max(0.0001, v[2]), expected = max(0.0001, v[3])
            let unhedged = exposure * (expected - spot)
            let hedged = unhedged * (1 - hedge)
            return [
                tradeOut("Risultato senza copertura", tradeNum(unhedged), tint: tradeColor(unhedged)),
                tradeOut("Risultato con copertura", tradeNum(hedged), tint: tradeColor(hedged)),
                tradeOut("Rischio eliminato", tradePct(hedge * 100, 1, signed: false)),
            ]
        }
    )

    static let fxVolatility = TradeLabSpec(
        key: "fxVolatility",
        title: "Volatilità del cambio",
        subtitle: "Dal range di giornata alla volatilità annualizzata.",
        note: "La volatilità annualizzata si ottiene moltiplicando quella giornaliera per la radice di 252 sedute.",
        fields: [
            tradeField("Massimo", 1.0950, "1,0950"),
            tradeField("Minimo", 1.0820, "1,0820"),
            tradeField("Prezzo attuale", 1.0900, "1,0900"),
        ],
        compute: { v in
            let high = v[0], low = v[1], price = max(0.0001, v[2])
            let dailyRange = tradeSafe(high - low, price) * 100
            let annual = dailyRange * 252.0.squareRoot() / 100.0.squareRoot()
            return [
                tradeOut("Range di giornata", tradePct(dailyRange, 2, signed: false)),
                tradeOut("Volatilità annualizzata", tradePct(annual, 1, signed: false)),
                tradeOut("Movimento atteso a 1 giorno", tradeNum(price * dailyRange / 100, 4)),
            ]
        }
    )

    static let fxBoard = TradeLabSpec(
        key: "fxBoard",
        title: "Tabellone cambi",
        subtitle: "Le coppie principali con prezzo e variazione.",
        note: "Il tabellone usa gli stessi prezzi simulati del desk: utile per allenarsi a leggere un mercato FX.",
        rowsTitle: "Coppie",
        rows: { _ in
            TradeUniverse.instruments(.fx).map { pair in
                TradeLabRow(
                    left: pair.id,
                    middle: TradeFmt.num(pair.price(), 4),
                    right: TradeFmt.percent(pair.changePercent(), 2),
                    tint: tradeColor(pair.changePercent())
                )
            }
        }
    )

    static let fxPositionSize = TradeLabSpec(
        key: "fxPositionSize",
        title: "Dimensione posizione FX",
        subtitle: "Quanti lotti rischiare con uno stop definito.",
        note: "La dimensione nasce dal rischio in denaro diviso per il rischio per lotto: mai dal desiderio di recuperare.",
        fields: [
            tradeField("Capitale", 25_000),
            tradeField("Rischio per trade %", 1),
            tradeField("Stop in pip", 40),
            tradeField("Valore pip per lotto", 10),
        ],
        compute: { v in
            let capital = v[0], riskPercent = v[1] / 100, stop = max(0.0001, v[2]), pip = max(0.0001, v[3])
            let riskMoney = capital * riskPercent
            let lots = tradeSafe(riskMoney, stop * pip)
            return [
                tradeOut("Rischio in denaro", tradeMoney(riskMoney)),
                tradeOut("Lotti", tradeNum(lots, 3)),
                tradeOut("Mini lotti", tradeNum(lots * 10, 1)),
                tradeOut("Nozionale", tradeMoney(lots * 100_000)),
            ]
        }
    )
}

// MARK: - Gruppo 3: materie prime

enum TradeLabCommodity {
    static let crudeValue = TradeLabSpec(
        key: "crudeValue",
        title: "Valore del greggio",
        subtitle: "Barili, prezzo e cambio in un colpo.",
        note: "Un barile è circa 159 litri: il prezzo per litro si ottiene dividendo per 159, non per 100.",
        fields: [
            tradeField("Barili", 1_000),
            tradeField("Prezzo per barile", 78),
            tradeField("Cambio EUR/USD", 1.09),
        ],
        compute: { v in
            let barrels = v[0], price = v[1], rate = max(0.0001, v[2])
            let total = barrels * price
            return [
                tradeOut("Valore in USD", tradeMoney(total, "USD")),
                tradeOut("Valore in EUR", tradeMoney(total / rate, "EUR")),
                tradeOut("Prezzo per litro (USD)", tradeNum(tradeSafe(price, 159), 3)),
            ]
        }
    )

    static let goldWeight = TradeLabSpec(
        key: "goldWeight",
        title: "Oro: grammi e once",
        subtitle: "Dal peso alla purezza al controvalore.",
        note: "Un'oncia troy sono 31,1035 grammi. Il titolo 18 carati corrisponde a 750 millesimi di oro fino.",
        fields: [
            tradeField("Peso in grammi", 100),
            tradeField("Purezza (millesimi)", 750),
            tradeField("Prezzo per oncia", 2650),
        ],
        compute: { v in
            let grams = v[0], purity = min(1000, max(0, v[1])) / 1000, ounce = v[2]
            let fine = grams * purity
            let ounces = fine / 31.1035
            return [
                tradeOut("Oro fino", tradeNum(fine, 2) + " g"),
                tradeOut("Once troy", tradeNum(ounces, 4)),
                tradeOut("Controvalore", tradeMoney(ounces * ounce, "USD")),
                tradeOut("Valore al grammo", tradeNum(ounce / 31.1035, 2) + " USD"),
            ]
        }
    )

    static let gasValue = TradeLabSpec(
        key: "gasValue",
        title: "Gas naturale",
        subtitle: "MMBtu, termie e costo effettivo.",
        note: "Un MMBtu equivale a circa 293 kWh: è la conversione che permette di confrontare il gas con l'elettricità.",
        fields: [
            tradeField("MMBtu", 500),
            tradeField("Prezzo per MMBtu", 2.9),
        ],
        compute: { v in
            let units = v[0], price = v[1]
            let total = units * price
            return [
                tradeOut("Costo totale", tradeMoney(total, "USD")),
                tradeOut("Energia equivalente", tradeNum(units * 293, 0) + " kWh"),
                tradeOut("Costo per kWh", tradeNum(tradeSafe(price, 293), 4) + " USD"),
            ]
        }
    )

    static let contractNotional = TradeLabSpec(
        key: "contractNotional",
        title: "Nozionale di un contratto",
        subtitle: "Quanto muovi davvero con un future.",
        note: "Il nozionale è prezzo × dimensione del contratto × numero di contratti: è l'esposizione, non il margine.",
        fields: [
            tradeField("Prezzo", 78),
            tradeField("Dimensione contratto", 1_000),
            tradeField("Contratti", 3),
        ],
        compute: { v in
            let price = v[0], size = v[1], contracts = v[2]
            let notional = price * size * contracts
            return [
                tradeOut("Nozionale", tradeMoney(notional, "USD")),
                tradeOut("Valore di 1 punto", tradeMoney(size * contracts, "USD")),
                tradeOut("Margine al 10%", tradeMoney(notional * 0.1, "USD")),
            ]
        }
    )

    static let marginCall = TradeLabSpec(
        key: "marginCall",
        title: "Margin call futures",
        subtitle: "Quando il broker chiede altri fondi.",
        note: "Il margin call scatta quando il patrimonio del conto scende sotto il margine di mantenimento, non a zero.",
        fields: [
            tradeField("Prezzo di entrata", 6100),
            tradeField("Prezzo attuale", 6020),
            tradeField("Moltiplicatore", 50),
            tradeField("Contratti", 2),
            tradeField("Margine depositato", 30_000),
        ],
        compute: { v in
            let entry = v[0], current = v[1], multiplier = v[2], contracts = v[3], margin = v[4]
            let pnl = (current - entry) * multiplier * contracts
            let equity = margin + pnl
            let maintenance = margin * 0.75
            return [
                tradeOut("P&L", tradeMoney(pnl, "USD"), tint: tradeColor(pnl)),
                tradeOut("Patrimonio del conto", tradeMoney(equity, "USD")),
                tradeOut("Margine di mantenimento", tradeMoney(maintenance, "USD")),
                tradeOut("Margin call", equity < maintenance ? "Sì" : "No", tint: equity < maintenance ? Palette.negative : Palette.positive),
            ]
        }
    )

    static let basisTrade = TradeLabSpec(
        key: "basisTrade",
        title: "Basis spot / futures",
        subtitle: "Differenza di prezzo e rendimento annualizzato.",
        note: "Un basis positivo (contango) è normale quando c'è costo di stoccaggio e finanziamento.",
        fields: [
            tradeField("Prezzo spot", 78),
            tradeField("Prezzo future", 80),
            tradeField("Giorni alla scadenza", 90),
        ],
        compute: { v in
            let spot = max(0.0001, v[0]), future = v[1], days = max(0.0001, v[2])
            let basis = future - spot
            let annualized = tradeSafe(basis, spot) * (365 / days) * 100
            return [
                tradeOut("Basis", tradeNum(basis, 2)),
                tradeOut("Basis %", tradePct(tradeSafe(basis, spot) * 100)),
                tradeOut("Annualizzato", tradePct(annualized), tint: tradeColor(annualized)),
            ]
        }
    )

    static let commodityCarry = TradeLabSpec(
        key: "commodityCarry",
        title: "Costo di carry",
        subtitle: "Stoccaggio, assicurazione e finanziamento.",
        note: "Il carry è il motivo per cui il future spesso tratta sopra il fisico: se supera il basis, conviene il fisico.",
        fields: [
            tradeField("Prezzo spot", 78),
            tradeField("Stoccaggio annuo %", 1.8),
            tradeField("Assicurazione annua %", 0.6),
            tradeField("Tasso di finanziamento %", 4.2),
            tradeField("Mesi di detenzione", 6),
        ],
        compute: { v in
            let spot = v[0], storage = v[1] / 100, insurance = v[2] / 100, rate = v[3] / 100, months = v[4]
            let annual = spot * (storage + insurance + rate)
            let period = annual * months / 12
            return [
                tradeOut("Carry annuo", tradeMoney(annual, "USD")),
                tradeOut("Carry per il periodo", tradeMoney(period, "USD")),
                tradeOut("Costo per unità", tradeNum(spot * (storage + insurance + rate) * months / 12, 3), tint: Palette.negative),
            ]
        }
    )

    static let cropRevenue = TradeLabSpec(
        key: "cropRevenue",
        title: "Ricavo di un raccolto",
        subtitle: "Ettari, resa e prezzo per tonnellata.",
        note: "La resa è la variabile più volatile: un calo del 20% pesa sul ricavo più di un calo di prezzo uguale.",
        fields: [
            tradeField("Ettari", 50),
            tradeField("Resa (t per ettaro)", 9.5),
            tradeField("Prezzo per tonnellata", 240),
            tradeField("Costi totali", 45_000),
        ],
        compute: { v in
            let hectares = v[0], yield = v[1], price = v[2], costs = v[3]
            let tons = hectares * yield
            let revenue = tons * price
            return [
                tradeOut("Tonnnellate", tradeNum(tons, 1)),
                tradeOut("Ricavo lordo", tradeMoney(revenue)),
                tradeOut("Margine", tradeMoney(revenue - costs), tint: tradeColor(revenue - costs)),
                tradeOut("Margine per ettaro", tradeMoney(tradeSafe(revenue - costs, hectares))),
            ]
        }
    )

    static let energyUnitCost = TradeLabSpec(
        key: "energyUnitCost",
        title: "Costo per unità di energia",
        subtitle: "Confronta combustibili su base kWh.",
        note: "Senza la conversione in kWh il confronto tra gas, carbone e elettricità è solo un'illusione.",
        fields: [
            tradeField("Prezzo per unità", 2.9),
            tradeField("kWh per unità", 293),
            tradeField("Consumo in kWh", 4_000),
        ],
        compute: { v in
            let price = v[0], content = max(0.0001, v[1]), consumption = v[2]
            let perKWh = tradeSafe(price, content)
            return [
                tradeOut("Costo per kWh", tradeNum(perKWh, 4)),
                tradeOut("Costo del consumo", tradeMoney(perKWh * consumption)),
                tradeOut("Unità necessarie", tradeNum(tradeSafe(consumption, content), 2)),
            ]
        }
    )

    static let commodityBoard = TradeLabSpec(
        key: "commodityBoard",
        title: "Materie prime",
        subtitle: "Energia, metalli e agricole in un unico tabellone.",
        note: "Le agricole hanno stagionalità: lo stesso contratto può sembrare caro a giugno e conveniente a ottobre.",
        rowsTitle: "Materie prime",
        rows: { _ in
            TradeUniverse.instruments(.commodity).map { item in
                TradeLabRow(
                    left: item.id + " · " + item.name,
                    middle: TradeFmt.num(item.price(), 2),
                    right: TradeFmt.percent(item.changePercent(), 2),
                    tint: tradeColor(item.changePercent())
                )
            }
        }
    )
}

// MARK: - Gruppo 4: investire con metodo

enum TradeLabInvesting {
    static let compound = TradeLabSpec(
        key: "compound",
        title: "Interesse composto",
        subtitle: "Capitale finale con versamenti mensili.",
        note: "Il contributo mensile viene capitalizzato per ogni mese: è questo, non il rendimento, a fare la differenza nei primi anni.",
        fields: [
            tradeField("Capitale iniziale", 10_000),
            tradeField("Rendimento annuo %", 7),
            tradeField("Anni", 20),
            tradeField("Versamento mensile", 200),
        ],
        compute: { v in
            let initial = v[0], rate = v[1] / 100, years = v[2], monthly = v[3]
            let months = Int(max(0, min(70, years)) * 12)
            var capital = initial
            let monthlyRate = rate / 12
            for _ in 0..<months {
                capital = capital * (1 + monthlyRate) + monthly
            }
            let invested = initial + monthly * Double(months)
            return [
                tradeOut("Capitale finale", tradeMoney(capital)),
                tradeOut("Totale versato", tradeMoney(invested)),
                tradeOut("Interessi maturati", tradeMoney(capital - invested), tint: Palette.positive),
                tradeOut("Moltiplicatore", tradeNum(tradeSafe(capital, max(1, invested)), 2) + "×"),
            ]
        }
    )

    static let positionSize = TradeLabSpec(
        key: "positionSizing",
        title: "Quante quote comprare",
        subtitle: "Budget, prezzo e resto disponibile.",
        note: "Arrotondare per difetto è la scelta prudente: l'ultima quota intera non deve mai mandare in rosso la liquidità.",
        fields: [
            tradeField("Budget", 5_000),
            tradeField("Prezzo per quota", 235),
            tradeField("Commissione per ordine", 5),
        ],
        compute: { v in
            let budget = v[0], price = max(0.0001, v[1]), fee = v[2]
            let quantity = max(0, ((budget - fee) / price).rounded(.down))
            return [
                tradeOut("Quote acquistabili", tradeNum(quantity, 0)),
                tradeOut("Speso", tradeMoney(quantity * price + fee)),
                tradeOut("Resto", tradeMoney(budget - quantity * price - fee)),
                tradeOut("Peso commissione", tradeMoney(fee)),
            ]
        }
    )

    static let dcaPlan = TradeLabSpec(
        key: "dcaPlan",
        title: "Piano di accumulo",
        subtitle: "PAC mensile con rendimento costante.",
        note: "Il PAC riduce il rischio di entrare tutti allo stesso prezzo, non il rischio del mercato.",
        fields: [
            tradeField("Versamento mensile", 300),
            tradeField("Mesi", 60),
            tradeField("Rendimento annuo %", 6),
        ],
        compute: { v in
            let monthly = v[0], months = Int(max(0, min(600, v[1]))), rate = v[2] / 100 / 12
            var capital = 0.0
            for _ in 0..<months { capital = capital * (1 + rate) + monthly }
            let invested = monthly * Double(months)
            return [
                tradeOut("Valore finale", tradeMoney(capital)),
                tradeOut("Versato", tradeMoney(invested)),
                tradeOut("Guadagno", tradeMoney(capital - invested), tint: tradeColor(capital - invested)),
                tradeOut("Versamento medio", tradeMoney(tradeSafe(invested, Double(max(1, months))))),
            ]
        }
    )

    static let dividendYield = TradeLabSpec(
        key: "dividendYield",
        title: "Rendimento da dividendo",
        subtitle: "Quanto paga un titolo ogni anno.",
        note: "Un rendimento alto può nascondere un prezzo crollato: guarda sempre il payout, non solo la percentuale.",
        fields: [
            tradeField("Prezzo", 63),
            tradeField("Dividendo annuo per azione", 1.94),
            tradeField("Azioni possedute", 100),
        ],
        compute: { v in
            let price = max(0.0001, v[0]), dividend = v[1], shares = v[2]
            let yield = dividend / price * 100
            return [
                tradeOut("Rendimento", tradePct(yield, 2, signed: false)),
                tradeOut("Incasso annuo", tradeMoney(dividend * shares)),
                tradeOut("Incasso mensile medio", tradeMoney(dividend * shares / 12)),
                tradeOut("Capitale investito", tradeMoney(price * shares)),
            ]
        }
    )

    static let peRatio = TradeLabSpec(
        key: "peRatio",
        title: "P/E e prezzo",
        subtitle: "Quanto paga il mercato per ogni euro di utile.",
        note: "Un P/E alto non è di per sé caro: dipende dalla crescita attesa. Da solo non dice nulla.",
        fields: [
            tradeField("Utile per azione", 6.5),
            tradeField("P/E di mercato", 22),
            tradeField("Prezzo attuale", 150),
        ],
        compute: { v in
            let eps = v[0], pe = v[1], price = v[2]
            let fair = eps * pe
            return [
                tradeOut("Prezzo teorico", tradeMoney(fair)),
                tradeOut("P/E attuale", tradeNum(tradeSafe(price, max(0.0001, eps)), 1)),
                tradeOut("Differenza dal teorico", tradePct(tradeSafe(price - fair, max(0.0001, fair)) * 100), tint: tradeColor(fair - price)),
            ]
        }
    )

    static let priceToBook = TradeLabSpec(
        key: "priceToBook",
        title: "P/B e ROE",
        subtitle: "Prezzo sul patrimonio e redditività.",
        note: "P/B e ROE vanno letti insieme: un P/B alto è giustificato solo da un ROE alto e stabile.",
        fields: [
            tradeField("Prezzo", 240),
            tradeField("Valore di libro per azione", 100),
            tradeField("ROE %", 15),
        ],
        compute: { v in
            let price = v[0], book = max(0.0001, v[1]), roe = v[2]
            let pb = price / book
            let implied = pb * roe
            return [
                tradeOut("P/B", tradeNum(pb, 2)),
                tradeOut("ROE implicito", tradePct(implied, 2, signed: false)),
                tradeOut("Utile per azione", tradeNum(book * roe / 100, 2)),
            ]
        }
    )

    static let rule72 = TradeLabSpec(
        key: "rule72",
        title: "Regola del 72",
        subtitle: "In quanti anni raddoppia il capitale.",
        note: "La regola del 72 è un'approssimazione: funziona bene tra il 4% e il 15% di rendimento annuo.",
        fields: [
            tradeField("Rendimento annuo %", 7),
            tradeField("Capitale", 10_000),
        ],
        compute: { v in
            let rate = max(0.1, v[0]), capital = v[1]
            let years = 72 / rate
            let exact = log(2) / log(1 + rate / 100)
            return [
                tradeOut("Anni (regola 72)", tradeNum(years, 1)),
                tradeOut("Anni (calcolo esatto)", tradeNum(exact, 1)),
                tradeOut("Capitale raddoppiato", tradeMoney(capital * 2)),
            ]
        }
    )

    static let rebalance = TradeLabSpec(
        key: "rebalance",
        title: "Ribilanciamento",
        subtitle: "Quanto spostare per tornare ai pesi target.",
        note: "Ribilanciare significa vendere ciò che è salito: è l'opposto dell'istinto, ed è il motivo per cui funziona.",
        fields: [
            tradeField("Valore asset A", 60_000),
            tradeField("Valore asset B", 40_000),
            tradeField("Target A %", 50),
        ],
        compute: { v in
            let a = max(0, v[0]), b = max(0, v[1]), target = min(100, max(0, v[2])) / 100
            let total = a + b
            let targetA = total * target
            let delta = targetA - a
            return [
                tradeOut("Totale", tradeMoney(total)),
                tradeOut("Peso attuale A", tradePct(tradeSafe(a, total) * 100, 1, signed: false)),
                tradeOut(delta >= 0 ? "Comprare A" : "Vendere A", tradeMoney(abs(delta)), tint: tradeColor(delta)),
                tradeOut("Peso B dopo", tradePct((1 - target) * 100, 1, signed: false)),
            ]
        }
    )

    static let feeImpact = TradeLabSpec(
        key: "feeImpact",
        title: "Impatto delle commissioni",
        subtitle: "Quanto costa davvero un fondo costoso.",
        note: "Un punto percentuale di costo annuo divora circa un quarto del capitale in trent'anni: sembra poco, non lo è.",
        fields: [
            tradeField("Capitale", 20_000),
            tradeField("Costo annuo %", 1.8),
            tradeField("Rendimento lordo %", 7),
            tradeField("Anni", 30),
        ],
        compute: { v in
            let capital = v[0], fee = v[1] / 100, gross = v[2] / 100, years = max(0, min(70, v[3]))
            let net = pow(1 + gross - fee, years) * capital
            let withoutFee = pow(1 + gross, years) * capital
            return [
                tradeOut("Capitale netto", tradeMoney(net)),
                tradeOut("Senza commissioni", tradeMoney(withoutFee)),
                tradeOut("Costo delle commissioni", tradeMoney(withoutFee - net), tint: Palette.negative),
                tradeOut("Quota persa", tradePct(tradeSafe(withoutFee - net, max(1, withoutFee)) * 100, 1, signed: false)),
            ]
        }
    )

    static let breakEven = TradeLabSpec(
        key: "breakEven",
        title: "Punto di pareggio",
        subtitle: "Quante unità servono per coprire i costi.",
        note: "Sotto il break-even ogni unità venduta aumenta la perdita: il margine di contribuzione deve essere positivo.",
        fields: [
            tradeField("Costi fissi", 40_000),
            tradeField("Prezzo di vendita", 120),
            tradeField("Costo variabile per unità", 70),
        ],
        compute: { v in
            let fixed = v[0], price = v[1], variable = v[2]
            let margin = price - variable
            let units = tradeSafe(fixed, margin)
            return [
                tradeOut("Margine per unità", tradeMoney(margin), tint: tradeColor(margin)),
                tradeOut("Unità di pareggio", tradeNum(units.rounded(.up), 0)),
                tradeOut("Ricavo di pareggio", tradeMoney(units.rounded(.up) * price)),
                tradeOut("Margine %", tradePct(tradeSafe(margin, max(0.0001, price)) * 100, 1, signed: false)),
            ]
        }
    )
}

// MARK: - Viste del catalogo (gruppi Free)

struct LabWorldIndicesView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.worldIndices) } }
struct LabMarketHoursView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.marketHours) } }
struct LabCrossListingView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.crossListing) } }
struct LabADRSpreadView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.adrSpread) } }
struct LabIndexWeightView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.indexWeight) } }
struct LabTradingSessionsView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.tradingSessions) } }
struct LabExchangeHolidaysView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.exchangeHolidays) } }
struct LabFXExposureView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.currencyExposure) } }
struct LabListingFeesView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.listingFees) } }
struct LabTickValueView: View { var body: some View { TradeLabScreen(spec: TradeLabWorld.tickValue) } }

struct LabPipValueView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.pipValue) } }
struct LabFXCrossView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxCross) } }
struct LabFXSwapView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxSwap) } }
struct LabFXMarginView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxMargin) } }
struct LabFXSpreadCostView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxSpreadCost) } }
struct LabFXCarryView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxCarry) } }
struct LabFXHedgeView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxHedge) } }
struct LabFXVolatilityView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxVolatility) } }
struct LabFXBoardView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxBoard) } }
struct LabFXPositionSizeView: View { var body: some View { TradeLabScreen(spec: TradeLabFX.fxPositionSize) } }

struct LabCrudeValueView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.crudeValue) } }
struct LabGoldWeightView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.goldWeight) } }
struct LabGasValueView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.gasValue) } }
struct LabContractNotionalView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.contractNotional) } }
struct LabMarginCallView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.marginCall) } }
struct LabBasisTradeView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.basisTrade) } }
struct LabCommodityCarryView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.commodityCarry) } }
struct LabCropRevenueView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.cropRevenue) } }
struct LabEnergyUnitCostView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.energyUnitCost) } }
struct LabCommodityBoardView: View { var body: some View { TradeLabScreen(spec: TradeLabCommodity.commodityBoard) } }

struct LabCompoundInterestView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.compound) } }
struct LabTradePositionSizeView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.positionSize) } }
struct LabDCAPlanView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.dcaPlan) } }
struct LabDividendYieldView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.dividendYield) } }
struct LabPERatioView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.peRatio) } }
struct LabPriceToBookView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.priceToBook) } }
struct LabRule72View: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.rule72) } }
struct LabPortfolioRebalanceView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.rebalance) } }
struct LabFeeImpactView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.feeImpact) } }
struct LabBreakEvenView: View { var body: some View { TradeLabScreen(spec: TradeLabInvesting.breakEven) } }
