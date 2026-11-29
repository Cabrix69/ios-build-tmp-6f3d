import SwiftUI

// MARK: - Gruppo 16 · Automazioni e avvisi (10 funzioni Pro)

struct LabAutomationEvent: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var date: Date
    var success: Bool
}

enum LabAlertLog {
    static let key = "alerts.log"

    static func append(_ title: String, success: Bool = true) {
        var items = LabCodec.load([LabAutomationEvent].self, key: key) ?? []
        items.insert(LabAutomationEvent(title: title, date: Date(), success: success), at: 0)
        if items.count > 100 { items.removeLast(items.count - 100) }
        LabCodec.save(items, key: key)
    }
}

struct LabBill: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var amount: Double
    var due: Date
    var paid: Bool
}

struct LabBillRemindersView: View {
    @LabStored("alerts.bills", default: []) private var bills: [LabBill]
    @LabStored("alerts.bill.name", default: "") private var name: String
    @LabStored("alerts.bill.amount", default: 0.0) private var amount: Double
    @LabStored("alerts.bill.due", default: Date()) private var due: Date

    private var unpaid: [LabBill] { bills.filter { !$0.paid }.sorted { $0.due < $1.due } }
    private var next: LabBill? { unpaid.first }

    private func days(_ date: Date) -> Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: date)).day ?? 0
    }

    var body: some View {
        LabScreen(title: "Scadenze bollette", subtitle: "Prossime scadenze con giorni rimanenti e totale ancora da pagare.") {
            LabBox(title: "Nuova bolletta", icon: "calendar.badge.exclamationmark") {
                LabField(title: "Nome", text: $name, placeholder: "Luce, internet, affitto…")
                LabNumberField(title: "Importo", value: $amount)
                DatePicker("Scadenza", selection: $due, displayedComponents: .date)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                LabButton(title: "Aggiungi scadenza", icon: "plus", enabled: amount > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, amount > 0 else { return }
                    bills.append(LabBill(name: clean, amount: amount, due: due, paid: false))
                    LabAlertLog.append("Scadenza aggiunta: " + clean)
                    name = ""
                    amount = 0
                }
            }

            LabBox(title: "In arrivo", icon: "clock.badge.exclamationmark") {
                LabStatRow {
                    LabStat(label: "Da pagare", value: Fmt.currency(unpaid.reduce(0) { $0 + $1.amount }, code: Fmt.code, decimals: 2), tint: Palette.negative)
                    LabStat(label: "Prossima", value: next.map { LabDates.day($0.due) } ?? "—")
                    LabStat(label: "Giorni", value: next.map { "\(days($0.due))" } ?? "—", tint: (next.map { days($0.due) } ?? 99) <= 3 ? Palette.negative : Palette.text)
                }
            }

            LabBox(title: "Bollette · \(bills.count)", icon: "list.bullet") {
                if bills.isEmpty { LabEmpty(text: "Nessuna scadenza inserita.") }
                ForEach(Array(bills.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Button {
                            guard let index = bills.firstIndex(where: { $0.id == pair.element.id }) else { return }
                            bills[index].paid.toggle()
                            LabAlertLog.append((bills[index].paid ? "Pagata: " : "Riaperta: ") + bills[index].name, success: bills[index].paid)
                            Haptics.tap()
                        } label: {
                            Image(systemName: pair.element.paid ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 18))
                                .foregroundStyle(pair.element.paid ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(pair.element.paid ? Palette.textTertiary : Palette.text)
                            Text(LabDates.day(pair.element.due) + " · " + (pair.element.paid ? "pagata" : "\(days(pair.element.due)) giorni"))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(Fmt.currency(pair.element.amount, code: Fmt.code, decimals: 2))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        LabRemoveButton { bills.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < bills.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabLowBalanceAlertView: View {
    @EnvironmentObject private var store: AppStore
    @LabStored("alerts.low.threshold", default: 500.0) private var threshold: Double
    @LabStored("alerts.low.enabled", default: true) private var enabled: Bool

    private var active: Bool { enabled && store.cashBalance < threshold }

    var body: some View {
        LabScreen(title: "Saldo basso", subtitle: "Un avviso quando la liquidità scende sotto la soglia che scegli.") {
            LabBox(title: "Regola", icon: "exclamationmark.triangle.fill") {
                Toggle("Avviso attivo", isOn: $enabled)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .tint(Palette.accent)
                LabNumberField(title: "Soglia", value: $threshold)
                LabStatRow {
                    LabStat(label: "Liquidità", value: Fmt.currency(store.cashBalance, code: "USD", decimals: 2), tint: active ? Palette.negative : Palette.positive)
                    LabStat(label: "Soglia", value: Fmt.currency(threshold, code: "USD", decimals: 2))
                    LabStat(label: "Stato", value: active ? "Sotto" : "OK", tint: active ? Palette.negative : Palette.positive)
                }
                LabButton(title: "Registra controllo", icon: "bell.badge.fill") {
                    LabAlertLog.append(active ? "Saldo sotto soglia" : "Saldo sopra soglia", success: !active)
                    Haptics.success()
                }
            }
            InlineBanner(kind: active ? .error : .success, message: active ? "Il saldo è sotto la soglia: valuta un trasferimento o riduci le spese." : "La liquidità è sopra la soglia impostata.")
        }
    }
}

struct LabCategoryBudgetAlertView: View {
    @EnvironmentObject private var store: AppStore
    @LabStored("alerts.budget.category", default: PaymentCategory.food.rawValue) private var category: String
    @LabStored("alerts.budget.limit", default: 300.0) private var limit: Double
    @LabStored("alerts.budget.threshold", default: 80.0) private var threshold: Double
    @State private var message: String?

    private var spent: Double { store.spentUSD(category: category) }
    private var usage: Double { LabMath.ratio(spent, limit) * 100 }
    private var alerting: Bool { limit > 0 && usage >= threshold }

    var body: some View {
        LabScreen(title: "Budget in crescita", subtitle: "Avvisa quando una categoria supera la percentuale del tetto che consideri critica.") {
            LabBox(title: "Categoria", icon: "chart.line.uptrend.xyaxis") {
                Picker("Categoria", selection: $category) {
                    ForEach(PaymentCategory.allCases) { item in Text(item.label).tag(item.rawValue) }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                LabNumberField(title: "Tetto mensile", value: $limit)
                HStack {
                    Text("Avvisa al")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $threshold, in: 50...100, step: 5)
                        .tint(Palette.accent)
                    Text("\(Int(threshold))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 40)
                }
                LabButton(title: "Salva tetto", icon: "checkmark", enabled: limit > 0) {
                    store.setBudgetUSD(limit, for: category)
                    LabAlertLog.append("Tetto \(PaymentCategory.label(for: category)): " + Fmt.currency(limit, code: "USD", decimals: 0))
                    message = "Tetto salvato nel budget dell'app."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Stato", icon: "gauge.with.dots.needle.67percent") {
                LabStatRow {
                    LabStat(label: "Speso", value: Fmt.currency(spent, code: "USD", decimals: 2))
                    LabStat(label: "Tetto", value: Fmt.currency(limit, code: "USD", decimals: 2))
                    LabStat(label: "Utilizzo", value: LabMath.percent(usage), tint: alerting ? Palette.negative : Palette.positive)
                }
                LabBar(ratio: usage / 100, tint: alerting ? Palette.negative : Palette.accent)
                InlineBanner(kind: alerting ? .error : .success, message: alerting ? "Soglia raggiunta: la categoria ha superato il \(Int(threshold))% del tetto." : "Sotto la soglia di avviso.")
            }

            LabBox(title: "Tetti impostati", icon: "list.bullet") {
                if store.categoryBudgets.isEmpty { LabEmpty(text: "Nessun tetto impostato nel budget.") }
                ForEach(store.categoryBudgets.keys.sorted(), id: \.self) { key in
                    let value = store.categoryBudgets[key] ?? 0
                    LabRow(title: PaymentCategory.label(for: key), subtitle: "Speso " + Fmt.currency(store.spentUSD(category: key), code: "USD", decimals: 2), trailing: Fmt.currency(value, code: "USD", decimals: 2))
                }
            }
        }
    }
}

struct LabAutoSavingsPlanView: View {
    @LabStored("alerts.autosave.amount", default: 200.0) private var amount: Double
    @LabStored("alerts.autosave.day", default: 1.0) private var day: Double
    @LabStored("alerts.autosave.enabled", default: true) private var enabled: Bool
    @LabStored("alerts.autosave.balance", default: 0.0) private var saved: Double
    @LabStored("alerts.autosave.target", default: 2400.0) private var target: Double
    @State private var message: String?

    private var nextDate: Date {
        let calendar = Calendar.current
        let today = Date()
        let components = calendar.dateComponents([.year, .month], from: today)
        let anchor = calendar.date(from: components) ?? today
        let targetDay = min(max(1, Int(day)), 28)
        let thisMonth = calendar.date(byAdding: .day, value: targetDay - 1, to: anchor) ?? today
        if thisMonth > today { return thisMonth }
        return calendar.date(byAdding: .month, value: 1, to: thisMonth) ?? thisMonth
    }

    var body: some View {
        LabScreen(title: "Risparmio automatico", subtitle: "Un piano mensile con importo, giorno e prossima data di versamento.") {
            LabBox(title: "Piano", icon: "arrow.up.circle.fill") {
                Toggle("Piano attivo", isOn: $enabled)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .tint(Palette.accent)
                LabNumberField(title: "Versamento mensile", value: $amount)
                HStack {
                    Text("Giorno del mese")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $day, in: 1...28, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(day))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                }
                LabNumberField(title: "Obiettivo", value: $target)
                LabStatRow {
                    LabStat(label: "Prossimo", value: LabDates.day(nextDate), tint: Palette.accentBright)
                    LabStat(label: "Versato", value: Fmt.currency(saved, code: Fmt.code, decimals: 0))
                    LabStat(label: "Mancano", value: "\(max(0, Int(ceil((target - saved) / max(amount, 1))))) mesi")
                }
                LabButton(title: "Registra versamento", icon: "checkmark", enabled: amount > 0) {
                    saved += amount
                    LabAlertLog.append("Versamento automatico " + Fmt.currency(amount, code: Fmt.code, decimals: 0))
                    message = "Versamento registrato nel piano."
                    Haptics.success()
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Avanzamento", icon: "chart.bar.fill") {
                LabBar(ratio: LabMath.ratio(saved, target), tint: Palette.positive, height: 8)
                LabNote(text: "Il piano non muove denaro da solo: registra i versamenti che fai davvero, così il totale resta verificabile.")
            }
        }
    }
}

struct LabLargeExpenseAlertView: View {
    @EnvironmentObject private var store: AppStore
    @LabStored("alerts.large.threshold", default: 300.0) private var threshold: Double
    @LabStored("alerts.large.enabled", default: true) private var enabled: Bool

    private var matches: [PaymentRecord] {
        store.payments.filter { ($0.debitUSD ?? $0.amount) >= threshold }
    }

    var body: some View {
        LabScreen(title: "Spese grandi", subtitle: "Evidenzia i pagamenti sopra la soglia che consideri fuori dall'ordinario.") {
            LabBox(title: "Soglia", icon: "banknote.fill") {
                Toggle("Controllo attivo", isOn: $enabled)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .tint(Palette.accent)
                LabNumberField(title: "Importo minimo", value: $threshold)
                LabStatRow {
                    LabStat(label: "Pagamenti", value: "\(matches.count)", tint: matches.isEmpty ? Palette.positive : Color(hex: 0xFFB020))
                    LabStat(label: "Totale", value: Fmt.currency(matches.reduce(0) { $0 + ($1.debitUSD ?? $1.amount) }, code: Fmt.code, decimals: 2))
                }
                LabButton(title: "Registra controllo", icon: "bell.badge.fill") {
                    LabAlertLog.append("Controllo spese grandi: \(matches.count) pagamenti", success: matches.isEmpty)
                }
            }

            LabBox(title: "Pagamenti sopra soglia", icon: "list.bullet") {
                if matches.isEmpty { LabEmpty(text: "Nessun pagamento sopra la soglia.") }
                ForEach(matches.prefix(10)) { payment in
                    LabRow(
                        title: payment.merchant ?? payment.symbol,
                        subtitle: Fmt.dateGroup(payment.date),
                        trailing: Fmt.currency(payment.debitUSD ?? payment.amount, code: Fmt.code, decimals: 2),
                        tint: Palette.text
                    )
                }
            }
        }
    }
}

struct LabQuietHoursView: View {
    @LabStored("alerts.quiet.enabled", default: true) private var enabled: Bool
    @LabStored("alerts.quiet.start", default: 22.0) private var start: Double
    @LabStored("alerts.quiet.end", default: 7.0) private var end: Double
    @LabStored("alerts.quiet.note", default: "") private var note: String
    @State private var message: String?

    private var valid: Bool { Int(start) != Int(end) }
    private var summary: String { String(format: "%02d:00 – %02d:00", Int(start), Int(end)) }

    var body: some View {
        LabScreen(title: "Silenzio notturno", subtitle: "Scegli la fascia in cui gli avvisi restano muti, anche quelli importanti.") {
            LabBox(title: "Fascia", icon: "moon.fill") {
                LabField(title: "Nota fascia", text: $note, placeholder: "Weekend, viaggio…")
                Toggle("Silenzio attivo", isOn: $enabled)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .tint(Palette.accent)
                HStack {
                    Text("Dalle")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $start, in: 0...23, step: 1)
                        .tint(Palette.accent)
                    Text(String(format: "%02d:00", Int(start)))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 44)
                }
                HStack {
                    Text("Alle")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $end, in: 0...23, step: 1)
                        .tint(Palette.accent)
                    Text(String(format: "%02d:00", Int(end)))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 44)
                }
                LabStatRow {
                    LabStat(label: "Fascia", value: summary, tint: valid ? Palette.accentBright : Palette.negative)
                    LabStat(label: "Durata", value: "\(Int((end - start + 24).truncatingRemainder(dividingBy: 24))) ore")
                }
                LabButton(title: "Salva fascia", icon: "checkmark", enabled: valid) {
                    let suffix = note.trimmingCharacters(in: .whitespacesAndNewlines)
                    LabAlertLog.append("Silenzio notturno " + summary + (suffix.isEmpty ? "" : " · " + suffix))
                    message = "Fascia salvata."
                }
                if !valid {
                    InlineBanner(kind: .error, message: "Inizio e fine non possono coincidere.")
                } else if let message {
                    InlineBanner(kind: .success, message: message)
                }
            }
        }
    }
}

struct LabAutomationLogView: View {
    @LabStored("alerts.log", default: []) private var events: [LabAutomationEvent]
    @LabStored("alerts.log.query", default: "") private var query: String
    @State private var message: String?

    private var visible: [LabAutomationEvent] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? events : events.filter { $0.title.localizedCaseInsensitiveContains(needle) }
    }

    var body: some View {
        LabScreen(title: "Registro automazioni", subtitle: "Eventi generati dalle regole, con esito e ora.") {
            LabBox(title: "Riepilogo", icon: "list.bullet.rectangle") {
                LabField(title: "Cerca evento", text: $query, placeholder: "Budget")
                LabStatRow {
                    LabStat(label: "Eventi", value: "\(events.count)")
                    LabStat(label: "Riusciti", value: "\(events.filter { $0.success }.count)", tint: Palette.positive)
                    LabStat(label: "Segnalazioni", value: "\(events.filter { !$0.success }.count)", tint: Palette.negative)
                }
                LabButton(title: "Azzera registro", icon: "trash", tint: Palette.negative, enabled: !events.isEmpty) {
                    events = []
                    message = "Registro azzerato."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Eventi · \(visible.count)", icon: "clock.arrow.circlepath") {
                if visible.isEmpty { LabEmpty(text: "Nessun evento corrisponde al filtro.") }
                ForEach(Array(visible.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Image(systemName: pair.element.success ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(pair.element.success ? Palette.positive : Palette.negative)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(Fmt.dateGroup(pair.element.date) + " · " + Fmt.time(pair.element.date))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 5)
                    if pair.offset < visible.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabAlertRule: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var threshold: Double
    var category: String
    var enabled: Bool
}

struct LabRuleTesterView: View {
    @LabStored("alerts.rules", default: []) private var rules: [LabAlertRule]
    @LabStored("alerts.rules.name", default: "") private var name: String
    @LabStored("alerts.rules.threshold", default: 100.0) private var threshold: Double
    @LabStored("alerts.rules.category", default: "all") private var category: String
    @LabStored("alerts.test.amount", default: 150.0) private var testAmount: Double
    @LabStored("alerts.test.category", default: PaymentCategory.food.rawValue) private var testCategory: String

    private var matching: [LabAlertRule] {
        rules.filter { rule in
            guard rule.enabled, testAmount >= rule.threshold else { return false }
            return rule.category == "all" || rule.category == testCategory
        }
    }

    var body: some View {
        LabScreen(title: "Prova regole", subtitle: "Simula un movimento e vedi quali regole scatterebbero, senza toccare i pagamenti reali.") {
            LabBox(title: "Nuova regola", icon: "play.circle.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Spesa alta ristoranti")
                LabNumberField(title: "Soglia importo", value: $threshold)
                Picker("Categoria", selection: $category) {
                    Text("Tutte").tag("all")
                    ForEach(PaymentCategory.allCases) { item in Text(item.label).tag(item.rawValue) }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                LabButton(title: "Aggiungi regola", icon: "plus", enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    rules.append(LabAlertRule(name: clean, threshold: max(0, threshold), category: category, enabled: true))
                    name = ""
                }
            }

            LabBox(title: "Simulazione", icon: "doc.text.magnifyingglass") {
                LabNumberField(title: "Importo simulato", value: $testAmount)
                Picker("Categoria simulata", selection: $testCategory) {
                    ForEach(PaymentCategory.allCases) { item in Text(item.label).tag(item.rawValue) }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                LabStatRow {
                    LabStat(label: "Regole attive", value: "\(rules.filter { $0.enabled }.count)")
                    LabStat(label: "Scattano", value: "\(matching.count)", tint: matching.isEmpty ? Palette.positive : Color(hex: 0xFFB020))
                }
                if matching.isEmpty {
                    InlineBanner(kind: .success, message: "Nessuna regola scatta con questo movimento.")
                } else {
                    ForEach(matching) { rule in
                        LabRow(title: rule.name, subtitle: "Soglia " + Fmt.currency(rule.threshold, code: Fmt.code, decimals: 0), trailing: "scatta", tint: Palette.text)
                    }
                }
            }

            LabBox(title: "Regole · \(rules.count)", icon: "list.bullet") {
                if rules.isEmpty { LabEmpty(text: "Nessuna regola configurata.") }
                ForEach(Array(rules.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Button {
                            guard let index = rules.firstIndex(where: { $0.id == pair.element.id }) else { return }
                            rules[index].enabled.toggle()
                        } label: {
                            Image(systemName: pair.element.enabled ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 16))
                                .foregroundStyle(pair.element.enabled ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                        Text(pair.element.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Text(pair.element.category == "all" ? "Tutte" : PaymentCategory.label(for: pair.element.category))
                            .font(.system(size: 9))
                            .foregroundStyle(Palette.textTertiary)
                        LabRemoveButton { rules.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 4)
                    if pair.offset < rules.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabRenewal: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var expiry: Date
}

struct LabRenewalRemindersView: View {
    @LabStored("alerts.renewals", default: []) private var renewals: [LabRenewal]
    @LabStored("alerts.renewal.name", default: "") private var name: String
    @LabStored("alerts.renewal.date", default: Date()) private var expiry: Date

    private func days(_ date: Date) -> Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: date)).day ?? 0
    }

    private var sorted: [LabRenewal] { renewals.sorted { $0.expiry < $1.expiry } }

    var body: some View {
        LabScreen(title: "Rinnovi in arrivo", subtitle: "Documenti e coperture con scadenza, ordinati per giorni rimanenti.") {
            LabBox(title: "Nuovo promemoria", icon: "arrow.triangle.2.circlepath") {
                LabField(title: "Documento", text: $name, placeholder: "Passaporto, assicurazione…")
                DatePicker("Scadenza", selection: $expiry, displayedComponents: .date)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                LabButton(title: "Aggiungi", icon: "plus", enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    renewals.append(LabRenewal(name: clean, expiry: expiry))
                    LabAlertLog.append("Rinnovo aggiunto: " + clean)
                    name = ""
                }
            }

            LabBox(title: "In scadenza", icon: "calendar.badge.exclamationmark") {
                if sorted.isEmpty { LabEmpty(text: "Nessun rinnovo inserito.") }
                ForEach(Array(sorted.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(LabDates.day(pair.element.expiry))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(days(pair.element.expiry) < 0 ? "scaduto" : "\(days(pair.element.expiry)) giorni")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(days(pair.element.expiry) <= 30 ? Palette.negative : Palette.positive)
                        LabRemoveButton { renewals.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < sorted.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabAutomationReportView: View {
    @LabStored("alerts.log", default: []) private var events: [LabAutomationEvent]
    @LabStored("alerts.report.note", default: "") private var note: String

    private var recent: [LabAutomationEvent] {
        let limit = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        return events.filter { $0.date >= limit }
    }

    private var report: String {
        var lines = ["REPORT AUTOMAZIONI · 30 GIORNI", ""]
        lines.append("Eventi: \(recent.count)")
        lines.append("Riusciti: \(recent.filter { $0.success }.count)")
        lines.append("Segnalazioni: \(recent.filter { !$0.success }.count)")
        if !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("Nota: " + note)
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Report automazioni", subtitle: "Quante regole hanno agito nel mese e quante hanno segnalato un problema.") {
            LabBox(title: "Ultimi 30 giorni", icon: "doc.text.fill") {
                LabStatRow {
                    LabStat(label: "Eventi", value: "\(recent.count)")
                    LabStat(label: "Riusciti", value: "\(recent.filter { $0.success }.count)", tint: Palette.positive)
                    LabStat(label: "Segnalazioni", value: "\(recent.filter { !$0.success }.count)", tint: Palette.negative)
                }
                LabField(title: "Nota", text: $note, placeholder: "Es. mese senza alert critici")
                HStack(spacing: 10) {
                    LabSmallButton(title: "Copia", icon: "doc.on.doc") { LabClipboard.copy(report) }
                    LabShareRow(text: report, label: "Condividi")
                    Spacer()
                }
            }

            LabBox(title: "Per regola", icon: "chart.bar.fill") {
                let grouped = Dictionary(grouping: recent, by: { $0.title })
                if grouped.isEmpty { LabEmpty(text: "Nessun evento nel periodo.") }
                ForEach(grouped.keys.sorted(), id: \.self) { key in
                    LabRow(title: key, trailing: "\(grouped[key]?.count ?? 0)", tint: Palette.text)
                }
            }
        }
    }
}
