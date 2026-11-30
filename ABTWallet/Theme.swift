import SwiftUI
import UIKit
import CoreHaptics

// MARK: - Theme

enum ThemeConfig {
    static let defaultAccent: UInt32 = 0x2E7BFF
    static var accentHex: UInt32 = defaultAccent
    static var pureBlack = false
    static var mode = 0 // 0 scuro, 1 nero, 2 chiaro
    static var backgroundImage: UIImage?

    static func apply(accentHex: UInt32, pureBlack: Bool, mode: Int = 0) {
        self.accentHex = accentHex
        self.pureBlack = pureBlack
        self.mode = mode
    }

    static var isLight: Bool { mode == 2 }

    static var accent: Color { Color(hex: accentHex) }
    static var accentBright: Color { accent.lightened(0.42) }
    static var accentDim: Color { accent.opacity(0.20) }
    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accent.darkened(0.28), accent, accent.lightened(0.52)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    static var screenGradient: LinearGradient {
        if mode == 2 {
            return LinearGradient(
                colors: [Color(hex: 0xFFFFFF), Color(hex: 0xF4F6FB), Color(hex: 0xE9EEF7)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        if pureBlack {
            return LinearGradient(
                colors: [Color(hex: 0x0A0A0A), Color.black, Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        return LinearGradient(
            colors: [Color(hex: 0x0A1226), Color(hex: 0x050810), Color(hex: 0x03060E)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Palette

enum Palette {
    static var bg: Color {
        if ThemeConfig.isLight { return Color(hex: 0xF4F6FB) }
        return ThemeConfig.pureBlack ? Color.black : Color(hex: 0x050810)
    }
    static var bgDeep: Color {
        if ThemeConfig.isLight { return Color(hex: 0xE9EEF7) }
        return ThemeConfig.pureBlack ? Color.black : Color(hex: 0x03050B)
    }
    static var card: Color { ThemeConfig.isLight ? Color.white : Color(hex: 0x0F1729) }
    static var cardAlt: Color { ThemeConfig.isLight ? Color(hex: 0xEEF2F9) : Color(hex: 0x16203C) }
    static var stroke: Color { ThemeConfig.accent.opacity(ThemeConfig.isLight ? 0.16 : 0.20) }
    static var accent: Color { ThemeConfig.accent }
    static var accentBright: Color { ThemeConfig.accentBright }
    static var accentDim: Color { ThemeConfig.accentDim }
    static var text: Color { ThemeConfig.isLight ? Color(hex: 0x0B1324) : Color(hex: 0xF4F7FF) }
    static var textSecondary: Color { ThemeConfig.isLight ? Color(hex: 0x55617A) : Color(hex: 0x8C9AB5) }
    static var textTertiary: Color { ThemeConfig.isLight ? Color(hex: 0x8792A6) : Color(hex: 0x6A7891) }
    static let positive = Color(hex: 0x3CE0A0)
    static let negative = Color(hex: 0xFF6B83)

    static var accentGradient: LinearGradient { ThemeConfig.accentGradient }
    static var screenGradient: LinearGradient { ThemeConfig.screenGradient }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }

    func lightened(_ amount: Double) -> Color {
        let ui = UIColor(self)
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard ui.getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        let newS = max(0, s * (1 - CGFloat(amount) * 0.35))
        let newB = min(1, b + CGFloat(amount) * (1 - b))
        return Color(hue: Double(h), saturation: Double(newS), brightness: Double(newB), opacity: Double(a))
    }

    func darkened(_ amount: Double) -> Color {
        let ui = UIColor(self)
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard ui.getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        return Color(hue: Double(h), saturation: Double(s), brightness: Double(max(0, b - CGFloat(amount))), opacity: Double(a))
    }

    var hexRGB: UInt32 {
        let ui = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return ThemeConfig.defaultAccent }
        let ri = UInt32(max(0, min(1, r)) * 255)
        let gi = UInt32(max(0, min(1, g)) * 255)
        let bi = UInt32(max(0, min(1, b)) * 255)
        return (ri << 16) | (gi << 8) | bi
    }
}

// MARK: - Formatting

enum Fmt {
    static var code: String = "usd"
    /// Quando la privacy è attiva ogni importo esce mascherato, ovunque compaia.
    static var maskBalances = false

    static var rate: Double {
        return CurrencyService.shared.rate(for: code)
    }

    static func symbol(for currencyCode: String) -> String {
        switch currencyCode.lowercased() {
        case "usd": return "$"
        case "eur": return "€"
        case "gbp": return "£"
        case "jpy", "cny": return "¥"
        case "chf": return "CHF "
        case "cad", "aud", "nzd", "sgd", "hkd", "mxn": return "$"
        case "inr": return "₹"
        case "krw": return "₩"
        case "brl": return "R$"
        case "rub": return "₽"
        case "try": return "₺"
        case "zar": return "R"
        case "sek", "nok", "dkk": return "kr "
        case "pln": return "zł "
        default: return currencyCode.uppercased() + " "
        }
    }

    static func currency(_ value: Double, code currencyCode: String, decimals: Int = 2) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "en_US")
        f.currencyCode = currencyCode.uppercased()
        f.currencySymbol = symbol(for: currencyCode)
        f.minimumFractionDigits = decimals
        f.maximumFractionDigits = decimals
        return f.string(from: NSNumber(value: value)) ?? "\(symbol(for: currencyCode))0.00"
    }

    /// Converte da USD (valuta interna) alla valuta scelta e formatta.
    static func fiat(_ value: Double, decimals: Int = 2) -> String {
        if maskBalances { return "••••" }
        return currency(value * rate, code: code, decimals: decimals)
    }

    static func price(_ value: Double) -> String {
        let converted = value * rate
        let absValue = abs(converted)
        // Sotto 0,001 servono comunque più cifre: altrimenti il prezzo sembrerebbe zero.
        if absValue > 0 && absValue < 0.001 { return currency(converted, code: code, decimals: 6) }
        return currency(converted, code: code, decimals: 3)
    }

    /// Formatta un importo con al massimo 3 decimali.
    /// Il numero di decimali si riduce per i valori grandi: così la carta non
    /// si allarga e il testo resta veloce da disegnare anche con cifre enormi.
    static func amount(_ value: Double, decimals: Int = 3) -> String {
        if maskBalances { return "••••" }
        if value == 0 { return "0" }

        let abs = value < 0 ? -value : value

        // Numeri enormi in forma compatta: la carta non si allarga mai.
        if abs >= 1_000_000_000 { return compactAmount(value / 1_000_000_000, suffix: "B") }
        if abs >= 1_000_000 { return compactAmount(value / 1_000_000, suffix: "M") }

        // Decimali minimi necessari per rappresentare il valore senza zeri finali
        // superflui: un numero grande non ha bisogno di 6 cifre dopo la virgola.
        var effectiveDecimals = decimals
        if abs >= 1 {
            // I numeri grandi non hanno bisogno di decimali: la carta resta compatta.
            let exponent = floor(log10(abs))
            if exponent >= 0 {
                effectiveDecimals = min(decimals, max(0, decimals - Int(exponent)))
            }
        } else if abs >= 0.001 {
            // Sotto 1 arrivano al massimo a 3 decimali.
            effectiveDecimals = min(decimals, 3)
        } else {
            // Quantità minuscole: servono più cifre o sembrerebbero zero.
            effectiveDecimals = min(decimals, 6)
        }
        // Limite assoluto: mai più di 6 cifre dopo la virgola.
        effectiveDecimals = max(0, min(6, effectiveDecimals))

        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        f.usesGroupingSeparator = true
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = effectiveDecimals
        return f.string(from: NSNumber(value: value)) ?? "0"
    }

    private static func compactAmount(_ value: Double, suffix: String) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        f.usesGroupingSeparator = true
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 3
        return (f.string(from: NSNumber(value: value)) ?? "0") + suffix
    }

    static func percent(_ value: Double) -> String {
        let sign = value >= 0 ? "+" : "-"
        return sign + String(format: "%.2f", abs(value)) + "%"
    }

    static func compact(_ value: Double) -> String {
        let converted = value * rate
        let s = symbol(for: code)
        let absValue = abs(converted)
        let signed = converted < 0 ? -absValue : absValue
        if absValue >= 1_000_000_000 { return String(format: "%@%.2fB", s, signed / 1_000_000_000) }
        if absValue >= 1_000_000 { return String(format: "%@%.2fM", s, signed / 1_000_000) }
        if absValue >= 10_000 { return String(format: "%@%.1fK", s, signed / 1_000) }
        return String(format: "%@%.2f", s, signed)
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

    static func refreshLabel(_ date: Date?) -> String {
        guard let date = date else { return "Mai aggiornato" }
        let seconds = Int(Date().timeIntervalSince(date))
        if seconds < 60 { return "Aggiornato ora" }
        if seconds < 3600 { return "Aggiornato \(seconds / 60) min fa" }
        return "Aggiornato alle " + time(date)
    }
}

// MARK: - Styles

struct ABTPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Palette.accentGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Palette.accent.opacity(configuration.isPressed ? 0.1 : 0.3), radius: 16, y: 8)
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
            .padding(.vertical, 15)
            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Palette.stroke, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct ABTPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    func abtCard(radius: CGFloat = 22) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return self
            .background {
                // Liquid Glass da solo, su iOS 26, può schiarire molto la superficie.
                // Lo scrim scuro sta sopra il vetro ma sotto il contenuto: il vetro
                // resta visibile ai bordi e il testo mantiene il contrasto.
                ZStack {
                    Color.clear.abtGlass(shape)
                    shape
                        .fill(
                            LinearGradient(
                                colors: [
                                    Palette.card.opacity(ThemeConfig.isLight ? 0.98 : 0.94),
                                    Palette.card.opacity(ThemeConfig.isLight ? 0.94 : 0.72)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(
                            color: Color.black.opacity(ThemeConfig.isLight ? 0.07 : 0.30),
                            radius: 14,
                            x: 0,
                            y: 10
                        )
                }
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(ThemeConfig.isLight ? 0.85 : 0.16),
                            Palette.stroke.opacity(0.85)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            )
    }

    /// Riempimento translucido senza `glassEffect`: serve per blocchi e controlli
    /// che stanno già dentro una superficie in vetro, dove un secondo vetro
    /// annidato risulta più opaco e "sporco" (iOS 26).
    func abtFlat<S: InsettableShape>(_ shape: S) -> some View {
        self
            .background(Palette.card.opacity(0.55), in: shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
    }

    func abtFlatCard(radius: CGFloat = 20) -> some View {
        abtFlat(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    func abtScreen() -> some View {
        self.background {
            ZStack {
                Palette.screenGradient
                if !ThemeConfig.isLight {
                    RadialGradient(
                        colors: [Palette.accent.opacity(0.22), Palette.accent.opacity(0)],
                        center: UnitPoint(x: 0.5, y: -0.06),
                        startRadius: 0,
                        endRadius: 540
                    )
                }
                if let image = ThemeConfig.backgroundImage {
                    GeometryReader { proxy in
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    }
                    .overlay(Color.black.opacity(ThemeConfig.isLight ? 0.30 : 0.55))
                }
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - Shared small views

struct ChangePill: View {
    let percent: Double
    var compact: Bool = false

    var body: some View {
        Text(Fmt.percent(percent))
            .font(.system(size: compact ? 11 : 12, weight: .semibold))
            .foregroundStyle(percent >= 0 ? Palette.positive : Palette.negative)
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, compact ? 2 : 4)
            .background((percent >= 0 ? Palette.positive : Palette.negative).opacity(0.14), in: Capsule())
    }
}

struct SectionHeader: View {
    let title: String
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 4) {
            Text(L10n.t(title))
                .font(.pro(19, .bold))
                .foregroundStyle(Palette.text)
            if action != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Palette.textSecondary)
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
                .frame(width: 40, height: 40)
                .abtGlass(Circle(), interactive: true)
                .overlay(Circle().strokeBorder(Palette.stroke.opacity(0.55), lineWidth: 1))
        }
        .buttonStyle(ABTPressableStyle())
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

struct AvatarView: View {
    var image: UIImage?
    var initials: String
    var size: CGFloat = 42

    var body: some View {
        ZStack {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Palette.accentGradient)
                    .frame(width: size, height: size)
                Text(initials)
                    .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
        .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
    }
}

// MARK: - Skeleton

struct SkeletonRow: View {
    @State private var phase: CGFloat = -1

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Palette.cardAlt)
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 8) {
                Capsule().fill(Palette.cardAlt).frame(width: 90, height: 10)
                Capsule().fill(Palette.cardAlt.opacity(0.7)).frame(width: 60, height: 9)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                Capsule().fill(Palette.cardAlt).frame(width: 64, height: 10)
                Capsule().fill(Palette.cardAlt.opacity(0.7)).frame(width: 42, height: 9)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .overlay(
            LinearGradient(
                colors: [Color.white.opacity(0), Color.white.opacity(0.06), Color.white.opacity(0)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .offset(x: phase * 260)
        )
        .clipped()
        .onAppear {
            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                phase = 1.4
            }
        }
    }
}

// MARK: - Banner

struct InlineBanner: View {
    enum Kind {
        case error, info, success

        var color: Color {
            switch self {
            case .error: return Palette.negative
            case .info: return Palette.accentBright
            case .success: return Palette.positive
            }
        }

        var icon: String {
            switch self {
            case .error: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            case .success: return "checkmark.circle.fill"
            }
        }
    }

    let kind: Kind
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: kind.icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(kind.color)
                .padding(.top, 1)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let actionTitle = actionTitle, let action = action {
                Button(actionTitle, action: action)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(kind.color)
            }
        }
        .padding(12)
        .background(kind.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Sheet shell

struct SheetShell<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @Environment(\.dismiss) private var dismiss
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t(title))
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.text)
                    if let subtitle = subtitle {
                        Text(L10n.t(subtitle))
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                        .frame(width: 32, height: 32)
                        .abtGlass(Circle(), interactive: true)
                }
                .buttonStyle(ABTPressableStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 10)

            content()
        }
        .background(Palette.bg.ignoresSafeArea())
    }
}

struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L10n.t(title).uppercased())
                .font(.proMono(9.5, .bold))
                .tracking(1.4)
                .foregroundStyle(Palette.textTertiary)
                .padding(.bottom, 8)
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 2)
            .abtCard()
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    var trailing: String? = nil
    var subtitle: String? = nil
    var action: () -> Void

    var body: some View {
        Button {
            action()
            UISound.play()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t(title))
                        .font(.pro(13.5, .medium))
                        .foregroundStyle(Palette.text)
                    if let subtitle {
                        Text(L10n.t(subtitle))
                            .font(.pro(9.5))
                            .foregroundStyle(Palette.textTertiary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if let trailing = trailing {
                    Text(L10n.t(trailing))
                        .font(.proMono(11, .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.vertical, 12)
        }
        .buttonStyle(ABTPressableStyle())
    }
}

// MARK: - Haptics

enum Haptics {
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "abt.haptics") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "abt.haptics") }
    }

    static func tap() {
        guard enabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.7)
    }

    /// Conferma di selezione (cambio lato, tipo ordine, tab).
    static func selection() {
        guard enabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func success() {
        guard enabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }

    static func error() {
        guard enabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }

    static func warning() {
        guard enabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
    }

    private static var engine: CHHapticEngine?

    /// Sequenza aptica del pagamento: tre colpi che si attenuano, come il suono di conferma.
    static func paymentConfirmed() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()
            try engine.start()
            Self.engine = engine
            let events: [CHHapticEvent] = [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                ], relativeTime: 0),
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
                ], relativeTime: 0.14),
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
                ], relativeTime: 0.28)
            ]
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            // Il feedback classico è già partito: nessun errore da mostrare.
        }
    }
}
