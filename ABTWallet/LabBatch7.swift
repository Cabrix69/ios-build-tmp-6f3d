import SwiftUI

// MARK: - Batch 7 · Automazioni e assistente (10 funzioni)

struct LabBatch7Section: View {
    var body: some View {
        LabGroup(title: "7 · Automazioni e assistente") {
            LabLink(icon: "gearshape.2.fill", title: "Regole automatiche", subtitle: "Se succede questo, fai quello") { LabRulesView() }
            LabDivider()
            LabLink(icon: "bubble.left.and.text.bubble.right.fill", title: "Assistente ABT", subtitle: "Chiedi saldo, pagamenti e consigli") { LabAssistantView() }
            LabDivider()
            LabLink(icon: "bell.badge.fill", title: "Notifiche intelligenti", subtitle: "Anteprima e orari preferiti") { LabSmartNotifyView() }
            LabDivider()
            LabLink(icon: "externaldrive.badge.timemachine", title: "Backup automatico", subtitle: "Copie locali con data") { LabAutoBackupView() }
            LabDivider()
            LabLink(icon: "doc.text.below.ecg.fill", title: "Report settimanale", subtitle: "Sintesi degli ultimi sette giorni") { LabWeeklyReportView() }
            LabDivider()
            LabLink(icon: "tag.fill", title: "Categorizzazione smart", subtitle: "Riconosce gli esercenti dal nome") { LabSmartCategoryView() }
            LabDivider()
            LabLink(icon: "brain.head.profile", title: "Consigli di budget", subtitle: "Suggerimenti sui tuoi numeri") { LabBudgetAdvisorView() }
            LabDivider()
            LabLink(icon: "chart.line.uptrend.xyaxis", title: "Previsione spese", subtitle: "Stima del prossimo mese") { LabForecastView() }
            LabDivider()
            LabLink(icon: "arrow.up.forward.circle.fill", title: "Arrotondamenti plus", subtitle: "Moltiplicatore del salvadanaio") { LabRoundUpPlusView() }
            LabDivider()
            LabLink(icon: "calendar.badge.checkmark", title: "Attività programmate", subtitle: "Promemoria con stato") { LabSchedulerView() }
        }
    }
}

// MARK: 61 · Regole automatiche

struct LabRulesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var threshold: Double = 50
    @State private var action = 0
    @State private var rules: [String] = Lab.list("rules")
    @State private var log: [String] = Lab.list("rulesLog")

    private let actions = ["Aggiungi al salvadanaio", "Segna nel report", "Avvisa con banner"]

    var body: some View {
        LabScreen(title: "Regole automatiche", subtitle: "Un motore locale: se un pagamento supera la soglia, esegue l'azione.") {
            LabBox(title: "Nuova regola", icon: "gearshape.2.fill") {
                LabNumberField(title: "Se un pagamento supera", value: $threshold)
                Picker("Allora", selection: $action) {
                    ForEach(Array(actions.enumerated()), id: \.offset) { pair in
                        Text(pair.element).tag(pair.offset)
                    }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                .frame(maxWidth: .infinity, alignment: .leading)
                LabButton(title: "Salva regola", icon: "plus", enabled: threshold > 0) {
                    let entry = String(format: "%.2f", threshold) + "|" + String(action)
                    rules.append(entry)
                    Lab.setList(rules, "rules")
                    Haptics.success()
                }
            }

            LabBox(title: "Regole · \(rules.count)", icon: "list.bullet.rectangle") {
                if rules.isEmpty { LabEmpty(text: "Nessuna regola attiva.") }
                ForEach(Array(rules.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Se paghi più di " + (parts.count > 0 ? Fmt.currency(Double(parts[0]) ?? 0, code: "USD", decimals: 2) : ""))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(parts.count > 1 ? actions[max(0, min(actions.count - 1, Int(parts[1]) ?? 0))] : "")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = rules
                            copy.remove(at: pair.offset)
                            rules = copy
                            Lab.setList(copy, "rules")
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < rules.count - 1 { LabDivider() }
                }
                LabButton(title: "Esegui le regole ora", icon: "play.fill", enabled: !rules.isEmpty) {
                    runRules()
                }
            }

            if !log.isEmpty {
                LabBox(title: "Registro", icon: "clock.arrow.circlepath") {
                    ForEach(Array(log.prefix(10).enumerated()), id: \.offset) { pair in
                        Text(pair.element)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 3)
                    }
                }
            }
        }
    }

    private func runRules() {
        let recent = store.payments.prefix(20)
        var fired = 0
        for rule in rules {
            let parts = rule.components(separatedBy: "|")
            guard parts.count > 1, let limit = Double(parts[0]), let index = Int(parts[1]) else { continue }
            for payment in recent {
                let usd = payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
                guard usd >= limit else { continue }
                if index == 0 {
                    store.roundUpJarUSD += usd * 0.02
                    store.persist()
                }
                log.insert(LabDate.stamp() + " · " + (payment.merchant ?? payment.symbol) + " · " + actions[max(0, min(actions.count - 1, index))], at: 0)
                fired += 1
                break
            }
        }
        Lab.setList(Array(log.prefix(60)), "rulesLog")
        if fired > 0 { Haptics.success() }
    }
}

// MARK: 62 · Assistente

struct LabAssistantView: View {
    @EnvironmentObject private var store: AppStore
    @State private var input = ""
    @State private var messages: [String] = Lab.list("assistantChat")

    var body: some View {
        LabScreen(title: "Assistente ABT", subtitle: "Risponde usando i tuoi dati locali, senza connessione.") {
            LabBox(title: "Conversazione", icon: "bubble.left.and.text.bubble.right.fill") {
                if messages.isEmpty {
                    LabNote(text: "Prova: «saldo», «patrimonio», «spese», «consiglio», «chi sono», «ultimo pagamento».")
                }
                ForEach(Array(messages.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    let mine = parts.count > 1 && parts[1] == "1"
                    HStack {
                        if mine { Spacer() }
                        Text(parts.count > 0 ? parts[0] : "")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.text)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(mine ? Palette.accentDim.opacity(0.75) : Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if !mine { Spacer() }
                    }
                    .padding(.vertical, 2)
                }
                HStack(spacing: 8) {
                    TextField("", text: $input, prompt: Text("Scrivi una domanda").foregroundStyle(Palette.textTertiary))
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.text)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Palette.cardAlt, in: Capsule())
                        .onSubmit { send() }
                    Button {
                        send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(Palette.accent)
                    }
                    .buttonStyle(ABTPressableStyle())
                }
                .padding(.top, 8)
                if !messages.isEmpty {
                    LabSmallButton(title: "Pulisci", icon: "trash", tint: Palette.negative) {
                        messages = []
                        Lab.setList([], "assistantChat")
                    }
                    .padding(.top, 6)
                }
            }
            InlineBanner(kind: .info, message: "L'assistente è un motore di regole locale: nessuna frase viene inviata a servizi esterni.")
        }
    }

    private func send() {
        let question = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        messages.append(question + "|1")
        messages.append(reply(question) + "|0")
        Lab.setList(Array(messages.suffix(40)), "assistantChat")
        input = ""
        Haptics.tap()
    }

    private func reply(_ question: String) -> String {
        let lower = question.lowercased()
        if lower.contains("saldo") || lower.contains("liquid") {
            return "Hai " + Fmt.fiat(store.cashBalance) + " di liquidità disponibile."
        }
        if lower.contains("patrimonio") || lower.contains("totale") || lower.contains("valore") {
            return "Il valore totale è " + Fmt.fiat(store.totalValue) + ", di cui " + Fmt.fiat(store.portfolioValue) + " in asset."
        }
        if lower.contains("spes") || lower.contains("pagament") {
            let total = store.payments.reduce(0.0) { $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency)) }
            return "Hai registrato \(store.payments.count) pagamenti per un totale di " + Fmt.currency(total, code: "USD", decimals: 2) + "."
        }
        if lower.contains("ultimo") {
            if let last = store.payments.first {
                return "L'ultimo pagamento è " + (last.merchant ?? last.symbol) + " per " + last.formatted + " (" + LabDate.short(last.date) + ")."
            }
            return "Non ci sono ancora pagamenti registrati."
        }
        if lower.contains("consigli") || lower.contains("consiglio") || lower.contains("miglior") {
            if store.positions.isEmpty { return "Inizia aggiungendo un asset o della liquidità dalla schermata principale." }
            if store.cashBalance <= 0 { return "Non hai liquidità: valuta di vendere una piccola parte di un asset per le spese." }
            let largest = store.sortedPositions.first
            if let largest, store.value(of: largest) / max(store.portfolioValue, 1) > 0.6 {
                return "Il " + String(format: "%.0f%%", store.value(of: largest) / max(store.portfolioValue, 1) * 100) + " del portafoglio è in " + largest.symbol + ": valuta la diversificazione."
            }
            return "Il portafoglio sembra equilibrato. Controlla il punteggio di rischio nel laboratorio."
        }
        if lower.contains("chi sono") || lower.contains("profilo") {
            return "Sei " + (store.profile.username.isEmpty ? "un utente ABT" : store.profile.username) + (store.profile.isOwner ? ", account owner verificato." : ".")
        }
        if lower.contains("aiuto") || lower.contains("cosa sai") {
            return "So dirti saldo, patrimonio, spese, ultimo pagamento, profilo e darti un consiglio sul portafoglio."
        }
        return "Non ho capito. Prova con «saldo», «spese», «ultimo», «consiglio» o «profilo»."
    }
}

// MARK: 63 · Notifiche intelligenti

struct LabSmartNotifyView: View {
    @State private var enabled = Lab.flag("smartNotify")
    @State private var hour = Int(Lab.number("notifyHour") == 0 ? 9 : Lab.number("notifyHour"))
    @State private var style = Int(Lab.number("notifyStyle"))
    @State private var preview = false

    private let styles = ["Riepilogo", "Solo spese", "Solo mercati", "Silenzioso"]

    var body: some View {
        LabScreen(title: "Notifiche intelligenti", subtitle: "Scegli quando e come ricevere il riepilogo locale.") {
            LabBox(title: "Preferenze", icon: "bell.badge.fill") {
                Toggle(isOn: Binding(
                    get: { enabled },
                    set: { value in
                        enabled = value
                        Lab.setFlag(value, "smartNotify")
                    }
                )) {
                    Text("Riepilogo giornaliero")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                HStack {
                    Text("Orario")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $hour, in: 6...23) {
                        Text(String(format: "%02d:00", hour))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                    .onChange(of: hour) { _, value in
                        Lab.setNumber(Double(value), "notifyHour")
                    }
                }
                Picker("Stile", selection: $style) {
                    ForEach(Array(styles.enumerated()), id: \.offset) { pair in
                        Text(pair.element).tag(pair.offset)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: style) { _, value in
                    Lab.setNumber(Double(value), "notifyStyle")
                }
                LabButton(title: "Mostra anteprima", icon: "eye.fill") {
                    preview = true
                    Haptics.tap()
                }
            }

            if preview {
                LabBox(title: "Anteprima", icon: "app.badge") {
                    HStack(alignment: .top, spacing: 10) {
                        ABTLogoMark(size: 34)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("ABT Wallet")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text("Ore " + String(format: "%02d:00", hour) + " · " + styles[max(0, min(styles.count - 1, style))])
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.accentBright)
                            Text("Portafoglio a " + Fmt.fiat(storeValue()) + ". Nessuna spesa insolita oggi.")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        Spacer()
                        Text("ora")
                            .font(.system(size: 9))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .padding(12)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }

            LabBox(title: "Nota", icon: "info.circle.fill") {
                LabNote(text: "La notifica di sistema viene pianificata da ABT Wallet solo se hai concesso il permesso. Questa anteprima serve a controllare il testo.")
            }
            LabSmallButton(title: "Attiva notifiche di sistema", icon: "bell.fill") {
                NotificationService.shared.requestPermission()
            }
        }
    }

    private func storeValue() -> Double {
        return AppStore.shared.totalValue
    }
}

// MARK: 64 · Backup automatico

struct LabAutoBackupView: View {
    @EnvironmentObject private var store: AppStore
    @State private var frequency = Int(Lab.number("backupFrequency"))
    @State private var files: [String] = []
    @State private var message: String?

    private let frequencies = ["Manuale", "Ogni giorno", "Ogni settimana"]

    private var folder: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("LabBackups", isDirectory: true)
    }

    var body: some View {
        LabScreen(title: "Backup automatico", subtitle: "Copie locali di pagamenti e posizioni nella cartella dell'app.") {
            LabBox(title: "Pianificazione", icon: "externaldrive.badge.timemachine") {
                Picker("Frequenza", selection: $frequency) {
                    ForEach(Array(frequencies.enumerated()), id: \.offset) { pair in
                        Text(pair.element).tag(pair.offset)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: frequency) { _, value in
                    Lab.setNumber(Double(value), "backupFrequency")
                }
                LabRow(title: "Ultimo backup", subtitle: Lab.text("lastBackup").isEmpty ? "Mai eseguito" : Lab.text("lastBackup"), trailing: Lab.text("lastBackupSize").isEmpty ? "—" : Lab.text("lastBackupSize"))
                LabButton(title: "Esegui backup ora", icon: "arrow.down.doc.fill") {
                    runBackup()
                }
            }

            LabBox(title: "Copie · \(files.count)", icon: "folder.fill") {
                if files.isEmpty { LabEmpty(text: "Nessuna copia presente.") }
                ForEach(Array(files.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            try? FileManager.default.removeItem(at: folder.appendingPathComponent(pair.element))
                            refresh()
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            if let message {
                InlineBanner(kind: .success, message: message)
            }
            InlineBanner(kind: .info, message: "Le copie contengono pagamenti, posizioni e conversioni. Restano nell'area documenti dell'app.")
        }
        .onAppear { refresh() }
    }

    private func refresh() {
        files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path))?
            .filter { $0.hasSuffix(".json") }
            .sorted(by: >) ?? []
    }

    private func runBackup() {
        let manager = FileManager.default
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        var payload: [String: String] = [:]
        if let data = try? JSONEncoder().encode(store.payments) {
            payload["payments"] = String(data: data, encoding: .utf8) ?? ""
        }
        if let data = try? JSONEncoder().encode(store.positions) {
            payload["positions"] = String(data: data, encoding: .utf8) ?? ""
        }
        if let data = try? JSONEncoder().encode(store.conversions) {
            payload["conversions"] = String(data: data, encoding: .utf8) ?? ""
        }
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name = "abt-backup-" + formatter.string(from: Date()) + ".json"
        do {
            try data.write(to: folder.appendingPathComponent(name), options: .atomic)
            Lab.setText(LabDate.stamp(), "lastBackup")
            Lab.setText(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file), "lastBackupSize")
            message = "Backup salvato: " + name
            refresh()
            Haptics.success()
        } catch {
            message = "Backup non riuscito: " + error.localizedDescription
        }
    }
}

// MARK: 65 · Report settimanale

struct LabWeeklyReportView: View {
    @EnvironmentObject private var store: AppStore

    private var weekPayments: [PaymentRecord] {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return store.payments.filter { $0.date >= start }
    }

    private var report: String {
        let total = weekPayments.filter { $0.refunded != true }.reduce(0.0) {
            $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency))
        }
        var categories: [String: Double] = [:]
        for payment in weekPayments where payment.refunded != true {
            categories[PaymentCategory.from(payment.category).label, default: 0] += payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
        }
        let top = categories.sorted { $0.value > $1.value }.first
        return [
            "ABT WALLET · REPORT SETTIMANALE",
            "Periodo: " + LabDate.long(Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()) + " → " + LabDate.long(Date()),
            "",
            "Speso: " + Fmt.currency(total, code: "USD", decimals: 2),
            "Pagamenti: \(weekPayments.count)",
            "Categoria principale: " + (top?.key ?? "nessuna") + " (" + Fmt.currency(top?.value ?? 0, code: "USD", decimals: 2) + ")",
            "Patrimonio: " + Fmt.fiat(store.totalValue),
            "Liquidità: " + Fmt.fiat(store.cashBalance),
            "Conversioni: \(store.conversions.count)",
            "",
            "Generato " + LabDate.stamp()
        ].joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Report settimanale", subtitle: "Una sintesi pronta da rileggere o condividere.") {
            LabBox(title: "Questa settimana", icon: "doc.text.below.ecg.fill") {
                LabStatRow {
                    LabStat(label: "Speso", value: Fmt.currency(weekPayments.reduce(0) { $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency)) }, code: "USD", decimals: 2), tint: Palette.negative)
                    LabStat(label: "Pagamenti", value: "\(weekPayments.count)")
                    LabStat(label: "Patrimonio", value: Fmt.fiat(store.totalValue))
                }
            }
            Text(report)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .abtCard()
            HStack(spacing: 8) {
                LabSmallButton(title: "Copia", icon: "doc.on.doc") { LabClipboard.copy(report) }
                LabShareRow(text: report)
                Spacer()
            }
        }
    }
}

// MARK: 66 · Categorizzazione smart

struct LabSmartCategoryView: View {
    @EnvironmentObject private var store: AppStore
    @State private var result = ""

    private let rules: [(String, PaymentCategory)] = [
        ("caffè", .food), ("bar", .food), ("ristorante", .food), ("pizza", .food), ("market", .shopping),
        ("spesa", .shopping), ("supermercato", .shopping), ("taxi", .travel), ("treno", .travel),
        ("volo", .travel), ("hotel", .travel), ("luce", .bills), ("gas", .bills), ("internet", .bills),
        ("cinema", .entertainment), ("musica", .entertainment), ("gioco", .entertainment)
    ]

    private var uncategorized: Int {
        return store.payments.filter { PaymentCategory.from($0.category) == .other }.count
    }

    var body: some View {
        LabScreen(title: "Categorizzazione smart", subtitle: "Riconosce la categoria dall'esercente e la salva nello storico.") {
            LabBox(title: "Stato", icon: "tag.fill") {
                LabStatRow {
                    LabStat(label: "Pagamenti", value: "\(store.payments.count)")
                    LabStat(label: "Senza categoria", value: "\(uncategorized)", tint: uncategorized > 0 ? Color(hex: 0xFFB020) : Palette.positive)
                    LabStat(label: "Regole", value: "\(rules.count)")
                }
            }

            LabBox(title: "Parole chiave", icon: "text.magnifyingglass") {
                ForEach(Array(rules.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element.0.capitalized)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        LabTag(text: pair.element.1.label.uppercased(), color: Palette.accentBright)
                    }
                    .padding(.vertical, 5)
                }
            }

            LabBox(title: "Applica", icon: "wand.and.stars") {
                LabButton(title: "Categorizza lo storico", icon: "sparkles", enabled: !store.payments.isEmpty) {
                    var changed = 0
                    for index in store.payments.indices {
                        let name = (store.payments[index].merchant ?? "").lowercased()
                        guard !name.isEmpty else { continue }
                        for rule in rules where name.contains(rule.0) {
                            if PaymentCategory.from(store.payments[index].category) != rule.1 {
                                store.payments[index].category = rule.1.rawValue
                                changed += 1
                            }
                            break
                        }
                    }
                    store.persist()
                    result = changed > 0 ? "Aggiornati \(changed) pagamenti." : "Nessun pagamento da aggiornare."
                    Haptics.success()
                }
                if !result.isEmpty {
                    InlineBanner(kind: .success, message: result)
                }
            }
        }
    }
}

// MARK: 67 · Consigli di budget

struct LabBudgetAdvisorView: View {
    @EnvironmentObject private var store: AppStore
    @State private var budget: Double = Lab.number("advisorBudget") == 0 ? 800 : Lab.number("advisorBudget")

    private var spent: Double { store.monthSpentUSD }
    private var ratio: Double { budget > 0 ? spent / budget : 0 }
    private var remaining: Double { max(0, budget - spent) }
    private var daysLeft: Int {
        let calendar = Calendar.current
        if let range = calendar.range(of: .day, in: .month, for: Date()) {
            return max(0, range.count - calendar.component(.day, from: Date()))
        }
        return 0
    }

    private var advice: [String] {
        var list: [String] = []
        if ratio > 1 {
            list.append("Hai superato il budget mensile di " + Fmt.currency(spent - budget, code: "USD", decimals: 2) + ".")
        } else if ratio > 0.85 {
            list.append("Sei all'\(Int(ratio * 100))% del budget: rallenta le spese non essenziali.")
        } else {
            list.append("Sei dentro il budget: restano " + Fmt.currency(remaining, code: "USD", decimals: 2) + " per \(daysLeft) giorni.")
        }
        if let top = store.detectedRecurringSpends.first {
            list.append("L'abbonamento più caro è " + top.merchant + " (" + Fmt.currency(top.amountUSD, code: "USD", decimals: 2) + " al mese).")
        }
        let categories = PaymentCategory.allCases.map { ($0.label, store.spentUSD(category: $0.rawValue)) }.sorted { $0.1 > $1.1 }
        if let first = categories.first, first.1 > 0 {
            list.append("La categoria più pesante è " + first.0 + " con " + Fmt.currency(first.1, code: "USD", decimals: 2) + ".")
        }
        if daysLeft > 0 && remaining > 0 {
            list.append("Puoi spendere circa " + Fmt.currency(remaining / Double(daysLeft), code: "USD", decimals: 2) + " al giorno.")
        }
        return list
    }

    var body: some View {
        LabScreen(title: "Consigli di budget", subtitle: "Suggerimenti generati dai tuoi numeri, non da modelli esterni.") {
            LabBox(title: "Budget mensile", icon: "brain.head.profile") {
                LabNumberField(title: "Budget", value: $budget)
                LabButton(title: "Salva budget", icon: "checkmark") {
                    Lab.setNumber(budget, "advisorBudget")
                    Haptics.success()
                }
                LabStatRow {
                    LabStat(label: "Speso", value: Fmt.currency(spent, code: "USD", decimals: 2), tint: ratio > 1 ? Palette.negative : Palette.text)
                    LabStat(label: "Restante", value: Fmt.currency(remaining, code: "USD", decimals: 2), tint: Palette.positive)
                    LabStat(label: "Giorni", value: "\(daysLeft)")
                }
                LabBar(ratio: min(1, ratio), tint: ratio > 1 ? Palette.negative : (ratio > 0.85 ? Color(hex: 0xFFB020) : Palette.positive), height: 7)
            }

            LabBox(title: "Consigli", icon: "lightbulb.fill") {
                ForEach(Array(advice.enumerated()), id: \.offset) { pair in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.accentBright)
                        Text(pair.element)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

// MARK: 68 · Previsione spese

struct LabForecastView: View {
    @EnvironmentObject private var store: AppStore

    private struct Row: Identifiable {
        let id: String
        let category: String
        let average: Double
    }

    private var rows: [Row] {
        let calendar = Calendar.current
        var totals: [String: [Int: Double]] = [:]
        for payment in store.payments where payment.refunded != true {
            let month = calendar.component(.month, from: payment.date)
            let category = PaymentCategory.from(payment.category).label
            totals[category, default: [:]][month, default: 0] += payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
        }
        return totals.map { key, value in
            let sum = value.values.reduce(0, +)
            let months = max(value.count, 1)
            return Row(id: key, category: key, average: sum / Double(months))
        }.sorted { $0.average > $1.average }
    }

    private var total: Double { rows.reduce(0) { $0 + $1.average } }

    var body: some View {
        LabScreen(title: "Previsione spese", subtitle: "Media mensile per categoria calcolata sui mesi presenti nello storico.") {
            LabBox(title: "Mese previsto", icon: "chart.line.uptrend.xyaxis") {
                LabStatRow {
                    LabStat(label: "Stima", value: Fmt.currency(total, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Categorie", value: "\(rows.count)")
                    LabStat(label: "Mesi analizzati", value: "\(Set(store.payments.map { Calendar.current.component(.month, from: $0.date) }).count)")
                }
            }

            LabBox(title: "Dettaglio", icon: "list.bullet.rectangle") {
                if rows.isEmpty { LabEmpty(text: "Servono pagamenti per generare una previsione.") }
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(row.category)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(row.average, code: "USD", decimals: 2))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        LabBar(ratio: total > 0 ? row.average / total : 0, height: 5)
                    }
                    .padding(.vertical, 4)
                }
            }
            LabNote(text: "La stima usa la media dei mesi con almeno un pagamento per categoria: è indicativa, non una previsione garantita.")
        }
    }
}

// MARK: 69 · Arrotondamenti plus

struct LabRoundUpPlusView: View {
    @EnvironmentObject private var store: AppStore
    @State private var multiplier: Double = Lab.number("roundUpMultiplier") == 0 ? 2 : Lab.number("roundUpMultiplier")
    @State private var message: String?

    var body: some View {
        LabScreen(title: "Arrotondamenti plus", subtitle: "Moltiplica il salvadanaio degli arrotondamenti già presente nell'app.") {
            LabBox(title: "Impostazione", icon: "arrow.up.forward.circle.fill") {
                Toggle(isOn: Binding(
                    get: { store.roundUpEnabled },
                    set: { store.setRoundUpEnabled($0) }
                )) {
                    Text("Arrotondamenti attivi")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                HStack {
                    Text("Moltiplicatore")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $multiplier, in: 1...5, step: 1)
                        .tint(Palette.accent)
                        .onChange(of: multiplier) { _, value in
                            Lab.setNumber(value, "roundUpMultiplier")
                        }
                    Text("\(Int(multiplier))×")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 30)
                }
                LabNote(text: "Ogni pagamento arrotonda al multiplo di 5 e versa la differenza nel salvadanaio, moltiplicata per il valore scelto.")
            }

            LabBox(title: "Salvadanaio", icon: "jar.fill") {
                LabStatRow {
                    LabStat(label: "Accantonato", value: Fmt.fiat(store.roundUpJarUSD), tint: Palette.positive)
                    LabStat(label: "Moltiplicatore", value: "\(Int(multiplier))×")
                }
                LabButton(title: "Sposta nel saldo", icon: "arrow.down.circle.fill", enabled: store.roundUpJarUSD > 0) {
                    let amount = store.roundUpJarUSD
                    store.emptyRoundUpJar()
                    message = "Spostati " + Fmt.fiat(amount) + " nella liquidità."
                    Haptics.success()
                }
                if let message {
                    InlineBanner(kind: .success, message: message)
                }
            }
        }
    }
}

// MARK: 70 · Attività programmate

struct LabSchedulerView: View {
    @State private var title = ""
    @State private var daysAhead = 1
    @State private var tasks: [String] = Lab.list("scheduledTasks")

    var body: some View {
        LabScreen(title: "Attività programmate", subtitle: "Promemoria locali per controlli e operazioni ripetute.") {
            LabBox(title: "Nuova attività", icon: "calendar.badge.checkmark") {
                LabField(title: "Cosa devi fare", text: $title, placeholder: "Controllare il portafoglio")
                HStack {
                    Text("Tra")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $daysAhead, in: 1...365) {
                        Text(daysAhead == 1 ? "domani" : "\(daysAhead) giorni")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                }
                LabButton(title: "Aggiungi", icon: "plus", enabled: !title.isEmpty) {
                    let due = Calendar.current.date(byAdding: .day, value: daysAhead, to: Date()) ?? Date()
                    tasks.append(title + "|" + LabDate.stamp(due) + "|Aperta")
                    Lab.setList(tasks, "scheduledTasks")
                    title = ""
                    Haptics.success()
                }
            }

            LabBox(title: "Attività · \(tasks.count)", icon: "list.bullet.clipboard") {
                if tasks.isEmpty { LabEmpty(text: "Nessuna attività programmata.") }
                ForEach(Array(tasks.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack(spacing: 9) {
                        Button {
                            var copy = tasks
                            var fields = copy[pair.offset].components(separatedBy: "|")
                            while fields.count < 3 { fields.append("") }
                            fields[2] = fields[2] == "Fatta" ? "Aperta" : "Fatta"
                            copy[pair.offset] = fields.joined(separator: "|")
                            tasks = copy
                            Lab.setList(copy, "scheduledTasks")
                            Haptics.tap()
                        } label: {
                            Image(systemName: parts.count > 2 && parts[2] == "Fatta" ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 17))
                                .foregroundStyle(parts.count > 2 && parts[2] == "Fatta" ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(parts.count > 2 && parts[2] == "Fatta" ? Palette.textTertiary : Palette.text)
                                .strikethrough(parts.count > 2 && parts[2] == "Fatta")
                            Text(parts.count > 1 ? parts[1] : "")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = tasks
                            copy.remove(at: pair.offset)
                            tasks = copy
                            Lab.setList(copy, "scheduledTasks")
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < tasks.count - 1 { LabDivider() }
                }
            }
        }
    }
}
