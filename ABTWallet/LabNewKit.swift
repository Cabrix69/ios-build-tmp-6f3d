import SwiftUI
import UIKit
import Foundation

// MARK: - Persistenza delle nuove funzioni

/// Codifica JSON dentro UserDefaults, sotto il prefisso del laboratorio.
/// `Lab.resetAll()` cancella anche queste chiavi.
enum LabCodec {
    private static let prefix = "abt.lab.json."

    static func load<Value: Decodable>(_ type: Value.Type, key: String) -> Value? {
        guard let data = UserDefaults.standard.data(forKey: prefix + key) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    static func save<Value: Encodable>(_ value: Value, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: prefix + key)
    }

    static func remove(key: String) {
        UserDefaults.standard.removeObject(forKey: prefix + key)
    }
}

/// Proprietà SwiftUI che salva ogni modifica e ricarica all'apertura.
@propertyWrapper
struct LabStored<Value: Codable>: DynamicProperty {
    @State private var value: Value
    private let key: String

    init(_ key: String, default defaultValue: Value) {
        self.key = key
        if let saved = LabCodec.load(Value.self, key: key) {
            _value = State(initialValue: saved)
        } else {
            _value = State(initialValue: defaultValue)
        }
    }

    var wrappedValue: Value {
        get { value }
        nonmutating set {
            value = newValue
            LabCodec.save(newValue, key: key)
        }
    }

    var projectedValue: Binding<Value> {
        Binding(
            get: { value },
            set: { newValue in
                value = newValue
                LabCodec.save(newValue, key: key)
            }
        )
    }
}

// MARK: - Visite e navigazione dal catalogo

enum LabVisit {
    private static let prefix = "abt.lab.visit."

    static func mark(_ id: String) {
        let defaults = UserDefaults.standard
        defaults.set(defaults.integer(forKey: prefix + id) + 1, forKey: prefix + id)
        defaults.set(Date().timeIntervalSince1970, forKey: prefix + id + ".at")
    }

    static func count(_ id: String) -> Int {
        UserDefaults.standard.integer(forKey: prefix + id)
    }
}

struct LabFunctionHost: View {
    let function: LabCatalogFunction

    var body: some View {
        LabDestinations.anyView(for: function.destination)
            .onAppear { LabVisit.mark(function.id) }
    }
}

struct LabMissingFunctionView: View {
    let name: String

    var body: some View {
        LabScreen(title: "Funzione non disponibile", subtitle: "La destinazione \(name) non è collegata.") {
            InlineBanner(kind: .error, message: "Catalogo e schermate non allineati.")
        }
    }
}

// MARK: - Piccoli aiuti condivisi

enum LabMath {
    static func ratio(_ value: Double, _ total: Double) -> Double {
        guard total.isFinite, total != 0, value.isFinite else { return 0 }
        return value / total
    }

    static func clamp(_ value: Double, _ lower: Double, _ upper: Double) -> Double {
        guard value.isFinite else { return lower }
        return min(max(value, lower), upper)
    }

    static func percent(_ value: Double) -> String {
        String(format: "%.1f%%", value.isFinite ? value : 0)
    }
}

struct LabInlineField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
            TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .default ? .sentences : .never)
                .autocorrectionDisabled()
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Palette.cardAlt.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

struct LabRemoveButton: View {
    var action: () -> Void

    var body: some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Image(systemName: "trash")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.negative)
                .padding(7)
                .background(Palette.negative.opacity(0.12), in: Circle())
        }
        .buttonStyle(ABTPressableStyle())
    }
}

struct LabBuiltInChip: View {
    var body: some View {
        Text("LOCALE")
            .font(.system(size: 8, weight: .bold))
            .tracking(0.6)
            .foregroundStyle(Palette.positive)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Palette.positive.opacity(0.14), in: Capsule())
    }
}
