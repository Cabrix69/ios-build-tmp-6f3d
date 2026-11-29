import SwiftUI

// MARK: - Gruppo 15 · Salute finanziaria (10 funzioni Free)

struct LabHealthScoreView: View {
    @LabStored("health.score.savings", default: 12.0) private var savingsRate: Double
    @LabStored("health.score.emergency", default: 3.0) private var emergencyMonths: Double
    @LabStored("health.score.debt", default: 25.0) private var debtRatio: Double
    @LabStored("health.score.budget", default: 75.0) private var budgetUse: Double
    @LabStored("health.score.insurance", default: false) private var insured: Bool

    private var savingsPoints: Double { min(25, max(0, savingsRate / 30 * 25)) }
    private var emergencyPoints: Double { min(25, max(0, emergencyMonths / 6 * 25)) }
    private var debtPoints: Double { min(20, max(0, (40 - debtRatio) / 40 * 20)) }
    private var budgetPoints: Double { min(15, max(0, (100 - abs(budgetUse - 80)) / 100 * 15)) }
    private var insurancePoints: Double { insured ? 15 : 0 }
    private var score: Double { savingsPoints + emergencyPoints + debtPoints + budgetPoints + insurancePoints }

    private var grade: String {
        if score >= 80 { return "Ottima" }
        if score >= 60 { return "Buona" }
        if score >= 40 { return "Da migliorare" }
        return "Fragile"
    }

    private var tint: Color {
        if score >= 80 { return Palette.positive }
        if score >= 60 { return Palette.accentBright }
        if score >= 40 { return Color(hex: 0xFFB020) }
        return Palette.negative
    }

    var body: some View {
        LabScreen(title: "Punteggio salute", subtitle: "Cinque indicatori semplici, un voto da 0 a 100 e i punti su cui intervenire.") {
            LabBox(title: "Punteggio", icon: "heart.text.square.fill") {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int(score.rounded()))")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundStyle(tint)
                    Text("/ 100")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                    Text(grade)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(tint.opacity(0.14), in: Capsule())
                }
                LabBar(ratio: score / 100, tint: tint, height: 8)
            }

            LabBox(title: "Indicatori", icon: "slider.horizontal.3") {
                LabNumberField(title: "Tasso di risparmio %", value: $savingsRate)
                LabNumberField(title: "Mesi di fondo emergenza", value: $emergencyMonths)
                LabNumberField(title: "Debiti sul reddito %", value: $debtRatio)
                HStack {
                    Text("Aderenza al budget")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $budgetUse, in: 0...100, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(budgetUse))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 38)
                }
                Toggle("Hai una copertura assicurativa", isOn: $insured)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .tint(Palette.accent)
            }

            LabBox(title: "Punti per area", icon: "chart.bar.fill") {
                scoreRow("Risparmio", points: savingsPoints, max: 25)
                scoreRow("Fondo emergenza", points: emergencyPoints, max: 25)
                scoreRow("Debiti", points: debtPoints, max: 20)
                scoreRow("Budget", points: budgetPoints, max: 15)
                scoreRow("Protezione", points: insurancePoints, max: 15)
            }
        }
    }

    private func scoreRow(_ title: String, points: Double, max maximum: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text("\(Int(points.rounded()))/\(Int(maximum))")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            LabBar(ratio: LabMath.ratio(points, maximum), height: 4)
        }
        .padding(.vertical, 3)
    }
}

struct LabDebtToIncomeView: View {
    @LabStored("health.dti.payments", default: 450.0) private var payments: Double
    @LabStored("health.dti.income", default: 2500.0) private var income: Double

    private var ratio: Double { LabMath.ratio(payments, income) * 100 }

    private var verdict: String {
        if ratio <= 20 { return "Sotto controllo" }
        if ratio <= 36 { return "Accettabile" }
        if ratio <= 50 { return "Alto" }
        return "Critico"
    }

    private var tint: Color {
        if ratio <= 20 { return Palette.positive }
        if ratio <= 36 { return Palette.accentBright }
        if ratio <= 50 { return Color(hex: 0xFFB020) }
        return Palette.negative
    }

    var body: some View {
        LabScreen(title: "Debito e reddito", subtitle: "Quanto del reddito netto se ne va ogni mese in rate e debiti.") {
            LabBox(title: "Dati", icon: "scalemass.fill") {
                LabNumberField(title: "Rate e debiti mensili", value: $payments)
                LabNumberField(title: "Reddito netto mensile", value: $income)
            }

            LabBox(title: "Rapporto", icon: "percent") {
                LabStatRow {
                    LabStat(label: "Debiti", value: Fmt.currency(payments, code: Fmt.code, decimals: 0))
                    LabStat(label: "Sul reddito", value: LabMath.percent(ratio), tint: tint)
                    LabStat(label: "Giudizio", value: verdict, tint: tint)
                }
                LabBar(ratio: min(1, ratio / 100), tint: tint, height: 7)
                InlineBanner(kind: ratio <= 36 ? .success : .error, message: ratio <= 36 ? "Il rapporto resta nella fascia prudente." : "Sopra il 36% conviene consolidare o ridurre le rate prima di aggiungerne altre.")
            }
        }
    }
}

struct LabSavingsRateView: View {
    @LabStored("health.savings.income", default: 2500.0) private var income: Double
    @LabStored("health.savings.expenses", default: 1900.0) private var expenses: Double

    private var saved: Double { income - expenses }
    private var rate: Double { LabMath.ratio(saved, income) * 100 }

    var body: some View {
        LabScreen(title: "Tasso di risparmio", subtitle: "La parte di reddito che resta ogni mese, espressa in percentuale.") {
            LabBox(title: "Entrate e uscite", icon: "percent") {
                LabNumberField(title: "Reddito netto", value: $income)
                LabNumberField(title: "Spese totali", value: $expenses)
            }

            LabBox(title: "Risultato", icon: "banknote.fill") {
                LabStatRow {
                    LabStat(label: "Risparmio", value: Fmt.currency(saved, code: Fmt.code, decimals: 2), tint: saved >= 0 ? Palette.positive : Palette.negative)
                    LabStat(label: "Tasso", value: LabMath.percent(rate), tint: saved >= 0 ? Palette.accentBright : Palette.negative)
                    LabStat(label: "All'anno", value: Fmt.currency(saved * 12, code: Fmt.code, decimals: 0))
                }
                LabBar(ratio: max(0, min(1, rate / 50)), tint: saved >= 0 ? Palette.positive : Palette.negative)
                InlineBanner(kind: saved >= 0 ? .info : .error, message: saved >= 0 ? "Ogni 100 di reddito, \(String(format: "%.0f", max(0, rate))) restano da parte." : "Le spese superano il reddito di \(Fmt.currency(abs(saved), code: Fmt.code, decimals: 2)) al mese.")
            }
        }
    }
}

struct LabRunwayView: View {
    @LabStored("health.runway.cash", default: 6000.0) private var cash: Double
    @LabStored("health.runway.expenses", default: 1800.0) private var expenses: Double

    private var months: Double { LabMath.ratio(cash, expenses) }

    private var verdict: String {
        if months >= 6 { return "Solida" }
        if months >= 3 { return "Sufficiente" }
        return "Fragile"
    }

    var body: some View {
        LabScreen(title: "Autonomia di cassa", subtitle: "Quanti mesi puoi mantenere le spese attuali senza nuove entrate.") {
            LabBox(title: "Liquidità", icon: "calendar.badge.clock") {
                LabNumberField(title: "Liquidità disponibile", value: $cash)
                LabNumberField(title: "Spese mensili", value: $expenses)
            }

            LabBox(title: "Runway", icon: "hourglass") {
                LabStatRow {
                    LabStat(label: "Mesi", value: String(format: "%.1f", months), tint: months >= 6 ? Palette.positive : (months >= 3 ? Color(hex: 0xFFB020) : Palette.negative))
                    LabStat(label: "Giudizio", value: verdict)
                    LabStat(label: "Giorni", value: "\(Int(months * 30))")
                }
                LabBar(ratio: min(1, months / 6), tint: months >= 6 ? Palette.positive : Palette.accent)
                LabNote(text: "Se il risultato è sotto i tre mesi, il primo obiettivo è aumentare la liquidità prima di investire.")
            }
        }
    }
}

struct LabStressTestView: View {
    @LabStored("health.stress.income", default: 2500.0) private var income: Double
    @LabStored("health.stress.expenses", default: 1900.0) private var expenses: Double
    @LabStored("health.stress.shock", default: 20.0) private var shock: Double
    @LabStored("health.stress.months", default: 6.0) private var months: Double
    @LabStored("health.stress.cash", default: 6000.0) private var cash: Double

    private var stressedExpenses: Double { expenses * (1 + shock / 100) }
    private var monthlyGap: Double { income - stressedExpenses }
    private var totalGap: Double { max(0, -monthlyGap) * months }
    private var coverage: Double { monthlyGap >= 0 ? 12 : LabMath.ratio(cash, -monthlyGap) }

    var body: some View {
        LabScreen(title: "Stress test", subtitle: "Cosa succede se le spese salgono o il reddito non copre più il mese.") {
            LabBox(title: "Scenario", icon: "bolt.fill") {
                LabNumberField(title: "Reddito mensile", value: $income)
                LabNumberField(title: "Spese mensili", value: $expenses)
                HStack {
                    Text("Shock spese")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $shock, in: 0...50, step: 5)
                        .tint(Palette.accent)
                    Text("+\(Int(shock))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 44)
                }
                LabNumberField(title: "Mesi da coprire", value: $months)
                LabNumberField(title: "Liquidità", value: $cash)
            }

            LabBox(title: "Tenuta", icon: "shield.lefthalf.filled") {
                LabStatRow {
                    LabStat(label: "Nuove spese", value: Fmt.currency(stressedExpenses, code: Fmt.code, decimals: 0), tint: Palette.negative)
                    LabStat(label: "Margine mensile", value: Fmt.currency(monthlyGap, code: Fmt.code, decimals: 0), tint: monthlyGap >= 0 ? Palette.positive : Palette.negative)
                    LabStat(label: "Mesi coperti", value: monthlyGap >= 0 ? "∞" : String(format: "%.1f", coverage), tint: coverage >= months ? Palette.positive : Palette.negative)
                }
                if monthlyGap < 0 {
                    InlineBanner(kind: .error, message: "Serve tagliare \(Fmt.currency(-monthlyGap, code: Fmt.code, decimals: 0)) al mese oppure usare \(Fmt.currency(totalGap, code: Fmt.code, decimals: 0)) di riserva per \(Int(months)) mesi.")
                } else {
                    InlineBanner(kind: .success, message: "Anche con lo shock, il margine resta positivo.")
                }
            }
        }
    }
}

struct LabHealthSnapshot: Codable, Identifiable, Equatable {
    var id = UUID()
    var label: String
    var date: Date
    var income: Double
    var expenses: Double
    var net: Double { income - expenses }
}

struct LabMonthlySnapshotView: View {
    @LabStored("health.snapshots", default: []) private var snapshots: [LabHealthSnapshot]
    @LabStored("health.snapshot.label", default: "") private var label: String
    @LabStored("health.snapshot.income", default: 2500.0) private var income: Double
    @LabStored("health.snapshot.expenses", default: 1900.0) private var expenses: Double
    @State private var message: String?

    var body: some View {
        LabScreen(title: "Istantanea mensile", subtitle: "Salva reddito, spese e risparmio di un mese per confrontarlo nel tempo.") {
            LabBox(title: "Nuova istantanea", icon: "camera.fill") {
                LabField(title: "Etichetta", text: $label, placeholder: "Novembre 2026")
                LabNumberField(title: "Reddito", value: $income)
                LabNumberField(title: "Spese", value: $expenses)
                LabStatRow {
                    LabStat(label: "Risparmio", value: Fmt.currency(income - expenses, code: Fmt.code, decimals: 2), tint: income >= expenses ? Palette.positive : Palette.negative)
                }
                LabButton(title: "Salva istantanea", icon: "camera.fill", enabled: !label.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = label.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else {
                        message = "Serve un'etichetta per riconoscere il mese."
                        return
                    }
                    snapshots.insert(LabHealthSnapshot(label: clean, date: Date(), income: income, expenses: expenses), at: 0)
                    label = ""
                    message = "Istantanea salvata."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Istantanee · \(snapshots.count)", icon: "clock.arrow.circlepath") {
                if snapshots.isEmpty { LabEmpty(text: "Nessuna istantanea salvata.") }
                ForEach(Array(snapshots.enumerated()), id: \.element.id) { pair in
                    LabRow(
                        title: pair.element.label,
                        subtitle: LabDates.day(pair.element.date),
                        trailing: Fmt.currency(pair.element.net, code: Fmt.code, decimals: 2),
                        tint: pair.element.net >= 0 ? Palette.positive : Palette.negative
                    )
                    if pair.offset < snapshots.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabSnapshotCompareView: View {
    @LabStored("health.snapshots", default: []) private var snapshots: [LabHealthSnapshot]
    @LabStored("health.compare.query", default: "") private var query: String
    @State private var firstID: UUID?
    @State private var secondID: UUID?

    private var visible: [LabHealthSnapshot] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? snapshots : snapshots.filter { $0.label.localizedCaseInsensitiveContains(needle) }
    }

    private var first: LabHealthSnapshot? { visible.first { $0.id == firstID } ?? visible.first }
    private var second: LabHealthSnapshot? {
        let candidate = visible.first { $0.id == secondID } ?? visible.dropFirst().first
        return candidate?.id == first?.id ? visible.first { $0.id != first?.id } : candidate
    }

    var body: some View {
        LabScreen(title: "Confronto istantanee", subtitle: "Due mesi a confronto su reddito, spese e risparmio.") {
            LabBox(title: "Filtro", icon: "magnifyingglass") {
                LabField(title: "Filtra etichetta", text: $query, placeholder: "Novembre")
            }
            if visible.count < 2 {
                InlineBanner(kind: .info, message: "Servono almeno due istantanee: creale nella funzione Istantanea mensile.")
            } else {
                LabBox(title: "Scegli i mesi", icon: "arrow.left.and.right") {
                    Picker("Primo", selection: Binding(
                        get: { first?.id ?? visible[0].id },
                        set: { firstID = $0 }
                    )) {
                        ForEach(visible) { item in Text(item.label).tag(item.id) }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    Picker("Secondo", selection: Binding(
                        get: { second?.id ?? visible[1].id },
                        set: { secondID = $0 }
                    )) {
                        ForEach(visible) { item in Text(item.label).tag(item.id) }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                }

                if let first, let second {
                    LabBox(title: "Differenze", icon: "chart.bar.fill") {
                        compareRow("Reddito", first: first.income, second: second.income)
                        compareRow("Spese", first: first.expenses, second: second.expenses, invert: true)
                        compareRow("Risparmio", first: first.net, second: second.net)
                    }
                }
            }
        }
    }

    private func compareRow(_ title: String, first: Double, second: Double, invert: Bool = false) -> some View {
        let delta = second - first
        let good = invert ? delta <= 0 : delta >= 0
        return HStack {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.text)
            Spacer()
            Text(Fmt.currency(first, code: Fmt.code, decimals: 0))
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
            Image(systemName: "arrow.right")
                .font(.system(size: 8))
                .foregroundStyle(Palette.textTertiary)
            Text(Fmt.currency(second, code: Fmt.code, decimals: 0))
                .font(.system(size: 10))
                .foregroundStyle(Palette.textSecondary)
            Text((delta >= 0 ? "+" : "") + Fmt.currency(delta, code: Fmt.code, decimals: 0))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(good ? Palette.positive : Palette.negative)
                .frame(width: 76, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}

struct LabPolicy: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var coverage: Double
    var premium: Double
}

struct LabInsuranceCoverageView: View {
    @LabStored("health.policies", default: []) private var policies: [LabPolicy]
    @LabStored("health.policy.name", default: "") private var name: String
    @LabStored("health.policy.coverage", default: 0.0) private var coverage: Double
    @LabStored("health.policy.premium", default: 0.0) private var premium: Double

    private var totalCoverage: Double { policies.reduce(0) { $0 + $1.coverage } }
    private var totalPremium: Double { policies.reduce(0) { $0 + $1.premium } }

    var body: some View {
        LabScreen(title: "Coperture assicurative", subtitle: "Cosa è coperto, quanto costa e quale protezione manca.") {
            LabBox(title: "Nuova polizza", icon: "shield.lefthalf.filled") {
                LabField(title: "Nome", text: $name, placeholder: "Casa, auto, salute…")
                LabNumberField(title: "Massimale", value: $coverage)
                LabNumberField(title: "Premio mensile", value: $premium)
                LabButton(title: "Aggiungi polizza", icon: "plus", enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty && coverage > 0) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, coverage > 0 else { return }
                    policies.append(LabPolicy(name: clean, coverage: coverage, premium: premium))
                    name = ""
                    coverage = 0
                    premium = 0
                }
            }

            LabBox(title: "Totale", icon: "sum") {
                LabStatRow {
                    LabStat(label: "Polizze", value: "\(policies.count)")
                    LabStat(label: "Massimale", value: Fmt.currency(totalCoverage, code: Fmt.code, decimals: 0), tint: Palette.accentBright)
                    LabStat(label: "Premi/anno", value: Fmt.currency(totalPremium * 12, code: Fmt.code, decimals: 0))
                }
            }

            LabBox(title: "Polizze", icon: "list.bullet") {
                if policies.isEmpty { LabEmpty(text: "Nessuna copertura inserita.") }
                ForEach(Array(policies.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("Massimale " + Fmt.currency(pair.element.coverage, code: Fmt.code, decimals: 0))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(Fmt.currency(pair.element.premium, code: Fmt.code, decimals: 2) + "/mese")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        LabRemoveButton { policies.removeAll { $0.id == pair.element.id } }
                    }
                    .padding(.vertical, 5)
                    if pair.offset < policies.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabHealthTask: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var done: Bool
}

struct LabHealthChecklistView: View {
    @LabStored("health.tasks", default: [
        LabHealthTask(title: "Fondo emergenza almeno 3 mesi", done: false),
        LabHealthTask(title: "Copertura sanitaria verificata", done: false),
        LabHealthTask(title: "Debiti ad alto interesse ridotti", done: false)
    ]) private var tasks: [LabHealthTask]
    @LabStored("health.task.input", default: "") private var input: String

    private var done: Int { tasks.filter { $0.done }.count }
    private var progress: Double { LabMath.ratio(Double(done), Double(tasks.count)) }

    var body: some View {
        LabScreen(title: "Checklist salute", subtitle: "I controlli essenziali, con stato e avanzamento salvati.") {
            LabBox(title: "Avanzamento", icon: "checklist.checked") {
                LabStatRow {
                    LabStat(label: "Completati", value: "\(done)/\(tasks.count)", tint: Palette.positive)
                    LabStat(label: "Percentuale", value: LabMath.percent(progress * 100))
                }
                LabBar(ratio: progress, tint: Palette.positive, height: 7)
            }

            LabBox(title: "Nuova voce", icon: "plus.circle.fill") {
                LabField(title: "Attività", text: $input, placeholder: "Verifica polizza casa")
                LabButton(title: "Aggiungi", icon: "plus", enabled: !input.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = input.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else { return }
                    tasks.append(LabHealthTask(title: clean, done: false))
                    input = ""
                }
            }

            LabBox(title: "Attività · \(tasks.count)", icon: "list.bullet") {
                if tasks.isEmpty { LabEmpty(text: "Nessuna attività: aggiungi la prima.") }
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

struct LabDebt: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var balance: Double
    var annualRate: Double
    var minimum: Double
}

struct LabDebtPayoffView: View {
    @LabStored("health.debts", default: []) private var debts: [LabDebt]
    @LabStored("health.debts.strategy", default: "avalanche") private var strategy: String
    @LabStored("health.debts.extra", default: 100.0) private var extra: Double
    @LabStored("health.debt.name", default: "") private var name: String
    @LabStored("health.debt.balance", default: 0.0) private var balance: Double
    @LabStored("health.debt.rate", default: 15.0) private var rate: Double
    @LabStored("health.debt.minimum", default: 50.0) private var minimum: Double

    private var avalanche: Bool { strategy == "avalanche" }

    private var simulation: (months: Int, interest: Double, paid: Double) {
        guard !debts.isEmpty else { return (0, 0, 0) }
        var remaining = debts.map { $0.balance }
        var months = 0
        var paid = 0.0
        let principal = remaining.reduce(0, +)
        while remaining.reduce(0, +) > 0.01 && months < 600 {
            months += 1
            for index in remaining.indices where remaining[index] > 0 {
                remaining[index] += remaining[index] * debts[index].annualRate / 100 / 12
            }
            var budget = debts.reduce(0) { $0 + $1.minimum } + extra
            for index in remaining.indices where remaining[index] > 0 {
                let payment = min(remaining[index], debts[index].minimum)
                remaining[index] -= payment
                budget -= payment
                paid += payment
            }
            let order = debts.indices.sorted {
                avalanche ? debts[$0].annualRate > debts[$1].annualRate : remaining[$0] < remaining[$1]
            }
            for index in order where budget > 0.001 && remaining[index] > 0 {
                let payment = min(remaining[index], budget)
                remaining[index] -= payment
                budget -= payment
                paid += payment
            }
        }
        return (months, max(0, paid - principal), paid)
    }

    var body: some View {
        LabScreen(title: "Piano debiti", subtitle: "Snowball o avalanche: quando finisci e quanti interessi paghi con un extra mensile.") {
            LabBox(title: "Strategia", icon: "snowflake") {
                Picker("Strategia", selection: $strategy) {
                    Text("Avalanche · tasso più alto").tag("avalanche")
                    Text("Snowball · saldo più basso").tag("snowball")
                }
                .pickerStyle(.segmented)
                LabNumberField(title: "Extra mensile", value: $extra)
                LabStatRow {
                    LabStat(label: "Mesi", value: simulation.months >= 600 ? ">600" : "\(simulation.months)", tint: Palette.accentBright)
                    LabStat(label: "Interessi", value: Fmt.currency(simulation.interest, code: Fmt.code, decimals: 0), tint: Palette.negative)
                    LabStat(label: "Totale pagato", value: Fmt.currency(simulation.paid, code: Fmt.code, decimals: 0))
                }
            }

            LabBox(title: "Nuovo debito", icon: "plus.circle.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Carta, prestito…")
                LabNumberField(title: "Saldo", value: $balance)
                LabNumberField(title: "Tasso annuo %", value: $rate)
                LabNumberField(title: "Rata minima", value: $minimum)
                LabButton(title: "Aggiungi debito", icon: "plus", enabled: balance > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, balance > 0 else { return }
                    debts.append(LabDebt(name: clean, balance: balance, annualRate: max(0, rate), minimum: max(0, minimum)))
                    name = ""
                    balance = 0
                }
            }

            LabBox(title: "Debiti · \(debts.count)", icon: "list.bullet") {
                if debts.isEmpty { LabEmpty(text: "Nessun debito inserito.") }
                ForEach(Array(debts.enumerated()), id: \.element.id) { pair in
                    LabRow(
                        title: pair.element.name,
                        subtitle: Fmt.currency(pair.element.balance, code: Fmt.code, decimals: 2) + " · " + String(format: "%.1f%%", pair.element.annualRate) + " · min " + Fmt.currency(pair.element.minimum, code: Fmt.code, decimals: 0),
                        trailing: avalanche ? "prima" : "\(pair.offset + 1)°",
                        tint: Palette.text
                    )
                    if pair.offset < debts.count - 1 { LabDivider() }
                }
            }
        }
    }
}
