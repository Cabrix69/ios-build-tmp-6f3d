import SwiftUI
import UIKit
import CoreImage.CIFilterBuiltins
import CryptoKit
import LocalAuthentication

// MARK: - Archivio locale del laboratorio
//
// Ogni funzione nuova salva il proprio stato qui, in UserDefaults.
// Così le funzioni del catalogo non hanno bisogno di migrazioni del file principale.

enum Lab {
    private static let prefix = "abt.lab."

    static func text(_ key: String) -> String {
        return UserDefaults.standard.string(forKey: prefix + key) ?? ""
    }

    static func setText(_ value: String, _ key: String) {
        UserDefaults.standard.set(value, forKey: prefix + key)
    }

    static func number(_ key: String) -> Double {
        return UserDefaults.standard.double(forKey: prefix + key)
    }

    /// Vero solo se la chiave esiste: distingue un valore salvato da 0 da una chiave mai scritta.
    static func has(_ key: String) -> Bool {
        return UserDefaults.standard.object(forKey: prefix + key) != nil
    }

    static func setNumber(_ value: Double, _ key: String) {
        UserDefaults.standard.set(value, forKey: prefix + key)
    }

    static func flag(_ key: String) -> Bool {
        return UserDefaults.standard.bool(forKey: prefix + key)
    }

    static func setFlag(_ value: Bool, _ key: String) {
        UserDefaults.standard.set(value, forKey: prefix + key)
    }

    static func list(_ key: String) -> [String] {
        return UserDefaults.standard.stringArray(forKey: prefix + key) ?? []
    }

    static func setList(_ value: [String], _ key: String) {
        UserDefaults.standard.set(value, forKey: prefix + key)
    }

    static func push(_ item: String, _ key: String, limit: Int = 200) {
        var items = list(key)
        items.insert(item, at: 0)
        if items.count > limit { items.removeLast(items.count - limit) }
        setList(items, key)
    }

    static func remove(_ item: String, _ key: String) {
        setList(list(key).filter { $0 != item }, key)
    }

    static func toggle(_ item: String, _ key: String) {
        var items = list(key)
        if let index = items.firstIndex(of: item) {
            items.remove(at: index)
        } else {
            items.append(item)
        }
        setList(items, key)
    }

    static func contains(_ item: String, _ key: String) -> Bool {
        return list(key).contains(item)
    }

    static func clear(_ key: String) {
        UserDefaults.standard.removeObject(forKey: prefix + key)
    }

    /// Rimuove tutto lo stato creato dalle funzioni del laboratorio.
    static func resetAll() {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) || key.hasPrefix("abt.lab.json.") {
            defaults.removeObject(forKey: key)
        }
        LabCodec.removeAll()
    }

    /// Numero di chiavi salvate: serve alla diagnostica.
    static var storedKeyCount: Int {
        return UserDefaults.standard.dictionaryRepresentation().keys.filter { $0.hasPrefix(prefix) }.count
    }
}

// MARK: - Generatori

enum LabGen {
    static let codeAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

    static func token(_ length: Int = 12) -> String {
        var result = ""
        for _ in 0..<length {
            let index = Int.random(in: 0..<codeAlphabet.count)
            result.append(codeAlphabet[codeAlphabet.index(codeAlphabet.startIndex, offsetBy: index)])
        }
        return result
    }

    static func groupedCode(_ length: Int = 8) -> String {
        let raw = token(length)
        var parts: [String] = []
        var index = raw.startIndex
        while index < raw.endIndex {
            let end = raw.index(index, offsetBy: 4, limitedBy: raw.endIndex) ?? raw.endIndex
            parts.append(String(raw[index..<end]))
            index = end
        }
        return parts.joined(separator: "-")
    }

    static func hex(_ bytes: Int = 32) -> String {
        return (0..<bytes).map { _ in String(format: "%02x", Int.random(in: 0...255)) }.joined()
    }

    static func hash(_ text: String) -> String {
        let digest = SHA256.hash(data: Data(text.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    static func shortHash(_ text: String) -> String {
        return String(hash(text).prefix(4)).uppercased() + " " + String(hash(text).dropFirst(4).prefix(4)).uppercased()
    }

    static func luhnDigit(_ digits: String) -> Int {
        var sum = 0
        let reversed = Array(digits.reversed())
        for (offset, character) in reversed.enumerated() {
            guard let value = character.wholeNumberValue else { continue }
            if offset % 2 == 0 {
                let doubled = value * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += value
            }
        }
        return (10 - (sum % 10)) % 10
    }

    static func cardNumber(prefix: String = "4242", length: Int = 16) -> String {
        var digits = prefix.filter { $0.isNumber }
        while digits.count < length - 1 {
            digits.append(String(Int.random(in: 0...9)))
        }
        digits = String(digits.prefix(length - 1))
        return digits + String(luhnDigit(digits))
    }

    static func validLuhn(_ number: String) -> Bool {
        let digits = number.filter { $0.isNumber }
        guard digits.count >= 12 else { return false }
        let body = String(digits.dropLast())
        guard let last = digits.last?.wholeNumberValue else { return false }
        return luhnDigit(body) == last
    }

    /// Numero pseudo-casuale stabile: la stessa stringa produce sempre lo stesso valore.
    static func stableSeed(_ text: String) -> UInt64 {
        var hash: UInt64 = 1469598103934665603
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return hash
    }

    static func walletAddress() -> String {
        return "0x" + hex(20)
    }

    static func iban() -> String {
        var digits = "IT60X05428111010000"
        while digits.count < 26 { digits.append(String(Int.random(in: 0...9))) }
        return digits
    }
}

enum LabDate {
    static func short(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }

    static func long(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }

    static func stamp(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }

    static func monthLabel(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date).capitalized
    }
}

enum LabQR {
    static func image(_ text: String, scale: CGFloat = 9) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        guard let output = filter.outputImage else { return nil }
        let transformed = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cgImage = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

enum LabAuth {
    static func confirm(_ reason: String, completion: @escaping (Bool) -> Void) {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            completion(true)
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
            DispatchQueue.main.async { completion(success) }
        }
    }
}

enum LabClipboard {
    static func copy(_ value: String) {
        UIPasteboard.general.string = value
        Haptics.success()
    }

    static func copyTemporarily(_ value: String, seconds: Int = 60) {
        UIPasteboard.general.string = value
        Haptics.success()
        let delay = Double(max(seconds, 5))
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if UIPasteboard.general.string == value {
                UIPasteboard.general.string = ""
            }
        }
    }
}

// MARK: - Componenti condivisi

struct LabScreen<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                content()
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 34)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

struct LabBox<Content: View>: View {
    var title: String? = nil
    var icon: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            if let title {
                HStack(spacing: 6) {
                    if let icon {
                        Image(systemName: icon)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.accentBright)
                    }
                    Text(title.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }
}

struct LabNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(Palette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LabField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var secure: Bool = false
    @ObservedObject private var labDriver = LabMatrixDriver.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
            Group {
                if secure {
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                } else {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                        .keyboardType(keyboard)
                }
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Palette.text)
            .textInputAutocapitalization(keyboard == .default ? .sentences : .never)
            .autocorrectionDisabled()
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Palette.cardAlt.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .onAppear { LabMatrixAudit.noteField() }
        .onChange(of: labDriver.emptyTick) { _, _ in
            guard labDriver.active else { return }
            text = ""
            LabMatrixAudit.noteEmpty()
        }
        .onChange(of: labDriver.invalidTick) { _, _ in
            guard labDriver.active else { return }
            text = LabMatrixDriver.invalidValue
            LabMatrixAudit.noteInvalid()
        }
    }
}

struct LabNumberField: View {
    let title: String
    @Binding var value: Double
    var placeholder: String = "0"
    @State private var raw = ""

    var body: some View {
        LabField(
            title: title,
            text: Binding(
                get: { raw },
                set: { newValue in
                    raw = newValue
                    value = Double(newValue.replacingOccurrences(of: ",", with: ".")) ?? 0
                }
            ),
            placeholder: placeholder,
            keyboard: .decimalPad
        )
        .onAppear {
            if raw.isEmpty, value != 0 { raw = String(format: "%.2f", value) }
        }
    }
}

struct LabStat: View {
    let label: String
    let value: String
    var tint: Color = Palette.text

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LabStatRow<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: 10) { content() }
    }
}

struct LabButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = Palette.accent
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button {
            guard enabled else { return }
            action()
            Haptics.tap()
        } label: {
            HStack(spacing: 7) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                }
                Text(title).font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                LinearGradient(colors: [tint.darkened(0.12), tint.lightened(0.28)], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
            .opacity(enabled ? 1 : 0.4)
        }
        .buttonStyle(ABTPressableStyle())
        .disabled(!enabled)
    }
}

struct LabSmallButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = Palette.accent

    var action: () -> Void

    var body: some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            HStack(spacing: 5) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 11, weight: .semibold))
                }
                Text(title).font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14), in: Capsule())
        }
        .buttonStyle(ABTPressableStyle())
    }
}

struct LabTag: View {
    let text: String
    var color: Color = Palette.accentBright

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .tracking(0.5)
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
    }
}

struct LabRow: View {
    let title: String
    var subtitle: String? = nil
    var trailing: String? = nil
    var icon: String? = nil
    var tint: Color = Palette.text

    var body: some View {
        HStack(spacing: 10) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 22)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(tint)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 6)
            if let trailing {
                Text(trailing)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 8)
    }
}

struct LabDivider: View {
    var body: some View {
        Rectangle()
            .fill(Palette.stroke.opacity(0.35))
            .frame(height: 1)
    }
}

struct LabEmpty: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(Palette.textTertiary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 14)
    }
}

struct LabBar: View {
    let ratio: Double
    var tint: Color = Palette.accent
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.cardAlt)
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, ratio)) * proxy.size.width)
            }
        }
        .frame(height: height)
    }
}

struct LabLink<Destination: View>: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 26, height: 26)
                    .background(Palette.accentDim.opacity(0.5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.text)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(ABTPressableStyle())
    }
}

struct LabGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(Palette.textTertiary)
            VStack(spacing: 0) {
                content()
            }
            .padding(.horizontal, 14)
            .abtCard()
        }
    }
}

struct LabShareRow: View {
    let text: String
    var label: String = "Condividi"

    var body: some View {
        ShareLink(item: text) {
            HStack(spacing: 6) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 12, weight: .semibold))
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Palette.accentBright)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Palette.accentDim.opacity(0.4), in: Capsule())
        }
    }
}
