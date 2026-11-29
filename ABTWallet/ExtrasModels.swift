import Foundation
import SwiftUI

// MARK: - Categorie di spesa

enum PaymentCategory: String, Codable, CaseIterable, Identifiable {
    case shopping, food, travel, bills, entertainment, other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .shopping: return "Acquisti"
        case .food: return "Ristoranti"
        case .travel: return "Viaggi"
        case .bills: return "Bollette"
        case .entertainment: return "Svago"
        case .other: return "Altro"
        }
    }

    var icon: String {
        switch self {
        case .shopping: return "bag.fill"
        case .food: return "fork.knife"
        case .travel: return "airplane"
        case .bills: return "doc.text.fill"
        case .entertainment: return "play.circle.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }

    static func from(_ raw: String?) -> PaymentCategory {
        return PaymentCategory(rawValue: raw ?? "") ?? .other
    }

    static func label(for raw: String?) -> String {
        return from(raw).label
    }

    static func icon(for raw: String?) -> String {
        return from(raw).icon
    }
}

// MARK: - Pagamenti ricorrenti

struct RecurringPayment: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var merchant: String
    var amount: Double
    var currency: String
    var last4: String
    var dayOfMonth: Int
    var category: String = PaymentCategory.other.rawValue
    var enabled: Bool = true
    var lastRun: Date? = nil

    var nextRun: Date {
        let calendar = Calendar.current
        let now = Date()
        var components = calendar.dateComponents([.year, .month], from: now)
        components.day = min(max(dayOfMonth, 1), 28)
        var date = calendar.date(from: components) ?? now
        if date <= now {
            date = calendar.date(byAdding: .month, value: 1, to: date) ?? date
        }
        return date
    }
}

// MARK: - Obiettivi

struct SavingsGoal: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var targetUSD: Double
    var savedUSD: Double = 0
    var deadline: Date? = nil
    var createdAt: Date = Date()

    var progress: Double {
        guard targetUSD > 0 else { return 0 }
        return min(1, savedUSD / targetUSD)
    }

    var daysLeft: Int? {
        guard let deadline else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: deadline).day
    }
}

// MARK: - Archivio posizioni chiuse

struct ArchivedPosition: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var name: String
    var image: String
    var amount: Double
    var costBasis: Double
    var proceedsUSD: Double
    var closedAt: Date = Date()

    var gainUSD: Double { proceedsUSD - costBasis }
}

// MARK: - Staking

struct StakingPosition: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var name: String
    var image: String
    var amount: Double
    var apy: Double
    var start: Date = Date()

    var days: Int {
        max(0, Calendar.current.dateComponents([.day], from: start, to: Date()).day ?? 0)
    }

    func rewardsUSD(price: Double) -> Double {
        let gross = amount * apy / 100 * Double(days) / 365
        return gross * price
    }
}

// MARK: - Ordini limite

struct LimitOrder: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var fromKey: String
    var toKey: String
    var amount: Double
    var targetPriceUSD: Double
    var above: Bool = true
    var enabled: Bool = true
    var createdAt: Date = Date()
}

// MARK: - Regole automatiche

struct ConversionRule: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var coinID: String
    var symbol: String
    var triggerUSD: Double
    var amountUSD: Double
    var toKey: String
    var enabled: Bool = true
}

// MARK: - Avvisi avanzati

struct AdvancedAlert: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var kind: String
    var coinID: String
    var symbol: String
    var threshold: Double
    var above: Bool = true
    var enabled: Bool = true

    var kindLabel: String {
        switch kind {
        case "volume": return "Volumi 24h"
        case "cap": return "Capitalizzazione"
        case "gas": return "Gas fee"
        default: return "Avviso"
        }
    }

    var icon: String {
        switch kind {
        case "volume": return "chart.bar.xaxis"
        case "cap": return "building.columns.fill"
        default: return "fuelpump.fill"
        }
    }
}

// MARK: - Sentiment news

enum NewsSentiment {
    static func score(_ text: String) -> Int {
        let lower = text.lowercased()
        let positive = ["rally", "surge", "gain", "record", "bull", "approve", "adoption", "partner", "upgrade", "soar", "high", "positive", "inflow", "buy"]
        let negative = ["crash", "drop", "fall", "bear", "hack", "lawsuit", "ban", "outflow", "sell", "plunge", "low", "risk", "fraud", "warning"]
        var value = 0
        for word in positive where lower.contains(word) { value += 1 }
        for word in negative where lower.contains(word) { value -= 1 }
        return max(-3, min(3, value))
    }

    static func label(_ score: Int) -> String {
        if score >= 2 { return "Molto positivo" }
        if score == 1 { return "Positivo" }
        if score == 0 { return "Neutro" }
        if score == -1 { return "Negativo" }
        return "Molto negativo"
    }

    static func color(_ score: Int) -> Color {
        if score > 0 { return Palette.positive }
        if score < 0 { return Palette.negative }
        return Palette.textSecondary
    }
}

// MARK: - Calendario economico

struct EconomicEvent: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let date: Date
    let impact: Int

    var impactLabel: String {
        switch impact {
        case 3: return "Alto"
        case 2: return "Medio"
        default: return "Basso"
        }
    }

    var impactColor: Color {
        switch impact {
        case 3: return Palette.negative
        case 2: return Color(hex: 0xF5C542)
        default: return Palette.textSecondary
        }
    }
}

enum EconomicCalendar {
    /// Calendario dei principali appuntamenti macro, generato sul mese corrente.
    static func upcoming() -> [EconomicEvent] {
        let calendar = Calendar.current
        let now = Date()
        var events: [EconomicEvent] = []

        func event(_ id: String, _ title: String, _ detail: String, day: Int, hour: Int, impact: Int) {
            var components = calendar.dateComponents([.year, .month], from: now)
            components.day = day
            components.hour = hour
            guard let date = calendar.date(from: components), date >= calendar.startOfDay(for: now) else { return }
            events.append(EconomicEvent(id: id, title: title, detail: detail, date: date, impact: impact))
        }

        event("cpi", "Inflazione USA (CPI)", "Dati sui prezzi al consumo, ore 14:30 CET", day: 12, hour: 14, impact: 3)
        event("fomc", "Decisione FOMC", "Tassi della Federal Reserve, ore 20:00 CET", day: 18, hour: 20, impact: 3)
        event("payrolls", "Occupazione non agricola", "Report sul mercato del lavoro USA", day: 5, hour: 14, impact: 3)
        event("gdp", "PIL trimestrale USA", "Stima preliminare della crescita", day: 26, hour: 14, impact: 2)
        event("ecb", "Decisione BCE", "Tassi dell'Eurozona, ore 14:15 CET", day: 22, hour: 14, impact: 2)
        event("ppm", "PMI manifatturiero", "Stima anticipata dell'attività industriale", day: 1, hour: 10, impact: 2)
        event("etf", "Flussi ETF spot", "Dati settimanali sui flussi istituzionali", day: 8, hour: 22, impact: 2)
        event("unlock", "Sblocco token", "Finestre di vesting delle principali reti", day: 15, hour: 9, impact: 1)

        return events.sorted { $0.date < $1.date }
    }
}
