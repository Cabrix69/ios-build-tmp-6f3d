import SwiftUI

// MARK: - Palette

enum Palette {
    static let bg = Color(hex: 0x050810)
    static let bgDeep = Color(hex: 0x03050B)
    static let card = Color(hex: 0x0E1526)
    static let cardAlt = Color(hex: 0x141E36)
    static let stroke = Color(hex: 0x1F2B45)
    static let accent = Color(hex: 0x2E7BFF)
    static let accentBright = Color(hex: 0x6BB6FF)
    static let accentDim = Color(hex: 0x18305C)
    static let text = Color(hex: 0xF4F7FF)
    static let textSecondary = Color(hex: 0x8C9AB5)
    static let textTertiary = Color(hex: 0x5E6C86)
    static let positive = Color(hex: 0x35D07F)
    static let negative = Color(hex: 0xFF5E7A)

    static let accentGradient = LinearGradient(
        colors: [Color(hex: 0x1B5CFF), Color(hex: 0x4FA8FF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let screenGradient = LinearGradient(
        colors: [Color(hex: 0x0A1226), Color(hex: 0x050810), Color(hex: 0x03060E)],
        startPoint: .top,
        endPoint: .bottom
    )
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

// MARK: - Formatting

enum Fmt {
    static var code: String = "USD"
    static var rate: Double = 1.0
    static var symbol: String = "$"

    static func currency(_ value: Double, code currencyCode: String = "USD", decimals: Int = 2) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "en_US")
        f.currencyCode = currencyCode
        f.currencySymbol = symbolFor(currencyCode)
        f.minimumFractionDigits = decimals
        f.maximumFractionDigits = decimals
        return f.string(from: NSNumber(value: value)) ?? "\(symbolFor(currencyCode))0.00"
    }

    static func symbolFor(_ currencyCode: String) -> String {
        switch currencyCode {
        case "EUR": return "€"
        case "GBP": return "£"
        default: return "$"
        }
    }

    /// Valuta convertita nella divisa selezionata dall'utente.
    static func fiat(_ value: Double, decimals: Int = 2) -> String {
        return currency(value * rate, code: code, decimals: decimals)
    }

    static func price(_ value: Double) -> String {
        let absValue = abs(value)
        var decimals = 2
        if absValue > 0 && absValue < 0.0001 { decimals = 8 }
        else if absValue < 0.01 { decimals = 6 }
        else if absValue < 1 { decimals = 4 }
        return fiat(value, decimals: decimals)
    }

    static func tokenAmount(_ value: Double, decimals: Int) -> String {
        if value == 0 { return "0" }
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        f.usesGroupingSeparator = true
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = decimals
        return f.string(from: NSNumber(value: value)) ?? "0"
    }

    static func percent(_ value: Double) -> String {
        let sign = value >= 0 ? "+" : "-"
        return sign + String(format: "%.2f", abs(value)) + "%"
    }

    static func compact(_ value: Double) -> String {
        let sign = value < 0 ? "-" : ""
        let v = abs(value) * rate
        let s = symbolFor(code)
        if v >= 1_000_000_000 { return String(format: "%@%@%.2fB", sign, s, v / 1_000_000_000) }
        if v >= 1_000_000 { return String(format: "%@%@%.2fM", sign, s, v / 1_000_000) }
        if v >= 10_000 { return String(format: "%@%@%.1fK", sign, s, v / 1_000) }
        return String(format: "%@%@%.2f", sign, s, v)
    }

    static func shortAddress(_ address: String, keep: Int = 4) -> String {
        guard address.count > keep * 2 + 3 else { return address }
        return address.prefix(keep) + "..." + address.suffix(keep)
    }

    static func dateGroup(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "d MMM yyyy"
        return f.string(from: date)
    }

    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

}

// MARK: - Styles

struct ABTPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Palette.accentGradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Palette.accent.opacity(0.35), radius: 18, y: 8)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
    }
}

struct ABTSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Palette.text)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Palette.stroke, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct ABTPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    func abtCard(radius: CGFloat = 22) -> some View {
        self
            .background(Palette.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Palette.stroke, lineWidth: 1)
            )
    }

    func abtScreen() -> some View {
        self.background(Palette.screenGradient.ignoresSafeArea())
    }
}

// MARK: - Small shared views

struct ChangePill: View {
    let percent: Double
    var compact: Bool = false

    private var color: Color { percent >= 0 ? Palette.positive : Palette.negative }

    var body: some View {
        Text(Fmt.percent(percent))
            .font(.system(size: compact ? 11 : 12, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, compact ? 2 : 4)
            .background(color.opacity(0.14), in: Capsule())
    }
}

struct SectionHeader: View {
    let title: String
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.text)
            if action != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.top, 2)
            }
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { action?() }
    }
}

struct RoundIconButton: View {
    let systemName: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)
                .frame(width: 38, height: 38)
                .background(Palette.card, in: Circle())
                .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
        }
        .buttonStyle(ABTPressableStyle())
    }
}

struct GradientCircle: View {
    let hue: Double
    var size: CGFloat = 38

    var body: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [
                        Color(hue: hue, saturation: 0.75, brightness: 0.95),
                        Color(hue: (hue + 0.12).truncatingRemainder(dividingBy: 1), saturation: 0.85, brightness: 0.55)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
            )
    }
}

struct ABTLogoMark: View {
    var size: CGFloat = 34

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(Palette.accentGradient)
            .frame(width: size, height: size)
            .overlay(
                Text("A")
                    .font(.system(size: size * 0.52, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            )
    }
}
