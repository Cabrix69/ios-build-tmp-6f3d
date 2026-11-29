import SwiftUI

// MARK: - Gruppo 14 · Conti e valute (10 funzioni Pro)

private let labCurrencies = ["USD", "EUR", "GBP", "CHF", "JPY", "CAD"]

struct LabAccountsView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.rates", default: LabAccountFX.defaults) private var rates: [LabFXRate]
    @LabStored("accounts.new.name", default: "") private var name: String
    @LabStored("accounts.new.currency", default: "EUR") private var currency: String
    @LabStored("accounts.new.balance", default: 0.0) private var balance: Double
    @State private var message: String?

    private var total: Double { LabAccountFX.totalUSD(accounts, rates: rates) }

    var body: some View {
        LabScreen(title: "Conti multipli", subtitle: "Banca, contanti e carta in saldi separati, con totale consolidato.") {
            LabBox(title: "Nuovo conto", icon: "building.columns.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Conto principale, contanti…")
                HStack {
                    Text("Valuta")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Picker("Valuta", selection: $currency) {
                        ForEach(labCurrencies, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                }
                LabNumberField(title: "Saldo iniziale", value: $balance)
                LabButton(title: "Aggiungi conto", icon: "plus", enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty) {
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty else {
                        message = "Il conto deve avere un nome."
                        return
                    }
                    guard !accounts.contains(where: { $0.name.caseInsensitiveCompare(clean) == .orderedSame }) else {
                        message = "Esiste già un conto con questo nome."
                        return
                    }
                    accounts.append(LabAccount(name: clean, currency: currency, balance: balance))
                    name = ""
                    balance = 0
                    message = "Conto aggiunto."
                }
                if let message { InlineBanner(kind: .success, message: message) }
            }

            LabBox(title: "Totale", icon: "sum") {
                LabStatRow {
                    LabStat(label: "Conti", value: "\(accounts.filter { !$0.archived }.count)")
                    LabStat(label: "Valute", value: "\(Set(accounts.filter { !$0.archived }.map { $0.currency }).count)")
                    LabStat(label: "Totale USD", value: Fmt.currency(total, code: "USD", decimals: 2), tint: Palette.accentBright)
                }
            }

            LabBox(title: "I tuoi conti · \(accounts.count)", icon: "list.bullet") {
                if accounts.isEmpty { LabEmpty(text: "Nessun conto: aggiungi il primo.") }
                ForEach(Array(accounts.enumerated()), id: \.element.id) { pair in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pair.element.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(pair.element.currency + (pair.element.archived ? " · archiviato" : ""))
                                    .font(.system(size: 9))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            Text(Fmt.currency(pair.element.balance, code: pair.element.currency, decimals: 2))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                            LabRemoveButton { accounts.removeAll { $0.id == pair.element.id } }
                        }
                        LabNumberField(title: "Saldo", value: Binding(
                            get: { pair.element.balance },
                            set: { value in
                                guard let index = accounts.firstIndex(where: { $0.id == pair.element.id }) else { return }
                                accounts[index].balance = value
                            }
                        ))
                    }
                    .padding(.vertical, 6)
                    if pair.offset < accounts.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabTransferView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @State private var fromID: UUID?
    @State private var toID: UUID?
    @LabStored("accounts.transfer.amount", default: 0.0) private var amount: Double
    @LabStored("accounts.transfer.query", default: "") private var query: String
    @State private var message: String?

    private var visibleAccounts: [LabAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? accounts : accounts.filter { $0.name.localizedCaseInsensitiveContains(needle) }
    }
    private var fromAccount: LabAccount? { visibleAccounts.first { $0.id == fromID } ?? visibleAccounts.first }
    private var toAccount: LabAccount? {
        let candidate = visibleAccounts.first { $0.id == toID } ?? visibleAccounts.dropFirst().first
        return candidate?.id == fromAccount?.id ? visibleAccounts.first { $0.id != fromAccount?.id } : candidate
    }

    var body: some View {
        LabScreen(title: "Trasferimento interno", subtitle: "Sposta denaro tra due conti senza cambiare il totale complessivo.") {
            LabBox(title: "Movimento", icon: "arrow.left.arrow.right") {
                LabField(title: "Cerca conto", text: $query, placeholder: "Conto principale")
                if visibleAccounts.count < 2 {
                    InlineBanner(kind: .info, message: "Servono almeno due conti: creali in Conti multipli.")
                } else {
                    Picker("Da", selection: Binding(
                        get: { fromAccount?.id ?? visibleAccounts[0].id },
                        set: { fromID = $0 }
                    )) {
                        ForEach(visibleAccounts) { account in
                            Text(account.name + " · " + account.currency).tag(account.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    Picker("A", selection: Binding(
                        get: { toAccount?.id ?? visibleAccounts[1].id },
                        set: { toID = $0 }
                    )) {
                        ForEach(visibleAccounts) { account in
                            Text(account.name + " · " + account.currency).tag(account.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    LabNumberField(title: "Importo", value: $amount)
                    LabButton(title: "Trasferisci", icon: "arrow.right", enabled: amount > 0 && fromAccount?.id != toAccount?.id) {
                        guard let from = fromAccount, let to = toAccount, from.id != to.id, amount > 0 else {
                            message = "Scegli due conti diversi e un importo positivo."
                            return
                        }
                        guard amount <= from.balance else {
                            message = "Saldo insufficiente: disponibili \(Fmt.currency(from.balance, code: from.currency, decimals: 2))."
                            return
                        }
                        guard let fromIndex = accounts.firstIndex(where: { $0.id == from.id }), let toIndex = accounts.firstIndex(where: { $0.id == to.id }) else { return }
                        accounts[fromIndex].balance -= amount
                        accounts[toIndex].balance += amount
                        amount = 0
                        message = "Trasferimento completato."
                        Haptics.success()
                    }
                    if let message { InlineBanner(kind: .success, message: message) }
                }
            }

            if let from = fromAccount {
                LabBox(title: "Saldo disponibile", icon: "banknote.fill") {
                    LabStatRow {
                        LabStat(label: from.name, value: Fmt.currency(from.balance, code: from.currency, decimals: 2), tint: Palette.accentBright)
                        LabStat(label: "Dopo il trasferimento", value: Fmt.currency(max(0, from.balance - amount), code: from.currency, decimals: 2))
                    }
                }
            }
        }
    }
}

struct LabConsolidatedBalanceView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.rates", default: LabAccountFX.defaults) private var rates: [LabFXRate]
    @LabStored("accounts.base", default: "USD") private var base: String
    @LabStored("accounts.consolidated.query", default: "") private var query: String

    private var totalUSD: Double { LabAccountFX.totalUSD(active, rates: rates) }
    private var totalBase: Double { totalUSD * LabAccountFX.rate(base, in: rates) }
    private var active: [LabAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return accounts.filter { !$0.archived && (needle.isEmpty || $0.name.localizedCaseInsensitiveContains(needle)) }
    }

    var body: some View {
        LabScreen(title: "Saldo consolidato", subtitle: "Tutti i conti convertiti nella valuta che scegli, con il peso di ognuno.") {
            LabBox(title: "Valuta base", icon: "globe.europe.africa.fill") {
                LabField(title: "Filtra conti", text: $query, placeholder: "Conto principale")
                Picker("Mostra in", selection: $base) {
                    ForEach(labCurrencies, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                LabStatRow {
                    LabStat(label: "Totale", value: Fmt.currency(totalBase, code: base, decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "In USD", value: Fmt.currency(totalUSD, code: "USD", decimals: 2))
                    LabStat(label: "Conti attivi", value: "\(active.count)")
                }
            }

            LabBox(title: "Composizione", icon: "chart.pie.fill") {
                if active.isEmpty { LabEmpty(text: "Nessun conto attivo.") }
                ForEach(active) { account in
                    let value = LabAccountFX.usd(account.balance, currency: account.currency, rates: rates)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(account.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(value * LabAccountFX.rate(base, in: rates), code: base, decimals: 2))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        LabBar(ratio: LabMath.ratio(value, totalUSD), height: 4)
                    }
                    .padding(.vertical, 5)
                }
            }
        }
    }
}

struct LabManualFXView: View {
    @LabStored("accounts.rates", default: LabAccountFX.defaults) private var rates: [LabFXRate]
    @LabStored("accounts.fx.code", default: "") private var code: String
    @LabStored("accounts.fx.value", default: 1.0) private var value: Double
    @State private var message: String?

    var body: some View {
        LabScreen(title: "Cambi manuali", subtitle: "Fissa quanti unità di valuta vale un dollaro, quando il cambio di mercato non ti serve.") {
            LabBox(title: "Nuovo cambio", icon: "slider.horizontal.3") {
                LabField(title: "Valuta", text: $code, placeholder: "EUR")
                LabNumberField(title: "Unità per 1 USD", value: $value)
                LabButton(title: "Salva cambio", icon: "checkmark", enabled: value > 0 && code.count >= 3) {
                    let clean = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                    guard clean.count >= 3, value > 0 else {
                        message = "Inserisci un codice valuta e un cambio positivo."
                        return
                    }
                    if let index = rates.firstIndex(where: { $0.code.uppercased() == clean }) {
                        rates[index].unitsPerUSD = value
                    } else {
                        rates.append(LabFXRate(code: clean, unitsPerUSD: value))
                    }
                    message = "Cambio \(clean) aggiornato."
                    code = ""
                }
                if let message { InlineBanner(kind: .success, message: message) }
                LabNote(text: "Esempio: EUR 0,92 significa che 1 USD vale 0,92 EUR. Il cambio USD resta sempre 1.")
            }

            LabBox(title: "Cambi salvati", icon: "tablecells") {
                ForEach(Array(rates.enumerated()), id: \.element.id) { pair in
                    HStack {
                        Text(pair.element.code)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(Palette.text)
                            .frame(width: 44, alignment: .leading)
                        LabNumberField(title: "Unità per USD", value: Binding(
                            get: { pair.element.unitsPerUSD },
                            set: { newValue in
                                guard let index = rates.firstIndex(where: { $0.id == pair.element.id }) else { return }
                                rates[index].unitsPerUSD = max(0.0001, newValue)
                            }
                        ))
                        Text(pair.element.code == "USD" ? "base" : String(format: "1/%.4f", pair.element.unitsPerUSD))
                            .font(.system(size: 9))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .padding(.vertical, 4)
                    if pair.offset < rates.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabCurrencyExposureView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.rates", default: LabAccountFX.defaults) private var rates: [LabFXRate]
    @LabStored("accounts.exposure.query", default: "") private var query: String

    private var totals: [(code: String, usd: Double)] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return Dictionary(grouping: accounts.filter { !$0.archived }, by: { $0.currency.uppercased() })
            .map { code, items in
                (code, items.reduce(0) { $0 + LabAccountFX.usd($1.balance, currency: $1.currency, rates: rates) })
            }
            .filter { needle.isEmpty || $0.code.localizedCaseInsensitiveContains(needle) }
            .sorted { $0.usd > $1.usd }
    }

    private var total: Double { totals.reduce(0) { $0 + $1.usd } }

    var body: some View {
        LabScreen(title: "Esposizione valutaria", subtitle: "Quanto del tuo denaro dipende da una valuta diversa da quella base.") {
            LabBox(title: "Totale per valuta", icon: "chart.pie.fill") {
                LabField(title: "Filtra valuta", text: $query, placeholder: "EUR")
                LabStatRow {
                    LabStat(label: "Valute", value: "\(totals.count)")
                    LabStat(label: "Totale USD", value: Fmt.currency(total, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Peso massimo", value: totals.first.map { LabMath.percent(LabMath.ratio($0.usd, total) * 100) } ?? "0%")
                }
            }

            LabBox(title: "Dettaglio", icon: "list.bullet") {
                if totals.isEmpty { LabEmpty(text: "Nessun conto attivo: aggiungine uno in Conti multipli.") }
                ForEach(Array(totals.enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(pair.element.code)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(pair.element.usd, code: "USD", decimals: 2))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                            Text(LabMath.percent(LabMath.ratio(pair.element.usd, total) * 100))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Palette.accentBright)
                                .frame(width: 48, alignment: .trailing)
                        }
                        LabBar(ratio: LabMath.ratio(pair.element.usd, total), height: 4)
                    }
                    .padding(.vertical, 5)
                }
            }
            LabNote(text: "Un'esposizione concentrata su una sola valuta amplifica l'effetto del cambio. Usa i cambi manuali per simulare scenari.")
        }
    }
}

struct LabAccountLimitsView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.limits.query", default: "") private var query: String

    private var visible: [LabAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? accounts : accounts.filter { $0.name.localizedCaseInsensitiveContains(needle) }
    }

    var body: some View {
        LabScreen(title: "Limiti per conto", subtitle: "Imposta un tetto mensile e registra quanto hai già speso su ogni conto.") {
            LabBox(title: "Utilizzo", icon: "gauge.with.dots.needle.67percent") {
                LabField(title: "Cerca conto", text: $query, placeholder: "Carta")
                let totalLimit = visible.reduce(0) { $0 + $1.monthlyLimit }
                let totalSpent = visible.reduce(0) { $0 + $1.spent }
                LabStatRow {
                    LabStat(label: "Limiti", value: Fmt.currency(totalLimit, code: "USD", decimals: 0))
                    LabStat(label: "Speso", value: Fmt.currency(totalSpent, code: "USD", decimals: 0), tint: totalSpent > totalLimit ? Palette.negative : Palette.text)
                    LabStat(label: "Disponibile", value: Fmt.currency(max(0, totalLimit - totalSpent), code: "USD", decimals: 0), tint: Palette.positive)
                }
            }

            LabBox(title: "Conti · \(visible.count)", icon: "list.bullet") {
                if visible.isEmpty { LabEmpty(text: "Crea prima un conto o cambia il filtro.") }
                ForEach(Array(visible.enumerated()), id: \.element.id) { pair in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(pair.element.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(LabMath.percent(LabMath.ratio(pair.element.spent, pair.element.monthlyLimit) * 100))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(pair.element.spent > pair.element.monthlyLimit && pair.element.monthlyLimit > 0 ? Palette.negative : Palette.accentBright)
                        }
                        HStack {
                            LabNumberField(title: "Limite", value: Binding(
                                get: { pair.element.monthlyLimit },
                                set: { value in
                                    guard let index = accounts.firstIndex(where: { $0.id == pair.element.id }) else { return }
                                    accounts[index].monthlyLimit = max(0, value)
                                }
                            ))
                            LabNumberField(title: "Speso", value: Binding(
                                get: { pair.element.spent },
                                set: { value in
                                    guard let index = accounts.firstIndex(where: { $0.id == pair.element.id }) else { return }
                                    accounts[index].spent = max(0, value)
                                }
                            ))
                        }
                        LabBar(ratio: LabMath.ratio(pair.element.spent, pair.element.monthlyLimit), tint: pair.element.spent > pair.element.monthlyLimit ? Palette.negative : Palette.accent, height: 4)
                    }
                    .padding(.vertical, 6)
                    if pair.offset < visible.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabAccountReconcileView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.reconcile.actual", default: 0.0) private var actual: Double
    @LabStored("accounts.reconcile.query", default: "") private var query: String
    @State private var selected: UUID?
    @State private var message: String?

    private var visible: [LabAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? accounts : accounts.filter { $0.name.localizedCaseInsensitiveContains(needle) }
    }
    private var account: LabAccount? { visible.first { $0.id == selected } ?? visible.first }
    private var difference: Double { actual - (account?.balance ?? 0) }

    var body: some View {
        LabScreen(title: "Riconcilia conto", subtitle: "Confronta il saldo registrato con quello reale e allinea il conto con un tocco.") {
            LabBox(title: "Conto", icon: "checkmark.circle.fill") {
                LabField(title: "Cerca conto", text: $query, placeholder: "Banca")
                if visible.isEmpty {
                    InlineBanner(kind: .info, message: "Nessun conto disponibile: crealo in Conti multipli.")
                } else {
                    Picker("Conto", selection: Binding(
                        get: { account?.id ?? visible[0].id },
                        set: { selected = $0 }
                    )) {
                        ForEach(visible) { item in
                            Text(item.name + " · " + item.currency).tag(item.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    LabNumberField(title: "Saldo reale", value: $actual)
                    LabStatRow {
                        LabStat(label: "Registrato", value: Fmt.currency(account?.balance ?? 0, code: account?.currency ?? "USD", decimals: 2))
                        LabStat(label: "Reale", value: Fmt.currency(actual, code: account?.currency ?? "USD", decimals: 2), tint: Palette.accentBright)
                        LabStat(label: "Differenza", value: Fmt.currency(difference, code: account?.currency ?? "USD", decimals: 2), tint: abs(difference) < 0.01 ? Palette.positive : Palette.negative)
                    }
                    LabButton(title: "Allinea saldo", icon: "arrow.triangle.2.circlepath", enabled: account != nil && abs(difference) >= 0.01) {
                        guard let account, let index = accounts.firstIndex(where: { $0.id == account.id }) else { return }
                        accounts[index].balance = actual
                        message = "Saldo allineato."
                        Haptics.success()
                    }
                    if let message { InlineBanner(kind: .success, message: message) }
                }
            }
        }
    }
}

struct LabAccountArchiveView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.rates", default: LabAccountFX.defaults) private var rates: [LabFXRate]
    @LabStored("accounts.archive.query", default: "") private var query: String

    private var active: [LabAccount] { accounts.filter { !$0.archived } }
    private var archived: [LabAccount] { accounts.filter { $0.archived } }
    private var visible: [LabAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? accounts : accounts.filter { $0.name.localizedCaseInsensitiveContains(needle) }
    }

    var body: some View {
        LabScreen(title: "Archivio conti", subtitle: "Nasconde i conti chiusi dai totali senza cancellare lo storico.") {
            LabBox(title: "Riepilogo", icon: "archivebox.fill") {
                LabField(title: "Cerca conto", text: $query, placeholder: "Conto chiuso")
                LabStatRow {
                    LabStat(label: "Attivi", value: "\(active.count)", tint: Palette.positive)
                    LabStat(label: "Archiviati", value: "\(archived.count)")
                    LabStat(label: "Totale attivo", value: Fmt.currency(LabAccountFX.totalUSD(active, rates: rates), code: "USD", decimals: 2))
                }
            }

            LabBox(title: "Conti · \(visible.count)", icon: "list.bullet") {
                if visible.isEmpty { LabEmpty(text: "Nessun conto corrisponde al filtro.") }
                ForEach(Array(visible.enumerated()), id: \.element.id) { pair in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(pair.element.archived ? Palette.textTertiary : Palette.text)
                            Text(Fmt.currency(pair.element.balance, code: pair.element.currency, decimals: 2))
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Button {
                            guard let index = accounts.firstIndex(where: { $0.id == pair.element.id }) else { return }
                            accounts[index].archived.toggle()
                            Haptics.tap()
                        } label: {
                            Text(pair.element.archived ? "Ripristina" : "Archivia")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(pair.element.archived ? Palette.accentBright : Palette.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Palette.cardAlt, in: Capsule())
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    .padding(.vertical, 6)
                    if pair.offset < visible.count - 1 { LabDivider() }
                }
            }
        }
    }
}

struct LabAccountCardsView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.cards.query", default: "") private var query: String

    private var visible: [LabAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? accounts : accounts.filter { $0.name.localizedCaseInsensitiveContains(needle) }
    }

    var body: some View {
        LabScreen(title: "Carte per conto", subtitle: "Collega gli ultimi quattro numeri della carta al conto da cui viene addebitata.") {
            LabBox(title: "Abbinamenti", icon: "creditcard.fill") {
                LabField(title: "Cerca conto", text: $query, placeholder: "Carta principale")
                if visible.isEmpty { LabEmpty(text: "Crea prima un conto o cambia il filtro.") }
                ForEach(Array(visible.enumerated()), id: \.element.id) { pair in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(pair.element.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(pair.element.cardLast4.isEmpty ? "Nessuna carta" : "•••• " + pair.element.cardLast4)
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundStyle(pair.element.cardLast4.isEmpty ? Palette.textTertiary : Palette.accentBright)
                        }
                        LabField(title: "Ultime 4 cifre", text: Binding(
                            get: { pair.element.cardLast4 },
                            set: { value in
                                let digits = String(value.filter { $0.isNumber }.prefix(4))
                                guard let index = accounts.firstIndex(where: { $0.id == pair.element.id }) else { return }
                                accounts[index].cardLast4 = digits
                            }
                        ), placeholder: "1234", keyboard: .numberPad)
                    }
                    .padding(.vertical, 6)
                    if pair.offset < visible.count - 1 { LabDivider() }
                }
            }
            LabNote(text: "Il numero completo non viene mai chiesto né salvato: servono solo le quattro cifre per riconoscere la carta.")
        }
    }
}

struct LabMultiCurrencyReportView: View {
    @LabStored("accounts.list", default: []) private var accounts: [LabAccount]
    @LabStored("accounts.rates", default: LabAccountFX.defaults) private var rates: [LabFXRate]
    @LabStored("accounts.report.note", default: "") private var note: String

    private var totals: [(code: String, native: Double, usd: Double)] {
        Dictionary(grouping: accounts.filter { !$0.archived }, by: { $0.currency.uppercased() })
            .map { code, items in
                (code, items.reduce(0) { $0 + $1.balance }, items.reduce(0) { $0 + LabAccountFX.usd($1.balance, currency: $1.currency, rates: rates) })
            }
            .sorted { $0.usd > $1.usd }
    }

    private var totalUSD: Double { totals.reduce(0) { $0 + $1.usd } }

    private var report: String {
        var lines = ["REPORT MULTI-VALUTA", "Data: " + LabDates.day(Date()), ""]
        for item in totals {
            lines.append("\(item.code): \(String(format: "%.2f", item.native)) · \(Fmt.currency(item.usd, code: "USD", decimals: 2))")
        }
        lines.append("")
        lines.append("Totale USD: " + Fmt.currency(totalUSD, code: "USD", decimals: 2))
        if !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("Nota: " + note)
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Report multi-valuta", subtitle: "Totali per valuta, controvalore e nota pronta da condividere.") {
            LabBox(title: "Totali", icon: "tablecells") {
                LabStatRow {
                    LabStat(label: "Valute", value: "\(totals.count)")
                    LabStat(label: "Totale USD", value: Fmt.currency(totalUSD, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Conti", value: "\(accounts.filter { !$0.archived }.count)")
                }
                ForEach(Array(totals.enumerated()), id: \.offset) { pair in
                    LabRow(title: pair.element.code, subtitle: String(format: "%.2f %@", pair.element.native, pair.element.code), trailing: Fmt.currency(pair.element.usd, code: "USD", decimals: 2))
                }
            }

            LabBox(title: "Nota", icon: "text.alignleft") {
                LabField(title: "Nota del report", text: $note, placeholder: "Es. patrimonio a fine mese")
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
