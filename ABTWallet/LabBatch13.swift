import SwiftUI

// MARK: - Gruppo 13 · Import e riconciliazione (10 funzioni Pro)

struct LabCSVImportView: View {
    @LabStored("import.raw", default: "2026-11-02,Supermercato,42.50,food\n2026-11-03,Stazione,18.00,travel") private var raw: String
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.logs", default: []) private var logs: [LabImportLog]
    @LabStored("import.rules", default: []) private var rules: [LabMerchantRule]
    @State private var message: String?
    @ObservedObject private var labDriver = LabMatrixDriver.shared

    private var preview: LabCSV.Result { LabCSV.parse(raw, rules: rules) }

    var body: some View {
        LabScreen(title: "Importa CSV", subtitle: "Incolla righe data, esercente, importo e categoria. Ogni riga viene validata prima di entrare.") {
            LabBox(title: "Movimenti", icon: "square.and.arrow.down.fill") {
                TextEditor(text: $raw)
                    .font(.system(size: 11, design: .monospaced))
                    .frame(minHeight: 150)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .onAppear { LabMatrixAudit.noteField() }
                    .onChange(of: labDriver.emptyTick) { _, _ in
                        guard labDriver.active else { return }
                        raw = ""
                        LabMatrixAudit.noteEmpty()
                    }
                    .onChange(of: labDriver.invalidTick) { _, _ in
                        guard labDriver.active else { return }
                        raw = LabMatrixDriver.invalidValue
                        LabMatrixAudit.noteInvalid()
                    }
                LabStatRow {
                    LabStat(label: "Righe valide", value: "\(preview.movements.count)", tint: Palette.positive)
                    LabStat(label: "Scarti", value: "\(preview.errors.count)", tint: preview.errors.isEmpty ? Palette.text : Palette.negative)
                    LabStat(label: "Totali", value: "\(movements.count)")
                }
                LabButton(title: "Importa movimenti", icon: "tray.and.arrow.down.fill", enabled: !preview.movements.isEmpty) {
                    let existing = Set(movements.map { $0.duplicateKey })
                    let fresh = preview.movements.filter { !existing.contains($0.duplicateKey) }
                    movements.append(contentsOf: fresh)
                    let skipped = preview.movements.count - fresh.count
                    logs.insert(LabImportLog(date: Date(), imported: fresh.count, rejected: preview.errors.count + skipped, source: "CSV"), at: 0)
                    message = "Importati \(fresh.count) movimenti" + (skipped > 0 ? ", \(skipped) già presenti" : "") + "."
                }
                if let message { InlineBanner(kind: .success, message: message) }
                if !preview.errors.isEmpty {
                    InlineBanner(kind: .error, message: preview.errors.prefix(4).joined(separator: " "))
                }
            }

            LabBox(title: "Anteprima", icon: "eye.fill") {
                if preview.movements.isEmpty { LabEmpty(text: "Nessuna riga valida da mostrare.") }
                ForEach(preview.movements.prefix(6)) { item in
                    LabRow(title: item.merchant, subtitle: LabDates.day(item.date) + " · " + PaymentCategory.label(for: item.category), trailing: Fmt.currency(item.amount, code: Fmt.code, decimals: 2))
                }
            }

            LabNote(text: "Formato accettato: data,esercente,importo,categoria. Sono supportati anche il punto e virgola e le date gg/mm/aaaa.")
        }
    }
}

struct LabDateNormalizerView: View {
    @LabStored("import.date.input", default: "") private var input: String
    @LabStored("import.date.history", default: []) private var history: [String]

    private var parsed: Date? { LabDates.parse(input) }

    var body: some View {
        LabScreen(title: "Normalizza date", subtitle: "Trasforma date scritte in formati diversi in una data affidabile.") {
            LabBox(title: "Data", icon: "calendar.badge.clock") {
                LabField(title: "Testo", text: $input, placeholder: "2026-11-02, 02/11/2026, 2 nov 2026…")
                if let parsed {
                    LabStatRow {
                        LabStat(label: "Riconosciuta", value: LabDates.day(parsed), tint: Palette.positive)
                        LabStat(label: "ISO", value: ISO8601DateFormatter().string(from: parsed).prefix(10).description)
                    }
                    LabButton(title: "Salva nella cronologia", icon: "plus", enabled: !input.trimmingCharacters(in: .whitespaces).isEmpty) {
                        let clean = input.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !clean.isEmpty else { return }
                        history.insert(clean + " → " + LabDates.day(parsed), at: 0)
                        if history.count > 40 { history.removeLast(history.count - 40) }
                        input = ""
                    }
                } else {
                    InlineBanner(kind: input.isEmpty ? .info : .error, message: input.isEmpty ? "Scrivi una data per vederla normalizzata." : "Formato non riconosciuto: prova gg/mm/aaaa o aaaa-mm-gg.")
                }
            }

            LabBox(title: "Cronologia · \(history.count)", icon: "clock.arrow.circlepath") {
                if history.isEmpty { LabEmpty(text: "Nessuna data salvata.") }
                ForEach(Array(history.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        LabRemoveButton { history.remove(at: pair.offset) }
                    }
                    .padding(.vertical, 4)
                    if pair.offset < history.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabDuplicateFinderView: View {
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.duplicates.query", default: "") private var query: String
    @State private var message: String?

    private var groups: [(key: String, items: [LabMovement])] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return Dictionary(grouping: movements, by: { $0.duplicateKey })
            .filter { $0.value.count > 1 && (needle.isEmpty || $0.value.contains { $0.merchant.localizedCaseInsensitiveContains(needle) }) }
            .map { (key: $0.key, items: $0.value) }
            .sorted { $0.items.count > $1.items.count }
    }

    var body: some View {
        LabScreen(title: "Deduplica movimenti", subtitle: "Individua stessa data, esercente e importo prima di esportare o riconciliare.") {
            LabBox(title: "Duplicati trovati", icon: "doc.on.doc.fill") {
                LabField(title: "Filtra esercente", text: $query, placeholder: "Supermercato")
                LabStatRow {
                    LabStat(label: "Gruppi", value: "\(groups.count)", tint: groups.isEmpty ? Palette.positive : Palette.negative)
                    LabStat(label: "Righe coinvolte", value: "\(groups.reduce(0) { $0 + $1.items.count })")
                    LabStat(label: "Movimenti", value: "\(movements.count)")
                }
                LabButton(title: "Tieni una riga per gruppo", icon: "scissors", enabled: !groups.isEmpty) {
                    var seen = Set<String>()
                    let before = movements.count
                    movements = movements.filter { seen.insert($0.duplicateKey).inserted }
                    message = "Rimosse \(before - movements.count) righe duplicate."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Dettaglio", icon: "list.bullet.rectangle") {
                if groups.isEmpty { LabEmpty(text: "Nessun duplicato presente.") }
                ForEach(Array(groups.enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pair.element.items.first?.merchant ?? "")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text(LabDates.day(pair.element.items.first?.date ?? Date()) + " · " + Fmt.currency(pair.element.items.first?.amount ?? 0, code: Fmt.code, decimals: 2))
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textSecondary)
                        Text("\(pair.element.items.count) righe uguali")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Palette.negative)
                    }
                    .padding(.vertical, 6)
                    if pair.offset < groups.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabStatementReconcileView: View {
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.reconcile.expected", default: 0.0) private var expected: Double
    @LabStored("import.reconcile.saved", default: false) private var saved: Bool
    @State private var message: String?

    private var actual: Double { movements.reduce(0) { $0 + $1.amount } }
    private var difference: Double { actual - expected }

    var body: some View {
        LabScreen(title: "Riconcilia estratto", subtitle: "Confronta il totale atteso con la somma dei movimenti importati.") {
            LabBox(title: "Confronto", icon: "checklist") {
                LabNumberField(title: "Totale atteso dall'estratto", value: $expected)
                LabStatRow {
                    LabStat(label: "Atteso", value: Fmt.currency(expected, code: Fmt.code, decimals: 2))
                    LabStat(label: "Importato", value: Fmt.currency(actual, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Differenza", value: Fmt.currency(difference, code: Fmt.code, decimals: 2), tint: abs(difference) < 0.01 ? Palette.positive : Palette.negative)
                }
                InlineBanner(kind: abs(difference) < 0.01 ? .success : .error, message: abs(difference) < 0.01 ? "Quadra al centesimo." : "Mancano o avanzano \(Fmt.currency(abs(difference), code: Fmt.code, decimals: 2)). Controlla le righe scartate.")
                LabButton(title: saved ? "Riconciliazione salvata" : "Salva riconciliazione", icon: "checkmark.seal.fill", enabled: !saved && !movements.isEmpty) {
                    saved = true
                    message = "Riconciliazione salvata."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Ultimi movimenti", icon: "list.bullet") {
                if movements.isEmpty { LabEmpty(text: "Importa prima un estratto nella funzione Importa CSV.") }
                ForEach(movements.sorted { $0.date > $1.date }.prefix(8)) { item in
                    LabRow(title: item.merchant, subtitle: LabDates.day(item.date), trailing: Fmt.currency(item.amount, code: Fmt.code, decimals: 2))
                }
            }
        }
    }
}

struct LabMerchantMapView: View {
    @LabStored("import.rules", default: []) private var rules: [LabMerchantRule]
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.rule.pattern", default: "") private var pattern: String
    @LabStored("import.rule.name", default: "") private var cleanName: String

    var body: some View {
        LabScreen(title: "Mappa esercenti", subtitle: "Rinomina le descrizioni sporche e applica la mappa ai movimenti già importati.") {
            LabBox(title: "Nuova regola", icon: "storefront.fill") {
                LabField(title: "Testo da cercare", text: $pattern, placeholder: "POS 1234 ROMA")
                LabField(title: "Nome pulito", text: $cleanName, placeholder: "Supermercato Centro")
                LabButton(title: "Aggiungi regola", icon: "plus", enabled: !pattern.trimmingCharacters(in: .whitespaces).isEmpty && !cleanName.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let cleanPattern = pattern.trimmingCharacters(in: .whitespacesAndNewlines)
                    let cleanValue = cleanName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleanPattern.isEmpty, !cleanValue.isEmpty else { return }
                    rules.append(LabMerchantRule(pattern: cleanPattern, cleanName: cleanValue))
                    pattern = ""
                    cleanName = ""
                }
                LabButton(title: "Applica ai movimenti", icon: "wand.and.stars", tint: Palette.positive, enabled: !rules.isEmpty && !movements.isEmpty) {
                    for index in movements.indices {
                        if let rule = rules.first(where: { !$0.pattern.isEmpty && movements[index].merchant.localizedCaseInsensitiveContains($0.pattern) }) {
                            movements[index].merchant = rule.cleanName
                        }
                    }
                }
            }

            LabBox(title: "Regole · \(rules.count)", icon: "list.bullet") {
                if rules.isEmpty { LabEmpty(text: "Nessuna regola: i nomi restano come arrivano dal CSV.") }
                ForEach(Array(rules.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.pattern)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(Palette.textTertiary)
                            Text("→ " + pair.element.cleanName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                        }
                        Spacer()
                        LabRemoveButton { rules.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < rules.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabExclusionListView: View {
    @LabStored("import.exclusions", default: []) private var exclusions: [String]
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.exclusion.input", default: "") private var input: String
    @State private var message: String?

    var body: some View {
        LabScreen(title: "Esclusi dall'import", subtitle: "Tieni fuori trasferimenti interni o esercenti che non vuoi conteggiare.") {
            LabBox(title: "Nuova esclusione", icon: "eye.slash.fill") {
                LabField(title: "Esercente o testo", text: $input, placeholder: "Bonifico interno")
                LabButton(title: "Aggiungi", icon: "plus", enabled: !input.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = input.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, !exclusions.contains(where: { $0.caseInsensitiveCompare(clean) == .orderedSame }) else { return }
                    exclusions.append(clean)
                    input = ""
                }
                LabButton(title: "Rimuovi i movimenti esclusi", icon: "trash", tint: Palette.negative, enabled: !exclusions.isEmpty && !movements.isEmpty) {
                    let before = movements.count
                    movements.removeAll { item in
                        exclusions.contains { item.merchant.localizedCaseInsensitiveContains($0) }
                    }
                    message = "Rimossi \(before - movements.count) movimenti."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Esclusioni · \(exclusions.count)", icon: "list.bullet") {
                if exclusions.isEmpty { LabEmpty(text: "Nessuna esclusione configurata.") }
                ForEach(Array(exclusions.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        LabRemoveButton { exclusions.remove(at: pair.offset) }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < exclusions.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabRecurringDetectorView: View {
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.recurring.query", default: "") private var query: String

    private var groups: [(merchant: String, amount: Double, count: Int)] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return Dictionary(grouping: movements) { $0.merchant.lowercased() + "|" + String(format: "%.2f", $0.amount) }
            .compactMap { _, items in
                guard let first = items.first, items.count >= 2,
                      needle.isEmpty || first.merchant.localizedCaseInsensitiveContains(needle) else { return nil }
                return (first.merchant, first.amount, items.count)
            }
            .sorted { $0.count > $1.count }
    }

    var body: some View {
        LabScreen(title: "Ricorrenti sospetti", subtitle: "Lo stesso esercente e lo stesso importo più volte: probabile abbonamento o addebito automatico.") {
            LabBox(title: "Sospetti", icon: "repeat.circle.fill") {
                LabField(title: "Filtra esercente", text: $query, placeholder: "Streaming")
                LabStatRow {
                    LabStat(label: "Gruppi", value: "\(groups.count)", tint: groups.isEmpty ? Palette.text : Color(hex: 0xFFB020))
                    LabStat(label: "Costo mensile stimato", value: Fmt.currency(groups.reduce(0) { $0 + $1.amount }, code: Fmt.code, decimals: 2))
                }
                if groups.isEmpty {
                    InlineBanner(kind: .success, message: "Nessun addebito ripetuto con lo stesso importo.")
                }
            }

            LabBox(title: "Dettaglio", icon: "list.bullet.rectangle") {
                ForEach(Array(groups.enumerated()), id: \.offset) { pair in
                    LabRow(
                        title: pair.element.merchant,
                        subtitle: "\(pair.element.count) addebiti da " + Fmt.currency(pair.element.amount, code: Fmt.code, decimals: 2),
                        trailing: Fmt.currency(pair.element.amount * Double(pair.element.count), code: Fmt.code, decimals: 2),
                        tint: pair.element.count >= 3 ? Palette.negative : Palette.text
                    )
                }
            }
        }
    }
}

struct LabTotalCheckView: View {
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.total.expected", default: 0.0) private var expected: Double

    private var byCategory: [(category: String, total: Double)] {
        Dictionary(grouping: movements, by: { $0.category })
            .map { (category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    private var actual: Double { movements.reduce(0) { $0 + $1.amount } }

    var body: some View {
        LabScreen(title: "Controllo totali", subtitle: "Somme per categoria e confronto con il totale che ti aspetti.") {
            LabBox(title: "Totale atteso", icon: "sum") {
                LabNumberField(title: "Importo atteso", value: $expected)
                LabStatRow {
                    LabStat(label: "Movimenti", value: Fmt.currency(actual, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Atteso", value: Fmt.currency(expected, code: Fmt.code, decimals: 2))
                    LabStat(label: "Differenza", value: Fmt.currency(actual - expected, code: Fmt.code, decimals: 2), tint: abs(actual - expected) < 0.01 ? Palette.positive : Palette.negative)
                }
            }

            LabBox(title: "Per categoria", icon: "chart.bar.fill") {
                if byCategory.isEmpty { LabEmpty(text: "Nessun movimento importato.") }
                ForEach(Array(byCategory.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(PaymentCategory.label(for: pair.element.category))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Text(Fmt.currency(pair.element.total, code: Fmt.code, decimals: 2))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .padding(.vertical, 5)
                    LabBar(ratio: LabMath.ratio(pair.element.total, actual), height: 4)
                    if pair.offset < byCategory.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabCleanExportView: View {
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.export.label", default: "Estratto pulito") private var label: String

    private var csv: String { LabCSV.csv(movements.sorted { $0.date < $1.date }) }

    var body: some View {
        LabScreen(title: "Esporta puliti", subtitle: "Genera un CSV normalizzato con date ISO, importi a due decimali e categorie.") {
            LabBox(title: "Esportazione", icon: "square.and.arrow.up.fill") {
                LabField(title: "Etichetta", text: $label)
                LabStatRow {
                    LabStat(label: "Righe", value: "\(movements.count)")
                    LabStat(label: "Totale", value: Fmt.currency(movements.reduce(0) { $0 + $1.amount }, code: Fmt.code, decimals: 2))
                    LabStat(label: "Formato", value: "CSV")
                }
                if movements.isEmpty {
                    InlineBanner(kind: .info, message: "Importa prima qualche movimento.")
                } else {
                    HStack(spacing: 10) {
                        LabSmallButton(title: "Copia CSV", icon: "doc.on.doc") { LabClipboard.copy(csv) }
                        LabShareRow(text: csv, label: "Condividi")
                        Spacer()
                    }
                }
            }

            LabBox(title: "Anteprima", icon: "doc.plaintext.fill") {
                Text(csv)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(12)
            }
        }
    }
}

struct LabImportReportView: View {
    @LabStored("import.logs", default: []) private var logs: [LabImportLog]
    @LabStored("import.movements", default: []) private var movements: [LabMovement]
    @LabStored("import.report.query", default: "") private var query: String
    @State private var message: String?

    private var imported: Int { logs.reduce(0) { $0 + $1.imported } }
    private var rejected: Int { logs.reduce(0) { $0 + $1.rejected } }
    private var visibleLogs: [LabImportLog] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? logs : logs.filter { $0.source.localizedCaseInsensitiveContains(needle) }
    }

    var body: some View {
        LabScreen(title: "Report import", subtitle: "Cronologia delle importazioni, righe accettate e righe scartate.") {
            LabBox(title: "Riepilogo", icon: "doc.text.magnifyingglass") {
                LabField(title: "Filtra origine", text: $query, placeholder: "CSV")
                LabStatRow {
                    LabStat(label: "Importazioni", value: "\(logs.count)")
                    LabStat(label: "Accettate", value: "\(imported)", tint: Palette.positive)
                    LabStat(label: "Scartate", value: "\(rejected)", tint: rejected > 0 ? Palette.negative : Palette.text)
                }
                LabStatRow {
                    LabStat(label: "Movimenti salvati", value: "\(movements.count)")
                    LabStat(label: "Ultimo import", value: logs.first.map { LabDates.day($0.date) } ?? "—")
                }
                LabButton(title: "Azzera cronologia", icon: "trash", tint: Palette.negative, enabled: !logs.isEmpty) {
                    logs = []
                    message = "Cronologia azzerata: i movimenti restano."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Importazioni · \(visibleLogs.count)", icon: "clock.arrow.circlepath") {
                if visibleLogs.isEmpty { LabEmpty(text: "Nessuna importazione corrisponde al filtro.") }
                ForEach(Array(visibleLogs.enumerated()), id: \.element.id) { pair in
                    LabRow(
                        title: pair.element.source,
                        subtitle: LabDates.day(pair.element.date) + " · \(pair.element.imported) accettate · \(pair.element.rejected) scartate",
                        trailing: pair.element.imported > 0 ? "+\(pair.element.imported)" : "0",
                        tint: pair.element.rejected > 0 ? Color(hex: 0xFFB020) : Palette.text
                    )
                                        if pair.offset < visibleLogs.count - 1 { LabDivider() }
                }
            }
        }
    }
}


