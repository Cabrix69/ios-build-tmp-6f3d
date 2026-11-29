import SwiftUI

// MARK: - CAP e codici postali del mondo

struct ProPostalPlace: Identifiable, Hashable {
    var id: String { "\(country)-\(postal)-\(place)" }
    let country: String
    let postal: String
    let place: String
    let region: String
    let lat: Double
    let lon: Double
}

final class ProPostalDB {
    static let shared = ProPostalDB()

    private var recent: [String: [ProPostalPlace]] = [:]
    private let lock = NSLock()

    func reset() {
        lock.lock()
        recent.removeAll()
        lock.unlock()
    }

    func search(_ query: String, limit: Int = 40) -> [ProPostalPlace] {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard needle.count >= 2 else { return [] }

        lock.lock()
        if let cached = recent[needle] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        var results: [ProPostalPlace] = []
        var seen = Set<String>()

        for part in 1...4 {
            guard results.count < limit * 4 else { break }
            guard let url = Bundle.main.url(forResource: "postal_\(part)", withExtension: "txt"),
                  let handle = try? FileHandle(forReadingFrom: url) else { continue }
            defer { try? handle.close() }
            var buffer = Data()

            while results.count < limit * 4 {
                guard let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty else { break }
                buffer.append(chunk)
                while let newline = buffer.firstIndex(of: 10) {
                    let lineData = buffer[buffer.startIndex..<newline]
                    buffer.removeSubrange(buffer.startIndex...newline)
                    guard let line = String(data: lineData, encoding: .utf8) else { continue }
                    let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                    guard fields.count > 10 else { continue }
                    let postal = String(fields[1])
                    let place = String(fields[2])
                    guard postal.lowercased().hasPrefix(needle) || place.lowercased().hasPrefix(needle) else { continue }
                    guard let lat = Double(fields[9]), let lon = Double(fields[10]) else { continue }
                    let key = "\(fields[0])-\(postal)-\(place)"
                    guard !seen.contains(key) else { continue }
                    seen.insert(key)
                    results.append(ProPostalPlace(
                        country: String(fields[0]),
                        postal: postal,
                        place: place,
                        region: String(fields[3]),
                        lat: lat,
                        lon: lon
                    ))
                }
            }
        }

        // Prima i CAP che iniziano esattamente con la ricerca, poi il resto.
        results.sort { left, right in
            let leftExact = left.postal.lowercased().hasPrefix(needle)
            let rightExact = right.postal.lowercased().hasPrefix(needle)
            if leftExact != rightExact { return leftExact }
            return left.place < right.place
        }
        let output = Array(results.prefix(limit))

        lock.lock()
        if recent.count > 40 { recent.removeAll() }
        recent[needle] = output
        lock.unlock()

        return output
    }
}

struct ProPostalView: View {
    @State private var query = ""
    @State private var results: [ProPostalPlace] = []
    @State private var searching = false
    @State private var copied = ""

    var body: some View {
        LabScreen(title: "CAP del mondo", subtitle: "Oltre un milione di codici postali di tutti i paesi, con località, regione e coordinate, inclusi nell'app.") {
            LabBox(title: "Cerca", icon: "envelope.fill") {
                LabField(title: "CAP o città", text: $query, placeholder: "20121 oppure Milano")
                LabButton(title: searching ? "Ricerca…" : "Cerca", icon: "magnifyingglass", enabled: query.count >= 2 && !searching) {
                    run()
                }
                Text("La ricerca avviene sui file locali: nessuna richiesta di rete.")
                    .font(.pro(9))
                    .foregroundStyle(Palette.textTertiary)
            }

            LabBox(title: "Risultati", icon: "mappin.and.ellipse") {
                if results.isEmpty && !searching {
                    Text("Inserisci almeno due caratteri per cercare tra i codici postali.")
                        .font(.pro(10))
                        .foregroundStyle(Palette.textSecondary)
                }
                ForEach(results) { item in
                    HStack(spacing: 10) {
                        Text(item.postal)
                            .font(.proMono(10, .bold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 60, alignment: .leading)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.place)
                                .font(.pro(11, .semibold))
                                .foregroundStyle(Palette.text)
                                .lineLimit(1)
                            Text("\(item.region) · \(item.country) · \(String(format: "%.2f, %.2f", item.lat, item.lon))")
                                .font(.pro(8.5))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Button {
                            UIPasteboard.general.string = item.postal
                            copied = item.id
                        } label: {
                            Image(systemName: copied == item.id ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func run() {
        let target = query
        searching = true
        DispatchQueue.global(qos: .userInitiated).async {
            let found = ProPostalDB.shared.search(target)
            DispatchQueue.main.async {
                results = found
                searching = false
                Haptics.tap()
            }
        }
    }
}

// MARK: - Scritture del mondo

struct ProScriptsView: View {
    private struct Sample: Identifiable {
        var id: String { title }
        let title: String
        let font: String
        let text: String
        let native: String
    }

    private let samples: [Sample] = [
        Sample(title: "Italiano · ABC", font: "IBMPlexSans", text: "Saldo disponibile: 1.234,56 €", native: "Latino"),
        Sample(title: "日本語", font: "NotoSansJP", text: "残高は千二百三十四円です", native: "Giapponese"),
        Sample(title: "한국어", font: "NotoSansKR", text: "잔액은 천이백삼십사 원입니다", native: "Coreano"),
        Sample(title: "简体中文", font: "NotoSansSC", text: "可用余额为一千二百三十四元", native: "Cinese semplificato"),
        Sample(title: "繁體中文", font: "NotoSansTC", text: "可用餘額為一千二百三十四元", native: "Cinese tradizionale"),
        Sample(title: "العربية", font: "NotoSansArabic", text: "الرصيد المتاح ألف ومئتان وأربعة وثلاثون", native: "Arabo"),
        Sample(title: "हिन्दी", font: "NotoSansDevanagari", text: "उपलब्ध शेष एक हज़ार दो सौ चौंतीस है", native: "Devanagari")
    ]

    var body: some View {
        LabScreen(title: "Lingue e scritture", subtitle: "I font multilingua inclusi nell'app: ogni scrittura viene renderizzata sul dispositivo, anche senza rete.") {
            ForEach(samples) { sample in
                LabBox(title: sample.native, icon: "textformat") {
                    Text(sample.text)
                        .font(.custom(sample.font, size: 17))
                        .foregroundStyle(Palette.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(sample.title)
                        .font(.proMono(8.5))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            LabBox(title: "Copertura") {
                Text("Giapponese, coreano, cinese semplificato e tradizionale, arabo e devanagari: circa 50 MB di font inclusi, usati per nomi, esercenti e documenti internazionali.")
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
