#if DEBUG
import SwiftUI
import Foundation

struct LabSelfTestView: View {
    @State private var report = "LAB_SELFTEST RUNNING"

    var body: some View {
        LabScreen(title: "Self-test Lab", subtitle: "Controllo automatico del catalogo e della persistenza.") {
            LabBox(title: "Risultato", icon: "checkmark.seal.fill") {
                Text(report)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(report.hasPrefix("LAB_SELFTEST PASS") ? Palette.positive : Palette.negative)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onAppear(perform: run)
    }

    private func run() {
        let result = LabSelfTest.run()
        report = result
        print(result)
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? result.write(to: documents.appendingPathComponent("selftest.txt"), atomically: true, encoding: .utf8)
    }
}

enum LabSelfTest {
    private static func loadMatrix(_ phase: String) -> LabMatrixReport? {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        let url = documents.appendingPathComponent("lab-matrix-\(phase).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(LabMatrixReport.self, from: data)
    }

    private struct Probe: Codable, Equatable {
        var id: UUID
        var values: [Double]
        var date: Date
    }

    static func run() -> String {
        var failures: [String] = []

        if LabCatalog.total != LabCatalog.functions.count {
            failures.append("totale non coerente con le funzioni")
        }
        if LabCatalog.freeCount + LabCatalog.proCount != LabCatalog.total {
            failures.append("Free + Pro non fa il totale")
        }
        if LabCatalog.freeGroups.count + LabCatalog.proGroups.count != LabCatalog.groupCount {
            failures.append("gruppi Free + Pro non fanno il totale")
        }
        if Set(LabCatalog.groups.map { $0.id }).count != LabCatalog.groups.count {
            failures.append("id gruppo duplicati")
        }
        if Set(LabCatalog.functions.map { $0.id }).count != LabCatalog.functions.count {
            failures.append("id funzione duplicati")
        }
        if Set(LabCatalog.functions.map { $0.destination }).count != LabCatalog.functions.count {
            failures.append("destinazioni duplicate")
        }
        for group in LabCatalog.groups {
            let count = LabCatalog.functions(in: group.id).count
            if count != 10 {
                failures.append("gruppo \(group.id) con \(count) funzioni")
            }
        }

        let probe = Probe(id: UUID(), values: [1.5, 2.25, -3], date: Date(timeIntervalSince1970: 1_800_000_000))
        LabCodec.save(probe, key: "selftest.probe")
        if LabCodec.load(Probe.self, key: "selftest.probe") != probe {
            failures.append("round-trip JSON fallito")
        }
        LabCodec.remove(key: "selftest.probe")

        let csv = "2026-11-02,Supermercato,42.50,food\n2026-11-03,Stazione,18.00,travel\nriga non valida"
        let parsed = LabCSV.parse(csv)
        if parsed.movements.count != 2 {
            failures.append("parser CSV: attesi 2 movimenti, trovati \(parsed.movements.count)")
        }
        if parsed.errors.isEmpty {
            failures.append("parser CSV: riga non valida non segnalata")
        }
        if let first = parsed.movements.first, first.duplicateKey.isEmpty {
            failures.append("chiave duplicato vuota")
        }

        let account = LabAccount(name: "Test", currency: "EUR", balance: 100)
        let rates = [LabFXRate(code: "EUR", unitsPerUSD: 0.8)]
        let converted = LabAccountFX.usd(account.balance, currency: account.currency, rates: rates)
        if abs(converted - 125) > 0.001 {
            failures.append("conversione valuta errata: \(converted)")
        }

        let required = SmokeHarness.requiredVisits
        for id in required {
            if LabCatalog.function(id) == nil {
                failures.append("id campione assente dal catalogo: \(id)")
            } else if LabVisit.count(id) == 0 {
                failures.append("funzione mai aperta: \(id)")
            }
        }

        let expected = LabCatalog.e2eFunctions
        if expected.isEmpty {
            failures.append("nessuna funzione marcata e2e nel catalogo")
        }
        if let seed = loadMatrix("seed"), let verify = loadMatrix("verify") {
            if seed.expected != expected.count || seed.entries.count != expected.count {
                failures.append("matrice seed incompleta: \(seed.entries.count)/\(expected.count)")
            }
            if verify.expected != expected.count || verify.entries.count != expected.count {
                failures.append("matrice verify incompleta: \(verify.entries.count)/\(expected.count)")
            }
            var seedByID: [String: LabMatrixEntry] = [:]
            var verifyByID: [String: LabMatrixEntry] = [:]
            for entry in seed.entries { seedByID[entry.id] = entry }
            for entry in verify.entries { verifyByID[entry.id] = entry }
            for function in expected {
                guard let first = seedByID[function.id], let second = verifyByID[function.id] else {
                    failures.append("funzione nuova non aperta dalla matrice: \(function.id)")
                    continue
                }
                if !first.opened || first.missing || !first.visited {
                    failures.append("schermata non raggiungibile: \(function.id)")
                }
                if first.fields == 0 {
                    failures.append("nessun campo di input verificato: \(function.id)")
                }
                if !first.emptyApplied {
                    failures.append("input vuoto non applicato: \(function.id)")
                }
                if !first.invalidApplied {
                    failures.append("input non valido non applicato: \(function.id)")
                }
                if first.keys.isEmpty {
                    failures.append("nessuno stato @LabStored nella schermata: \(function.id)")
                }
                if Set(first.keys.keys) != Set(second.keys.keys) {
                    failures.append("chiavi persistenti cambiate tra i due avvii: \(function.id)")
                }
                for (key, restored) in second.keys where !restored {
                    failures.append("stato non riletto dopo il riavvio: \(function.id) · \(key)")
                }
            }
        } else {
            failures.append("report matrice seed/verify mancante")
        }

        let details = "functions=\(LabCatalog.total) groups=\(LabCatalog.groupCount) free=\(LabCatalog.freeCount) pro=\(LabCatalog.proCount) e2e=\(expected.count) visits=\(required.count)"
        if failures.isEmpty {
            return "LAB_SELFTEST PASS " + details
        }
        return "LAB_SELFTEST FAIL " + details + "\n- " + failures.joined(separator: "\n- ")
    }
}
#endif
