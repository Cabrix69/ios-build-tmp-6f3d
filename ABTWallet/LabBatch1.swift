import SwiftUI
import UIKit

// MARK: - Batch 1 · Pagamenti e incassi (10 funzioni)

struct LabBatch1Section: View {
    var body: some View {
        LabGroup(title: "1 · Pagamenti e incassi") {
            LabLink(icon: "qrcode", title: "Richiesta di pagamento", subtitle: "QR e codice da incassare") { LabRequestPayView() }
            LabDivider()
            LabLink(icon: "person.2.fill", title: "Dividi il conto", subtitle: "Quote, mancia e pagamento della tua parte") { LabSplitBillView() }
            LabDivider()
            LabLink(icon: "calendar.badge.clock", title: "Pagamento a rate", subtitle: "Piano rateale con scadenze") { LabInstallmentsView() }
            LabDivider()
            LabLink(icon: "giftcard.fill", title: "Carte regalo", subtitle: "Genera, riscatta e spendi") { LabGiftCardView() }
            LabDivider()
            LabLink(icon: "hand.raised.fill", title: "Pagamento protetto", subtitle: "Deposito escrow con rilascio") { LabEscrowView() }
            LabDivider()
            LabLink(icon: "wave.3.right", title: "Tap to Pay", subtitle: "Pagamento di prossimità animato") { LabTapToPayView() }
            LabDivider()
            LabLink(icon: "globe.europe.africa.fill", title: "Pagamento internazionale", subtitle: "Cambio, commissioni e invio") { LabInternationalPayView() }
            LabDivider()
            LabLink(icon: "repeat.circle.fill", title: "Gestione abbonamenti", subtitle: "Rileva e cancella i rinnovi") { LabSubscriptionsView() }
            LabDivider()
            LabLink(icon: "exclamationmark.bubble.fill", title: "Contestazioni e rimborsi", subtitle: "Apri una disputa su un pagamento") { LabDisputeView() }
            LabDivider()
            LabLink(icon: "arrow.uturn.backward.circle.fill", title: "Cashback", subtitle: "Accumula e riscatta il ritorno") { LabCashbackView() }
        }
    }
}

// MARK: 1 · Richiesta di pagamento

struct LabRequestPayView: View {
    @EnvironmentObject private var store: AppStore
    @State private var amount: Double = 25
    @State private var note = ""
    @State private var currencyCode = "USD"
    @State private var code = ""
    @State private var generatedAmount: Double = 0
    @State private var generatedCurrency = "USD"
    @State private var items: [String] = Lab.list("payRequests")

    private let currencies = ["USD", "EUR", "GBP", "CHF"]

    var body: some View {
        LabScreen(title: "Richiesta di pagamento", subtitle: "Genera un QR e un codice che chiunque può pagare. Tutto resta su questo iPhone.") {
            LabBox(title: "Nuova richiesta", icon: "doc.text.fill") {
                LabNumberField(title: "Importo", value: $amount)
                HStack(spacing: 8) {
                    ForEach(currencies, id: \.self) { currency in
                        Button {
                            currencyCode = currency
                        } label: {
                            Text(currency)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(currencyCode == currency ? Color.white : Palette.textSecondary)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 7)
                                .background(currencyCode == currency ? Palette.accent : Palette.cardAlt, in: Capsule())
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }
                LabField(title: "Causale", text: $note, placeholder: "Cena, affitto, regalo…")
                LabButton(title: "Genera richiesta", icon: "qrcode", enabled: amount > 0) {
                    code = "ABT-" + LabGen.groupedCode(8)
                    generatedAmount = amount
                    generatedCurrency = currencyCode
                    let entry = code + "|" + String(format: "%.2f", amount) + "|" + (note.isEmpty ? "Senza causale" : note) + "|" + currencyCode + "|" + LabDate.stamp() + "|In attesa"
                    items.insert(entry, at: 0)
                    Lab.setList(items, "payRequests")
                }
            }

            if !code.isEmpty {
                LabBox(title: "Da mostrare", icon: "qrcode.viewfinder") {
                    HStack {
                        Spacer()
                        Group {
                            if let image = LabQR.image("abt:pay?code=" + code + "&amount=" + String(format: "%.2f", generatedAmount)) {
                                Image(uiImage: image)
                                    .interpolation(.none)
                                    .resizable()
                                    .frame(width: 158, height: 158)
                                    .padding(10)
                                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            } else {
                                Image(systemName: "qrcode")
                                    .font(.system(size: 90))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        Spacer()
                    }
                    Text(code)
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundStyle(Palette.text)
                        .frame(maxWidth: .infinity)
                    Text(Fmt.currency(generatedAmount, code: generatedCurrency, decimals: 2))
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.accentBright)
                        .frame(maxWidth: .infinity)
                    HStack(spacing: 8) {
                        LabSmallButton(title: "Copia codice", icon: "doc.on.doc") {
                            LabClipboard.copy(code)
                        }
                        LabShareRow(text: "Richiesta ABT " + code + " · " + Fmt.currency(generatedAmount, code: generatedCurrency, decimals: 2) + (note.isEmpty ? "" : " · " + note))
                        Spacer()
                    }
                }
            }

            LabBox(title: "Richieste · \(items.count)", icon: "tray.full.fill") {
                if items.isEmpty {
                    LabEmpty(text: "Nessuna richiesta creata.")
                }
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    let pending = parts.count > 5 && parts[5] == "In attesa"
                    LabRow(
                        title: parts.count > 1 ? Fmt.currency(Double(parts[1]) ?? 0, code: parts.count > 3 ? parts[3] : "USD", decimals: 2) : pair.element,
                        subtitle: (parts.count > 2 ? parts[2] : "") + " · " + (parts.count > 4 ? parts[4] : ""),
                        trailing: parts.count > 5 ? parts[5] : "",
                        tint: pending ? Palette.text : Palette.positive
                    )
                    if pending {
                        HStack(spacing: 8) {
                            LabSmallButton(title: "Segna incassata", icon: "checkmark", tint: Palette.positive) {
                                var updated = items
                                updated[pair.offset] = pair.element.replacingOccurrences(of: "|In attesa", with: "|Incassata")
                                items = updated
                                Lab.setList(updated, "payRequests")
                                store.addCash(Double(parts[1]) ?? 0, note: "Incasso richiesta " + (parts.count > 0 ? parts[0] : ""))
                                Haptics.success()
                            }
                            LabSmallButton(title: "Elimina", icon: "trash", tint: Palette.negative) {
                                var updated = items
                                updated.remove(at: pair.offset)
                                items = updated
                                Lab.setList(updated, "payRequests")
                            }
                            Spacer()
                        }
                        .padding(.bottom, 6)
                    }
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 2 · Dividi il conto

struct LabSplitBillView: View {
    @EnvironmentObject private var store: AppStore
    @State private var total: Double = 96
    @State private var tip: Double = 10
    @State private var people = 4
    @State private var merchant = "Ristorante"
    @State private var history: [String] = Lab.list("splits")

    private var grandTotal: Double { total * (1 + tip / 100) }
    private var perPerson: Double { people > 0 ? grandTotal / Double(people) : 0 }

    var body: some View {
        LabScreen(title: "Dividi il conto", subtitle: "Calcola la quota di ognuno e registra la tua parte nel portafoglio.") {
            LabBox(title: "Conto", icon: "person.2.fill") {
                LabNumberField(title: "Totale", value: $total)
                LabField(title: "Esercente", text: $merchant, placeholder: "Ristorante")
                HStack {
                    Text("Mancia")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $tip, in: 0...25, step: 1)
                        .tint(Palette.accent)
                    Text("\(Int(tip))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 38)
                }
                HStack {
                    Text("Persone")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $people, in: 2...20) {
                        Text("\(people)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                }
            }

            LabBox(title: "Risultato", icon: "equal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Totale con mancia", value: Fmt.currency(grandTotal, code: "USD", decimals: 2))
                    LabStat(label: "A testa", value: Fmt.currency(perPerson, code: "USD", decimals: 2), tint: Palette.accentBright)
                }
                LabBar(ratio: 1)
                LabButton(title: "Paga la mia parte", icon: "creditcard.fill", enabled: perPerson > 0) {
                    store.recordPayment(
                        symbol: "ABT",
                        image: "",
                        amount: perPerson * store.displayRate,
                        currency: Fmt.code.uppercased(),
                        last4: store.activeCardLast4,
                        merchant: merchant.isEmpty ? "Conto diviso" : merchant,
                        category: PaymentCategory.food.rawValue,
                        debitUSD: perPerson
                    )
                    let entry = (merchant.isEmpty ? "Conto" : merchant) + " · " + Fmt.currency(perPerson, code: "USD", decimals: 2) + " a testa · " + LabDate.short(Date())
                    history.insert(entry, at: 0)
                    Lab.setList(Array(history.prefix(60)), "splits")
                    Haptics.success()
                }
            }

            LabBox(title: "Conti divisi", icon: "clock.arrow.circlepath") {
                if history.isEmpty { LabEmpty(text: "Nessun conto diviso ancora.") }
                ForEach(Array(history.enumerated()), id: \.offset) { pair in
                    LabRow(title: pair.element, icon: "checkmark.circle.fill", tint: Palette.positive)
                }
            }
        }
    }
}

// MARK: 3 · Pagamento a rate

struct LabInstallmentsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var total: Double = 600
    @State private var count = 6
    @State private var itemName = "Acquisto"
    @State private var paid = Int(Lab.number("installmentsPaid"))
    @State private var started = Lab.flag("installmentsStarted")

    private var installment: Double { count > 0 ? total / Double(count) : 0 }

    var body: some View {
        LabScreen(title: "Pagamento a rate", subtitle: "Pianifica un acquisto in rate mensili e paga la prossima quando vuoi.") {
            LabBox(title: "Piano", icon: "calendar.badge.clock") {
                LabNumberField(title: "Importo totale", value: $total)
                LabField(title: "Acquisto", text: $itemName, placeholder: "Telefono, divano…")
                HStack {
                    Text("Numero rate")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $count, in: 2...24) {
                        Text("\(count)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                }
                LabStatRow {
                    LabStat(label: "Rata", value: Fmt.currency(installment, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Pagate", value: "\(paid)/\(count)")
                }
                if started {
                    LabBar(ratio: Double(paid) / Double(max(count, 1)), tint: Palette.positive)
                    LabButton(title: paid >= count ? "Piano completato" : "Paga rata \(paid + 1)", icon: "creditcard.fill", enabled: paid < count) {
                        store.recordPayment(
                            symbol: "ABT",
                            image: "",
                            amount: installment * store.displayRate,
                            currency: Fmt.code.uppercased(),
                            last4: store.activeCardLast4,
                            merchant: (itemName.isEmpty ? "Rata" : itemName) + " · rata \(paid + 1)/\(count)",
                            category: PaymentCategory.shopping.rawValue,
                            debitUSD: installment
                        )
                        paid += 1
                        Lab.setNumber(Double(paid), "installmentsPaid")
                        Haptics.success()
                    }
                    LabSmallButton(title: "Nuovo piano", icon: "arrow.counterclockwise", tint: Palette.textSecondary) {
                        paid = 0
                        started = false
                        Lab.setNumber(0, "installmentsPaid")
                        Lab.setFlag(false, "installmentsStarted")
                    }
                } else {
                    LabButton(title: "Attiva il piano", icon: "checkmark.circle.fill", enabled: total > 0) {
                        paid = 0
                        started = true
                        Lab.setNumber(0, "installmentsPaid")
                        Lab.setFlag(true, "installmentsStarted")
                    }
                }
            }

            if started {
                LabBox(title: "Scadenze", icon: "list.bullet.rectangle") {
                    ForEach(0..<count, id: \.self) { index in
                        let date = Calendar.current.date(byAdding: .month, value: index, to: Date()) ?? Date()
                        HStack {
                            Text("Rata \(index + 1)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(LabDate.long(date))
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                            Text(index < paid ? "Pagata" : "Da pagare")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(index < paid ? Palette.positive : Palette.textTertiary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background((index < paid ? Palette.positive : Palette.textTertiary).opacity(0.14), in: Capsule())
                        }
                        .padding(.vertical, 6)
                        if index < count - 1 { LabDivider() }
                    }
                }
            }
        }
        .onAppear {
            if paid > count { paid = count }
        }
    }
}

// MARK: 4 · Carte regalo

struct LabGiftCardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var amount: Double = 50
    @State private var cards: [String] = Lab.list("giftCards")
    @State private var selected = ""
    @State private var redeemCode = ""
    @State private var message: String?

    private func balance(_ entry: String) -> Double {
        let parts = entry.components(separatedBy: "|")
        return parts.count > 1 ? (Double(parts[1]) ?? 0) : 0
    }

    private var activeCode: String {
        return selected.isEmpty ? (cards.first?.components(separatedBy: "|").first ?? "") : selected
    }

    var body: some View {
        LabScreen(title: "Carte regalo", subtitle: "Crea carte regalo ABT, riscattale e usale come metodo di pagamento.") {
            LabBox(title: "Crea carta regalo", icon: "giftcard.fill") {
                LabNumberField(title: "Valore", value: $amount)
                LabButton(title: "Genera carta", icon: "plus.circle.fill", enabled: amount > 0) {
                    let entry = "ABT-" + LabGen.groupedCode(8) + "|" + String(format: "%.2f", amount)
                    cards.insert(entry, at: 0)
                    Lab.setList(cards, "giftCards")
                    message = "Carta regalo creata."
                }
            }

            LabBox(title: "Riscatta un codice", icon: "ticket.fill") {
                LabField(title: "Codice", text: $redeemCode, placeholder: "ABT-XXXX-XXXX")
                LabButton(title: "Riscatta", icon: "checkmark.seal.fill", enabled: redeemCode.count >= 4) {
                    let clean = redeemCode.uppercased().trimmingCharacters(in: .whitespaces)
                    if cards.contains(where: { $0.hasPrefix(clean + "|") }) {
                        message = "Questa carta è già nel portafoglio."
                    } else if clean.hasPrefix("ABT-") {
                        cards.insert(clean + "|25.00", at: 0)
                        Lab.setList(cards, "giftCards")
                        message = "Codice riscattato: 25,00 USD aggiunti."
                        redeemCode = ""
                    } else {
                        message = "Codice non valido. I codici iniziano con ABT-."
                    }
                }
            }

            LabBox(title: "Le tue carte · \(cards.count)", icon: "creditcard.and.123") {
                if cards.isEmpty { LabEmpty(text: "Nessuna carta regalo.") }
                ForEach(Array(cards.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(Palette.text)
                            Text("Saldo " + Fmt.currency(balance(pair.element), code: "USD", decimals: 2))
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        Spacer()
                        LabSmallButton(title: "Usa", icon: "cart.fill") {
                            selected = parts.count > 0 ? parts[0] : ""
                        }
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = cards
                            copy.remove(at: pair.offset)
                            cards = copy
                            Lab.setList(copy, "giftCards")
                        }
                    }
                    .padding(.vertical, 6)
                    if pair.offset < cards.count - 1 { LabDivider() }
                }
            }

            if !activeCode.isEmpty, let entry = cards.first(where: { $0.hasPrefix(activeCode + "|") }) {
                LabBox(title: "Paga con carta regalo", icon: "cart.fill") {
                    LabNumberField(title: "Importo da spendere", value: $amount)
                    LabNote(text: "Saldo disponibile: " + Fmt.currency(balance(entry), code: "USD", decimals: 2))
                    LabButton(title: "Spendi dalla carta", icon: "creditcard.fill", enabled: amount > 0 && amount <= balance(entry)) {
                        var copy = cards
                        if let index = copy.firstIndex(of: entry) {
                            copy[index] = activeCode + "|" + String(format: "%.2f", balance(entry) - amount)
                            cards = copy
                            Lab.setList(copy, "giftCards")
                        }
                        store.recordPayment(
                            symbol: "GIFT",
                            image: "",
                            amount: amount,
                            currency: "USD",
                            last4: "GIFT",
                            merchant: "Carta regalo ABT",
                            category: PaymentCategory.other.rawValue,
                            debitUSD: 0
                        )
                        message = "Pagamento eseguito con la carta regalo."
                        Haptics.success()
                    }
                }
            }

            if let message {
                InlineBanner(kind: .success, message: message)
            }
        }
    }
}

// MARK: 5 · Pagamento protetto (escrow)

struct LabEscrowView: View {
    @EnvironmentObject private var store: AppStore
    @State private var amount: Double = 200
    @State private var party = ""
    @State private var note = ""
    @State private var items: [String] = Lab.list("escrows")

    var body: some View {
        LabScreen(title: "Pagamento protetto", subtitle: "Blocca l'importo: verrà rilasciato solo quando confermi la consegna.") {
            LabBox(title: "Nuovo deposito", icon: "hand.raised.fill") {
                LabNumberField(title: "Importo bloccato", value: $amount)
                LabField(title: "Controparte", text: $party, placeholder: "Nome o indirizzo")
                LabField(title: "Oggetto", text: $note, placeholder: "Cosa stai comprando")
                LabButton(title: "Blocca importo", icon: "lock.fill", enabled: amount > 0 && !party.isEmpty) {
                    let entry = [
                        "ESC-" + LabGen.token(6),
                        String(format: "%.2f", amount),
                        party,
                        note.isEmpty ? "Accordo" : note,
                        "Bloccato",
                        LabDate.stamp()
                    ].joined(separator: "|")
                    items.insert(entry, at: 0)
                    Lab.setList(items, "escrows")
                    store.addCash(-amount, note: "Blocco escrow" + (party.isEmpty ? "" : " · " + party))
                    amount = 200
                    party = ""
                    note = ""
                }
            }

            LabBox(title: "Depositi · \(items.count)", icon: "shield.lefthalf.filled") {
                if items.isEmpty { LabEmpty(text: "Nessun deposito protetto.") }
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    let status = parts.count > 4 ? parts[4] : ""
                    LabRow(
                        title: (parts.count > 2 ? parts[2] : "") + " · " + (parts.count > 1 ? Fmt.currency(Double(parts[1]) ?? 0, code: "USD", decimals: 2) : ""),
                        subtitle: (parts.count > 3 ? parts[3] : "") + " · " + (parts.count > 0 ? parts[0] : ""),
                        trailing: status,
                        tint: status == "Rilasciato" ? Palette.positive : Palette.text
                    )
                    if status == "Bloccato" {
                        HStack(spacing: 8) {
                            LabSmallButton(title: "Rilascia", icon: "checkmark", tint: Palette.positive) {
                                store.recordPayment(
                                    symbol: "ABT",
                                    image: "",
                                    amount: (Double(parts[1]) ?? 0) * store.displayRate,
                                    currency: Fmt.code.uppercased(),
                                    last4: store.activeCardLast4,
                                    merchant: "Escrow a " + (parts.count > 2 ? parts[2] : ""),
                                    category: PaymentCategory.other.rawValue,
                                    debitUSD: Double(parts[1]) ?? 0
                                )
                                update(at: pair.offset, status: "Rilasciato")
                            }
                            LabSmallButton(title: "Rimborsa", icon: "arrow.uturn.backward", tint: Palette.negative) {
                                update(at: pair.offset, status: "Rimborsato")
                            }
                            Spacer()
                        }
                        .padding(.bottom, 6)
                    }
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }

            InlineBanner(kind: .info, message: "Il deposito è simulato in locale: nessun fondo viene inviato a terzi.")
        }
    }

    private func update(at index: Int, status: String) {
        var updated = items
        guard index < updated.count else { return }
        var parts = updated[index].components(separatedBy: "|")
        while parts.count < 6 { parts.append("") }
        parts[4] = status
        updated[index] = parts.joined(separator: "|")
        items = updated
        Lab.setList(updated, "escrows")
        let held = Double(parts[1]) ?? 0
        if status == "Rilasciato" {
            store.addCash(held, note: "Rilascio escrow")
        } else if status == "Rimborsato" {
            store.addCash(held, note: "Rimborso escrow")
        }
        Haptics.success()
    }
}

// MARK: 6 · Tap to Pay

struct LabTapToPayView: View {
    @EnvironmentObject private var store: AppStore
    @State private var amount: Double = 12
    @State private var merchant = "Caffè Centrale"
    @State private var category: MerchantCategory = .cafe
    @State private var phase = 0 // 0 pronto, 1 lettura, 2 fatto
    @State private var pulse = false
    @State private var showReceipt = false

    private var examples: Set<String> {
        Set(MerchantCategory.allCases.map { $0.example } + ["Caffè Centrale"])
    }

    var body: some View {
        LabScreen(title: "Tap to Pay", subtitle: "Pagamento di prossimità simulato: avvicina il telefono al lettore.") {
            ZStack {
                Circle()
                    .stroke(Palette.accent.opacity(0.45), lineWidth: 2)
                    .frame(width: 168, height: 168)
                    .scaleEffect(pulse ? 1.35 : 0.82)
                    .opacity(pulse ? 0.05 : 0.7)
                Circle()
                    .fill(Palette.accent.opacity(0.10))
                    .frame(width: 168, height: 168)
                VStack(spacing: 8) {
                    Image(systemName: phase == 2 ? "checkmark.circle.fill" : "wave.3.right.circle.fill")
                        .font(.system(size: 46, weight: .light))
                        .foregroundStyle(phase == 2 ? Palette.positive : Palette.accentBright)
                    Text(phase == 2 ? "Pagato" : (phase == 1 ? "Lettura…" : "Pronto"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text(Fmt.maskBalances ? "••••" : Fmt.currency(amount, code: Fmt.code))
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.text)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .onAppear {
                withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                    pulse = true
                }
            }

            LabBox(title: L10n.t("Esercente"), icon: "storefront.fill") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MerchantCategory.allCases) { item in
                            Button {
                                select(item)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: item.icon)
                                        .font(.system(size: 10, weight: .semibold))
                                    Text(item.label)
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(category == item ? Color.white : Palette.textSecondary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    category == item ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.cardAlt.opacity(0.7)),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }
                    .padding(.vertical, 1)
                }

                LabField(title: L10n.t("Nome esercente"), text: $merchant, placeholder: category.example)

                HStack(spacing: 6) {
                    Image(systemName: category.icon)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                    Text(L10n.t("Categoria esercente") + ": " + category.label)
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
            }

            LabBox(title: L10n.t("Importo"), icon: "creditcard.fill") {
                LabNumberField(title: L10n.t("Importo"), value: $amount)
                LabButton(title: phase == 2 ? L10n.t("Nuovo pagamento") : L10n.t("Avvicina e paga"), icon: phase == 2 ? "arrow.clockwise" : "wave.3.right", enabled: amount > 0) {
                    if phase == 2 {
                        phase = 0
                        amount = 12
                    } else {
                        run()
                    }
                }
                if phase == 2 {
                    LabButton(title: L10n.t("Anteprima ricevuta"), icon: "doc.text.magnifyingglass", tint: Palette.positive) {
                        showReceipt = true
                    }
                }
            }

            LabBox(title: "Suggerimenti", icon: "lightbulb.fill") {
                LabNote(text: "Funziona senza NFC e senza carta fisica: il pagamento viene registrato nello storico e scala la liquidità, come un acquisto reale.")
            }
        }
        .sheet(isPresented: $showReceipt) {
            ReceiptDocumentView(receipt: receipt)
        }
    }

    private func select(_ item: MerchantCategory) {
        category = item
        let trimmed = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || examples.contains(trimmed) {
            merchant = item.example
        }
        Haptics.tap()
    }

    private var receipt: ReceiptData {
        let name = merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? category.example : merchant
        return ReceiptData(
            merchant: name,
            category: category.label,
            items: [ReceiptItem(name: category.label, quantity: 1, unitPrice: amount)],
            total: amount,
            taxRate: 22,
            currency: Fmt.code.uppercased(),
            cardBrand: "ABT Pay · " + category.label,
            last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
            holder: store.activeCardHolder.isEmpty ? store.profile.username : store.activeCardHolder,
            note: L10n.t("Tap to Pay")
        )
    }

    private func run() {
        phase = 1
        Haptics.tap()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            store.recordPayment(
                symbol: "ABT",
                image: "",
                amount: amount,
                currency: Fmt.code.uppercased(),
                last4: store.activeCardLast4,
                merchant: merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? category.example : merchant,
                category: category.spending.rawValue,
                debitUSD: store.toUSD(amount)
            )
            phase = 2
            Haptics.paymentConfirmed()
        }
    }
}

// MARK: 7 · Pagamento internazionale

struct LabInternationalPayView: View {
    @EnvironmentObject private var store: AppStore
    @State private var amount: Double = 100
    @State private var from = "USD"
    @State private var to = "EUR"
    @State private var feePercent: Double = 0.8
    @State private var recipient = ""
    @State private var result: String?

    private let currencies = ["USD", "EUR", "GBP", "CHF", "JPY", "CAD"]

    private func rate(_ code: String) -> Double {
        if code == "USD" { return 1 }
        let value = store.fxRates[code.uppercased()] ?? 1
        return value > 0 ? value : 1
    }

    private var usdValue: Double { amount / rate(from) }
    private var fee: Double { usdValue * feePercent / 100 }
    private var received: Double { (usdValue - fee) * rate(to) }

    var body: some View {
        LabScreen(title: "Pagamento internazionale", subtitle: "Invia denaro in un'altra valuta con commissione e cambio trasparenti.") {
            LabBox(title: "Bonifico", icon: "globe.europe.africa.fill") {
                LabNumberField(title: "Importo da inviare", value: $amount)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Da")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Picker("Da", selection: $from) {
                            ForEach(currencies, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .tint(Palette.accentBright)
                    }
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("A")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Picker("A", selection: $to) {
                            ForEach(currencies, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .tint(Palette.accentBright)
                    }
                    Spacer()
                }
                LabField(title: "Destinatario", text: $recipient, placeholder: "Nome o IBAN")
                HStack {
                    Text("Commissione")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $feePercent, in: 0...3, step: 0.1)
                        .tint(Palette.accent)
                    Text(String(format: "%.1f%%", feePercent))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 44)
                }
            }

            LabBox(title: "Riepilogo", icon: "doc.text.magnifyingglass") {
                LabStatRow {
                    LabStat(label: "Invii", value: Fmt.currency(amount, code: from, decimals: 2))
                    LabStat(label: "Commissione", value: Fmt.currency(fee * rate(from), code: from, decimals: 2), tint: Palette.negative)
                    LabStat(label: "Arriva", value: Fmt.currency(received, code: to, decimals: 2), tint: Palette.positive)
                }
                LabButton(title: "Invia pagamento", icon: "paperplane.fill", enabled: amount > 0 && received > 0) {
                    store.recordPayment(
                        symbol: "ABT",
                        image: "",
                        amount: amount,
                        currency: from,
                        last4: store.activeCardLast4,
                        merchant: "Bonifico " + (recipient.isEmpty ? to : recipient),
                        category: PaymentCategory.other.rawValue,
                        debitUSD: usdValue
                    )
                    result = "Inviati " + Fmt.currency(amount, code: from, decimals: 2) + " → " + Fmt.currency(received, code: to, decimals: 2) + " a " + (recipient.isEmpty ? "destinatario" : recipient) + "."
                    Haptics.success()
                }
            }

            if let result {
                InlineBanner(kind: .success, message: result)
            }
        }
    }
}

// MARK: 8 · Abbonamenti

struct LabSubscriptionsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var name = ""
    @State private var amount: Double = 9.99
    @State private var manual: [String] = Lab.list("subsManual")
    @State private var cancelled: [String] = Lab.list("subsCancelled")

    private var detected: [RecurringSpend] {
        return store.detectedRecurringSpends.filter { !cancelled.contains($0.merchant.lowercased()) }
    }

    private var manualTotal: Double {
        return manual.reduce(0) { sum, entry in
            let parts = entry.components(separatedBy: "|")
            return sum + (parts.count > 1 ? (Double(parts[1]) ?? 0) : 0)
        }
    }

    private var monthlyTotal: Double {
        return detected.reduce(0) { $0 + $1.amountUSD } + manualTotal
    }

    var body: some View {
        LabScreen(title: "Abbonamenti", subtitle: "Rileva i rinnovi dallo storico pagamenti e gestisci quelli manuali.") {
            LabBox(title: "Costo mensile", icon: "repeat.circle.fill") {
                LabStatRow {
                    LabStat(label: "Al mese", value: Fmt.currency(monthlyTotal, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "All'anno", value: Fmt.currency(monthlyTotal * 12, code: "USD", decimals: 2))
                    LabStat(label: "Attivi", value: "\(detected.count + manual.count)")
                }
            }

            LabBox(title: "Rilevati dallo storico", icon: "sparkle.magnifyingglass") {
                if detected.isEmpty {
                    LabEmpty(text: "Servono almeno due pagamenti allo stesso esercente.")
                }
                ForEach(Array(detected.enumerated()), id: \.offset) { pair in
                    LabRow(
                        title: pair.element.merchant,
                        subtitle: "Ogni \(pair.element.cadenceDays) giorni · \(pair.element.count) addebiti",
                        trailing: Fmt.currency(pair.element.amountUSD, code: "USD", decimals: 2)
                    )
                    LabSmallButton(title: "Cancella abbonamento", icon: "xmark", tint: Palette.negative) {
                        cancelled.append(pair.element.merchant.lowercased())
                        Lab.setList(cancelled, "subsCancelled")
                    }
                    .padding(.bottom, 6)
                    if pair.offset < detected.count - 1 { LabDivider() }
                }
            }

            LabBox(title: "Aggiungi manuale", icon: "plus.circle.fill") {
                LabField(title: "Servizio", text: $name, placeholder: "Musica, palestra…")
                LabNumberField(title: "Costo mensile", value: $amount)
                LabButton(title: "Aggiungi", icon: "plus", enabled: !name.isEmpty && amount > 0) {
                    manual.insert(name + "|" + String(format: "%.2f", amount), at: 0)
                    Lab.setList(manual, "subsManual")
                    name = ""
                }
                if !manual.isEmpty {
                    LabDivider()
                    ForEach(Array(manual.enumerated()), id: \.offset) { pair in
                        let parts = pair.element.components(separatedBy: "|")
                        HStack {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(parts.count > 1 ? Fmt.currency(Double(parts[1]) ?? 0, code: "USD", decimals: 2) : "")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                            Button {
                                var copy = manual
                                copy.remove(at: pair.offset)
                                manual = copy
                                Lab.setList(copy, "subsManual")
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.negative)
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
    }
}

// MARK: 9 · Contestazioni

struct LabDisputeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var disputes: [String] = Lab.list("disputes")
    @State private var reason = "Non ho ricevuto il servizio"

    private var payments: [PaymentRecord] {
        return Array(store.payments.filter { $0.refunded != true }.prefix(12))
    }

    var body: some View {
        LabScreen(title: "Contestazioni", subtitle: "Apri una disputa su un pagamento e richiedi il rimborso.") {
            LabBox(title: "Motivo", icon: "text.bubble.fill") {
                Picker("Motivo", selection: $reason) {
                    Text("Non ho ricevuto il servizio").tag("Non ho ricevuto il servizio")
                    Text("Importo errato").tag("Importo errato")
                    Text("Addebito duplicato").tag("Addebito duplicato")
                    Text("Non riconosco il pagamento").tag("Non riconosco il pagamento")
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            LabBox(title: "Pagamenti recenti", icon: "creditcard.fill") {
                if payments.isEmpty { LabEmpty(text: "Nessun pagamento da contestare.") }
                ForEach(payments) { payment in
                    VStack(alignment: .leading, spacing: 6) {
                        LabRow(
                            title: payment.merchant ?? payment.symbol,
                            subtitle: LabDate.long(payment.date) + " · " + payment.last4,
                            trailing: payment.formatted
                        )
                        HStack(spacing: 8) {
                            LabSmallButton(title: "Contesta", icon: "exclamationmark.bubble") {
                                let entry = [payment.merchant ?? payment.symbol, payment.amount.formatted(), LabDate.stamp(), reason, "In esame"].joined(separator: "|")
                                disputes.insert(entry, at: 0)
                                Lab.setList(disputes, "disputes")
                                Haptics.warning()
                            }
                            if payment.refunded != true {
                                LabSmallButton(title: "Rimborsa", icon: "arrow.uturn.backward", tint: Palette.positive) {
                                    store.refundPayment(payment.id)
                                    Haptics.success()
                                }
                            }
                            Spacer()
                        }
                        .padding(.bottom, 4)
                    }
                }
            }

            LabBox(title: "Dispute · \(disputes.count)", icon: "list.bullet.clipboard") {
                if disputes.isEmpty { LabEmpty(text: "Nessuna contestazione aperta.") }
                ForEach(Array(disputes.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text((parts.count > 3 ? parts[3] : "") + " · " + (parts.count > 2 ? parts[2] : ""))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(parts.count > 4 ? parts[4] : "")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(parts.count > 4 && parts[4] == "Risolto" ? Palette.positive : Color(hex: 0xFFB020))
                    }
                    .padding(.vertical, 6)
                    if parts.count > 4 && parts[4] != "Risolto" {
                        LabSmallButton(title: "Segna risolta", icon: "checkmark", tint: Palette.positive) {
                            var copy = disputes
                            var fields = copy[pair.offset].components(separatedBy: "|")
                            while fields.count < 5 { fields.append("") }
                            fields[4] = "Risolto"
                            copy[pair.offset] = fields.joined(separator: "|")
                            disputes = copy
                            Lab.setList(copy, "disputes")
                        }
                        .padding(.bottom, 6)
                    }
                    if pair.offset < disputes.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 10 · Cashback

struct LabCashbackView: View {
    @EnvironmentObject private var store: AppStore
    @State private var rate: Double = Lab.number("cashbackRate") == 0 ? 2 : Lab.number("cashbackRate")
    @State private var redeemed: Double = Lab.number("cashbackRedeemed")
    @State private var message: String?

    private var eligibleUSD: Double {
        return store.payments.filter { $0.refunded != true }.reduce(0) { sum, payment in
            return sum + (payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency))
        }
    }

    private var totalCashback: Double { eligibleUSD * rate / 100 }
    private var available: Double { max(0, totalCashback - redeemed) }

    var body: some View {
        LabScreen(title: "Cashback", subtitle: "Un ritorno su ogni pagamento, calcolato dallo storico reale del portafoglio.") {
            LabBox(title: "Programma", icon: "arrow.uturn.backward.circle.fill") {
                HStack {
                    Text("Percentuale")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(value: $rate, in: 0.5...5, step: 0.5)
                        .tint(Palette.accent)
                        .onChange(of: rate) { _, value in
                            Lab.setNumber(value, "cashbackRate")
                        }
                    Text(String(format: "%.1f%%", rate))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 44)
                }
                LabStatRow {
                    LabStat(label: "Speso idoneo", value: Fmt.currency(eligibleUSD, code: "USD", decimals: 2))
                    LabStat(label: "Maturato", value: Fmt.currency(totalCashback, code: "USD", decimals: 2))
                    LabStat(label: "Disponibile", value: Fmt.currency(available, code: "USD", decimals: 2), tint: Palette.positive)
                }
                LabBar(ratio: totalCashback > 0 ? available / totalCashback : 0, tint: Palette.positive)
                LabButton(title: "Riscatta nel saldo", icon: "banknote.fill", enabled: available >= 0.01) {
                    store.addCash(available, note: "Cashback ABT")
                    redeemed += available
                    Lab.setNumber(redeemed, "cashbackRedeemed")
                    message = "Riscattati " + Fmt.fiat(available) + " nella liquidità."
                    Haptics.success()
                }
            }

            LabBox(title: "Ultimi pagamenti", icon: "list.bullet") {
                if store.payments.isEmpty { LabEmpty(text: "Nessun pagamento: il cashback parte dal primo acquisto.") }
                ForEach(Array(store.payments.prefix(6))) { payment in
                    let usd = payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
                    LabRow(
                        title: payment.merchant ?? payment.symbol,
                        subtitle: LabDate.short(payment.date),
                        trailing: "+" + Fmt.currency(usd * rate / 100, code: "USD", decimals: 2),
                        tint: Palette.text
                    )
                }
            }

            if let message {
                InlineBanner(kind: .success, message: message)
            }
            InlineBanner(kind: .info, message: "Il cashback è una simulazione locale: il credito viene aggiunto alla liquidità dell'app.")
        }
    }
}
