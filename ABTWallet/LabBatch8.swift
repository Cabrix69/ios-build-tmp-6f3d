import SwiftUI

// MARK: - Batch 8 · Strumenti finanziari (10 funzioni)

struct LabBatch8Section: View {
    var body: some View {
        LabGroup(title: "8 · Strumenti finanziari") {
            LabLink(icon: "building.columns.fill", title: "Calcolo prestito", subtitle: "Rata e piano di ammortamento") { LabLoanView() }
            LabDivider()
            LabLink(icon: "chart.line.flattrend.xyaxis", title: "Interesse composto", subtitle: "Crescita con versamenti") { LabCompoundView() }
            LabDivider()
            LabLink(icon: "figure.walk.motion", title: "Obiettivo pensione", subtitle: "Quanto ti serve davvero") { LabRetirementView() }
            LabDivider()
            LabLink(icon: "arrow.left.arrow.right.circle.fill", title: "Convertitore valute", subtitle: "Cambi salvati in locale") { LabFxConverterView() }
            LabDivider()
            LabLink(icon: "doc.richtext.fill", title: "Generatore fatture", subtitle: "Voci, imposta e condivisione") { LabInvoiceView() }
            LabDivider()
            LabLink(icon: "percent", title: "Calcolo IVA", subtitle: "Netto, lordo e imposta") { LabVATView() }
            LabDivider()
            LabLink(icon: "person.2.crop.square.stack.fill", title: "Debiti e crediti", subtitle: "Chi deve cosa, con saldo") { LabDebtsView() }
            LabDivider()
            LabLink(icon: "banknote.fill", title: "Conto deposito", subtitle: "Interessi e scadenza") { LabDepositView() }
            LabDivider()
            LabLink(icon: "shield.checkerboard", title: "Protezione portafoglio", subtitle: "Copertura e premio stimato") { LabProtectionView() }
            LabDivider()
            LabLink(icon: "person.3.fill", title: "Budget familiare", subtitle: "Quote e spese condivise") { LabFamilyBudgetView() }
        }
    }
}

// MARK: 71 · Prestito

struct LabLoanView: View {
    @State private var principal: Double = 10000
    @State private var annualRate: Double = 6.5
    @State private var months: Double = 36

    private var monthlyRate: Double { annualRate / 100 / 12 }
    private var payment: Double {
        guard months > 0 else { return 0 }
        if monthlyRate <= 0 { return principal / months }
        return principal * monthlyRate / (1 - pow(1 + monthlyRate, -months))
    }
    private var totalPaid: Double { payment * months }
    private var totalInterest: Double { max(0, totalPaid - principal) }

    private func balance(after payments: Int) -> Double {
        guard monthlyRate > 0 else { return max(0, principal - payment * Double(payments)) }
        let growth = pow(1 + monthlyRate, Double(payments))
        return max(0, principal * growth - payment * (growth - 1) / monthlyRate)
    }

    var body: some View {
        LabScreen(title: "Calcolo prestito", subtitle: "Rata costante, interessi e prime scadenze del piano.") {
            LabBox(title: "Dati", icon: "building.columns.fill") {
                LabNumberField(title: "Importo finanziato", value: $principal)
                LabNumberField(title: "Tasso annuo %", value: $annualRate)
                HStack {
                    Text("Durata")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $months, in: 6...120, step: 6)
                        .tint(Palette.accent)
                    Text("\(Int(months)) mesi")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 62)
                }
            }

            LabBox(title: "Risultato", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Rata", value: Fmt.currency(payment, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Interessi", value: Fmt.currency(totalInterest, code: "USD", decimals: 2), tint: Palette.negative)
                    LabStat(label: "Totale", value: Fmt.currency(totalPaid, code: "USD", decimals: 2))
                }
            }

            LabBox(title: "Piano", icon: "list.number") {
                let rows = min(Int(months), 8)
                ForEach(0..<rows, id: \.self) { index in
                    let current = balance(after: index)
                    let interest = current * monthlyRate
                    let capital = max(0, payment - interest)
                    LabRow(
                        title: "Rata \(index + 1)",
                        subtitle: "Capitale " + Fmt.currency(capital, code: "USD", decimals: 2) + " · interessi " + Fmt.currency(interest, code: "USD", decimals: 2),
                        trailing: Fmt.currency(balance(after: index + 1), code: "USD", decimals: 2)
                    )
                    if index < rows - 1 { LabDivider() }
                }
            }
            LabNote(text: "Simulazione a rata costante: non include spese di istruttoria o assicurazioni.")
        }
    }
}

// MARK: 72 · Interesse composto

struct LabCompoundView: View {
    @State private var initial: Double = 1000
    @State private var monthly: Double = 100
    @State private var rate: Double = 8
    @State private var years: Double = 10

    private var finalValue: Double {
        let r = rate / 100 / 12
        let n = years * 12
        guard r > 0 else { return initial + monthly * n }
        let growth = pow(1 + r, n)
        return initial * growth + monthly * (growth - 1) / r
    }
    private var contributed: Double { initial + monthly * years * 12 }
    private var earned: Double { finalValue - contributed }

    var body: some View {
        LabScreen(title: "Interesse composto", subtitle: "Quanto cresce un capitale con versamenti mensili.") {
            LabBox(title: "Parametri", icon: "chart.line.flattrend.xyaxis") {
                LabNumberField(title: "Capitale iniziale", value: $initial)
                LabNumberField(title: "Versamento mensile", value: $monthly)
                HStack {
                    Text("Rendimento annuo")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $rate, in: 0...20, step: 0.5)
                        .tint(Palette.accent)
                    Text(String(format: "%.1f%%", rate))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 46)
                }
                HStack {
                    Text("Anni")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $years, in: 1...40, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(years))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 26)
                }
            }

            LabBox(title: "Risultato", icon: "sparkles") {
                LabStatRow {
                    LabStat(label: "Versato", value: Fmt.currency(contributed, code: "USD", decimals: 0))
                    LabStat(label: "Interessi", value: Fmt.currency(earned, code: "USD", decimals: 0), tint: Palette.positive)
                    LabStat(label: "Finale", value: Fmt.currency(finalValue, code: "USD", decimals: 0), tint: Palette.accentBright)
                }
                LabBar(ratio: finalValue > 0 ? contributed / finalValue : 0, tint: Palette.textSecondary, height: 7)
                Text("Il " + String(format: "%.0f%%", finalValue > 0 ? earned / finalValue * 100 : 0) + " del capitale finale è interesse composto.")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }

            LabBox(title: "Tappe", icon: "flag.checkered") {
                ForEach([5, 10, 20], id: \.self) { year in
                    let r = rate / 100 / 12
                    let n = Double(year) * 12
                    let value = r > 0 ? initial * pow(1 + r, n) + monthly * (pow(1 + r, n) - 1) / r : initial + monthly * n
                    LabRow(title: "Dopo \(year) anni", trailing: Fmt.currency(value, code: "USD", decimals: 0), icon: "calendar")
                }
            }
        }
    }
}

// MARK: 73 · Pensione

struct LabRetirementView: View {
    @State private var age: Double = 30
    @State private var retirementAge: Double = 65
    @State private var savings: Double = 200
    @State private var rate: Double = 7

    private var years: Double { max(0, retirementAge - age) }
    private var capital: Double {
        let r = rate / 100 / 12
        let n = years * 12
        guard r > 0 else { return savings * n }
        return savings * (pow(1 + r, n) - 1) / r
    }
    private var monthlyIncome: Double { capital * 0.04 / 12 }

    var body: some View {
        LabScreen(title: "Obiettivo pensione", subtitle: "Stima del capitale e del reddito mensile sostenibile.") {
            LabBox(title: "Il tuo piano", icon: "figure.walk.motion") {
                HStack {
                    Text("Età")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $age, in: 18...70, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(age)) anni")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 60)
                }
                HStack {
                    Text("Pensionamento")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $retirementAge, in: 50...75, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(retirementAge))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 30)
                }
                LabNumberField(title: "Risparmio mensile", value: $savings)
                HStack {
                    Text("Rendimento")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $rate, in: 1...12, step: 0.5)
                        .tint(Palette.accent)
                    Text(String(format: "%.1f%%", rate))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 46)
                }
            }

            LabBox(title: "Alla pensione", icon: "sunrise.fill") {
                LabStatRow {
                    LabStat(label: "Tra", value: "\(Int(years)) anni")
                    LabStat(label: "Capitale", value: Fmt.currency(capital, code: "USD", decimals: 0), tint: Palette.accentBright)
                    LabStat(label: "Rendita", value: Fmt.currency(monthlyIncome, code: "USD", decimals: 0) + "/mese", tint: Palette.positive)
                }
                LabNote(text: "La rendita usa la regola del 4% annuo: un reddito sostenibile senza consumare il capitale in pochi anni.")
            }

            LabBox(title: "Per arrivare prima", icon: "forward.fill") {
                LabRow(title: "Aumenta il risparmio di 100", trailing: "+" + Fmt.currency(extra(amount: 100), code: "USD", decimals: 0), tint: Palette.positive)
                LabDivider()
                LabRow(title: "Rendimento +1%", trailing: "+" + Fmt.currency(extraRate(points: 1), code: "USD", decimals: 0), tint: Palette.positive)
                LabDivider()
                LabRow(title: "Pensionamento 5 anni prima", trailing: "−" + Fmt.currency(early(by: 5), code: "USD", decimals: 0), tint: Palette.negative)
            }
        }
    }

    private func extra(amount: Double) -> Double {
        let r = rate / 100 / 12
        let n = years * 12
        guard r > 0 else { return amount * n }
        return amount * (pow(1 + r, n) - 1) / r
    }

    private func extraRate(points: Double) -> Double {
        let r = (rate + points) / 100 / 12
        let n = years * 12
        guard r > 0 else { return 0 }
        return savings * (pow(1 + r, n) - 1) / r - capital
    }

    private func early(by delta: Double) -> Double {
        let n = max(0, years - delta) * 12
        let r = rate / 100 / 12
        guard r > 0 else { return savings * n }
        return capital - savings * (pow(1 + r, n) - 1) / r
    }
}

// MARK: 74 · Convertitore valute

struct LabFxConverterView: View {
    @EnvironmentObject private var store: AppStore
    @State private var amount: Double = 100
    @State private var from = "USD"
    @State private var to = "EUR"

    private var codes: [String] {
        var set = Set(store.fxRates.keys.map { $0.uppercased() })
        set.insert("USD")
        return set.sorted()
    }

    private func rate(_ code: String) -> Double {
        if code == "USD" { return 1 }
        let value = store.fxRates[code.uppercased()] ?? 1
        return value > 0 ? value : 1
    }

    private var converted: Double { amount / rate(from) * rate(to) }

    var body: some View {
        LabScreen(title: "Convertitore valute", subtitle: "Cambi salvati nell'app, disponibili anche senza rete.") {
            LabBox(title: "Conversione", icon: "arrow.left.arrow.right.circle.fill") {
                LabNumberField(title: "Importo", value: $amount)
                HStack(spacing: 10) {
                    Picker("Da", selection: $from) {
                        ForEach(codes, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                    Picker("A", selection: $to) {
                        ForEach(codes, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    Spacer()
                }
                LabStatRow {
                    LabStat(label: from, value: String(format: "%.2f", amount))
                    LabStat(label: to, value: String(format: "%.2f", converted), tint: Palette.accentBright)
                    LabStat(label: "Cambio", value: String(format: "%.4f", rate(to) / rate(from)))
                }
                LabButton(title: "Inverti", icon: "arrow.left.arrow.right", tint: Palette.cardAlt) {
                    let previous = from
                    from = to
                    to = previous
                }
            }

            LabBox(title: "Cambi disponibili", icon: "tablecells") {
                ForEach(codes.prefix(12), id: \.self) { code in
                    LabRow(title: "1 USD", trailing: String(format: "%.4f %@", rate(code), code))
                }
            }
            if let updated = store.fxUpdated {
                Text("Aggiornati " + Fmt.refreshLabel(updated))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
    }
}

// MARK: 75 · Fatture

struct LabInvoiceView: View {
    @State private var client = Lab.text("invoiceClient")
    @State private var description = ""
    @State private var amount: Double = 250
    @State private var taxRate: Double = 22
    @State private var items: [String] = Lab.list("invoiceItems")

    private var subtotal: Double {
        return items.reduce(0) { sum, entry in
            let parts = entry.components(separatedBy: "|")
            return sum + (parts.count > 1 ? (Double(parts[1]) ?? 0) : 0)
        }
    }
    private var tax: Double { subtotal * taxRate / 100 }
    private var total: Double { subtotal + tax }

    private var invoiceText: String {
        var lines = ["FATTURA", "Cliente: " + (client.isEmpty ? "—" : client), "Data: " + LabDate.long(Date()), ""]
        for item in items {
            let parts = item.components(separatedBy: "|")
            lines.append((parts.count > 0 ? parts[0] : "") + "  " + Fmt.currency(parts.count > 1 ? (Double(parts[1]) ?? 0) : 0, code: "USD", decimals: 2))
        }
        lines.append("")
        lines.append("Imponibile: " + Fmt.currency(subtotal, code: "USD", decimals: 2))
        lines.append("IVA " + String(format: "%.0f%%", taxRate) + ": " + Fmt.currency(tax, code: "USD", decimals: 2))
        lines.append("Totale: " + Fmt.currency(total, code: "USD", decimals: 2))
        lines.append("")
        lines.append("Documento generato da ABT Wallet · " + LabGen.shortHash(client + LabDate.stamp()))
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Generatore fatture", subtitle: "Voci, IVA e testo pronto da inviare.") {
            LabBox(title: "Cliente e voci", icon: "doc.richtext.fill") {
                LabField(title: "Cliente", text: $client, placeholder: "Nome o azienda")
                LabField(title: "Voce", text: $description, placeholder: "Consulenza, prodotto…")
                LabNumberField(title: "Importo voce", value: $amount)
                LabButton(title: "Aggiungi voce", icon: "plus", enabled: !description.isEmpty && amount > 0) {
                    items.append(description + "|" + String(format: "%.2f", amount))
                    Lab.setList(items, "invoiceItems")
                    Lab.setText(client, "invoiceClient")
                    description = ""
                }
                HStack {
                    Text("IVA")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $taxRate, in: 0...30, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(taxRate))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 38)
                }
            }

            LabBox(title: "Voci · \(items.count)", icon: "list.bullet.rectangle") {
                if items.isEmpty { LabEmpty(text: "Nessuna voce aggiunta.") }
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        Text(parts.count > 0 ? parts[0] : "")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Text(parts.count > 1 ? Fmt.currency(Double(parts[1]) ?? 0, code: "USD", decimals: 2) : "")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = items
                            copy.remove(at: pair.offset)
                            items = copy
                            Lab.setList(copy, "invoiceItems")
                        }
                    }
                    .padding(.vertical, 6)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }

            LabBox(title: "Totale", icon: "sum") {
                LabStatRow {
                    LabStat(label: "Imponibile", value: Fmt.currency(subtotal, code: "USD", decimals: 2))
                    LabStat(label: "IVA", value: Fmt.currency(tax, code: "USD", decimals: 2))
                    LabStat(label: "Totale", value: Fmt.currency(total, code: "USD", decimals: 2), tint: Palette.accentBright)
                }
            }

            Text(invoiceText)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .abtCard()
            HStack(spacing: 8) {
                LabSmallButton(title: "Copia", icon: "doc.on.doc") { LabClipboard.copy(invoiceText) }
                LabShareRow(text: invoiceText)
                Spacer()
            }
        }
    }
}

// MARK: 76 · IVA

struct LabVATView: View {
    @State private var amount: Double = 100
    @State private var rate: Double = 22
    @State private var grossInput = false

    private var net: Double { grossInput ? amount / (1 + rate / 100) : amount }
    private var tax: Double { grossInput ? amount - net : amount * rate / 100 }
    private var gross: Double { net + tax }

    var body: some View {
        LabScreen(title: "Calcolo IVA", subtitle: "Dal netto al lordo o viceversa, con l'imposta separata.") {
            LabBox(title: "Dati", icon: "percent") {
                Picker("Tipo importo", selection: $grossInput) {
                    Text("Netto").tag(false)
                    Text("Lordo").tag(true)
                }
                .pickerStyle(.segmented)
                LabNumberField(title: "Importo", value: $amount)
                HStack {
                    Text("Aliquota")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $rate, in: 0...30, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(rate))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 38)
                }
            }

            LabBox(title: "Risultato", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Netto", value: Fmt.currency(net, code: "USD", decimals: 2))
                    LabStat(label: "IVA", value: Fmt.currency(tax, code: "USD", decimals: 2), tint: Palette.negative)
                    LabStat(label: "Lordo", value: Fmt.currency(gross, code: "USD", decimals: 2), tint: Palette.accentBright)
                }
            }

            LabBox(title: "Aliquote comuni", icon: "list.number") {
                ForEach([4.0, 5.0, 10.0, 22.0], id: \.self) { value in
                    Button {
                        rate = value
                    } label: {
                        HStack {
                            Text(String(format: "%.0f%%", value))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(amount * value / 100, code: "USD", decimals: 2))
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
    }
}

// MARK: 77 · Debiti e crediti

struct LabDebtsView: View {
    @State private var person = ""
    @State private var amount: Double = 20
    @State private var theyOwe = true
    @State private var debts: [String] = Lab.list("debts")

    private var totalOwedToMe: Double {
        return debts.reduce(0) { sum, entry in
            let parts = entry.components(separatedBy: "|")
            guard parts.count > 2, parts[2] == "1", parts.count > 3, parts[3] == "Aperto" else { return sum }
            return sum + (Double(parts[1]) ?? 0)
        }
    }

    private var totalIOwe: Double {
        return debts.reduce(0) { sum, entry in
            let parts = entry.components(separatedBy: "|")
            guard parts.count > 2, parts[2] == "0", parts.count > 3, parts[3] == "Aperto" else { return sum }
            return sum + (Double(parts[1]) ?? 0)
        }
    }

    var body: some View {
        LabScreen(title: "Debiti e crediti", subtitle: "Un registro semplice di chi deve cosa, con chiusura del saldo.") {
            LabBox(title: "Nuovo movimento", icon: "person.2.crop.square.stack.fill") {
                LabField(title: "Persona", text: $person, placeholder: "Nome")
                LabNumberField(title: "Importo", value: $amount)
                Picker("Direzione", selection: $theyOwe) {
                    Text("Mi deve").tag(true)
                    Text("Devo io").tag(false)
                }
                .pickerStyle(.segmented)
                LabButton(title: "Registra", icon: "plus", enabled: !person.isEmpty && amount > 0) {
                    debts.insert(person + "|" + String(format: "%.2f", amount) + "|" + (theyOwe ? "1" : "0") + "|Aperto|" + LabDate.stamp(), at: 0)
                    Lab.setList(debts, "debts")
                    person = ""
                    Haptics.success()
                }
            }

            LabBox(title: "Saldo", icon: "scale.3d") {
                LabStatRow {
                    LabStat(label: "Da ricevere", value: Fmt.currency(totalOwedToMe, code: "USD", decimals: 2), tint: Palette.positive)
                    LabStat(label: "Da dare", value: Fmt.currency(totalIOwe, code: "USD", decimals: 2), tint: Palette.negative)
                    LabStat(label: "Netto", value: Fmt.currency(totalOwedToMe - totalIOwe, code: "USD", decimals: 2), tint: Palette.accentBright)
                }
            }

            LabBox(title: "Movimenti · \(debts.count)", icon: "list.bullet.rectangle") {
                if debts.isEmpty { LabEmpty(text: "Nessun debito registrato.") }
                ForEach(Array(debts.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    let open = parts.count > 3 && parts[3] == "Aperto"
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(open ? Palette.text : Palette.textTertiary)
                            Text((parts.count > 2 && parts[2] == "1" ? "Mi deve" : "Devo io") + " · " + (parts.count > 4 ? parts[4] : ""))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(parts.count > 1 ? Fmt.currency(Double(parts[1]) ?? 0, code: "USD", decimals: 2) : "")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(parts.count > 2 && parts[2] == "1" ? Palette.positive : Palette.negative)
                        if open {
                            LabSmallButton(title: "Salda", icon: "checkmark") {
                                var copy = debts
                                var fields = copy[pair.offset].components(separatedBy: "|")
                                while fields.count < 5 { fields.append("") }
                                fields[3] = "Saldato"
                                copy[pair.offset] = fields.joined(separator: "|")
                                debts = copy
                                Lab.setList(copy, "debts")
                                Haptics.success()
                            }
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < debts.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 78 · Conto deposito

struct LabDepositView: View {
    @State private var principal: Double = 5000
    @State private var rate: Double = 3.5
    @State private var months: Double = 12

    private var interest: Double { principal * rate / 100 * months / 12 }
    private var finalValue: Double { principal + interest }
    private var maturity: Date { Calendar.current.date(byAdding: .month, value: Int(months), to: Date()) ?? Date() }

    var body: some View {
        LabScreen(title: "Conto deposito", subtitle: "Interesse semplice e valore a scadenza.") {
            LabBox(title: "Deposito", icon: "banknote.fill") {
                LabNumberField(title: "Capitale", value: $principal)
                HStack {
                    Text("Tasso annuo")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $rate, in: 0.1...6, step: 0.1)
                        .tint(Palette.accent)
                    Text(String(format: "%.1f%%", rate))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 44)
                }
                HStack {
                    Text("Durata")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $months, in: 3...60, step: 3)
                        .tint(Palette.accent)
                    Text("\(Int(months)) mesi")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 58)
                }
            }

            LabBox(title: "Alla scadenza", icon: "calendar.badge.clock") {
                LabStatRow {
                    LabStat(label: "Interessi", value: Fmt.currency(interest, code: "USD", decimals: 2), tint: Palette.positive)
                    LabStat(label: "Totale", value: Fmt.currency(finalValue, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Data", value: LabDate.short(maturity))
                }
                LabBar(ratio: finalValue > 0 ? interest / finalValue : 0, tint: Palette.positive, height: 6)
            }

            LabBox(title: "Nota", icon: "info.circle.fill") {
                LabNote(text: "Il calcolo usa l'interesse semplice lordo: le tasse sugli interessi non sono incluse. Simulazione locale, non un prodotto bancario.")
            }
        }
    }
}

// MARK: 79 · Protezione portafoglio

struct LabProtectionView: View {
    @EnvironmentObject private var store: AppStore
    @State private var coveragePercent: Double = Lab.number("coveragePercent") == 0 ? 80 : Lab.number("coveragePercent")
    @State private var premiumPercent: Double = Lab.number("premiumPercent") == 0 ? 1.5 : Lab.number("premiumPercent")

    private var coverage: Double { store.totalValue * coveragePercent / 100 }
    private var premium: Double { coverage * premiumPercent / 100 }
    private var monthlyPremium: Double { premium / 12 }

    var body: some View {
        LabScreen(title: "Protezione portafoglio", subtitle: "Stima una copertura assicurativa sul valore attuale.") {
            LabBox(title: "Polizza", icon: "shield.checkerboard") {
                HStack {
                    Text("Copertura")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $coveragePercent, in: 25...100, step: 5)
                        .tint(Palette.accent)
                        .onChange(of: coveragePercent) { _, value in
                            Lab.setNumber(value, "coveragePercent")
                        }
                    Text("\(Int(coveragePercent))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 40)
                }
                HStack {
                    Text("Premio annuo")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $premiumPercent, in: 0.3...4, step: 0.1)
                        .tint(Palette.accent)
                        .onChange(of: premiumPercent) { _, value in
                            Lab.setNumber(value, "premiumPercent")
                        }
                    Text(String(format: "%.1f%%", premiumPercent))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 42)
                }
            }

            LabBox(title: "Stima", icon: "shield.lefthalf.filled") {
                LabStatRow {
                    LabStat(label: "Valore protetto", value: Fmt.fiat(coverage), tint: Palette.accentBright)
                    LabStat(label: "Premio annuo", value: Fmt.fiat(premium))
                    LabStat(label: "Al mese", value: Fmt.fiat(monthlyPremium))
                }
            }

            LabBox(title: "Cosa copre", icon: "checklist") {
                LabRow(title: "Furto del dispositivo", trailing: "Sì", tint: Palette.positive)
                LabDivider()
                LabRow(title: "Accesso non autorizzato", trailing: "Sì", tint: Palette.positive)
                LabDivider()
                LabRow(title: "Andamento del mercato", trailing: "No", tint: Palette.negative)
                LabDivider()
                LabRow(title: "Errore di invio", trailing: "Parziale", tint: Color(hex: 0xFFB020))
            }
            InlineBanner(kind: .info, message: "Stima dimostrativa: nessuna polizza reale viene attivata.")
        }
    }
}

// MARK: 80 · Budget familiare

struct LabFamilyBudgetView: View {
    @EnvironmentObject private var store: AppStore
    @State private var member = ""
    @State private var members: [String] = Lab.list("familyMembers")
    @State private var budget: Double = Lab.number("familyBudget") == 0 ? 1500 : Lab.number("familyBudget")

    private var shares: [String: Double] {
        let count = max(members.count, 1)
        let base = 100.0 / Double(count)
        var result: [String: Double] = [:]
        for name in members { result[name] = base }
        return result
    }

    var body: some View {
        LabScreen(title: "Budget familiare", subtitle: "Dividi il budget mensile tra i membri del nucleo.") {
            LabBox(title: "Budget", icon: "person.3.fill") {
                LabNumberField(title: "Budget mensile", value: $budget)
                LabButton(title: "Salva", icon: "checkmark") {
                    Lab.setNumber(budget, "familyBudget")
                    Haptics.success()
                }
                LabRow(title: "Speso questo mese", trailing: Fmt.currency(store.monthSpentUSD, code: "USD", decimals: 2))
                LabDivider()
                LabRow(title: "Residuo", trailing: Fmt.currency(max(0, budget - store.monthSpentUSD), code: "USD", decimals: 2), tint: Palette.positive)
            }

            LabBox(title: "Membri · \(members.count)", icon: "person.2.fill") {
                LabField(title: "Nome", text: $member, placeholder: "Membro della famiglia")
                LabButton(title: "Aggiungi membro", icon: "person.badge.plus", enabled: !member.isEmpty) {
                    members.append(member)
                    Lab.setList(members, "familyMembers")
                    member = ""
                }
                if members.isEmpty { LabEmpty(text: "Aggiungi almeno un membro.") }
                ForEach(Array(members.enumerated()), id: \.offset) { pair in
                    let share = shares[pair.element] ?? 0
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(pair.element)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(String(format: "%.0f%% · ", share) + Fmt.currency(budget * share / 100, code: "USD", decimals: 2))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                            LabSmallButton(title: "", icon: "xmark", tint: Palette.negative) {
                                members.remove(at: pair.offset)
                                Lab.setList(members, "familyMembers")
                            }
                        }
                        LabBar(ratio: share / 100, height: 4)
                    }
                    .padding(.vertical, 5)
                }
            }
        }
    }
}
