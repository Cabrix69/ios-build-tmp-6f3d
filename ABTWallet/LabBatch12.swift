import SwiftUI

// MARK: - Gruppo 12 · Budget e controllo spese (10 funzioni)

private struct LabEnvelope: Codable, Identifiable, Equatable {
    var id = UUID()
    var category: String
    var limit: Double
}

struct LabEnvelopeBudgetView: View {
    @EnvironmentObject private var store: AppStore
    @LabStored("budget.envelopes", default: []) private var envelopes: [LabEnvelope]
    @LabStored("budget.envelope.category", default: PaymentCategory.food.rawValue) private var category: String
    @LabStored("budget.envelope.limit", default: 300.0) private var limit: Double
    @State private var message: String?

    private var monthPayments: [PaymentRecord] {
        store.payments.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
    }

    private func spent(_ category: String) -> Double {
        monthPayments.filter { PaymentCategory.from($0.category) == PaymentCategory.from(category) }
            .reduce(0) { $0 + ($1.debitUSD ?? $1.amount) }
    }

    private var totalLimit: Double { envelopes.reduce(0) { $0 + $1.limit } }
    private var totalSpent: Double { envelopes.reduce(0) { $0 + spent($1.category) } }

    var body: some View {
        LabScreen(title: "Buste mensili", subtitle: "Assegna un tetto a ogni categoria e confrontalo con i pagamenti reali del mese.") {
            LabBox(title: "Nuova busta", icon: "tray.full.fill") {
                Picker("Categoria", selection: $category) {
                    ForEach(PaymentCategory.allCases) { item in
                        Text(item.label).tag(item.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                LabNumberField(title: "Tetto mensile", value: $limit)
                LabButton(title: "Aggiungi o aggiorna", icon: "plus.circle.fill", enabled: limit > 0) {
                    let clean = category.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, limit > 0 else {
                        message = "Inserisci una categoria e un tetto maggiore di zero."
                        return
                    }
                    if let index = envelopes.firstIndex(where: { $0.category == clean }) {
                        envelopes[index].limit = limit
                    } else {
                        envelopes.append(LabEnvelope(category: clean, limit: limit))
                    }
                    message = "Busta salvata."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Riepilogo", icon: "chart.pie.fill") {
                LabStatRow {
                    LabStat(label: "Tetti", value: Fmt.currency(totalLimit, code: Fmt.code, decimals: 2))
                    LabStat(label: "Speso", value: Fmt.currency(totalSpent, code: Fmt.code, decimals: 2), tint: totalSpent > totalLimit ? Palette.negative : Palette.text)
                    LabStat(label: "Residuo", value: Fmt.currency(max(0, totalLimit - totalSpent), code: Fmt.code, decimals: 2), tint: Palette.positive)
                }
                LabBar(ratio: LabMath.ratio(totalSpent, totalLimit), tint: totalSpent > totalLimit ? Palette.negative : Palette.accent)
            }

            LabBox(title: "Buste · \(envelopes.count)", icon: "list.bullet.rectangle") {
                if envelopes.isEmpty { LabEmpty(text: "Nessuna busta: aggiungi la prima qui sopra.") }
                ForEach(Array(envelopes.enumerated()), id: \.element.id) { pair in
                    let used = spent(pair.element.category)
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text(PaymentCategory.label(for: pair.element.category))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(used, code: Fmt.code, decimals: 2) + " / " + Fmt.currency(pair.element.limit, code: Fmt.code, decimals: 2))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(used > pair.element.limit ? Palette.negative : Palette.textSecondary)
                            LabRemoveButton {
                                envelopes.removeAll { $0.id == pair.element.id }
                            }
                        }
                        LabBar(ratio: LabMath.ratio(used, pair.element.limit), tint: used > pair.element.limit ? Palette.negative : Palette.positive, height: 5)
                    }
                    .padding(.vertical, 7)
                    if pair.offset < envelopes.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabRule503020View: View {
    @LabStored("budget.rule.income", default: 2500.0) private var income: Double
    @LabStored("budget.rule.needs", default: 50.0) private var needs: Double
    @LabStored("budget.rule.wants", default: 30.0) private var wants: Double
    @LabStored("budget.rule.savings", default: 20.0) private var savings: Double

    private var total: Double { needs + wants + savings }
    private var valid: Bool { abs(total - 100) < 0.01 }

    var body: some View {
        LabScreen(title: "Regola 50/30/20", subtitle: "Dividi il reddito netto tra bisogni, desideri e risparmio, con percentuali tue.") {
            LabBox(title: "Reddito e percentuali", icon: "chart.pie.fill") {
                LabNumberField(title: "Reddito mensile netto", value: $income)
                percentRow("Bisogni", value: $needs, tint: Palette.accentBright)
                percentRow("Desideri", value: $wants, tint: Color(hex: 0xFFB020))
                percentRow("Risparmio", value: $savings, tint: Palette.positive)
                HStack {
                    Text("Totale")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text(LabMath.percent(total))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(valid ? Palette.positive : Palette.negative)
                }
                LabButton(title: "Ripristina 50/30/20", icon: "arrow.counterclockwise", tint: Palette.cardAlt) {
                    needs = 50
                    wants = 30
                    savings = 20
                }
            }

            LabBox(title: "Importi", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Bisogni", value: Fmt.currency(amount(needs), code: Fmt.code, decimals: 0), tint: Palette.accentBright)
                    LabStat(label: "Desideri", value: Fmt.currency(amount(wants), code: Fmt.code, decimals: 0), tint: Color(hex: 0xFFB020))
                    LabStat(label: "Risparmio", value: Fmt.currency(amount(savings), code: Fmt.code, decimals: 0), tint: Palette.positive)
                }
                if !valid {
                    InlineBanner(kind: .error, message: "Le percentuali devono sommare 100. Ora sommano \(LabMath.percent(total)).")
                } else {
                    LabNote(text: "Con \(Fmt.currency(income, code: Fmt.code, decimals: 0)) al mese, il piano mette da parte \(Fmt.currency(amount(savings), code: Fmt.code, decimals: 0)) ogni mese.")
                }
            }
        }
    }

    private func amount(_ percentage: Double) -> Double {
        income * max(0, percentage) / 100
    }

    private func percentRow(_ title: String, value: Binding<Double>, tint: Color) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            Slider(value: value, in: 0...100, step: 1)
                .tint(tint)
            Text("\(Int(value.wrappedValue))%")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 38)
        }
    }
}

struct LabDailyCapView: View {
    @EnvironmentObject private var store: AppStore
    @LabStored("budget.daily.total", default: 1500.0) private var monthlyBudget: Double

    private var daysInMonth: Int {
        Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
    }

    private var dailyLimit: Double {
        monthlyBudget / Double(max(daysInMonth, 1))
    }

    private var spentToday: Double {
        store.payments.filter { Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + ($1.debitUSD ?? $1.amount) }
    }

    private var remaining: Double { dailyLimit - spentToday }
    private var dayOfMonth: Int { Calendar.current.component(.day, from: Date()) }

    var body: some View {
        LabScreen(title: "Tetto giornaliero", subtitle: "Trasforma il budget mensile in un limite per oggi e controlla quanto resta.") {
            LabBox(title: "Budget", icon: "sun.max.fill") {
                LabNumberField(title: "Budget mensile", value: $monthlyBudget)
                LabStatRow {
                    LabStat(label: "Giorni nel mese", value: "\(daysInMonth)")
                    LabStat(label: "Limite di oggi", value: Fmt.currency(dailyLimit, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Giorno", value: "\(dayOfMonth)")
                }
            }

            LabBox(title: "Oggi", icon: "creditcard.fill") {
                LabStatRow {
                    LabStat(label: "Speso", value: Fmt.currency(spentToday, code: Fmt.code, decimals: 2))
                    LabStat(label: "Residuo", value: Fmt.currency(remaining, code: Fmt.code, decimals: 2), tint: remaining >= 0 ? Palette.positive : Palette.negative)
                }
                LabBar(ratio: LabMath.ratio(spentToday, dailyLimit), tint: remaining >= 0 ? Palette.accent : Palette.negative)
                if remaining < 0 {
                    InlineBanner(kind: .error, message: "Hai superato il tetto di oggi di \(Fmt.currency(abs(remaining), code: Fmt.code, decimals: 2)).")
                } else {
                    InlineBanner(kind: .info, message: "Puoi ancora spendere \(Fmt.currency(remaining, code: Fmt.code, decimals: 2)) oggi.")
                }
            }

            LabBox(title: "Come è calcolato", icon: "info.circle.fill") {
                LabNote(text: "Il limite è il budget mensile diviso i giorni del mese. Il totale speso usa i pagamenti registrati oggi nell'app.")
            }
        }
    }
}

private struct LabFixedItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var amount: Double
    var fixed: Bool
}

struct LabFixedVariableView: View {
    @LabStored("budget.fixed.items", default: []) private var items: [LabFixedItem]
    @LabStored("budget.fixed.name", default: "") private var name: String
    @LabStored("budget.fixed.amount", default: 0.0) private var amount: Double
    @LabStored("budget.fixed.isFixed", default: true) private var isFixed: Bool
    @State private var message: String?

    private var fixedTotal: Double { items.filter { $0.fixed }.reduce(0) { $0 + $1.amount } }
    private var variableTotal: Double { items.filter { !$0.fixed }.reduce(0) { $0 + $1.amount } }
    private var total: Double { fixedTotal + variableTotal }

    var body: some View {
        LabScreen(title: "Fissi e variabili", subtitle: "Separa le spese che non puoi evitare da quelle su cui puoi intervenire.") {
            LabBox(title: "Nuova spesa", icon: "square.split.2x1.fill") {
                LabField(title: "Voce", text: $name, placeholder: "Affitto, palestra, streaming…")
                LabNumberField(title: "Importo mensile", value: $amount)
                Picker("Tipo", selection: $isFixed) {
                    Text("Fissa").tag(true)
                    Text("Variabile").tag(false)
                }
                .pickerStyle(.segmented)
                LabButton(title: "Aggiungi", icon: "plus", enabled: amount > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, amount > 0 else {
                        message = "Serve un nome e un importo maggiore di zero."
                        return
                    }
                    items.append(LabFixedItem(name: clean, amount: amount, fixed: isFixed))
                    name = ""
                    amount = 0
                    message = "Spesa aggiunta."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Rapporto", icon: "chart.bar.fill") {
                LabStatRow {
                    LabStat(label: "Fisse", value: Fmt.currency(fixedTotal, code: Fmt.code, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Variabili", value: Fmt.currency(variableTotal, code: Fmt.code, decimals: 2), tint: Color(hex: 0xFFB020))
                    LabStat(label: "Fisse sul totale", value: LabMath.percent(LabMath.ratio(fixedTotal, total) * 100))
                }
                LabBar(ratio: LabMath.ratio(fixedTotal, total), tint: Palette.accent)
                LabNote(text: fixedTotal > variableTotal ? "Le spese fisse pesano più della metà: ridurre i costi ricorrenti ha l'effetto maggiore." : "Le variabili sono la parte più grande: qui puoi tagliare senza toccare i contratti.")
            }

            LabBox(title: "Voci · \(items.count)", icon: "list.bullet") {
                if items.isEmpty { LabEmpty(text: "Nessuna spesa inserita.") }
                ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Image(systemName: pair.element.fixed ? "lock.fill" : "slider.horizontal.3")
                            .font(.system(size: 11))
                            .foregroundStyle(pair.element.fixed ? Palette.accentBright : Color(hex: 0xFFB020))
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(pair.element.fixed ? "Fissa" : "Variabile")
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(Fmt.currency(pair.element.amount, code: Fmt.code, decimals: 2))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        LabRemoveButton { items.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabEmergencyFundView: View {
    @LabStored("budget.emergency.monthly", default: 1800.0) private var monthlyExpenses: Double
    @LabStored("budget.emergency.fund", default: 4000.0) private var fund: Double
    @LabStored("budget.emergency.target", default: 6.0) private var targetMonths: Double

    private var covered: Double { LabMath.ratio(fund, monthlyExpenses) }
    private var target: Double { monthlyExpenses * targetMonths }
    private var gap: Double { max(0, target - fund) }
    private var progress: Double { LabMath.ratio(fund, target) }

    var body: some View {
        LabScreen(title: "Fondo emergenza", subtitle: "Quanti mesi di spese puoi coprire senza reddito, e quanto manca al tuo obiettivo.") {
            LabBox(title: "Situazione", icon: "umbrella.fill") {
                LabNumberField(title: "Spese mensili", value: $monthlyExpenses)
                LabNumberField(title: "Fondo disponibile", value: $fund)
                HStack {
                    Text("Mesi obiettivo")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $targetMonths, in: 1...12, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(targetMonths))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                }
            }

            LabBox(title: "Copertura", icon: "shield.lefthalf.filled") {
                LabStatRow {
                    LabStat(label: "Mesi coperti", value: String(format: "%.1f", covered), tint: covered >= targetMonths ? Palette.positive : Palette.accentBright)
                    LabStat(label: "Obiettivo", value: Fmt.currency(target, code: Fmt.code, decimals: 0))
                    LabStat(label: "Manca", value: gap > 0 ? Fmt.currency(gap, code: Fmt.code, decimals: 0) : "0", tint: gap > 0 ? Palette.negative : Palette.positive)
                }
                LabBar(ratio: progress, tint: covered >= targetMonths ? Palette.positive : Palette.accent)
                InlineBanner(kind: covered >= targetMonths ? .success : .info, message: covered >= targetMonths ? "Il fondo copre \(String(format: "%.1f", covered)) mesi: obiettivo raggiunto." : "Ti servono \(Fmt.currency(gap, code: Fmt.code, decimals: 0)) per arrivare a \(Int(targetMonths)) mesi.")
            }

            LabBox(title: "Come usarlo", icon: "info.circle.fill") {
                LabNote(text: "Tieni il fondo separato dalla liquidità quotidiana. Usalo solo per perdita di reddito o spese impreviste, poi ricostruiscilo.")
            }
        }
    }
}

private struct LabHabit: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var cost: Double
    var daysPerWeek: Double
}

struct LabHabitCostView: View {
    @LabStored("budget.habit.items", default: []) private var habits: [LabHabit]
    @LabStored("budget.habit.name", default: "") private var name: String
    @LabStored("budget.habit.cost", default: 0.0) private var cost: Double
    @LabStored("budget.habit.days", default: 5.0) private var daysPerWeek: Double

    private func yearly(_ habit: LabHabit) -> Double {
        habit.cost * habit.daysPerWeek * 52
    }
    private var total: Double { habits.reduce(0) { $0 + yearly($1) } }

    var body: some View {
        LabScreen(title: "Costo delle abitudini", subtitle: "Un caffè o una corsa in taxi diventano un numero annuale, non una sensazione.") {
            LabBox(title: "Abitudine", icon: "cup.and.saucer.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Caffè, taxi, snack…")
                LabNumberField(title: "Costo singolo", value: $cost)
                HStack {
                    Text("Volte a settimana")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $daysPerWeek, in: 1...21, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(daysPerWeek))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                }
                LabButton(title: "Calcola e salva", icon: "plus", enabled: cost > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, cost > 0 else { return }
                    habits.append(LabHabit(name: clean, cost: cost, daysPerWeek: daysPerWeek))
                    name = ""
                    cost = 0
                }
            }

            LabBox(title: "Totale annuo", icon: "calendar") {
                LabStat(label: "Costo delle abitudini", value: Fmt.currency(total, code: Fmt.code, decimals: 0), tint: total > 0 ? Palette.negative : Palette.text)
                LabNote(text: "È denaro già speso, non un risparmio potenziale: serve a decidere cosa vale la pena tenere.")
            }

            LabBox(title: "Abitudini · \(habits.count)", icon: "list.bullet") {
                if habits.isEmpty { LabEmpty(text: "Aggiungi la prima abitudine.") }
                ForEach(Array(habits.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("\(Fmt.currency(pair.element.cost, code: Fmt.code, decimals: 2)) × \(Int(pair.element.daysPerWeek))/settimana")
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(Fmt.currency(yearly(pair.element), code: Fmt.code, decimals: 0) + "/anno")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.negative)
                        LabRemoveButton { habits.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < habits.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabHousingRatioView: View {
    @LabStored("budget.housing.income", default: 2500.0) private var income: Double
    @LabStored("budget.housing.rent", default: 900.0) private var housing: Double
    @LabStored("budget.housing.utilities", default: 150.0) private var utilities: Double

    private var totalHousing: Double { housing + utilities }
    private var ratio: Double { LabMath.ratio(totalHousing, income) * 100 }

    private var verdict: String {
        if ratio <= 30 { return "Sostenibile" }
        if ratio <= 40 { return "Attenzione" }
        return "Troppo alto"
    }

    private var tint: Color {
        if ratio <= 30 { return Palette.positive }
        if ratio <= 40 { return Color(hex: 0xFFB020) }
        return Palette.negative
    }

    var body: some View {
        LabScreen(title: "Casa e reddito", subtitle: "Quanto pesano affitto o mutuo e bollette sullo stipendio netto.") {
            LabBox(title: "Dati mensili", icon: "house.fill") {
                LabNumberField(title: "Reddito netto", value: $income)
                LabNumberField(title: "Affitto o mutuo", value: $housing)
                LabNumberField(title: "Bollette e spese casa", value: $utilities)
            }

            LabBox(title: "Peso sulla casa", icon: "percent") {
                LabStatRow {
                    LabStat(label: "Totale casa", value: Fmt.currency(totalHousing, code: Fmt.code, decimals: 0))
                    LabStat(label: "Sul reddito", value: LabMath.percent(ratio), tint: tint)
                    LabStat(label: "Giudizio", value: verdict, tint: tint)
                }
                LabBar(ratio: min(1, ratio / 100), tint: tint)
                InlineBanner(kind: ratio <= 40 ? .info : .error, message: ratio <= 30 ? "Sotto il 30%: margine sano per risparmio e imprevisti." : "Sopra il 30% conviene rivedere durata, spese accessorie o reddito disponibile.")
            }
        }
    }
}

private struct LabCutItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var monthly: Double
    var enabled: Bool
}

struct LabCutPlanView: View {
    @LabStored("budget.cut.items", default: []) private var items: [LabCutItem]
    @LabStored("budget.cut.name", default: "") private var name: String
    @LabStored("budget.cut.amount", default: 0.0) private var amount: Double

    private var selectedTotal: Double { items.filter { $0.enabled }.reduce(0) { $0 + $1.monthly } }
    private var yearly: Double { selectedTotal * 12 }

    var body: some View {
        LabScreen(title: "Piano di taglio", subtitle: "Scegli le spese da ridurre e vedi quanto liberi ogni mese e ogni anno.") {
            LabBox(title: "Spesa da rivedere", icon: "scissors") {
                LabField(title: "Voce", text: $name, placeholder: "Abbonamento, pranzi fuori…")
                LabNumberField(title: "Costo mensile", value: $amount)
                LabButton(title: "Aggiungi al piano", icon: "plus", enabled: amount > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, amount > 0 else { return }
                    items.append(LabCutItem(name: clean, monthly: amount, enabled: true))
                    name = ""
                    amount = 0
                }
            }

            LabBox(title: "Risparmio scelto", icon: "banknote.fill") {
                LabStatRow {
                    LabStat(label: "Al mese", value: Fmt.currency(selectedTotal, code: Fmt.code, decimals: 2), tint: Palette.positive)
                    LabStat(label: "All'anno", value: Fmt.currency(yearly, code: Fmt.code, decimals: 0), tint: Palette.positive)
                    LabStat(label: "Voci attive", value: "\(items.filter { $0.enabled }.count)/\(items.count)")
                }
            }

            LabBox(title: "Voci · \(items.count)", icon: "checklist") {
                if items.isEmpty { LabEmpty(text: "Nessuna voce nel piano.") }
                ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Button {
                            var copy = items
                            copy[pair.offset].enabled.toggle()
                            items = copy
                            Haptics.tap()
                        } label: {
                            Image(systemName: pair.element.enabled ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 18))
                                .foregroundStyle(pair.element.enabled ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(Fmt.currency(pair.element.monthly, code: Fmt.code, decimals: 2) + " al mese")
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        LabRemoveButton { items.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
        }
    }
}

private struct LabGiftPerson: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var budget: Double
    var spent: Double
}

struct LabGiftBudgetView: View {
    @LabStored("budget.gift.people", default: []) private var people: [LabGiftPerson]
    @LabStored("budget.gift.name", default: "") private var name: String
    @LabStored("budget.gift.budget", default: 50.0) private var budget: Double
    @LabStored("budget.gift.expense", default: 0.0) private var expense: Double
    @State private var selected: UUID?

    private var totalBudget: Double { people.reduce(0) { $0 + $1.budget } }
    private var totalSpent: Double { people.reduce(0) { $0 + $1.spent } }

    var body: some View {
        LabScreen(title: "Budget regali", subtitle: "Tieni sotto controllo quanto spendi per persona, senza scoprire il totale a dicembre.") {
            LabBox(title: "Persona", icon: "person.2.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Chi riceve il regalo")
                LabNumberField(title: "Budget", value: $budget)
                LabButton(title: "Aggiungi persona", icon: "plus", enabled: budget > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, budget > 0 else { return }
                    people.append(LabGiftPerson(name: clean, budget: budget, spent: 0))
                    name = ""
                }
            }

            if !people.isEmpty {
                LabBox(title: "Registra spesa", icon: "gift.fill") {
                    Picker("Persona", selection: Binding(
                        get: { selected ?? people.first?.id ?? UUID() },
                        set: { selected = $0 }
                    )) {
                        ForEach(people) { person in
                            Text(person.name).tag(person.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    LabNumberField(title: "Importo", value: $expense)
                    LabButton(title: "Segna speso", icon: "checkmark", enabled: expense > 0) {
                        let target = selected ?? people.first?.id
                        guard let target, let index = people.firstIndex(where: { $0.id == target }), expense > 0 else { return }
                        people[index].spent += expense
                        expense = 0
                        Haptics.success()
                    }
                }
            }

            LabBox(title: "Totale", icon: "sum") {
                LabStatRow {
                    LabStat(label: "Budget", value: Fmt.currency(totalBudget, code: Fmt.code, decimals: 2))
                    LabStat(label: "Speso", value: Fmt.currency(totalSpent, code: Fmt.code, decimals: 2))
                    LabStat(label: "Residuo", value: Fmt.currency(max(0, totalBudget - totalSpent), code: Fmt.code, decimals: 2), tint: totalSpent > totalBudget ? Palette.negative : Palette.positive)
                }
                LabBar(ratio: LabMath.ratio(totalSpent, totalBudget), tint: totalSpent > totalBudget ? Palette.negative : Palette.positive)
            }

            LabBox(title: "Persone · \(people.count)", icon: "list.bullet") {
                if people.isEmpty { LabEmpty(text: "Nessuna persona: aggiungi il primo regalo.") }
                ForEach(Array(people.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(Fmt.currency(pair.element.spent, code: Fmt.code, decimals: 2) + " / " + Fmt.currency(pair.element.budget, code: Fmt.code, decimals: 2))
                                .font(.system(size: 9))
                                .foregroundStyle(pair.element.spent > pair.element.budget ? Palette.negative : Palette.textTertiary)
                        }
                        Spacer()
                        LabRemoveButton { people.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < people.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabTripBudgetView: View {
    @LabStored("budget.trip.transport", default: 240.0) private var transport: Double
    @LabStored("budget.trip.nights", default: 4.0) private var nights: Double
    @LabStored("budget.trip.hotel", default: 90.0) private var hotel: Double
    @LabStored("budget.trip.food", default: 40.0) private var food: Double
    @LabStored("budget.trip.extras", default: 120.0) private var extras: Double
    @LabStored("budget.trip.people", default: 2.0) private var people: Double

    private var stay: Double { nights * hotel }
    private var meals: Double { nights * food * max(1, people) }
    private var total: Double { transport * max(1, people) + stay + meals + extras }
    private var perPerson: Double { total / max(1, people) }

    var body: some View {
        LabScreen(title: "Budget vacanza", subtitle: "Trasporti, notti, pasti ed extra: il costo vero prima di prenotare.") {
            LabBox(title: "Viaggio", icon: "airplane") {
                LabNumberField(title: "Trasporti a persona", value: $transport)
                LabNumberField(title: "Notti", value: $nights)
                LabNumberField(title: "Hotel a notte", value: $hotel)
                LabNumberField(title: "Pasti al giorno a persona", value: $food)
                LabNumberField(title: "Extra totali", value: $extras)
                LabNumberField(title: "Persone", value: $people)
            }

            LabBox(title: "Costo stimato", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Totale", value: Fmt.currency(total, code: Fmt.code, decimals: 0), tint: Palette.accentBright)
                    LabStat(label: "A persona", value: Fmt.currency(perPerson, code: Fmt.code, decimals: 0), tint: Palette.positive)
                    LabStat(label: "Notti", value: "\(Int(nights))")
                }
                LabNote(text: "Il conteggio include transporti per tutte le persone, hotel per le notti, pasti per persona e giorno, più gli extra una volta sola.")
            }
        }
    }
}
