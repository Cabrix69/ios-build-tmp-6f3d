import Foundation

struct LabAccount: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var currency: String
    var balance: Double
    var archived: Bool = false
    var monthlyLimit: Double = 0
    var spent: Double = 0
    var cardLast4: String = ""
}

struct LabFXRate: Codable, Identifiable, Equatable {
    var id = UUID()
    var code: String
    var unitsPerUSD: Double
}

enum LabAccountFX {
    static let defaults: [LabFXRate] = [
        LabFXRate(code: "USD", unitsPerUSD: 1),
        LabFXRate(code: "EUR", unitsPerUSD: 0.92),
        LabFXRate(code: "GBP", unitsPerUSD: 0.79),
        LabFXRate(code: "CHF", unitsPerUSD: 0.88)
    ]

    static func rate(_ code: String, in rates: [LabFXRate]) -> Double {
        let clean = code.uppercased()
        if clean == "USD" { return 1 }
        let value = rates.first { $0.code.uppercased() == clean }?.unitsPerUSD ?? 0
        return value > 0 ? value : 1
    }

    static func usd(_ amount: Double, currency: String, rates: [LabFXRate]) -> Double {
        amount / rate(currency, in: rates)
    }

    static func totalUSD(_ accounts: [LabAccount], rates: [LabFXRate]) -> Double {
        accounts.filter { !$0.archived }.reduce(0) { $0 + usd($1.balance, currency: $1.currency, rates: rates) }
    }
}
