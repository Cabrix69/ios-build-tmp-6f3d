import SwiftUI

// MARK: - Gruppo 17 · Fisco e documenti (10 funzioni Pro)

struct LabWithholdingTaxView: View {
    @LabStored("tax.withholding.gross", default: 1000.0) private var gross: Double
    @LabStored("tax.withholding.rate", default: 20.0) private var rate: Double
    @LabStored("tax.withholding.history", default: []) private var history: [String]

    private var withholding: Double { gross * rate / 100 }
    private var net: Double { gross - withholding }

    var body: some View {
        LabScreen(title: "Ritenuta d'acconto", subtitle: "Dal compenso lordo al netto, con la ritenuta separata e salvata nello storico.") {
            LabBox(title: "Calcolo", icon: "percent") {
                LabNumberField(title: "Compenso lordo", value: $gross)
                LabNumberField(title: "Ritenuta %", value: $rate)
                LabStatRow {
                    LabStat(label: "Lordo", value: Fmt.currency(gross, code: Fmt.code, decimals: 2))
                    LabStat(label: "Ritenuta", value: Fmt.currency(withholding, code: Fmt.code, decimals: 2), tint: Palette.negative)
                    LabStat(label: "Netto", value: Fmt.currency(net, code: Fmt.code, decimals: 2), tint: Palette.positive)
                }
                LabButton(title: "Salva calcolo", icon: "plus", enabled: gross > 0) {
                    history.insert(Fmt.currency(gross, code: Fmt.code, decimals: 2) + " → " + Fmt.currency(net, code: Fmt.code, decimals: 2) + " · " + String(format: "%.0f%%", rate), at: 0)
                    if history.count > 30 { history.removeLast(history.count - 30) }
                    Haptics.success()
                }
            }

            LabBox(title: "Storico · \(history.count)", icon: "clock.arrow.circlepath") {
                if history.isEmpty { LabEmpty(text: "Nessun calcolo salvato.") }
                ForEach(Array(history.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element)
                            .font(.system(size: 10, design: .monospaced))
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

struct LabTaxReserveView: View {
    @LabStored("tax.reserve.income", default: 3000.0) private var income: Double
    @LabStored("tax.reserve.rate", default: 25.0) private var rate: Double
    @LabStored("tax.reserve.saved", default: 0.0) private var saved: Double
    @LabStored("tax.reserve.periods", default: 12.0) private var periods: Double

    private var perPeriod: Double { income * rate / 100 }
    private var target: Double { perPeriod * periods }
    private var gap: Double { max(0, target - saved) }

    var body: some View {
        LabScreen(title: "Accantonamento tasse", subtitle: "Quanto mettere da parte su ogni incasso per arrivare alla scadenza senza sorprese.") {
            LabBox(title: "Piano", icon: "banknote.fill") {
                LabNumberField(title: "Incasso per periodo", value: $income)
                LabNumberField(title: "Aliquota stimata %", value: $rate)
                LabNumberField(title: "Periodi", value: $periods)
                LabNumberField(title: "Già accantonato", value: $saved)
                LabStatRow {
                    LabStat(label: "Per incasso", value: Fmt.currency(perPeriod, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Obiettivo", value: Fmt.currency(target, code: Fmt.code, decimals: 0))
                    LabStat(label: "Manca", value: Fmt.currency(gap, code: Fmt.code, decimals: 0), tint: gap > 0 ? Palette.negative : Palette.positive)
                }
                LabBar(ratio: LabMath.ratio(saved, target), tint: gap > 0 ? Palette.accent : Palette.positive, height: 7)
                LabButton(title: "Aggiungi accantonamento", icon: "plus", enabled: perPeriod > 0) {
                    saved += perPeriod
                    LabAlertLog.append("Accantonamento tasse " + Fmt.currency(perPeriod, code: Fmt.code, decimals: 0))
                    Haptics.success()
                }
                LabNote(text: "Stima prudente, non consulenza fiscale: l'aliquota effettiva dipende da reddito, detrazioni e regime.")
            }
        }
    }
}

struct LabTaxDeadline: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var date: Date
    var done: Bool
}

struct LabTaxDeadlinesView: View {
    @LabStored("tax.deadlines", default: []) private var deadlines: [LabTaxDeadline]
    @LabStored("tax.deadline.name", default: "") private var name: String
    @LabStored("tax.deadline.date", default: Date()) private var date: Date

    private func days(_ value: Date) -> Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: value)).day ?? 0
    }

    var body: some View {
        LabScreen(title: "Scadenze fiscali", subtitle: "Date, giorni rimanenti e stato delle prossime scadenze.") {
            LabBox(title: "Nuova scadenza", icon: "calendar.badge.clock") {
                LabField(title: "Adempimento", text: $name, placeholder: "Acconto IVA, dichiarazione…")
                DatePicker("Data", selection: $date, displayedComponents: .date)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                LabButton(title: "Aggiungi", icon: "plus", enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    deadlines.append(LabTaxDeadline(name: clean, date: date, done: false))
                    LabAlertLog.append("Scadenza fiscale: " + clean)
                    name = ""
                }
            }

            LabBox(title: "Scadenze · \(deadlines.count)", icon: "list.bullet") {
                if deadlines.isEmpty { LabEmpty(text: "Nessuna scadenza inserita.") }
                ForEach(Array(deadlines.sorted { $0.date < $1.date }.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Button {
                            guard let index = deadlines.firstIndex(where: { $0.id == pair.element.id }) else { return }
                            deadlines[index].done.toggle()
                            Haptics.tap()
                        } label: {
                            Image(systemName: pair.element.done ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 18))
                                .foregroundStyle(pair.element.done ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(pair.element.done ? Palette.textTertiary : Palette.text)
                            Text(LabDates.day(pair.element.date))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(days(pair.element.date) < 0 ? "scaduta" : "\(days(pair.element.date)) gg")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(days(pair.element.date) <= 7 && !pair.element.done ? Palette.negative : Palette.textSecondary)
                        LabRemoveButton { deadlines.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < deadlines.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabDeductibleReceipt: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var amount: Double
    var deductible: Double
}

struct LabDeductibleReceiptsView: View {
    @LabStored("tax.receipts", default: []) private var receipts: [LabDeductibleReceipt]
    @LabStored("tax.receipt.name", default: "") private var name: String
    @LabStored("tax.receipt.amount", default: 0.0) private var amount: Double
    @LabStored("tax.receipt.deductible", default: 100.0) private var deductible: Double

    private var total: Double { receipts.reduce(0) { $0 + $1.amount } }
    private var deductibleTotal: Double { receipts.reduce(0) { $0 + $1.amount * $1.deductible / 100 } }

    var body: some View {
        LabScreen(title: "Ricevute deducibili", subtitle: "Totale spese, quota deducibile e documento che hai già in mano.") {
            LabBox(title: "Nuova ricevuta", icon: "doc.text.fill") {
                LabField(title: "Descrizione", text: $name, placeholder: "Software, carburante…")
                LabNumberField(title: "Importo", value: $amount)
                HStack {
                    Text("Quota deducibile")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $deductible, in: 0...100, step: 5)
                        .tint(Palette.accent)
                    Text("\(Int(deductible))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 42)
                }
                LabButton(title: "Aggiungi ricevuta", icon: "plus", enabled: amount > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, amount > 0 else { return }
                    receipts.append(LabDeductibleReceipt(name: clean, amount: amount, deductible: deductible))
                    name = ""
                    amount = 0
                }
            }

            LabBox(title: "Totale", icon: "sum") {
                LabStatRow {
                    LabStat(label: "Spese", value: Fmt.currency(total, code: Fmt.code, decimals: 2))
                    LabStat(label: "Deducibile", value: Fmt.currency(deductibleTotal, code: Fmt.code, decimals: 2), tint: Palette.positive)
                    LabStat(label: "Ricevute", value: "\(receipts.count)")
                }
            }

            LabBox(title: "Ricevute", icon: "list.bullet") {
                if receipts.isEmpty { LabEmpty(text: "Nessuna ricevuta inserita.") }
                ForEach(Array(receipts.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("\(Int(pair.element.deductible))% deducibile")
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(Fmt.currency(pair.element.amount, code: Fmt.code, decimals: 2))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        LabRemoveButton { receipts.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < receipts.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabTaxCategoryRule: Codable, Identifiable, Equatable {
    var id = UUID()
    var category: String
    var deductible: Double
    var note: String
}

struct LabTaxCategoriesView: View {
    @LabStored("tax.categories", default: []) private var rules: [LabTaxCategoryRule]
    @LabStored("tax.categories.query", default: "") private var query: String
    @State private var message: String?

    private var effective: [LabTaxCategoryRule] {
        let all = rules.isEmpty
            ? PaymentCategory.allCases.map { LabTaxCategoryRule(category: $0.rawValue, deductible: 0, note: "") }
            : rules
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return all }
        return all.filter {
            $0.category.localizedCaseInsensitiveContains(needle)
                || PaymentCategory.label(for: $0.category).localizedCaseInsensitiveContains(needle)
        }
    }

    var body: some View {
        LabScreen(title: "Categorie fiscali", subtitle: "Associa a ogni categoria di spesa la quota che puoi dedurre.") {
            LabBox(title: "Mappa", icon: "tag.fill") {
                LabField(title: "Cerca categoria", text: $query, placeholder: "Ristoranti")
                if rules.isEmpty {
                    LabButton(title: "Carica le categorie", icon: "arrow.down.circle.fill") {
                        rules = PaymentCategory.allCases.map { LabTaxCategoryRule(category: $0.rawValue, deductible: 0, note: "") }
                        message = "Categorie caricate: ora imposta le quote."
                    }
                }
                if let message { InlineBanner(kind: .success, message: message) }
                ForEach(Array(effective.enumerated()), id: \.element.id) { pair in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(PaymentCategory.label(for: pair.element.category))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text("\(Int(pair.element.deductible))%")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        Slider(value: Binding(
                            get: { pair.element.deductible },
                            set: { value in
                                if rules.isEmpty {
                                    rules = PaymentCategory.allCases.map { LabTaxCategoryRule(category: $0.rawValue, deductible: 0, note: "") }
                                }
                                guard let index = rules.firstIndex(where: { $0.category == pair.element.category }) else { return }
                                rules[index].deductible = value
                            }
                        ), in: 0...100, step: 5)
                        .tint(Palette.accent)
                    }
                    .padding(.vertical, 5)
                    if pair.offset < effective.count - 1 { LabDivider() }
                }
            }
            LabNote(text: "Le percentuali sono una configurazione locale: verifica sempre il trattamento corretto con il tuo commercialista.")
        }
    }
}

struct LabTaxRegimeCompareView: View {
    @LabStored("tax.regime.revenue", default: 60000.0) private var revenue: Double
    @LabStored("tax.regime.costs", default: 12000.0) private var costs: Double
    @LabStored("tax.regime.coefficient", default: 78.0) private var coefficient: Double
    @LabStored("tax.regime.forfaitRate", default: 15.0) private var forfaitRate: Double
    @LabStored("tax.regime.ordinaryRate", default: 24.0) private var ordinaryRate: Double

    private var forfaitTaxable: Double { revenue * coefficient / 100 }
    private var forfaitTax: Double { forfaitTaxable * forfaitRate / 100 }
    private var ordinaryTaxable: Double { max(0, revenue - costs) }
    private var ordinaryTax: Double { ordinaryTaxable * ordinaryRate / 100 }

    var body: some View {
        LabScreen(title: "Regimi a confronto", subtitle: "Stima semplificata tra forfettario e ordinario, con le aliquote che scegli.") {
            LabBox(title: "Dati", icon: "scale.3d") {
                LabNumberField(title: "Ricavi annui", value: $revenue)
                LabNumberField(title: "Costi annui", value: $costs)
                LabNumberField(title: "Coefficiente forfettario %", value: $coefficient)
                LabNumberField(title: "Aliquota forfettaria %", value: $forfaitRate)
                LabNumberField(title: "Aliquota ordinaria %", value: $ordinaryRate)
            }

            LabBox(title: "Confronto", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Forfettario", value: Fmt.currency(forfaitTax, code: Fmt.code, decimals: 0), tint: forfaitTax <= ordinaryTax ? Palette.positive : Palette.text)
                    LabStat(label: "Ordinario", value: Fmt.currency(ordinaryTax, code: Fmt.code, decimals: 0), tint: ordinaryTax < forfaitTax ? Palette.positive : Palette.text)
                    LabStat(label: "Differenza", value: Fmt.currency(abs(forfaitTax - ordinaryTax), code: Fmt.code, decimals: 0), tint: Palette.accentBright)
                }
                LabRow(title: "Imponibile forfettario", trailing: Fmt.currency(forfaitTaxable, code: Fmt.code, decimals: 0))
                LabDivider()
                LabRow(title: "Imponibile ordinario", trailing: Fmt.currency(ordinaryTaxable, code: Fmt.code, decimals: 0))
                InlineBanner(kind: .info, message: forfaitTax < ordinaryTax ? "Il forfettario stimato costa meno, ma verifica i requisiti di accesso." : "L'ordinario stimato costa meno, ma servono costi documentati e gestione IVA.")
            }
        }
    }
}

struct LabTaxPackageExportView: View {
    @LabStored("tax.receipts", default: []) private var receipts: [LabDeductibleReceipt]
    @LabStored("tax.deadlines", default: []) private var deadlines: [LabTaxDeadline]
    @LabStored("tax.reserve.saved", default: 0.0) private var reserved: Double
    @LabStored("tax.package.note", default: "") private var note: String

    private var deductible: Double { receipts.reduce(0) { $0 + $1.amount * $1.deductible / 100 } }

    private var report: String {
        var lines = ["PACCHETTO FISCALE", "Data: " + LabDates.day(Date()), ""]
        lines.append("Ricevute: \(receipts.count)")
        lines.append("Spese totali: " + Fmt.currency(receipts.reduce(0) { $0 + $1.amount }, code: Fmt.code, decimals: 2))
        lines.append("Quota deducibile: " + Fmt.currency(deductible, code: Fmt.code, decimals: 2))
        lines.append("Accantonato: " + Fmt.currency(reserved, code: Fmt.code, decimals: 2))
        lines.append("Scadenze aperte: \(deadlines.filter { !$0.done }.count)")
        for item in deadlines.filter({ !$0.done }).sorted(by: { $0.date < $1.date }) {
            lines.append("· " + item.name + " — " + LabDates.day(item.date))
        }
        if !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("")
            lines.append("Nota: " + note)
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Pacchetto fiscale", subtitle: "Riepilogo di ricevute, accantonamenti e scadenze, pronto da esportare.") {
            LabBox(title: "Riepilogo", icon: "shippingbox.fill") {
                LabStatRow {
                    LabStat(label: "Deducibile", value: Fmt.currency(deductible, code: Fmt.code, decimals: 0), tint: Palette.positive)
                    LabStat(label: "Accantonato", value: Fmt.currency(reserved, code: Fmt.code, decimals: 0))
                    LabStat(label: "Scadenze aperte", value: "\(deadlines.filter { !$0.done }.count)")
                }
                LabField(title: "Nota", text: $note, placeholder: "Anno fiscale, regime, commercialista…")
                HStack(spacing: 10) {
                    LabSmallButton(title: "Copia", icon: "doc.on.doc") { LabClipboard.copy(report) }
                    LabShareRow(text: report, label: "Condividi")
                    Spacer()
                }
            }

            Text(report)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .abtCard()
        }
    }
}

struct LabFreelanceQuoteView: View {
    @LabStored("tax.quote.hourly", default: 60.0) private var hourly: Double
    @LabStored("tax.quote.hours", default: 20.0) private var hours: Double
    @LabStored("tax.quote.expenses", default: 0.0) private var expenses: Double
    @LabStored("tax.quote.vat", default: 22.0) private var vat: Double
    @LabStored("tax.quote.withholding", default: 20.0) private var withholding: Double

    private var base: Double { hourly * hours + expenses }
    private var tax: Double { base * vat / 100 }
    private var total: Double { base + tax }
    private var withholdingAmount: Double { base * withholding / 100 }
    private var net: Double { total - withholdingAmount }

    var body: some View {
        LabScreen(title: "Preventivo professionista", subtitle: "Tariffa oraria, ore, spese, IVA e ritenuta in un unico totale.") {
            LabBox(title: "Preventivo", icon: "person.crop.rectangle.stack.fill") {
                LabNumberField(title: "Tariffa oraria", value: $hourly)
                LabNumberField(title: "Ore", value: $hours)
                LabNumberField(title: "Spese", value: $expenses)
                LabNumberField(title: "IVA %", value: $vat)
                LabNumberField(title: "Ritenuta %", value: $withholding)
            }

            LabBox(title: "Totale", icon: "sum") {
                LabStatRow {
                    LabStat(label: "Imponibile", value: Fmt.currency(base, code: Fmt.code, decimals: 2))
                    LabStat(label: "IVA", value: Fmt.currency(tax, code: Fmt.code, decimals: 2))
                    LabStat(label: "Totale", value: Fmt.currency(total, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                }
                LabStatRow {
                    LabStat(label: "Ritenuta", value: Fmt.currency(withholdingAmount, code: Fmt.code, decimals: 2), tint: Palette.negative)
                    LabStat(label: "Netto incassato", value: Fmt.currency(net, code: Fmt.code, decimals: 2), tint: Palette.positive)
                }
                LabNote(text: "La ritenuta è calcolata sull'imponibile, non sull'IVA. Il netto è una stima, non una parcella fiscale.")
            }
        }
    }
}

struct LabDepreciationView: View {
    @LabStored("tax.depreciation.cost", default: 2400.0) private var cost: Double
    @LabStored("tax.depreciation.years", default: 5.0) private var years: Double
    @LabStored("tax.depreciation.residual", default: 0.0) private var residual: Double

    private var depreciable: Double { max(0, cost - residual) }
    private var annual: Double { depreciable / max(1, years) }
    private var monthly: Double { annual / 12 }

    var body: some View {
        LabScreen(title: "Ammortamento beni", subtitle: "Quota annua e mensile di un bene strumentale, a quote costanti.") {
            LabBox(title: "Bene", icon: "chart.line.flattrend.xyaxis") {
                LabNumberField(title: "Costo del bene", value: $cost)
                LabNumberField(title: "Anni di ammortamento", value: $years)
                LabNumberField(title: "Valore residuo", value: $residual)
            }

            LabBox(title: "Quote", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Da ammortizzare", value: Fmt.currency(depreciable, code: Fmt.code, decimals: 2))
                    LabStat(label: "Quota annua", value: Fmt.currency(annual, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Quota mensile", value: Fmt.currency(monthly, code: Fmt.code, decimals: 2), tint: Palette.positive)
                }
                LabNote(text: "Il calcolo è a quote costanti. Eventuali regole fiscali specifiche possono richiedere un piano diverso.")
            }
        }
    }
}

struct LabComplianceTask: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var done: Bool
}

struct LabComplianceChecklistView: View {
    @LabStored("tax.compliance", default: [
        LabComplianceTask(title: "Conserva le fatture di acquisto", done: false),
        LabComplianceTask(title: "Verifica scadenze IVA", done: false),
        LabComplianceTask(title: "Archivia ricevute deducibili", done: false)
    ]) private var tasks: [LabComplianceTask]
    @LabStored("tax.compliance.input", default: "") private var input: String

    private var done: Int { tasks.filter { $0.done }.count }

    var body: some View {
        LabScreen(title: "Checklist conformità", subtitle: "Documenti e adempimenti da non dimenticare, con stato salvato.") {
            LabBox(title: "Avanzamento", icon: "checkmark.shield.fill") {
                LabStatRow {
                    LabStat(label: "Completati", value: "\(done)/\(tasks.count)", tint: done == tasks.count ? Palette.positive : Palette.accentBright)
                    LabStat(label: "Percentuale", value: LabMath.percent(LabMath.ratio(Double(done), Double(tasks.count)) * 100))
                }
                LabBar(ratio: LabMath.ratio(Double(done), Double(tasks.count)), tint: Palette.positive, height: 7)
            }

            LabBox(title: "Nuova voce", icon: "plus.circle.fill") {
                LabField(title: "Adempimento", text: $input, placeholder: "Conserva scontrino carburante")
                LabButton(title: "Aggiungi", icon: "plus", enabled: !input.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = input.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    tasks.append(LabComplianceTask(title: clean, done: false))
                    input = ""
                }
            }

            LabBox(title: "Attività · \(tasks.count)", icon: "list.bullet") {
                if tasks.isEmpty { LabEmpty(text: "Nessun adempimento inserito.") }
                ForEach(Array(tasks.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Button {
                            guard let index = tasks.firstIndex(where: { $0.id == pair.element.id }) else { return }
                            tasks[index].done.toggle()
                            Haptics.tap()
                        } label: {
                            Image(systemName: pair.element.done ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 18))
                                .foregroundStyle(pair.element.done ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                        Text(pair.element.title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(pair.element.done ? Palette.textTertiary : Palette.text)
                            .strikethrough(pair.element.done)
                        Spacer()
                        LabRemoveButton { tasks.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < tasks.count - 1 { LabDivider() }
                }
            }
        }
    }
}
