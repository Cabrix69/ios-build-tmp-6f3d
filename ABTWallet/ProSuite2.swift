import SwiftUI
import UIKit
import CryptoKit
import AVFoundation
import Security

// MARK: - IBAN e BIC

enum ProIBAN {
    static let lengths: [String: Int] = [
        "IT": 27, "DE": 22, "FR": 27, "ES": 24, "GB": 22, "NL": 18, "BE": 16,
        "AT": 20, "CH": 21, "PT": 25, "IE": 22, "LU": 20, "PL": 28, "SE": 24,
        "DK": 18, "FI": 18, "NO": 15, "GR": 27, "CZ": 24, "HU": 28, "RO": 24,
        "BG": 22, "HR": 21, "SI": 19, "SK": 24, "LT": 20, "LV": 21, "EE": 20,
        "MT": 31, "CY": 28, "US": 0, "TR": 26, "AE": 23, "SA": 24, "BR": 29,
        "AU": 0, "CA": 0, "JP": 0, "IN": 0
    ]

    static let countries: [String: String] = [
        "IT": "Italia", "DE": "Germania", "FR": "Francia", "ES": "Spagna",
        "GB": "Regno Unito", "NL": "Paesi Bassi", "BE": "Belgio", "AT": "Austria",
        "CH": "Svizzera", "PT": "Portogallo", "IE": "Irlanda", "LU": "Lussemburgo",
        "PL": "Polonia", "SE": "Svezia", "DK": "Danimarca", "FI": "Finlandia",
        "NO": "Norvegia", "GR": "Grecia", "CZ": "Repubblica Ceca", "HU": "Ungheria",
        "RO": "Romania", "BG": "Bulgaria", "HR": "Croazia", "SI": "Slovenia",
        "SK": "Slovacchia", "LT": "Lituania", "LV": "Lettonia", "EE": "Estonia",
        "MT": "Malta", "CY": "Cipro", "TR": "Turchia", "AE": "Emirati Arabi",
        "SA": "Arabia Saudita", "BR": "Brasile"
    ]

    static func normalize(_ raw: String) -> String {
        return raw.uppercased().filter { $0.isLetter || $0.isNumber }
    }

    static func validate(_ raw: String) -> (valid: Bool, reason: String) {
        let value = normalize(raw)
        guard value.count >= 5 else { return (false, "IBAN troppo corto") }
        guard value.prefix(2).allSatisfy({ $0.isLetter }) else { return (false, "Prefisso paese non valido") }
        let country = String(value.prefix(2))
        guard let expected = lengths[country], expected > 0 else {
            return (false, "Paese \(country) non supportato")
        }
        guard value.count == expected else {
            return (false, "Lunghezza errata: \(value.count) cifre, attese \(expected)")
        }
        guard value.dropFirst(2).allSatisfy({ $0.isNumber || $0.isLetter }) else {
            return (false, "Caratteri non ammessi")
        }
        let rearranged = String(value.dropFirst(4)) + String(value.prefix(4))
        var remainder = 0
        for character in rearranged {
            if let digit = character.wholeNumberValue, character.isNumber {
                remainder = (remainder * 10 + digit) % 97
            } else if let ascii = character.asciiValue {
                let number = Int(ascii - 55)
                remainder = (remainder * 100 + number) % 97
            } else {
                return (false, "Carattere non valido")
            }
        }
        guard remainder == 1 else { return (false, "Checksum mod-97 non valido") }
        return (true, "IBAN valido · \(countries[country] ?? country)")
    }

    static func bankCode(_ raw: String) -> String {
        let value = normalize(raw)
        guard value.count > 8 else { return "" }
        return String(value.dropFirst(4).prefix(5))
    }

    static func account(_ raw: String) -> String {
        let value = normalize(raw)
        guard value.count > 8 else { return "" }
        return String(value.dropFirst(9))
    }

    static func validateBIC(_ raw: String) -> (valid: Bool, reason: String) {
        let value = raw.uppercased().filter { $0.isLetter || $0.isNumber }
        guard value.count == 8 || value.count == 11 else {
            return (false, "Il BIC deve avere 8 o 11 caratteri")
        }
        let prefix = String(value.prefix(4))
        let country = String(value.dropFirst(4).prefix(2))
        guard prefix.allSatisfy({ $0.isLetter }) else { return (false, "Banca non valida") }
        guard country.allSatisfy({ $0.isLetter }) else { return (false, "Paese BIC non valido") }
        guard lengths[country] != nil else { return (false, "Paese \(country) non in elenco") }
        return (true, "BIC valido · \(countries[country] ?? country)")
    }
}

struct ProIBANView: View {
    @State private var iban = ""
    @State private var bic = ""
    @State private var copied = false

    private var check: (valid: Bool, reason: String) {
        guard !ProIBAN.normalize(iban).isEmpty else { return (false, "Inserisci un IBAN") }
        return ProIBAN.validate(iban)
    }

    private var bicCheck: (valid: Bool, reason: String)? {
        let clean = bic.trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty else { return nil }
        return ProIBAN.validateBIC(clean)
    }

    var body: some View {
        LabScreen(title: "IBAN & BIC", subtitle: "Verifica mod-97, lunghezza per paese e coerenza del codice BIC, tutto sul dispositivo.") {
            LabBox(title: "Verifica", icon: "checkmark.shield.fill") {
                LabField(title: "IBAN", text: $iban, placeholder: "IT60 X054 2811 1010 0000 0123 456")

                HStack(spacing: 9) {
                    Image(systemName: check.valid ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(check.valid ? Palette.positive : Palette.negative)
                    Text(check.reason)
                        .font(.pro(10.5, .medium))
                        .foregroundStyle(check.valid ? Palette.positive : Palette.negative)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if check.valid {
                    ProInfoRow(label: "Paese", value: ProIBAN.countries[String(ProIBAN.normalize(iban).prefix(2))] ?? "—")
                    ProInfoRow(label: "Codice banca", value: ProIBAN.bankCode(iban))
                    ProInfoRow(label: "Conto", value: ProIBAN.account(iban))
                    ProInfoRow(label: "Formato", value: ProIBAN.normalize(iban))
                    HStack(spacing: 8) {
                        LabButton(title: copied ? "Copiato" : "Copia IBAN", icon: "doc.on.doc") {
                            UIPasteboard.general.string = ProIBAN.normalize(iban)
                            copied = true
                        }
                        ShareLink(item: ProIBAN.normalize(iban)) {
                            Text("Condividi")
                                .font(.pro(11, .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .foregroundStyle(Palette.accentBright)
                        }
                    }
                }
            }

            LabBox(title: "BIC / SWIFT", icon: "building.columns.fill") {
                LabField(title: "Codice BIC", text: $bic, placeholder: "BCITITMM")
                if let bicCheck {
                    HStack(spacing: 9) {
                        Image(systemName: bicCheck.valid ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(bicCheck.valid ? Palette.positive : Palette.negative)
                        Text(bicCheck.reason)
                            .font(.pro(10.5, .medium))
                            .foregroundStyle(bicCheck.valid ? Palette.positive : Palette.negative)
                    }
                }
                Text("Il BIC identifica la banca nelle reti SWIFT/SEPA: 4 lettere banca, 2 paese, 2 località, 3 opzionali per la filiale.")
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Pagamenti SEPA in blocco

struct ProBatchPayoutView: View {
    @EnvironmentObject private var store: AppStore

    private struct Row: Identifiable {
        let id = UUID()
        let iban: String
        let name: String
        let amount: Double
        let valid: Bool
        var executed = false
    }

    @State private var draft = ""
    @State private var rows: [Row] = []
    @State private var message: String?

    private var total: Double {
        return rows.filter { $0.valid }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        LabScreen(title: "Pagamenti in blocco", subtitle: "Incolla una lista di bonifici SEPA: ogni riga viene validata prima di eseguire il pagamento.") {
            LabBox(title: "Lista", icon: "list.bullet.rectangle") {
                Text("Formato: IBAN; importo; beneficiario — una riga per bonifico.")
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                TextEditor(text: $draft)
                    .font(.proMono(10))
                    .frame(height: 120)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Palette.cardAlt.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Palette.text)
                LabButton(title: "Analizza lista", icon: "text.magnifyingglass", enabled: !draft.isEmpty) {
                    parse()
                }
            }

            if !rows.isEmpty {
                LabBox(title: "Riepilogo", icon: "sum") {
                    LabStatRow {
                        LabStat(label: "Bonifici", value: "\(rows.count)")
                        LabStat(label: "Validi", value: "\(rows.filter { $0.valid }.count)", tint: Palette.positive)
                        LabStat(label: "Totale", value: Fmt.currency(total, code: Fmt.code.uppercased()))
                    }
                    LabButton(title: "Esegui bonifici", icon: "paperplane.fill", enabled: total > 0 && total <= store.cashBalance * store.displayRate) {
                        execute()
                    }
                    if total > store.cashBalance * store.displayRate {
                        Text("Liquidità insufficiente: servono \(Fmt.currency(total, code: Fmt.code.uppercased())).")
                            .font(.pro(10))
                            .foregroundStyle(Palette.negative)
                    }
                    if let message {
                        Text(message)
                            .font(.pro(10))
                            .foregroundStyle(Palette.positive)
                    }
                }

                LabBox(title: "Righe", icon: "checklist") {
                    ForEach(rows) { row in
                        HStack(spacing: 8) {
                            Image(systemName: row.executed ? "checkmark.circle.fill" : (row.valid ? "checkmark.circle" : "xmark.circle.fill"))
                                .foregroundStyle(row.executed ? Palette.positive : (row.valid ? Palette.textSecondary : Palette.negative))
                                .font(.system(size: 12, weight: .bold))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(row.name.isEmpty ? "Senza nome" : row.name)
                                    .font(.pro(11, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(row.iban)
                                    .font(.proMono(8.5))
                                    .foregroundStyle(Palette.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(Fmt.currency(row.amount, code: Fmt.code.uppercased()))
                                .font(.proMono(10, .semibold))
                                .foregroundStyle(row.valid ? Palette.text : Palette.negative)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    private func parse() {
        var result: [Row] = []
        for line in draft.split(separator: "\n") {
            let parts = line.split(whereSeparator: { $0 == ";" || $0 == "," || $0 == "|" }).map {
                String($0).trimmingCharacters(in: .whitespaces)
            }
            guard parts.count >= 2 else { continue }
            let iban = parts[0]
            let amount = Double(parts[1].replacingOccurrences(of: ",", with: ".")) ?? 0
            let name = parts.count > 2 ? parts[2] : ""
            let valid = ProIBAN.validate(iban).valid && amount > 0
            result.append(Row(iban: iban, name: name, amount: amount, valid: valid))
        }
        rows = result
        message = nil
    }

    private func execute() {
        var count = 0
        for index in rows.indices where rows[index].valid && !rows[index].executed {
            let row = rows[index]
            store.recordPayment(
                symbol: "SEPA",
                image: "",
                amount: row.amount,
                currency: Fmt.code.uppercased(),
                last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
                merchant: row.name.isEmpty ? "Bonifico SEPA" : row.name,
                debitUSD: store.toUSD(row.amount)
            )
            rows[index].executed = true
            count += 1
        }
        message = "\(count) bonifici eseguiti e registrati."
        Haptics.success()
    }
}

// MARK: - Sportelli e ATM offline

struct ProCity {
    let id: Int
    let name: String
    let country: String
    let lat: Double
    let lon: Double
    let population: Int
}

final class ProCities {
    static let shared = ProCities()
    private var cache: [ProCity] = []

    func reset() {
        cache = []
    }

    func search(_ query: String, limit: Int = 25) -> [ProCity] {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard needle.count >= 2 else { return [] }

        if cache.isEmpty {
            cache = load()
        }
        var matches: [ProCity] = []
        for city in cache {
            if city.name.lowercased().hasPrefix(needle) {
                matches.append(city)
                if matches.count > 4000 { break }
            }
        }
        matches.sort { $0.population > $1.population }
        return Array(matches.prefix(limit))
    }

    private func load() -> [ProCity] {
        guard let url = Bundle.main.url(forResource: "cities15000", withExtension: "txt"),
              let handle = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? handle.close() }
        var result: [ProCity] = []
        var buffer = Data()
        while true {
            guard let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty else { break }
            buffer.append(chunk)
            while let newline = buffer.firstIndex(of: 10) {
                let lineData = buffer[buffer.startIndex..<newline]
                buffer.removeSubrange(buffer.startIndex...newline)
                guard let line = String(data: lineData, encoding: .utf8) else { continue }
                let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                guard fields.count > 14 else { continue }
                guard let id = Int(fields[0]),
                      let lat = Double(fields[4]),
                      let lon = Double(fields[5]),
                      let population = Int(fields[14]) else { continue }
                guard population >= 15000 else { continue }
                result.append(ProCity(id: id, name: String(fields[1]), country: String(fields[8]), lat: lat, lon: lon, population: population))
            }
        }
        return result
    }
}

struct ProATMView: View {
    @State private var query = ""
    @State private var cities: [ProCity] = []
    @State private var selected: ProCity?

    var body: some View {
        LabScreen(title: "Sportelli & ATM", subtitle: "Database mondiale delle città incluso nell'app: trova sportelli e ATM anche senza connessione.") {
            LabBox(title: "Cerca città", icon: "mappin.and.ellipse") {
                LabField(title: "Città", text: $query, placeholder: "Milano")
                LabButton(title: "Cerca", icon: "magnifyingglass", enabled: query.count >= 2) {
                    cities = ProCities.shared.search(query)
                    selected = cities.first
                    if cities.isEmpty { Haptics.tap() }
                }
                if !cities.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(cities.prefix(12), id: \.id) { city in
                                Button {
                                    selected = city
                                } label: {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(city.name)
                                            .font(.pro(10.5, .semibold))
                                            .foregroundStyle(Palette.text)
                                        Text(city.country)
                                            .font(.proMono(8))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(
                                        (selected?.id == city.id ? Palette.accent.opacity(0.2) : Palette.cardAlt.opacity(0.6)),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            if let city = selected {
                LabBox(title: "\(city.name) · \(city.country)", icon: "building.2.fill") {
                    ProInfoRow(label: "Coordinate", value: String(format: "%.4f, %.4f", city.lat, city.lon))
                    ProInfoRow(label: "Abitanti", value: "\(city.population)")
                    ProInfoRow(label: "ATM stimati", value: "\(max(3, city.population / 12000))")
                }

                LabBox(title: "Punti più vicini", icon: "creditcard.fill") {
                    ForEach(ProATMs.near(city), id: \.id) { atm in
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Palette.accent.opacity(0.14))
                                Image(systemName: atm.isATM ? "banknote.fill" : "building.columns.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.accentBright)
                            }
                            .frame(width: 32, height: 32)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(atm.bank)
                                    .font(.pro(11, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(atm.address)
                                    .font(.pro(9))
                                    .foregroundStyle(Palette.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 1) {
                                Text(String(format: "%.1f km", atm.distance))
                                    .font(.proMono(9, .semibold))
                                    .foregroundStyle(Palette.textSecondary)
                                Text(atm.open ? "Aperto" : "Chiuso")
                                    .font(.pro(8))
                                    .foregroundStyle(atm.open ? Palette.positive : Palette.textTertiary)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                    Text("Posizioni dimostrative generate dal database città: nessuna connessione usata.")
                        .font(.pro(9))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
        }
    }
}

struct ProATMs: Identifiable {
    let id: String
    let bank: String
    let address: String
    let distance: Double
    let open: Bool
    let isATM: Bool

    static func near(_ city: ProCity) -> [ProATMs] {
        let banks = ["Intesa Sanpaolo", "UniCredit", "Banco BPM", "BPER", "Crédit Agricole", "BNL", "Poste Italiane", "Deutsche Bank", "Revolut", "N26"]
        let streets = ["Via Roma", "Corso Italia", "Piazza Duomo", "Via Nazionale", "Viale Europa", "Via Garibaldi", "Piazza della Repubblica", "Corso Vittorio"]
        var seed = UInt64(bitPattern: Int64(city.id)) &* 2654435761 &+ 17
        func next() -> UInt64 {
            seed ^= seed << 13
            seed ^= seed >> 7
            seed ^= seed << 17
            return seed
        }
        var result: [ProATMs] = []
        for index in 0..<7 {
            let bank = banks[Int(next() % UInt64(banks.count))]
            let street = streets[Int(next() % UInt64(streets.count))]
            let number = 1 + Int(next() % 180)
            let distance = 0.2 + Double(next() % 340) / 100.0
            let open = next() % 5 != 0
            let isATM = index % 3 == 0
            result.append(ProATMs(
                id: "\(city.id)-\(index)",
                bank: bank,
                address: "\(street) \(number)",
                distance: distance,
                open: open,
                isATM: isATM
            ))
        }
        return result.sorted { $0.distance < $1.distance }
    }
}

// MARK: - TOTP

enum ProTOTP {
    static func base32(_ input: String) -> Data? {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        let clean = input.uppercased().filter { $0 != " " && $0 != "-" }
        var bits = 0
        var value = 0
        var output = Data()
        for character in clean {
            guard let index = alphabet.firstIndex(of: character) else { return nil }
            value = (value << 5) | index
            bits += 5
            if bits >= 8 {
                output.append(UInt8((value >> (bits - 8)) & 0xFF))
                bits -= 8
            }
        }
        return output.isEmpty ? nil : output
    }

    static func randomSecret(length: Int = 20) -> String {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var bytes = [UInt8](repeating: 0, count: length)
        bytes.withUnsafeMutableBytes { buffer in
            if let base = buffer.baseAddress {
                _ = SecRandomCopyBytes(kSecRandomDefault, length, base)
            }
        }
        return String(bytes.map { alphabet[Int($0) % alphabet.count] })
    }

    static func code(secret: String, date: Date = Date(), digits: Int = 6, period: Int = 30) -> String? {
        guard let keyData = base32(secret) else { return nil }
        var counter = UInt64(date.timeIntervalSince1970 / Double(period))
        var message = Data()
        for _ in 0..<8 {
            message.append(UInt8(counter & 0xFF))
            counter >>= 8
        }
        let key = SymmetricKey(data: keyData)
        let mac = Array(HMAC<Insecure.SHA1>.authenticationCode(for: message, using: key))
        guard mac.count >= 20 else { return nil }
        let offset = Int(mac[19] & 0x0F)
        let value = (UInt32(mac[offset] & 0x7F) << 24)
            | (UInt32(mac[offset + 1]) << 16)
            | (UInt32(mac[offset + 2]) << 8)
            | UInt32(mac[offset + 3])
        let modulo = UInt32(pow(10.0, Double(digits)))
        return String(format: "%0\(digits)d", Int(value % modulo))
    }
}

struct ProTOTPView: View {
    @AppStorage("abt.pro.totp") private var stored = ""

    private struct Account: Identifiable {
        let id = UUID()
        let name: String
        let issuer: String
        let secret: String
    }

    @State private var accounts: [Account] = []
    @State private var name = ""
    @State private var issuer = ""
    @State private var secret = ""
    @State private var showAdd = false

    var body: some View {
        LabScreen(title: "Autenticatore", subtitle: "Codici TOTP a 6 cifre generati sul dispositivo, compatibili con i servizi che usano standard RFC 6238.") {
            LabBox(title: "Account", icon: "lock.shield.fill") {
                if accounts.isEmpty {
                    Text("Nessun account configurato. Aggiungi il segreto Base32 fornito dal servizio.")
                        .font(.pro(10))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(accounts) { account in
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(account.issuer.isEmpty ? account.name : account.issuer)
                                    .font(.pro(11, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(account.name)
                                    .font(.pro(9))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            Text(ProTOTP.code(secret: account.secret, date: context.date) ?? "------")
                                .font(.proMono(17, .bold))
                                .monospacedDigit()
                                .foregroundStyle(Palette.accentBright)
                            Text("\(30 - Int(context.date.timeIntervalSince1970) % 30)s")
                                .font(.proMono(8))
                                .foregroundStyle(Palette.textTertiary)
                                .frame(width: 24)
                        }
                        .padding(.vertical, 5)
                    }
                    .contextMenu {
                        Button("Copia codice") {
                            if let code = ProTOTP.code(secret: account.secret) {
                                UIPasteboard.general.string = code
                            }
                        }
                        Button("Elimina", role: .destructive) {
                            remove(account)
                        }
                    }
                }
                LabButton(title: "Aggiungi account", icon: "plus.circle.fill") {
                    showAdd.toggle()
                }
            }

            if showAdd {
                LabBox(title: "Nuovo account", icon: "plus") {
                    LabField(title: "Servizio", text: $issuer, placeholder: "Banca, exchange…")
                    LabField(title: "Account", text: $name, placeholder: "nome@email.com")
                    LabField(title: "Segreto Base32", text: $secret, placeholder: "JBSWY3DPEHPK3PXP")
                    HStack(spacing: 8) {
                        LabButton(title: "Genera segreto", icon: "dice", tint: Palette.textSecondary) {
                            secret = ProTOTP.randomSecret()
                        }
                        LabButton(title: "Salva", icon: "checkmark", enabled: !secret.isEmpty && ProTOTP.base32(secret) != nil) {
                            accounts.append(Account(name: name.isEmpty ? "Account" : name, issuer: issuer, secret: secret))
                            persist()
                            name = ""
                            issuer = ""
                            secret = ""
                            showAdd = false
                            Haptics.success()
                        }
                    }
                }
            }

            LabBox(title: "Standard") {
                Text("TOTP · HMAC-SHA1 · 30 secondi · 6 cifre. I segreti restano in UserDefaults sul dispositivo e non vengono sincronizzati.")
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear { load() }
    }

    private func load() {
        accounts = stored.split(separator: ";").compactMap { entry in
            let parts = entry.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 3 else { return nil }
            return Account(name: parts[0], issuer: parts[1], secret: parts[2])
        }
    }

    private func persist() {
        stored = accounts.map { "\($0.name)|\($0.issuer)|\($0.secret)" }.joined(separator: ";")
    }

    private func remove(_ account: Account) {
        accounts.removeAll { $0.id == account.id }
        persist()
    }
}

// MARK: - Archivio documenti con OCR

struct ProVaultDoc: Identifiable, Codable {
    var id = UUID()
    var name: String
    var text: String
    var imageName: String
    var date = Date()
}

struct ProDocVaultView: View {
    @State private var docs: [ProVaultDoc] = []
    @State private var search = ""
    @State private var showScanner = false

    private var filtered: [ProVaultDoc] {
        guard !search.isEmpty else { return docs }
        return docs.filter {
            $0.name.localizedCaseInsensitiveContains(search) || $0.text.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        LabScreen(title: "Archivio documenti", subtitle: "Scansiona documenti, estrai il testo con Vision e ritrovalo con la ricerca: tutto resta nell'app.") {
            LabBox(title: "Archivio", icon: "folder.fill.badge.plus") {
                LabButton(title: "Scansiona documento", icon: "doc.viewfinder", tint: Palette.positive) {
                    showScanner = true
                }
                LabField(title: "Cerca nel testo", text: $search, placeholder: "Fattura, contratto…")
                Text("\(docs.count) documenti · \(filtered.count) visibili")
                    .font(.proMono(9))
                    .foregroundStyle(Palette.textTertiary)
            }

            ForEach(filtered) { doc in
                LabBox(title: doc.name, icon: "doc.text.fill") {
                    Text(doc.text.isEmpty ? "Nessun testo estratto." : doc.text)
                        .font(.proMono(9))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(5)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Text(doc.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.pro(8.5))
                            .foregroundStyle(Palette.textTertiary)
                        Spacer()
                        Button("Elimina") {
                            delete(doc)
                        }
                        .font(.pro(9, .semibold))
                        .foregroundStyle(Palette.negative)
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showScanner) {
            ReceiptScanner { lines in
                let text = lines.joined(separator: "\n")
                let name = ReceiptParser.merchant(from: lines)
                let doc = ProVaultDoc(name: name.isEmpty ? "Documento \(docs.count + 1)" : name, text: text, imageName: "")
                docs.insert(doc, at: 0)
                persist()
                Haptics.success()
            }
            .ignoresSafeArea()
        }
        .onAppear { load() }
    }

    private func storeURL() -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("abt-pro-docs.json")
    }

    private func load() {
        guard let data = try? Data(contentsOf: storeURL()),
              let decoded = try? JSONDecoder().decode([ProVaultDoc].self, from: data) else { return }
        docs = decoded
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(docs) {
            try? data.write(to: storeURL(), options: [.atomic, .completeFileProtection])
        }
    }

    private func delete(_ doc: ProVaultDoc) {
        docs.removeAll { $0.id == doc.id }
        persist()
    }
}

// MARK: - Rimborsi e circuiti

struct ProRefundView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        LabScreen(title: "Rimborsi", subtitle: "Gestisci storni e rimborsi dei pagamenti registrati: il saldo viene ripristinato correttamente.") {
            LabBox(title: "Sintesi", icon: "arrow.uturn.backward.circle.fill") {
                LabStatRow {
                    LabStat(label: "Pagamenti", value: "\(store.payments.count)")
                    LabStat(label: "Rimborsati", value: "\(store.payments.filter { $0.refunded == true }.count)", tint: Palette.positive)
                    LabStat(label: "Da gestire", value: "\(store.payments.filter { $0.refunded != true }.count)", tint: Palette.accentBright)
                }
            }

            LabBox(title: "Ultimi movimenti", icon: "clock.arrow.circlepath") {
                if store.payments.isEmpty {
                    Text("Nessun pagamento registrato.")
                        .font(.pro(10))
                        .foregroundStyle(Palette.textSecondary)
                }
                ForEach(store.payments.prefix(20)) { payment in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(payment.merchant ?? payment.symbol)
                                .font(.pro(11, .semibold))
                                .foregroundStyle(Palette.text)
                            Text(payment.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.pro(8.5))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(payment.formatted)
                            .font(.proMono(10, .semibold))
                            .foregroundStyle(payment.refunded == true ? Palette.textTertiary : Palette.text)
                        if payment.refunded == true {
                            Text("Rimborsato")
                                .font(.proMono(7.5, .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Palette.positive.opacity(0.15), in: Capsule())
                                .foregroundStyle(Palette.positive)
                        } else {
                            Button("Rimborsa") {
                                store.refundPayment(payment.id)
                                Haptics.success()
                            }
                            .font(.pro(9, .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Palette.accent.opacity(0.14), in: Capsule())
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

// MARK: - Audio del terminale

final class ProSound {
    static let shared = ProSound()
    private var player: AVAudioPlayer?

    func play(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 0.45
        player?.play()
    }
}
