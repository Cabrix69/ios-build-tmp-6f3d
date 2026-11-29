import SwiftUI
import UIKit
import Foundation

// MARK: - Persistenza delle nuove funzioni

/// Codifica JSON dentro UserDefaults, sotto il prefisso del laboratorio.
/// `Lab.resetAll()` cancella anche queste chiavi.
enum LabCodec {
    private static let prefix = "abt.lab.json."

    /// I dati vivono in un file JSON con scrittura atomica: sopravvivono anche
    /// a una chiusura forzata, dove UserDefaults potrebbe non essere ancora stato
    /// scaricato su disco. UserDefaults resta come fallback per i dati già salvati.
    private static var directory: URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        return base.appendingPathComponent("ABTLabJSON", isDirectory: true)
    }

    private static func fileURL(_ key: String) -> URL? {
        guard let directory else { return nil }
        let name = key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key
        return directory.appendingPathComponent(name + ".json")
    }

    static func load<Value: Decodable>(_ type: Value.Type, key: String) -> Value? {
        if let url = fileURL(key), let data = try? Data(contentsOf: url),
           let value = try? JSONDecoder().decode(Value.self, from: data) {
            return value
        }
        guard let data = UserDefaults.standard.data(forKey: prefix + key) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    static func save<Value: Encodable>(_ value: Value, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        if let directory, let url = fileURL(key) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        }
        UserDefaults.standard.set(data, forKey: prefix + key)
    }

    static func remove(key: String) {
        if let url = fileURL(key) { try? FileManager.default.removeItem(at: url) }
        UserDefaults.standard.removeObject(forKey: prefix + key)
    }

    static func removeAll() {
        if let directory { try? FileManager.default.removeItem(at: directory) }
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            defaults.removeObject(forKey: key)
        }
    }
}

/// Proprietà SwiftUI che salva ogni modifica e ricarica all'apertura.
@propertyWrapper
struct LabStored<Value: Codable>: DynamicProperty {
    @State private var value: Value
    private let key: String

    init(_ key: String, default defaultValue: Value) {
        self.key = key
        let saved = LabCodec.load(Value.self, key: key)
        if let saved {
            _value = State(initialValue: saved)
        } else {
            _value = State(initialValue: defaultValue)
            // Anche lo stato iniziale esiste su disco: la matrice E2E può
            // verificarlo dopo un riavvio senza dover simulare ogni form.
            LabCodec.save(defaultValue, key: key)
        }
        LabMatrixAudit.register(key: key, restored: saved != nil)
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

// MARK: - Matrice E2E

/// Stato condiviso dalla matrice Debug: registra le chiavi `@LabStored`
/// realmente create dalla schermata corrente e applica input non validi.
/// In Release resta inerte.
enum LabMatrixAudit {
    static var keys: [String: Bool] = [:]
    static var fields = 0
    static var emptyApplied = false
    static var invalidApplied = false
    static var missing = false

    static func begin() {
        keys = [:]
        fields = 0
        emptyApplied = false
        invalidApplied = false
        missing = false
    }

    static func register(key: String, restored: Bool) {
        guard LabMatrixDriver.shared.active else { return }
        if keys[key] == nil { keys[key] = restored }
    }

    static func noteField() {
        guard LabMatrixDriver.shared.active else { return }
        fields += 1
    }

    static func noteEmpty() {
        guard LabMatrixDriver.shared.active else { return }
        emptyApplied = true
    }

    static func noteInvalid() {
        guard LabMatrixDriver.shared.active else { return }
        invalidApplied = true
    }

    static func noteMissing() {
        guard LabMatrixDriver.shared.active else { return }
        missing = true
    }
}

final class LabMatrixDriver: ObservableObject {
    static let shared = LabMatrixDriver()
    static let invalidValue = "### 999,99 !!"

    @Published private(set) var emptyTick = 0
    @Published private(set) var invalidTick = 0
    private(set) var active = false

    func beginScreen() {
        active = true
        emptyTick = 0
        invalidTick = 0
    }

    func applyEmpty() {
        guard active else { return }
        emptyTick += 1
    }

    func applyInvalid() {
        guard active else { return }
        invalidTick += 1
    }

    func end() { active = false }
}

// MARK: - Visite e navigazione dal catalogo

enum LabVisit {
    private static func key(_ id: String) -> String { "visit." + id }

    static func mark(_ id: String) {
        LabCodec.save(count(id) + 1, key: key(id))
        LabCodec.save(Date().timeIntervalSince1970, key: key(id) + ".at")
    }

    static func count(_ id: String) -> Int {
        LabCodec.load(Int.self, key: key(id)) ?? 0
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
        .onAppear { LabMatrixAudit.noteMissing() }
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
