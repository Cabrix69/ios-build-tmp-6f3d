import SwiftUI

/// Circuito bancario riconosciuto dai primi numeri della carta (BIN/IIN).
/// I range sono quelli pubblicati dai circuiti: Visa 4, Mastercard 51-55 e 2221-2720,
/// American Express 34/37, Discover 6011/644-649/65/622126-622925, JCB 3528-3589,
/// Diners 300-305/36/38-39, UnionPay 62, Maestro, Mir 2200-2204, RuPay 60/6521/6522.
enum CardNetwork: String, CaseIterable, Hashable, Codable {
    case visa
    case mastercard
    case amex
    case discover
    case jcb
    case diners
    case unionPay
    case maestro
    case mir
    case rupay

    var name: String {
        switch self {
        case .visa: return "Visa"
        case .mastercard: return "Mastercard"
        case .amex: return "American Express"
        case .discover: return "Discover"
        case .jcb: return "JCB"
        case .diners: return "Diners Club"
        case .unionPay: return "UnionPay"
        case .maestro: return "Maestro"
        case .mir: return "Mir"
        case .rupay: return "RuPay"
        }
    }

    /// Sigla mostrata sulla carta.
    var badge: String {
        switch self {
        case .amex: return "AMEX"
        case .mastercard: return "mastercard"
        case .unionPay: return "UNIONPAY"
        case .jcb: return "JCB"
        default: return name.uppercased()
        }
    }

    var tint: Color {
        switch self {
        case .visa: return Color(hex: 0x1A1F71)
        case .mastercard: return Color(hex: 0xEB001B)
        case .amex: return Color(hex: 0x006FCF)
        case .discover: return Color(hex: 0xFF6000)
        case .jcb: return Color(hex: 0x0B4EA2)
        case .diners: return Color(hex: 0x0079BE)
        case .unionPay: return Color(hex: 0xD10429)
        case .maestro: return Color(hex: 0x0099DF)
        case .mir: return Color(hex: 0x0F754E)
        case .rupay: return Color(hex: 0x097B5C)
        }
    }

    /// Riconosce il circuito dai primi 4-6 numeri della carta.
    static func detect(_ number: String) -> CardNetwork? {
        let digits = number.filter { $0.isNumber }
        guard digits.count >= 2 else { return nil }

        func value(_ count: Int) -> Int {
            return Int(digits.prefix(count)) ?? 0
        }

        let two = value(2)
        let four = value(4)
        let six = value(6)

        // Range a quattro cifre: prima i casi specifici che si sovrappongono ai prefissi a due cifre.
        if four >= 2221 && four <= 2720 { return .mastercard }
        if four >= 2200 && four <= 2204 { return .mir }
        if four >= 3528 && four <= 3589 { return .jcb }
        if four >= 3000 && four <= 3059 { return .diners }
        if six >= 309500 && six <= 309599 { return .diners }
        if [5018, 5020, 5038, 6304, 6759, 6761, 6762, 6763].contains(four) { return .maestro }
        if six >= 622126 && six <= 622925 { return .discover }
        if four >= 6440 && four <= 6499 { return .discover }
        // Discover 6011 viene prima di RuPay 60, altrimenti il prefisso 60 lo coprirebbe.
        if six >= 601100 && six <= 601199 { return .discover }
        if six >= 652100 && six <= 652299 { return .rupay }
        if six >= 810000 && six <= 817199 { return .unionPay }

        // Range a due cifre.
        switch two {
        case 34, 37: return .amex
        case 36, 38, 39: return .diners
        case 51, 52, 53, 54, 55: return .mastercard
        case 62: return .unionPay
        case 65: return .discover
        case 60: return .rupay
        default: break
        }

        if digits.hasPrefix("4") { return .visa }
        return nil
    }
}
