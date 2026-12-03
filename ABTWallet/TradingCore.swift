import Foundation
import SwiftUI

// MARK: - Mercati del mondo

/// Le classi di strumenti che l'app copre oltre alle cripto.
enum TradeClass: String, CaseIterable, Codable, Identifiable, Hashable {
    case equity, etf, bond, fx, commodity, index, future, option

    var id: String { rawValue }

    var label: String {
        switch self {
        case .equity: return L10n.t("Azioni", "Stocks")
        case .etf: return L10n.t("ETF", "ETFs")
        case .bond: return L10n.t("Obbligazioni", "Bonds")
        case .fx: return L10n.t("Valute", "Currencies")
        case .commodity: return L10n.t("Materie prime", "Commodities")
        case .index: return L10n.t("Indici", "Indices")
        case .future: return L10n.t("Futures", "Futures")
        case .option: return L10n.t("Opzioni", "Options")
        }
    }

    var short: String {
        switch self {
        case .equity: return "AZ"
        case .etf: return "ETF"
        case .bond: return "BOND"
        case .fx: return "FX"
        case .commodity: return "CMD"
        case .index: return "IDX"
        case .future: return "FUT"
        case .option: return "OPT"
        }
    }

    var icon: String {
        switch self {
        case .equity: return "building.columns.fill"
        case .etf: return "square.stack.3d.up.fill"
        case .bond: return "doc.text.fill"
        case .fx: return "arrow.left.arrow.right"
        case .commodity: return "shippingbox.fill"
        case .index: return "chart.bar.fill"
        case .future: return "calendar.badge.clock"
        case .option: return "arrow.triangle.branch"
        }
    }

    /// Ampiezza tipica del movimento giornaliero, usata dal simulatore.
    var dailySwing: Double {
        switch self {
        case .equity: return 0.028
        case .etf: return 0.018
        case .bond: return 0.012
        case .fx: return 0.007
        case .commodity: return 0.030
        case .index: return 0.014
        case .future: return 0.022
        case .option: return 0.090
        }
    }
}

enum TradeRegion: String, CaseIterable, Codable, Identifiable, Hashable {
    case americas, europe, asiaPacific, middleEastAfrica

    var id: String { rawValue }

    var label: String {
        switch self {
        case .americas: return L10n.t("Americhe", "Americas")
        case .europe: return L10n.t("Europa", "Europe")
        case .asiaPacific: return L10n.t("Asia e Pacifico", "Asia-Pacific")
        case .middleEastAfrica: return L10n.t("Medio Oriente e Africa", "Middle East & Africa")
        }
    }
}

/// Una piazza di quotazione reale, con orario di sessione espresso in UTC.
struct TradeExchange: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let city: String
    let country: String
    let region: TradeRegion
    let currency: String
    /// Ora di apertura in UTC (es. 14.5 = 14:30).
    let openUTC: Double
    /// Ora di chiusura in UTC.
    let closeUTC: Double
    /// Offset del fuso locale rispetto a UTC, solo per mostrare l'orario locale.
    let utcOffset: Double
    let tzLabel: String

    var sessionLabel: String {
        func clock(_ hour: Double) -> String {
            let h = Int(hour.rounded(.down)) % 24
            let m = Int(((hour - hour.rounded(.down)) * 60).rounded())
            return String(format: "%02d:%02d", h, m)
        }
        return clock(openUTC + utcOffset) + "–" + clock(closeUTC + utcOffset) + " " + tzLabel
    }

    /// Chiusure fisse comuni alle principali piazze: evita di mostrare
    /// "aperta" nei giorni di festa anche quando il calendario settimanale
    /// direbbe il contrario.
    private static let fixedClosures: Set<String> = ["1-1", "5-1", "7-4", "12-25", "12-26"]

    func isOpen(at date: Date = Date()) -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC") ?? .current
        let weekday = cal.component(.weekday, from: date)
        if weekday == 1 || weekday == 7 { return false }
        let dayComps = cal.dateComponents([.month, .day], from: date)
        if let month = dayComps.month, let day = dayComps.day,
           Self.fixedClosures.contains("\(month)-\(day)") { return false }
        let comps = cal.dateComponents([.hour, .minute], from: date)
        let now = Double(comps.hour ?? 0) + Double(comps.minute ?? 0) / 60
        if closeUTC > openUTC {
            return now >= openUTC && now < closeUTC
        }
        // Sessioni che scavalcano la mezzanotte UTC (es. Asia).
        return now >= openUTC || now < closeUTC
    }
}

// MARK: - Strumenti

struct TradeInstrument: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let klass: TradeClass
    let exchangeID: String
    let currency: String
    /// Prezzo di riferimento (chiusura precedente) usato dal simulatore.
    let basePrice: Double
    let marketCap: Double
    /// Moltiplicatore del contratto per futures e opzioni.
    let lot: Double
    /// Unità visualizzata: valuta, "%" per i rendimenti, "pt" per gli indici.
    let unit: String
    let strike: Double?
    let isCall: Bool?
    let summary: String

    var symbol: String { id }

    var exchange: TradeExchange? {
        TradeExchanges.all.first(where: { $0.id == exchangeID })
    }

    var isYield: Bool { unit == "%" }

    func price(now: Date = Date()) -> Double {
        TradeMarketData.price(for: self, now: now)
    }

    func changePercent(now: Date = Date()) -> Double {
        let p = price(now: now)
        guard basePrice > 0 else { return 0 }
        return (p / basePrice - 1) * 100
    }
}

enum TradeExchanges {
    static let all: [TradeExchange] = [
        // Americhe
        TradeExchange(id: "XNYS", name: "New York Stock Exchange", city: "New York", country: "Stati Uniti", region: .americas, currency: "USD", openUTC: 14.5, closeUTC: 21, utcOffset: -5, tzLabel: "ET"),
        TradeExchange(id: "XNAS", name: "Nasdaq", city: "New York", country: "Stati Uniti", region: .americas, currency: "USD", openUTC: 14.5, closeUTC: 21, utcOffset: -5, tzLabel: "ET"),
        TradeExchange(id: "ARCX", name: "NYSE Arca", city: "New York", country: "Stati Uniti", region: .americas, currency: "USD", openUTC: 14.5, closeUTC: 21, utcOffset: -5, tzLabel: "ET"),
        TradeExchange(id: "CBOE", name: "Cboe Options", city: "Chicago", country: "Stati Uniti", region: .americas, currency: "USD", openUTC: 14.5, closeUTC: 21.25, utcOffset: -6, tzLabel: "CT"),
        TradeExchange(id: "CME", name: "CME Group", city: "Chicago", country: "Stati Uniti", region: .americas, currency: "USD", openUTC: 23, closeUTC: 22, utcOffset: -6, tzLabel: "CT"),
        TradeExchange(id: "XTSE", name: "Toronto Stock Exchange", city: "Toronto", country: "Canada", region: .americas, currency: "CAD", openUTC: 14.5, closeUTC: 21, utcOffset: -5, tzLabel: "ET"),
        TradeExchange(id: "XBSP", name: "B3", city: "San Paolo", country: "Brasile", region: .americas, currency: "BRL", openUTC: 13, closeUTC: 20, utcOffset: -3, tzLabel: "BRT"),
        TradeExchange(id: "XMEX", name: "Bolsa Mexicana", city: "Città del Messico", country: "Messico", region: .americas, currency: "MXN", openUTC: 14.5, closeUTC: 21, utcOffset: -6, tzLabel: "CST"),
        TradeExchange(id: "XBUE", name: "Bolsa de Comercio", city: "Buenos Aires", country: "Argentina", region: .americas, currency: "ARS", openUTC: 13, closeUTC: 20, utcOffset: -3, tzLabel: "ART"),
        TradeExchange(id: "XSGO", name: "Bolsa de Santiago", city: "Santiago", country: "Cile", region: .americas, currency: "CLP", openUTC: 13.5, closeUTC: 20, utcOffset: -4, tzLabel: "CLT"),
        // Europa
        TradeExchange(id: "XETR", name: "Xetra", city: "Francoforte", country: "Germania", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XLON", name: "London Stock Exchange", city: "Londra", country: "Regno Unito", region: .europe, currency: "GBP", openUTC: 8, closeUTC: 16.5, utcOffset: 0, tzLabel: "GMT"),
        TradeExchange(id: "XPAR", name: "Euronext Paris", city: "Parigi", country: "Francia", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XAMS", name: "Euronext Amsterdam", city: "Amsterdam", country: "Paesi Bassi", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XBRU", name: "Euronext Brussels", city: "Bruxelles", country: "Belgio", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XLIS", name: "Euronext Lisbon", city: "Lisbona", country: "Portogallo", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 0, tzLabel: "WET"),
        TradeExchange(id: "XMIL", name: "Borsa Italiana", city: "Milano", country: "Italia", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XMAD", name: "Bolsa de Madrid", city: "Madrid", country: "Spagna", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XSWX", name: "SIX Swiss Exchange", city: "Zurigo", country: "Svizzera", region: .europe, currency: "CHF", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XSTO", name: "Nasdaq Stockholm", city: "Stoccolma", country: "Svezia", region: .europe, currency: "SEK", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XCSE", name: "Nasdaq Copenhagen", city: "Copenaghen", country: "Danimarca", region: .europe, currency: "DKK", openUTC: 7, closeUTC: 15, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XOSL", name: "Oslo Børs", city: "Oslo", country: "Norvegia", region: .europe, currency: "NOK", openUTC: 7, closeUTC: 15, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XHEL", name: "Nasdaq Helsinki", city: "Helsinki", country: "Finlandia", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 2, tzLabel: "EET"),
        TradeExchange(id: "XWAR", name: "GPW Varsavia", city: "Varsavia", country: "Polonia", region: .europe, currency: "PLN", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XPRA", name: "Prague Stock Exchange", city: "Praga", country: "Cechia", region: .europe, currency: "CZK", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XBUD", name: "Budapest Stock Exchange", city: "Budapest", country: "Ungheria", region: .europe, currency: "HUF", openUTC: 7, closeUTC: 15.5, utcOffset: 1, tzLabel: "CET"),
        TradeExchange(id: "XATH", name: "Athens Exchange", city: "Atene", country: "Grecia", region: .europe, currency: "EUR", openUTC: 7, closeUTC: 15.5, utcOffset: 2, tzLabel: "EET"),
        TradeExchange(id: "XIST", name: "Borsa Istanbul", city: "Istanbul", country: "Turchia", region: .europe, currency: "TRY", openUTC: 7, closeUTC: 15, utcOffset: 3, tzLabel: "TRT"),
        // Asia e Pacifico
        TradeExchange(id: "XTKS", name: "Tokyo Stock Exchange", city: "Tokyo", country: "Giappone", region: .asiaPacific, currency: "JPY", openUTC: 0, closeUTC: 6, utcOffset: 9, tzLabel: "JST"),
        TradeExchange(id: "XOSE", name: "Osaka Exchange", city: "Osaka", country: "Giappone", region: .asiaPacific, currency: "JPY", openUTC: 0, closeUTC: 6, utcOffset: 9, tzLabel: "JST"),
        TradeExchange(id: "XHKG", name: "Hong Kong Exchange", city: "Hong Kong", country: "Cina", region: .asiaPacific, currency: "HKD", openUTC: 1.5, closeUTC: 8, utcOffset: 8, tzLabel: "HKT"),
        TradeExchange(id: "XSHG", name: "Shanghai Stock Exchange", city: "Shanghai", country: "Cina", region: .asiaPacific, currency: "CNY", openUTC: 1.5, closeUTC: 7, utcOffset: 8, tzLabel: "CST"),
        TradeExchange(id: "XSHE", name: "Shenzhen Stock Exchange", city: "Shenzhen", country: "Cina", region: .asiaPacific, currency: "CNY", openUTC: 1.5, closeUTC: 7, utcOffset: 8, tzLabel: "CST"),
        TradeExchange(id: "XTAI", name: "Taiwan Stock Exchange", city: "Taipei", country: "Taiwan", region: .asiaPacific, currency: "TWD", openUTC: 1, closeUTC: 5.5, utcOffset: 8, tzLabel: "TST"),
        TradeExchange(id: "XKRX", name: "Korea Exchange", city: "Seul", country: "Corea del Sud", region: .asiaPacific, currency: "KRW", openUTC: 0, closeUTC: 6.5, utcOffset: 9, tzLabel: "KST"),
        TradeExchange(id: "XNSE", name: "National Stock Exchange", city: "Mumbai", country: "India", region: .asiaPacific, currency: "INR", openUTC: 3.75, closeUTC: 10, utcOffset: 5.5, tzLabel: "IST"),
        TradeExchange(id: "XBOM", name: "BSE", city: "Mumbai", country: "India", region: .asiaPacific, currency: "INR", openUTC: 3.75, closeUTC: 10, utcOffset: 5.5, tzLabel: "IST"),
        TradeExchange(id: "XASX", name: "Australian Securities Exchange", city: "Sydney", country: "Australia", region: .asiaPacific, currency: "AUD", openUTC: 0, closeUTC: 6, utcOffset: 10, tzLabel: "AET"),
        TradeExchange(id: "XNZE", name: "New Zealand Exchange", city: "Wellington", country: "Nuova Zelanda", region: .asiaPacific, currency: "NZD", openUTC: 22, closeUTC: 4.75, utcOffset: 12, tzLabel: "NZT"),
        TradeExchange(id: "XSES", name: "Singapore Exchange", city: "Singapore", country: "Singapore", region: .asiaPacific, currency: "SGD", openUTC: 1, closeUTC: 9, utcOffset: 8, tzLabel: "SGT"),
        TradeExchange(id: "XKLS", name: "Bursa Malaysia", city: "Kuala Lumpur", country: "Malaysia", region: .asiaPacific, currency: "MYR", openUTC: 1, closeUTC: 9, utcOffset: 8, tzLabel: "MYT"),
        TradeExchange(id: "XIDX", name: "Indonesia Stock Exchange", city: "Giacarta", country: "Indonesia", region: .asiaPacific, currency: "IDR", openUTC: 2, closeUTC: 9, utcOffset: 7, tzLabel: "WIB"),
        TradeExchange(id: "XSET", name: "Stock Exchange of Thailand", city: "Bangkok", country: "Thailandia", region: .asiaPacific, currency: "THB", openUTC: 3, closeUTC: 10, utcOffset: 7, tzLabel: "ICT"),
        TradeExchange(id: "XPHI", name: "Philippine Stock Exchange", city: "Manila", country: "Filippine", region: .asiaPacific, currency: "PHP", openUTC: 1.5, closeUTC: 7, utcOffset: 8, tzLabel: "PHT"),
        // Medio Oriente e Africa
        TradeExchange(id: "XDFM", name: "Dubai Financial Market", city: "Dubai", country: "Emirati Arabi", region: .middleEastAfrica, currency: "AED", openUTC: 6, closeUTC: 10, utcOffset: 4, tzLabel: "GST"),
        TradeExchange(id: "XADS", name: "Abu Dhabi Securities Exchange", city: "Abu Dhabi", country: "Emirati Arabi", region: .middleEastAfrica, currency: "AED", openUTC: 6, closeUTC: 10, utcOffset: 4, tzLabel: "GST"),
        TradeExchange(id: "XSAU", name: "Saudi Exchange", city: "Riad", country: "Arabia Saudita", region: .middleEastAfrica, currency: "SAR", openUTC: 7, closeUTC: 12, utcOffset: 3, tzLabel: "AST"),
        TradeExchange(id: "XTAE", name: "Tel Aviv Stock Exchange", city: "Tel Aviv", country: "Israele", region: .middleEastAfrica, currency: "ILS", openUTC: 7, closeUTC: 14.5, utcOffset: 2, tzLabel: "IST"),
        TradeExchange(id: "XJSE", name: "Johannesburg Stock Exchange", city: "Johannesburg", country: "Sudafrica", region: .middleEastAfrica, currency: "ZAR", openUTC: 7, closeUTC: 15, utcOffset: 2, tzLabel: "SAST"),
        TradeExchange(id: "XCAI", name: "Egyptian Exchange", city: "Il Cairo", country: "Egitto", region: .middleEastAfrica, currency: "EGP", openUTC: 8, closeUTC: 13, utcOffset: 2, tzLabel: "EET"),
        TradeExchange(id: "XNBO", name: "Nairobi Securities Exchange", city: "Nairobi", country: "Kenya", region: .middleEastAfrica, currency: "KES", openUTC: 6, closeUTC: 12, utcOffset: 3, tzLabel: "EAT"),
        TradeExchange(id: "XLAG", name: "Nigerian Exchange", city: "Lagos", country: "Nigeria", region: .middleEastAfrica, currency: "NGN", openUTC: 9, closeUTC: 14, utcOffset: 1, tzLabel: "WAT"),
    ]

    static func exchange(_ id: String) -> TradeExchange? {
        all.first(where: { $0.id == id })
    }

    static func exchanges(in region: TradeRegion) -> [TradeExchange] {
        all.filter { $0.region == region }
    }
}

enum TradeUniverse {
    private static func item(_ id: String, _ name: String, _ klass: TradeClass, _ exchange: String, _ currency: String, _ price: Double, _ summary: String, cap: Double = 0, lot: Double = 1, unit: String? = nil, strike: Double? = nil, isCall: Bool? = nil) -> TradeInstrument {
        TradeInstrument(
            id: id,
            name: name,
            klass: klass,
            exchangeID: exchange,
            currency: currency,
            basePrice: price,
            marketCap: cap,
            lot: lot,
            unit: unit ?? currency,
            strike: strike,
            isCall: isCall,
            summary: summary
        )
    }

    static let all: [TradeInstrument] = [
        // Indici mondiali
        item("SPX", "S&P 500", .index, "CME", "USD", 6100, "I 500 maggiori titoli statunitensi", unit: "pt"),
        item("NDX", "Nasdaq 100", .index, "XNAS", "USD", 21500, "Le 100 maggiori società non finanziarie del Nasdaq", unit: "pt"),
        item("DJI", "Dow Jones 30", .index, "XNYS", "USD", 44500, "Trenta blue chip statunitensi", unit: "pt"),
        item("RUT", "Russell 2000", .index, "CME", "USD", 2350, "Le small cap americane", unit: "pt"),
        item("SPXB", "S&P 500 Equal Weight", .index, "ARCX", "USD", 7800, "S&P 500 a pesi uguali", unit: "pt"),
        item("UKX", "FTSE 100", .index, "XLON", "GBP", 8300, "Le 100 maggiori società britanniche", unit: "pt"),
        item("DAX", "DAX 40", .index, "XETR", "EUR", 19500, "Le 40 maggiori società tedesche", unit: "pt"),
        item("CAC", "CAC 40", .index, "XPAR", "EUR", 7600, "Le 40 maggiori società francesi", unit: "pt"),
        item("FTSEMIB", "FTSE MIB", .index, "XMIL", "EUR", 34500, "Le 40 maggiori società italiane", unit: "pt"),
        item("IBEX", "IBEX 35", .index, "XMAD", "EUR", 11800, "Le 35 maggiori società spagnole", unit: "pt"),
        item("AEX", "AEX", .index, "XAMS", "EUR", 900, "Le 25 maggiori società olandesi", unit: "pt"),
        item("SMI", "Swiss Market Index", .index, "XSWX", "CHF", 12200, "Le 20 maggiori società svizzere", unit: "pt"),
        item("SX5E", "Euro Stoxx 50", .index, "XETR", "EUR", 5000, "Le 50 blue chip dell'eurozona", unit: "pt"),
        item("N225", "Nikkei 225", .index, "XTKS", "JPY", 39500, "Le 225 maggiori società giapponesi", unit: "pt"),
        item("TOPIX", "TOPIX", .index, "XTKS", "JPY", 2750, "Tutto il mercato giapponese", unit: "pt"),
        item("HSI", "Hang Seng", .index, "XHKG", "HKD", 19500, "Le maggiori società di Hong Kong", unit: "pt"),
        item("SHCOMP", "Shanghai Composite", .index, "XSHG", "CNY", 3300, "Tutte le società di Shanghai", unit: "pt"),
        item("SENSEX", "BSE Sensex", .index, "XBOM", "INR", 81000, "Le 30 maggiori società indiane", unit: "pt"),
        item("NIFTY", "Nifty 50", .index, "XNSE", "INR", 24700, "Le 50 maggiori società indiane", unit: "pt"),
        item("ASX200", "S&P/ASX 200", .index, "XASX", "AUD", 8300, "Le 200 maggiori società australiane", unit: "pt"),
        item("TSX", "S&P/TSX", .index, "XTSE", "CAD", 24500, "Le maggiori società canadesi", unit: "pt"),
        item("BVSP", "Bovespa", .index, "XBSP", "BRL", 130000, "Le maggiori società brasiliane", unit: "pt"),
        item("KOSPI", "KOSPI", .index, "XKRX", "KRW", 2600, "Tutto il mercato coreano", unit: "pt"),
        item("STOXX", "Stoxx Europe 600", .index, "XETR", "EUR", 520, "Le 600 maggiori società europee", unit: "pt"),

        // Azioni
        item("AAPL", "Apple", .equity, "XNAS", "USD", 235, "iPhone, servizi e wearables", cap: 3_550_000_000_000),
        item("MSFT", "Microsoft", .equity, "XNAS", "USD", 430, "Cloud, software e AI", cap: 3_200_000_000_000),
        item("NVDA", "NVIDIA", .equity, "XNAS", "USD", 140, "Acceleratori per l'intelligenza artificiale", cap: 3_400_000_000_000),
        item("AMZN", "Amazon", .equity, "XNAS", "USD", 205, "E-commerce e cloud AWS", cap: 2_100_000_000_000),
        item("GOOGL", "Alphabet", .equity, "XNAS", "USD", 175, "Ricerca, pubblicità e cloud", cap: 2_150_000_000_000),
        item("META", "Meta Platforms", .equity, "XNAS", "USD", 590, "Social e realtà virtuale", cap: 1_500_000_000_000),
        item("TSLA", "Tesla", .equity, "XNAS", "USD", 250, "Auto elettriche ed energia", cap: 800_000_000_000),
        item("BRKB", "Berkshire Hathaway B", .equity, "XNYS", "USD", 470, "Holding di Warren Buffett", cap: 1_020_000_000_000),
        item("JPM", "JPMorgan Chase", .equity, "XNYS", "USD", 240, "La maggiore banca statunitense", cap: 690_000_000_000),
        item("V", "Visa", .equity, "XNYS", "USD", 300, "Rete di pagamenti globale", cap: 590_000_000_000),
        item("JNJ", "Johnson & Johnson", .equity, "XNYS", "USD", 155, "Farmaceutica e dispositivi medici", cap: 375_000_000_000),
        item("WMT", "Walmart", .equity, "XNYS", "USD", 90, "La maggiore catena retail", cap: 725_000_000_000),
        item("PG", "Procter & Gamble", .equity, "XNYS", "USD", 170, "Beni di consumo", cap: 400_000_000_000),
        item("XOM", "Exxon Mobil", .equity, "XNYS", "USD", 115, "Petrolio e gas", cap: 505_000_000_000),
        item("UNH", "UnitedHealth", .equity, "XNYS", "USD", 590, "Assicurazione sanitaria", cap: 545_000_000_000),
        item("MA", "Mastercard", .equity, "XNYS", "USD", 520, "Pagamenti elettronici", cap: 480_000_000_000),
        item("HD", "Home Depot", .equity, "XNYS", "USD", 400, "Bricolage e casa", cap: 395_000_000_000),
        item("KO", "Coca-Cola", .equity, "XNYS", "USD", 63, "Bevande", cap: 270_000_000_000),
        item("PEP", "PepsiCo", .equity, "XNAS", "USD", 165, "Bevande e snack", cap: 225_000_000_000),
        item("COST", "Costco", .equity, "XNAS", "USD", 900, "Grande distribuzione", cap: 400_000_000_000),
        item("ORCL", "Oracle", .equity, "XNYS", "USD", 175, "Database e cloud", cap: 480_000_000_000),
        item("CRM", "Salesforce", .equity, "XNYS", "USD", 330, "CRM in cloud", cap: 315_000_000_000),
        item("ADBE", "Adobe", .equity, "XNAS", "USD", 520, "Creatività e documenti", cap: 230_000_000_000),
        item("NFLX", "Netflix", .equity, "XNAS", "USD", 780, "Streaming", cap: 330_000_000_000),
        item("AMD", "AMD", .equity, "XNAS", "USD", 160, "Processori e GPU", cap: 260_000_000_000),
        item("INTC", "Intel", .equity, "XNAS", "USD", 25, "Semiconduttori", cap: 105_000_000_000),
        item("TSM", "TSMC", .equity, "XNYS", "USD", 190, "Fonderie di semiconduttori", cap: 980_000_000_000),
        item("ASML", "ASML", .equity, "XAMS", "EUR", 700, "Litografia per chip", cap: 275_000_000_000),
        item("SAP", "SAP", .equity, "XETR", "EUR", 230, "Software gestionale", cap: 270_000_000_000),
        item("MC", "LVMH", .equity, "XPAR", "EUR", 640, "Lusso", cap: 320_000_000_000),
        item("NESN", "Nestlé", .equity, "XSWX", "CHF", 85, "Alimentari", cap: 220_000_000_000),
        item("NOVOB", "Novo Nordisk", .equity, "XCSE", "DKK", 620, "Farmaceutica", cap: 290_000_000_000),
        item("AZN", "AstraZeneca", .equity, "XLON", "GBP", 120, "Farmaceutica", cap: 185_000_000_000),
        item("SHEL", "Shell", .equity, "XLON", "GBP", 26, "Energia", cap: 165_000_000_000),
        item("BP", "BP", .equity, "XLON", "GBP", 4, "Energia", cap: 65_000_000_000),
        item("HSBA", "HSBC", .equity, "XLON", "GBP", 7, "Banca globale", cap: 130_000_000_000),
        item("ENI", "Eni", .equity, "XMIL", "EUR", 14, "Energia", cap: 45_000_000_000),
        item("UCG", "UniCredit", .equity, "XMIL", "EUR", 42, "Banca", cap: 62_000_000_000),
        item("ENEL", "Enel", .equity, "XMIL", "EUR", 8, "Utility", cap: 78_000_000_000),
        item("TM", "Toyota", .equity, "XTKS", "JPY", 2700, "Auto", cap: 240_000_000_000),
        item("SONY", "Sony", .equity, "XTKS", "JPY", 2900, "Elettronica e entertainment", cap: 115_000_000_000),
        item("BABA", "Alibaba", .equity, "XHKG", "HKD", 85, "E-commerce asiatico", cap: 165_000_000_000),
        item("TCEHY", "Tencent", .equity, "XHKG", "HKD", 420, "Internet e gaming", cap: 420_000_000_000),
        item("RELIANCE", "Reliance Industries", .equity, "XNSE", "INR", 2900, "Conglomerato indiano", cap: 200_000_000_000),

        // ETF
        item("SPY", "SPDR S&P 500", .etf, "ARCX", "USD", 610, "ETF sull'indice S&P 500", cap: 650_000_000_000),
        item("QQQ", "Invesco Nasdaq 100", .etf, "XNAS", "USD", 520, "ETF sul Nasdaq 100", cap: 320_000_000_000),
        item("IWM", "iShares Russell 2000", .etf, "ARCX", "USD", 230, "ETF sulle small cap USA", cap: 68_000_000_000),
        item("EFA", "iShares MSCI EAFE", .etf, "ARCX", "USD", 80, "Europa, Asia e Australia", cap: 55_000_000_000),
        item("EEM", "iShares MSCI Emerging", .etf, "ARCX", "USD", 45, "Mercati emergenti", cap: 18_000_000_000),
        item("VTI", "Vanguard Total Market", .etf, "ARCX", "USD", 300, "Tutto il mercato americano", cap: 450_000_000_000),
        item("GLD", "SPDR Gold Shares", .etf, "ARCX", "USD", 245, "Oro fisico", cap: 75_000_000_000),
        item("SLV", "iShares Silver", .etf, "ARCX", "USD", 28, "Argento fisico", cap: 15_000_000_000),
        item("USO", "United States Oil", .etf, "ARCX", "USD", 75, "Futures sul petrolio", cap: 1_200_000_000),
        item("TLT", "iShares 20+ Treasury", .etf, "XNAS", "USD", 90, "Titoli di Stato USA lunghi", cap: 50_000_000_000),
        item("HYG", "iShares High Yield", .etf, "ARCX", "USD", 79, "Obbligazioni ad alto rendimento", cap: 16_000_000_000),
        item("ARKK", "ARK Innovation", .etf, "ARCX", "USD", 55, "Innovazione tecnologica", cap: 6_000_000_000),

        // Obbligazioni: il prezzo è il rendimento in percentuale
        item("US10Y", "Treasury USA 10 anni", .bond, "CME", "USD", 4.2, "Rendimento del decennale americano", unit: "%"),
        item("US2Y", "Treasury USA 2 anni", .bond, "CME", "USD", 3.9, "Rendimento del biennale americano", unit: "%"),
        item("BUND10", "Bund tedesco 10 anni", .bond, "XETR", "EUR", 2.3, "Rendimento del decennale tedesco", unit: "%"),
        item("BTP10", "BTP italiano 10 anni", .bond, "XMIL", "EUR", 3.6, "Rendimento del decennale italiano", unit: "%"),
        item("GILT10", "Gilt britannico 10 anni", .bond, "XLON", "GBP", 4.1, "Rendimento del decennale britannico", unit: "%"),
        item("JGB10", "JGB giapponese 10 anni", .bond, "XTKS", "JPY", 1.0, "Rendimento del decennale giapponese", unit: "%"),
        item("CORPIG", "Corporate Investment Grade", .bond, "XNYS", "USD", 5.1, "Rendimento del credito investment grade", unit: "%"),
        item("CORPHY", "Corporate High Yield", .bond, "XNYS", "USD", 7.4, "Rendimento del credito high yield", unit: "%"),

        // Valute
        item("EURUSD", "Euro / Dollaro", .fx, "XNYS", "USD", 1.09, "Coppia principale del mercato FX", unit: "rate"),
        item("GBPUSD", "Sterlina / Dollaro", .fx, "XNYS", "USD", 1.28, "Cable", unit: "rate"),
        item("USDJPY", "Dollaro / Yen", .fx, "XTKS", "JPY", 150, "Coppia più liquida in Asia", unit: "rate"),
        item("USDCHF", "Dollaro / Franco", .fx, "XSWX", "CHF", 0.88, "Coppia difensiva", unit: "rate"),
        item("AUDUSD", "Dollaro australiano / USD", .fx, "XASX", "USD", 0.66, "Coppia delle materie prime", unit: "rate"),
        item("USDCAD", "Dollaro USA / Canadese", .fx, "XTSE", "CAD", 1.36, "Coppia del petrolio", unit: "rate"),
        item("NZDUSD", "Dollaro neozelandese / USD", .fx, "XNZE", "USD", 0.61, "Coppia del Pacifico", unit: "rate"),
        item("EURGBP", "Euro / Sterlina", .fx, "XLON", "GBP", 0.85, "Crocetta europea", unit: "rate"),
        item("EURJPY", "Euro / Yen", .fx, "XTKS", "JPY", 163, "Crocetta europea", unit: "rate"),
        item("EURCHF", "Euro / Franco", .fx, "XSWX", "CHF", 0.96, "Crocetta europea", unit: "rate"),
        item("USDCNH", "Dollaro / Yuan offshore", .fx, "XHKG", "CNH", 7.2, "Coppia asiatica", unit: "rate"),
        item("USDMXN", "Dollaro / Peso messicano", .fx, "XMEX", "MXN", 17.5, "Coppia emergente", unit: "rate"),
        item("USDINR", "Dollaro / Rupia indiana", .fx, "XNSE", "INR", 84, "Coppia emergente", unit: "rate"),
        item("USDTRY", "Dollaro / Lira turca", .fx, "XIST", "TRY", 34, "Coppia emergente", unit: "rate"),

        // Materie prime
        item("XAUUSD", "Oro", .commodity, "CME", "USD", 2650, "Metallo prezioso per oncia", unit: "USD/oz"),
        item("XAGUSD", "Argento", .commodity, "CME", "USD", 31, "Metallo prezioso per oncia", unit: "USD/oz"),
        item("CL", "Petrolio WTI", .commodity, "CME", "USD", 78, "Greggio americano per barile", lot: 1000, unit: "USD/bbl"),
        item("BRN", "Petrolio Brent", .commodity, "XLON", "USD", 82, "Greggio del Mare del Nord", lot: 1000, unit: "USD/bbl"),
        item("NG", "Gas naturale", .commodity, "CME", "USD", 2.9, "Henry Hub per MMBtu", lot: 10000, unit: "USD/MMBtu"),
        item("HG", "Rame", .commodity, "CME", "USD", 4.2, "Rame per libbra", lot: 25000, unit: "USD/lb"),
        item("ZC", "Mais", .commodity, "CME", "USD", 4.30, "Mais per bushel", lot: 5000, unit: "USD/bu"),
        item("ZW", "Frumento", .commodity, "CME", "USD", 5.70, "Frumento per bushel", lot: 5000, unit: "USD/bu"),
        item("ZS", "Soia", .commodity, "CME", "USD", 9.90, "Soia per bushel", lot: 5000, unit: "USD/bu"),
        item("KC", "Caffè", .commodity, "CME", "USD", 2.50, "Caffè arabica per libbra", lot: 37500, unit: "USD/lb"),
        item("CC", "Cacao", .commodity, "CME", "USD", 7200, "Cacao per tonnellata", lot: 10, unit: "USD/t"),
        item("SB", "Zucchero", .commodity, "CME", "USD", 21, "Zucchero per libbra", lot: 112000, unit: "cent/lb"),

        // Futures
        item("ES", "E-mini S&P 500", .future, "CME", "USD", 6100, "Future sul S&P 500", lot: 50, unit: "pt"),
        item("NQ", "E-mini Nasdaq 100", .future, "CME", "USD", 21500, "Future sul Nasdaq 100", lot: 20, unit: "pt"),
        item("YM", "E-mini Dow", .future, "CME", "USD", 44500, "Future sul Dow Jones", lot: 5, unit: "pt"),
        item("RTY", "E-mini Russell", .future, "CME", "USD", 2350, "Future sul Russell 2000", lot: 50, unit: "pt"),
        item("FDAX", "DAX Future", .future, "XETR", "EUR", 19500, "Future sul DAX", lot: 25, unit: "pt"),
        item("FESX", "Euro Stoxx 50 Future", .future, "XETR", "EUR", 5000, "Future sull'Euro Stoxx 50", lot: 50, unit: "pt"),
        item("CLF", "WTI Future", .future, "CME", "USD", 78, "Future sul greggio WTI", lot: 1000, unit: "USD/bbl"),
        item("GC", "Gold Future", .future, "CME", "USD", 2650, "Future sull'oro", lot: 100, unit: "USD/oz"),
        item("ZB", "T-Bond Future", .future, "CME", "USD", 118, "Future sul trentennale USA", lot: 1000, unit: "pt"),
        item("6E", "Euro FX Future", .future, "CME", "USD", 1.09, "Future sull'euro", lot: 125000, unit: "rate"),

        // Opzioni
        item("AAPL_C240", "Apple 240 Call", .option, "CBOE", "USD", 6.2, "Opzione call su Apple, scadenza 30 giorni", lot: 100, strike: 240, isCall: true),
        item("AAPL_P220", "Apple 220 Put", .option, "CBOE", "USD", 4.8, "Opzione put su Apple, scadenza 30 giorni", lot: 100, strike: 220, isCall: false),
        item("NVDA_C150", "NVIDIA 150 Call", .option, "CBOE", "USD", 7.4, "Opzione call su NVIDIA, scadenza 30 giorni", lot: 100, strike: 150, isCall: true),
        item("TSLA_P230", "Tesla 230 Put", .option, "CBOE", "USD", 9.1, "Opzione put su Tesla, scadenza 30 giorni", lot: 100, strike: 230, isCall: false),
        item("SPX_C6200", "S&P 500 6200 Call", .option, "CBOE", "USD", 48, "Opzione call sull'S&P 500", lot: 100, strike: 6200, isCall: true),
        item("SPX_P6000", "S&P 500 6000 Put", .option, "CBOE", "USD", 41, "Opzione put sull'S&P 500", lot: 100, strike: 6000, isCall: false),
    ]

    static func instruments(_ klass: TradeClass) -> [TradeInstrument] {
        all.filter { $0.klass == klass }
    }

    static func instruments(in region: TradeRegion) -> [TradeInstrument] {
        all.filter { $0.exchange?.region == region }
    }

    static func instrument(_ id: String) -> TradeInstrument? {
        all.first(where: { $0.id == id })
    }

    static var indices: [TradeInstrument] { instruments(.index) }
    static var equities: [TradeInstrument] { instruments(.equity) }
}

// MARK: - Prezzi simulati

/// Prezzi deterministici: identici per tutti i dispositivi nello stesso minuto,
/// così la watchlist e il portafoglio non ballano a ogni ridisegno.
enum TradeMarketData {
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

    static func dayKey(_ date: Date = Date()) -> Int {
        Int(date.timeIntervalSince1970 / 86_400)
    }

    static func minuteKey(_ date: Date = Date()) -> Int {
        Int(date.timeIntervalSince1970 / 120)
    }

    static func price(for instrument: TradeInstrument, now: Date = Date()) -> Double {
        let day = unit("\(instrument.id)-\(dayKey(now))-day") - 0.5
        let intraday = unit("\(instrument.id)-\(minuteKey(now))-tick") - 0.5
        let swing = instrument.klass.dailySwing
        let factor = 1 + day * swing + intraday * swing * 0.22
        let price = instrument.basePrice * factor
        if instrument.klass == .bond {
            return max(0.05, price)
        }
        return max(0.0001, price)
    }

    /// Serie storica sintetica ma stabile nella giornata, per i grafici.
    static func series(for instrument: TradeInstrument, points: Int = 48, now: Date = Date()) -> [Double] {
        guard points > 1 else { return [price(for: instrument, now: now)] }
        var values: [Double] = []
        let swing = instrument.klass.dailySwing
        var level = instrument.basePrice
        for index in 0..<points {
            let step = unit("\(instrument.id)-\(dayKey(now))-\(index)") - 0.5
            level = max(instrument.basePrice * 0.55, level * (1 + step * swing * 0.35))
            values.append(level)
        }
        if let last = values.last, last > 0 {
            let target = price(for: instrument, now: now)
            let scale = target / last
            values = values.map { $0 * scale }
        }
        return values
    }

    static func change(for instrument: TradeInstrument, now: Date = Date()) -> Double {
        instrument.changePercent(now: now)
    }
}

// MARK: - Conto di trading simulato

enum TradeSide: String, Codable, CaseIterable, Identifiable {
    case buy, sell

    var id: String { rawValue }
    var label: String { self == .buy ? L10n.t("Compra", "Buy") : L10n.t("Vendi", "Sell") }
    var tint: Color { self == .buy ? Palette.positive : Palette.negative }
}

enum TradeOrderType: String, Codable, CaseIterable, Identifiable {
    case market, limit, stop

    var id: String { rawValue }

    var label: String {
        switch self {
        case .market: return L10n.t("Mercato", "Market")
        case .limit: return L10n.t("Limite", "Limit")
        case .stop: return L10n.t("Stop", "Stop")
        }
    }
}

enum TradeOrderStatus: String, Codable {
    case open, filled, cancelled
}

struct TradePosition: Identifiable, Codable, Hashable {
    var id: String
    var symbol: String
    var name: String
    var klass: TradeClass
    var currency: String
    var quantity: Double
    var averagePrice: Double
    var unit: String

    func value(at price: Double) -> Double { quantity * price }
    func profit(at price: Double) -> Double { (price - averagePrice) * quantity }
    func profitPercent(at price: Double) -> Double {
        guard averagePrice > 0 else { return 0 }
        return (price / averagePrice - 1) * 100
    }
}

struct TradeOrder: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var instrumentID: String
    var symbol: String
    var side: TradeSide
    var type: TradeOrderType
    var quantity: Double
    var limit: Double
    var status: TradeOrderStatus = .open
    var createdAt: Date = Date()
    var note: String = ""
}

struct TradeFill: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var instrumentID: String
    var symbol: String
    var side: TradeSide
    var quantity: Double
    var price: Double
    var fee: Double
    var date: Date = Date()
}

struct TradeSnapshot: Codable {
    /// 3 = conto senza liquidità iniziale. Valori minori sono salvataggi vecchi.
    var version: Int? = 3
    var cash: Double
    var positions: [TradePosition]
    var orders: [TradeOrder]
    var fills: [TradeFill]
    var watchlist: [String]
}

struct TradeResult {
    let ok: Bool
    let message: String
}

@MainActor
final class TradingStore: ObservableObject {
    static let shared = TradingStore()

    /// Nessun conto iniziale: il conto parte da zero e la liquidità si aggiunge con la carta.
    @Published private(set) var cash: Double = 0
    @Published private(set) var positions: [TradePosition] = []
    @Published private(set) var orders: [TradeOrder] = []
    @Published private(set) var fills: [TradeFill] = []
    @Published private(set) var watchlist: [String] = ["AAPL", "SPX", "EURUSD", "XAUUSD"]

    /// Commissione proporzionale con minimo, come un broker retail.
    let feeRate = 0.0005
    let feeMinimum = 1.0

    private var storageURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("trading-account.json")
    }

    init() {
        load()
    }

    // MARK: Conversione

    func usd(_ amount: Double, _ currency: String) -> Double {
        let code = currency.uppercased()
        if code == "USD" || code.isEmpty { return amount }
        let rate = CurrencyService.shared.rate(for: code)
        return rate > 0 ? amount / rate : amount
    }

    func displayValue(_ usdValue: Double) -> String {
        Fmt.fiat(usdValue)
    }

    // MARK: Valori del conto

    func marketValue(of position: TradePosition) -> Double {
        guard let instrument = TradeUniverse.instrument(position.symbol) else { return 0 }
        return position.value(at: instrument.price())
    }

    func positionInstrument(_ position: TradePosition) -> TradeInstrument? {
        TradeUniverse.instrument(position.symbol)
    }

    var equityUSD: Double {
        positions.reduce(cash) { total, position in
            total + usd(marketValue(of: position), position.currency)
        }
    }

    var investedUSD: Double {
        equityUSD - cash
    }

    var dayProfitUSD: Double {
        positions.reduce(0) { total, position in
            guard let instrument = positionInstrument(position) else { return total }
            let pnl = position.profit(at: instrument.price())
            return total + usd(pnl, position.currency)
        }
    }

    func position(for instrument: TradeInstrument) -> TradePosition? {
        positions.first(where: { $0.symbol == instrument.id })
    }

    func fee(for notional: Double) -> Double {
        max(feeMinimum, abs(notional) * feeRate)
    }

    /// Quanti contratti interi si possono comprare con la liquidità disponibile.
    func maxBuyContracts(_ instrument: TradeInstrument) -> Double {
        let unitUSD = usd(instrument.price() * max(1, instrument.lot), instrument.currency)
        guard unitUSD > 0, cash > 0 else { return 0 }
        var contracts = floor(cash / unitUSD)
        while contracts > 0 {
            let notional = contracts * unitUSD
            if notional + fee(for: notional) <= cash + 0.01 { break }
            contracts -= 1
        }
        return max(0, contracts)
    }

    // MARK: Watchlist

    func isWatched(_ instrument: TradeInstrument) -> Bool {
        watchlist.contains(instrument.id)
    }

    func toggleWatch(_ instrument: TradeInstrument) {
        if let index = watchlist.firstIndex(of: instrument.id) {
            watchlist.remove(at: index)
        } else {
            watchlist.append(instrument.id)
        }
        persist()
    }

    // MARK: Ordini

    /// Invia un ordine. Restituisce un esito leggibile da mostrare in interfaccia.
    @discardableResult
    func submit(instrument: TradeInstrument, side: TradeSide, type: TradeOrderType, quantity: Double, limit: Double) -> TradeResult {
        guard quantity.isFinite, quantity > 0 else {
            return TradeResult(ok: false, message: L10n.t("Inserisci una quantità maggiore di zero.", "Enter a quantity greater than zero."))
        }
        guard quantity <= 1_000_000 else {
            return TradeResult(ok: false, message: L10n.t("Quantità troppo grande.", "Quantity too large."))
        }
        let price = instrument.price()
        guard price > 0 else {
            return TradeResult(ok: false, message: L10n.t("Prezzo non disponibile, riprova.", "Price unavailable, try again."))
        }
        if type != .market, !(limit.isFinite && limit > 0) {
            return TradeResult(ok: false, message: L10n.t(
                "Inserisci un prezzo di \(type == .limit ? "limite" : "stop") valido.",
                "Enter a valid \(type == .limit ? "limit" : "stop") price."
            ))
        }

        let execution = type == .market ? price : limit
        let lot = max(1, instrument.lot)
        let units = quantity * lot
        let notionalUSD = usd(units * execution, instrument.currency)
        let commission = fee(for: notionalUSD)

        if side == .buy, notionalUSD + commission > cash + 0.01 {
            return TradeResult(ok: false, message: L10n.t(
                "Liquidità insufficiente: servono \(displayValue(notionalUSD + commission)), disponibili \(displayValue(cash)).",
                "Not enough cash: \(displayValue(notionalUSD + commission)) needed, \(displayValue(cash)) available."
            ))
        }
        if side == .sell {
            let available = (position(for: instrument)?.quantity ?? 0) / lot
            guard quantity <= available + 0.000_000_1 else {
                return TradeResult(ok: false, message: L10n.t(
                    "Puoi vendere al massimo \(TradeFmt.quantity(available)) \(instrument.id).",
                    "You can sell at most \(TradeFmt.quantity(available)) \(instrument.id)."
                ))
            }
        }

        switch type {
        case .market:
            return fill(instrument: instrument, side: side, units: units, price: price, note: "Market")
        case .limit:
            let crosses = side == .buy ? execution >= price : execution <= price
            if crosses {
                return fill(instrument: instrument, side: side, units: units, price: price, note: "Limite")
            }
            orders.insert(TradeOrder(instrumentID: instrument.id, symbol: instrument.id, side: side, type: .limit, quantity: quantity, limit: execution), at: 0)
            persist()
            return TradeResult(ok: true, message: L10n.t("Ordine limite messo in attesa a \(TradeFmt.num(execution)).", "Limit order queued at \(TradeFmt.num(execution))."))
        case .stop:
            let triggered = side == .buy ? price >= execution : price <= execution
            if triggered {
                return fill(instrument: instrument, side: side, units: units, price: price, note: "Stop")
            }
            orders.insert(TradeOrder(instrumentID: instrument.id, symbol: instrument.id, side: side, type: .stop, quantity: quantity, limit: execution), at: 0)
            persist()
            return TradeResult(ok: true, message: L10n.t("Ordine stop armato a \(TradeFmt.num(execution)).", "Stop order armed at \(TradeFmt.num(execution))."))
        }
    }

    @discardableResult
    private func fill(instrument: TradeInstrument, side: TradeSide, units: Double, price: Double, note: String) -> TradeResult {
        let lot = max(1, instrument.lot)
        let notional = units * price
        let notionalUSD = usd(notional, instrument.currency)
        let commission = fee(for: notionalUSD)
        let contracts = units / lot

        switch side {
        case .buy:
            guard cash + 0.01 >= notionalUSD + commission else {
                return TradeResult(ok: false, message: L10n.t("Liquidità insufficiente: servono \(displayValue(notionalUSD + commission)).", "Not enough cash: \(displayValue(notionalUSD + commission)) needed."))
            }
            cash -= notionalUSD + commission
            if let index = positions.firstIndex(where: { $0.symbol == instrument.id }) {
                let old = positions[index]
                let totalUnits = old.quantity + units
                let weighted = (old.averagePrice * old.quantity + price * units) / max(0.000_000_1, totalUnits)
                positions[index].quantity = totalUnits
                positions[index].averagePrice = weighted
            } else {
                positions.append(TradePosition(
                    id: instrument.id,
                    symbol: instrument.id,
                    name: instrument.name,
                    klass: instrument.klass,
                    currency: instrument.currency,
                    quantity: units,
                    averagePrice: price,
                    unit: instrument.unit
                ))
            }
        case .sell:
            guard let index = positions.firstIndex(where: { $0.symbol == instrument.id }),
                  positions[index].quantity + 0.000_000_1 >= units else {
                return TradeResult(ok: false, message: L10n.t("Non hai abbastanza \(instrument.id) da vendere.", "You don't hold enough \(instrument.id) to sell."))
            }
            cash += notionalUSD - commission
            positions[index].quantity -= units
            if positions[index].quantity <= 0.000_000_1 {
                positions.remove(at: index)
            }
        }

        fills.insert(TradeFill(instrumentID: instrument.id, symbol: instrument.id, side: side, quantity: contracts, price: price, fee: commission), at: 0)
        if fills.count > 300 { fills.removeLast(fills.count - 300) }
        persist()
        return TradeResult(ok: true, message: L10n.t("Ordine eseguito: \(side.label.lowercased()) \(TradeFmt.num(contracts, 4)) \(instrument.id) a \(TradeFmt.num(price)).", "Order filled: \(side.label.lowercased()) \(TradeFmt.num(contracts, 4)) \(instrument.id) at \(TradeFmt.num(price))."))
    }

    func cancel(_ order: TradeOrder) {
        guard let index = orders.firstIndex(where: { $0.id == order.id }) else { return }
        orders[index].status = .cancelled
        persist()
    }

    /// Controlla gli ordini in attesa: se il prezzo ha superato la soglia, esegue.
    func refreshOpenOrders() {
        var changed = false
        for order in orders where order.status == .open {
            guard let instrument = TradeUniverse.instrument(order.instrumentID) else { continue }
            let price = instrument.price()
            let triggered: Bool
            switch order.type {
            case .limit:
                triggered = order.side == .buy ? price <= order.limit : price >= order.limit
            case .stop:
                triggered = order.side == .buy ? price >= order.limit : price <= order.limit
            case .market:
                triggered = false
            }
            guard triggered else { continue }
            let result = fill(instrument: instrument, side: order.side, units: order.quantity * max(1, instrument.lot), price: price, note: order.type.label)
            if result.ok, let index = orders.firstIndex(where: { $0.id == order.id }) {
                orders[index].status = .filled
                changed = true
                NotificationService.shared.notify(
                    title: L10n.t("Ordine eseguito", "Order filled"),
                    body: "\(order.side.label) \(instrument.id) · \(TradeFmt.num(price))"
                )
            }
        }
        if changed { persist() }
    }

    @discardableResult
    func closePosition(_ position: TradePosition, quantity: Double? = nil) -> TradeResult {
        guard let instrument = positionInstrument(position) else {
            return TradeResult(ok: false, message: L10n.t("Strumento non disponibile.", "Instrument unavailable."))
        }
        let lot = max(1, instrument.lot)
        // `quantity` è in contratti, la posizione è salvata in unità.
        let units = quantity.map { $0 * lot } ?? position.quantity
        let amount = min(units, position.quantity)
        return fill(instrument: instrument, side: .sell, units: amount, price: instrument.price(), note: "Chiusura")
    }

    func closeAll() {
        for position in positions {
            _ = closePosition(position)
        }
    }

    /// Vero quando il conto è ancora vuoto: prima serve la carta, poi la liquidità.
    var needsFunding: Bool { cash <= 0.01 }

    /// Aggiunge liquidità virtuale al conto (nessun denaro reale).
    func deposit(_ amount: Double = 100_000) {
        guard amount > 0 else { return }
        cash += amount
        persist()
    }

    func resetAccount() {
        cash = 0
        positions = []
        orders = []
        fills = []
        persist()
    }

    // MARK: Persistenza

    private func persist() {
        guard let storageURL else { return }
        let snapshot = TradeSnapshot(version: 3, cash: cash, positions: positions, orders: orders, fills: fills, watchlist: watchlist)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: storageURL, options: .atomic)
    }

    private func load() {
        guard let storageURL,
              let data = try? Data(contentsOf: storageURL),
              let snapshot = try? JSONDecoder().decode(TradeSnapshot.self, from: data) else { return }
        guard (snapshot.version ?? 0) >= 3 else {
            // Salvataggi vecchi: conto iniziale virtuale da 1.000.000 $ e
            // posizioni contate in contratti. Si riparte da un conto vuoto.
            cash = 0
            positions = []
            orders = []
            fills = []
            if !snapshot.watchlist.isEmpty { watchlist = snapshot.watchlist }
            persist()
            return
        }
        cash = snapshot.cash
        positions = snapshot.positions
        orders = snapshot.orders
        fills = snapshot.fills
        if !snapshot.watchlist.isEmpty { watchlist = snapshot.watchlist }
    }
}

// MARK: - Formattazione

enum TradeFmt {
    static func num(_ value: Double, _ decimals: Int = 2) -> String {
        guard value.isFinite else { return "—" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "it_IT")
        formatter.minimumFractionDigits = decimals
        formatter.maximumFractionDigits = decimals
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(decimals)f", value)
    }

    static func money(_ value: Double, _ currency: String) -> String {
        Fmt.currency(value, code: currency, decimals: 2)
    }

    static func percent(_ value: Double, _ decimals: Int = 2, signed: Bool = true) -> String {
        guard value.isFinite else { return "—" }
        let prefix = signed && value > 0 ? "+" : ""
        return prefix + num(value, decimals) + "%"
    }

    static func compact(_ value: Double) -> String {
        let abs = Swift.abs(value)
        if abs >= 1_000_000_000_000 { return num(value / 1_000_000_000_000, 2) + " T" }
        if abs >= 1_000_000_000 { return num(value / 1_000_000_000, 2) + " Mld" }
        if abs >= 1_000_000 { return num(value / 1_000_000, 2) + " Mln" }
        if abs >= 1_000 { return num(value / 1_000, 1) + " K" }
        return num(value, 2)
    }

    static func quantity(_ value: Double) -> String {
        if value >= 1000 { return num(value, 0) }
        if value >= 1 { return num(value, 3) }
        return num(value, 6)
    }
}
