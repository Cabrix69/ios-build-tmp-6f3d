import SwiftUI
import UIKit

// MARK: - Batch 2 · Console owner (10 funzioni)

struct LabBatch2Section: View {
    var body: some View {
        LabGroup(title: "2 · Strumenti esclusivi owner") {
            LabLink(icon: "crown.fill", title: "Console owner", subtitle: "Tutto il controllo in una schermata") { LabOwnerConsoleView() }
            LabDivider()
            LabLink(icon: "megaphone.fill", title: "Broadcast locale", subtitle: "Messaggi per gli utenti dell'app") { LabBroadcastView() }
            LabDivider()
            LabLink(icon: "rosette", title: "Badge studio", subtitle: "Tag, colore e firma owner") { LabBadgeStudioView() }
            LabDivider()
            LabLink(icon: "gift.fill", title: "Gift drop", subtitle: "Genera codici regalo in blocco") { LabGiftDropView() }
            LabDivider()
            LabLink(icon: "chart.bar.xaxis", title: "Owner insights", subtitle: "Volumi, categorie e esercenti") { LabOwnerInsightsView() }
            LabDivider()
            LabLink(icon: "person.badge.key.fill", title: "Accessi anticipati", subtitle: "Whitelist e inviti") { LabAccessListView() }
            LabDivider()
            LabLink(icon: "eye.slash.fill", title: "Modalità fantasma", subtitle: "Nasconde identità e saldi") { LabGhostModeView() }
            LabDivider()
            LabLink(icon: "stethoscope", title: "Diagnostica", subtitle: "Integrità dati e spazio usato") { LabDiagnosticsView() }
            LabDivider()
            LabLink(icon: "switch.2", title: "Feature flag", subtitle: "Accendi e spegni i comportamenti") { LabFeatureFlagsView() }
            LabDivider()
            LabLink(icon: "seal.fill", title: "Sigillo owner", subtitle: "Certificato condivisibile") { LabOwnerSealView() }
        }
    }
}

// MARK: 11 · Console owner

struct LabOwnerConsoleView: View {
    @EnvironmentObject private var store: AppStore
    @State private var ghost = Lab.flag("ghostMode")

    private var volumeUSD: Double {
        return store.payments.filter { $0.refunded != true }.reduce(0) { sum, payment in
            return sum + (payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency))
        }
    }

    var body: some View {
        LabScreen(title: "Console owner", subtitle: "Una vista unica su portafoglio, pagamenti e strumenti riservati.") {
            LabBox(title: "Identità", icon: "crown.fill") {
                LabRow(
                    title: store.profile.username.isEmpty ? "Owner ABT" : store.profile.username,
                    subtitle: store.profile.isOwner ? "Account verificato · " + store.profile.email : "Account non owner",
                    trailing: store.displayOwnerTag ?? "—",
                    icon: "person.crop.circle.fill"
                )
                if store.profile.isOwner {
                    LabTag(text: "ACCESSO COMPLETO", color: Color(hex: 0xFFB020))
                } else {
                    LabNote(text: "Le funzioni owner restano visibili ma in sola lettura: l'app riconosce l'account dal profilo.")
                }
            }

            LabBox(title: "Numeri", icon: "chart.bar.fill") {
                LabStatRow {
                    LabStat(label: "Patrimonio", value: Fmt.fiat(store.totalValue))
                    LabStat(label: "Liquidità", value: Fmt.fiat(store.cashBalance))
                }
                LabDivider()
                LabStatRow {
                    LabStat(label: "Pagamenti", value: "\(store.payments.count)")
                    LabStat(label: "Volume", value: Fmt.currency(volumeUSD, code: "USD", decimals: 2))
                    LabStat(label: "Posizioni", value: "\(store.positions.count)")
                }
            }

            LabBox(title: "Azioni rapide", icon: "bolt.fill") {
                Toggle(isOn: Binding(
                    get: { ghost },
                    set: { value in
                        ghost = value
                        Lab.setFlag(value, "ghostMode")
                        store.setScreenshotNotice(!value)
                    }
                )) {
                    Text("Modalità fantasma")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabNote(text: "Con la modalità fantasma attiva l'avviso screenshot è disattivato e i saldi restano nascosti finché non li riattivi.")
            }

            LabBox(title: "Salute dell'app", icon: "heart.text.square.fill") {
                LabRow(title: "Chiavi locali", subtitle: "Stato salvato dalle funzioni Lab", trailing: "\(Lab.storedKeyCount)")
                LabDivider()
                LabRow(title: "Abbonamenti rilevati", trailing: "\(store.detectedRecurringSpends.count)")
                LabDivider()
                LabRow(title: "Conversazioni", trailing: "\(store.conversions.count)")
            }
        }
    }
}

// MARK: 12 · Broadcast

struct LabBroadcastView: View {
    @EnvironmentObject private var store: AppStore
    @State private var title = ""
    @State private var bodyText = ""
    @State private var items: [String] = Lab.list("broadcasts")

    var body: some View {
        LabScreen(title: "Broadcast locale", subtitle: "Scrivi un messaggio che compare nel centro annunci di questo iPhone.") {
            LabBox(title: "Nuovo messaggio", icon: "megaphone.fill") {
                LabField(title: "Titolo", text: $title, placeholder: "Novità in arrivo")
                LabField(title: "Testo", text: $bodyText, placeholder: "Scrivi il messaggio…")
                LabButton(title: "Pubblica", icon: "paperplane.fill", enabled: !title.isEmpty && !bodyText.isEmpty) {
                    let entry = title + "|" + bodyText + "|" + LabDate.stamp()
                    items.insert(entry, at: 0)
                    Lab.setList(items, "broadcasts")
                    if store.profile.isOwner {
                        let announcement = Announcement(
                            id: "local-" + LabGen.token(8),
                            title: title,
                            body: bodyText,
                            image_url: nil,
                            created_at: ISO8601DateFormatter().string(from: Date()),
                            expires_at: nil
                        )
                        if !store.announcements.contains(where: { $0.id == announcement.id }) {
                            store.announcements.insert(announcement, at: 0)
                        }
                    }
                    title = ""
                    bodyText = ""
                    Haptics.success()
                }
            }

            LabBox(title: "Pubblicati · \(items.count)", icon: "tray.full.fill") {
                if items.isEmpty { LabEmpty(text: "Nessun messaggio pubblicato.") }
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(parts.count > 2 ? parts[2] : "")
                                .font(.system(size: 9))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Text(parts.count > 1 ? parts[1] : "")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 8) {
                            LabSmallButton(title: "Copia", icon: "doc.on.doc") {
                                LabClipboard.copy(parts.count > 1 ? parts[1] : pair.element)
                            }
                            LabSmallButton(title: "Elimina", icon: "trash", tint: Palette.negative) {
                                var copy = items
                                copy.remove(at: pair.offset)
                                items = copy
                                Lab.setList(copy, "broadcasts")
                            }
                            Spacer()
                        }
                    }
                    .padding(.vertical, 8)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 13 · Badge studio

struct LabBadgeStudioView: View {
    @EnvironmentObject private var store: AppStore
    @State private var tag = Lab.text("badgeTag").isEmpty ? "OWNER" : Lab.text("badgeTag")
    @State private var colorIndex = Int(Lab.number("badgeColor"))
    @State private var glow = Lab.flag("badgeGlow")

    private let colors: [UInt32] = [0xFF3B30, 0xFFB020, 0x35D07F, 0x2E7BFF, 0xAF52DE, 0xFF2D95]

    private var selectedColor: Color {
        let index = max(0, min(colors.count - 1, colorIndex))
        return Color(hex: colors[index])
    }

    var body: some View {
        LabScreen(title: "Badge studio", subtitle: "Il tag owner appare accanto al nome nel profilo e nelle classifiche.") {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    AvatarView(image: store.avatar, initials: store.initials, size: 44)
                    Text(store.profile.username.isEmpty ? "Il tuo profilo" : store.profile.username)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text(tag.isEmpty ? "OWNER" : tag.uppercased())
                        .font(.system(size: 10, weight: .black))
                        .tracking(0.8)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(selectedColor, in: Capsule())
                        .shadow(color: glow ? selectedColor.opacity(0.9) : .clear, radius: 8)
                        .shadow(color: glow ? selectedColor.opacity(0.5) : .clear, radius: 16)
                    Spacer()
                }
                .padding(16)
                .abtCard()
            }

            LabBox(title: "Personalizza", icon: "rosette") {
                LabField(title: "Testo del badge", text: $tag, placeholder: "OWNER")
                Text("Colore")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 10) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { pair in
                        Button {
                            colorIndex = pair.offset
                            Lab.setNumber(Double(pair.offset), "badgeColor")
                        } label: {
                            Circle()
                                .fill(Color(hex: pair.element))
                                .frame(width: 30, height: 30)
                                .overlay(Circle().stroke(Color.white.opacity(colorIndex == pair.offset ? 0.9 : 0), lineWidth: 2))
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    Spacer()
                }
                Toggle(isOn: Binding(
                    get: { glow },
                    set: { value in
                        glow = value
                        Lab.setFlag(value, "badgeGlow")
                    }
                )) {
                    Text("Bagliore animato")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabButton(title: "Applica al profilo", icon: "checkmark.seal.fill", enabled: !tag.isEmpty) {
                    store.updateOwnerTag(tag)
                    store.setOwnerTagColor(colors[max(0, min(colors.count - 1, colorIndex))])
                    Lab.setText(tag, "badgeTag")
                    Haptics.success()
                }
                if !store.profile.isOwner {
                    LabNote(text: "Il badge viene mostrato solo quando l'account corrisponde all'email owner.")
                }
            }
        }
    }
}

// MARK: 14 · Gift drop

struct LabGiftDropView: View {
    @State private var value: Double = 10
    @State private var quantity = 5
    @State private var codes: [String] = Lab.list("giftDrop")

    var body: some View {
        LabScreen(title: "Gift drop", subtitle: "Genera un blocco di codici regalo da distribuire in un evento.") {
            LabBox(title: "Nuovo drop", icon: "gift.fill") {
                LabNumberField(title: "Valore per codice", value: $value)
                HStack {
                    Text("Quantità")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $quantity, in: 1...50) {
                        Text("\(quantity)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                }
                LabButton(title: "Genera codici", icon: "sparkles", enabled: value > 0) {
                    for _ in 0..<quantity {
                        codes.insert("ABT-" + LabGen.groupedCode(8) + " · " + Fmt.currency(value, code: "USD", decimals: 2), at: 0)
                    }
                    Lab.setList(Array(codes.prefix(400)), "giftDrop")
                    Haptics.success()
                }
            }

            LabBox(title: "Codici · \(codes.count)", icon: "ticket.fill") {
                if codes.isEmpty { LabEmpty(text: "Nessun codice generato.") }
                ForEach(Array(codes.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(pair.element)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        LabSmallButton(title: "Copia", icon: "doc.on.doc") {
                            LabClipboard.copy(pair.element.components(separatedBy: " · ").first ?? pair.element)
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < codes.count - 1 { LabDivider() }
                }
                if !codes.isEmpty {
                    LabSmallButton(title: "Cancella tutto", icon: "trash", tint: Palette.negative) {
                        codes = []
                        Lab.setList([], "giftDrop")
                    }
                    .padding(.top, 6)
                }
            }

            LabShareRow(text: codes.joined(separator: "\n"), label: "Condividi l'elenco")
        }
    }
}

// MARK: 15 · Owner insights

struct LabOwnerInsightsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var days = 30

    private var filtered: [PaymentRecord] {
        let limit = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return store.payments.filter { $0.date >= limit && $0.refunded != true }
    }

    private var totalUSD: Double {
        return filtered.reduce(0) { $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency)) }
    }

    private var byCategory: [(String, Double)] {
        var map: [String: Double] = [:]
        for payment in filtered {
            let key = PaymentCategory.from(payment.category).label
            map[key, default: 0] += payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
        }
        return map.sorted { $0.value > $1.value }
    }

    private var byMerchant: [(String, Double)] {
        var map: [String: Double] = [:]
        for payment in filtered {
            let key = (payment.merchant ?? payment.symbol).trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty else { continue }
            map[key, default: 0] += payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
        }
        return Array(map.sorted { $0.value > $1.value }.prefix(6))
    }

    var body: some View {
        LabScreen(title: "Owner insights", subtitle: "Analisi dei pagamenti locali, senza inviare nulla all'esterno.") {
            LabBox(title: "Periodo", icon: "calendar") {
                Picker("Periodo", selection: $days) {
                    Text("7 giorni").tag(7)
                    Text("30 giorni").tag(30)
                    Text("90 giorni").tag(90)
                }
                .pickerStyle(.segmented)
            }

            LabBox(title: "Totale", icon: "chart.bar.xaxis") {
                LabStatRow {
                    LabStat(label: "Volume", value: Fmt.currency(totalUSD, code: "USD", decimals: 2), tint: Palette.accentBright)
                    LabStat(label: "Pagamenti", value: "\(filtered.count)")
                    LabStat(label: "Media", value: Fmt.currency(filtered.isEmpty ? 0 : totalUSD / Double(filtered.count), code: "USD", decimals: 2))
                }
            }

            LabBox(title: "Categorie", icon: "square.grid.2x2.fill") {
                if byCategory.isEmpty { LabEmpty(text: "Nessun pagamento nel periodo.") }
                ForEach(Array(byCategory.enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(pair.element.0)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(Fmt.currency(pair.element.1, code: "USD", decimals: 2))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        LabBar(ratio: totalUSD > 0 ? pair.element.1 / totalUSD : 0, tint: Palette.accentBright, height: 5)
                    }
                    .padding(.vertical, 5)
                }
            }

            LabBox(title: "Top esercenti", icon: "storefront.fill") {
                if byMerchant.isEmpty { LabEmpty(text: "Nessun esercente riconosciuto.") }
                ForEach(Array(byMerchant.enumerated()), id: \.offset) { pair in
                    LabRow(title: pair.element.0, trailing: Fmt.currency(pair.element.1, code: "USD", decimals: 2), icon: "building.2.fill")
                }
            }
        }
    }
}

// MARK: 16 · Accessi anticipati

struct LabAccessListView: View {
    @State private var email = ""
    @State private var allowed: [String] = Lab.list("accessList")
    @State private var earlyAccess = Lab.flag("earlyAccess")

    var body: some View {
        LabScreen(title: "Accessi anticipati", subtitle: "Gestisci chi può provare le funzioni in anteprima su questo dispositivo.") {
            LabBox(title: "Programma", icon: "person.badge.key.fill") {
                Toggle(isOn: Binding(
                    get: { earlyAccess },
                    set: { value in
                        earlyAccess = value
                        Lab.setFlag(value, "earlyAccess")
                    }
                )) {
                    Text("Anteprima attiva")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabNote(text: "Quando è attiva, le nuove funzioni del laboratorio compaiono subito nel hub con il badge ANTEPRIMA.")
            }

            LabBox(title: "Whitelist · \(allowed.count)", icon: "checkmark.shield.fill") {
                LabField(title: "Email", text: $email, placeholder: "nome@esempio.com", keyboard: .emailAddress)
                LabButton(title: "Aggiungi alla whitelist", icon: "person.badge.plus", enabled: email.contains("@")) {
                    let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    if !allowed.contains(clean) {
                        allowed.append(clean)
                        Lab.setList(allowed, "accessList")
                    }
                    email = ""
                }
                if allowed.isEmpty {
                    LabEmpty(text: "Nessun invito ancora.")
                } else {
                    ForEach(Array(allowed.enumerated()), id: \.offset) { pair in
                        HStack {
                            Text(pair.element)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            LabSmallButton(title: "Rimuovi", icon: "xmark", tint: Palette.negative) {
                                var copy = allowed
                                copy.remove(at: pair.offset)
                                allowed = copy
                                Lab.setList(copy, "accessList")
                            }
                        }
                        .padding(.vertical, 7)
                        if pair.offset < allowed.count - 1 { LabDivider() }
                    }
                }
            }

            LabShareRow(text: "Invito ABT Wallet — accesso anticipato\n" + allowed.joined(separator: "\n"), label: "Condividi inviti")
        }
    }
}

// MARK: 17 · Modalità fantasma

struct LabGhostModeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var ghost = Lab.flag("ghostMode")
    @State private var blurAvatar = Lab.flag("ghostAvatar")
    @State private var hideTag = Lab.flag("ghostTag")
    @State private var fakeBalance = Lab.text("ghostFake")

    var body: some View {
        LabScreen(title: "Modalità fantasma", subtitle: "Mostra un profilo neutro quando qualcuno guarda lo schermo.") {
            LabBox(title: "Interruttori", icon: "eye.slash.fill") {
                Toggle(isOn: Binding(
                    get: { ghost },
                    set: { value in
                        ghost = value
                        Lab.setFlag(value, "ghostMode")
                        store.toggleHidden()
                    }
                )) {
                    Text("Nascondi i saldi")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabDivider()
                Toggle(isOn: Binding(
                    get: { hideTag },
                    set: { value in
                        hideTag = value
                        Lab.setFlag(value, "ghostTag")
                    }
                )) {
                    Text("Nascondi badge owner")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabDivider()
                Toggle(isOn: Binding(
                    get: { blurAvatar },
                    set: { value in
                        blurAvatar = value
                        Lab.setFlag(value, "ghostAvatar")
                    }
                )) {
                    Text("Sfoca immagine profilo")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
            }

            LabBox(title: "Anteprima", icon: "person.crop.circle.badge.questionmark") {
                HStack(spacing: 10) {
                    AvatarView(image: blurAvatar ? nil : store.avatar, initials: blurAvatar ? "??" : store.initials, size: 44)
                        .blur(radius: blurAvatar ? 2.5 : 0)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ghost ? "Utente ABT" : store.profile.username)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text(ghost || store.hideBalances ? "••••••" : Fmt.fiat(store.totalValue))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    Spacer()
                    if !hideTag, let tag = store.displayOwnerTag {
                        LabTag(text: tag, color: Color(hex: store.ownerTagColorHex))
                    }
                }
            }

            LabBox(title: "Saldo esca", icon: "theatermasks.fill") {
                LabField(title: "Valore mostrato in modalità fantasma", text: $fakeBalance, placeholder: "1.000,00", keyboard: .decimalPad)
                LabButton(title: "Salva saldo esca", icon: "checkmark", enabled: !fakeBalance.isEmpty) {
                    Lab.setText(fakeBalance, "ghostFake")
                    Haptics.success()
                }
                LabNote(text: "Il saldo esca è solo una stringa di copertura: i dati veri non vengono modificati.")
            }
        }
    }
}

// MARK: 18 · Diagnostica

struct LabDiagnosticsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var baseline = Lab.text("integrityBaseline")
    @State private var report: [String] = []

    private var dataSize: String {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = directory.appendingPathComponent("abt-tracker.json")
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }

    private var currentSignature: String {
        return LabGen.hash(store.profile.email + "|" + String(store.positions.count) + "|" + String(store.payments.count) + "|" + String(store.cashEntries.count))
    }

    var body: some View {
        LabScreen(title: "Diagnostica", subtitle: "Controlli tecnici sul database locale del portafoglio.") {
            LabBox(title: "Stato", icon: "stethoscope") {
                LabRow(title: "Versione", subtitle: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—", trailing: "build " + (Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"))
                LabDivider()
                LabRow(title: "File dati", trailing: dataSize)
                LabDivider()
                LabRow(title: "Chiavi Lab", trailing: "\(Lab.storedKeyCount)")
                LabDivider()
                LabRow(title: "Posizioni / Pagamenti", trailing: "\(store.positions.count) / \(store.payments.count)")
                LabDivider()
                LabRow(title: "Liquidità", trailing: Fmt.fiat(store.cashBalance))
            }

            LabBox(title: "Integrità", icon: "checkmark.shield.fill") {
                Text(currentSignature)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 8) {
                    LabSmallButton(title: baseline.isEmpty ? "Salva firma" : (baseline == currentSignature ? "Firma valida" : "Firma cambiata"), icon: baseline == currentSignature ? "checkmark" : "exclamationmark.triangle", tint: baseline.isEmpty ? Palette.accent : (baseline == currentSignature ? Palette.positive : Color(hex: 0xFFB020))) {
                        baseline = currentSignature
                        Lab.setText(baseline, "integrityBaseline")
                        Haptics.success()
                    }
                    Spacer()
                }
                LabNote(text: "La firma è un hash dei dati principali: se cambia senza un'azione tua, qualcosa ha modificato il file.")
            }

            LabBox(title: "Controlli rapidi", icon: "wand.and.stars") {
                LabButton(title: "Esegui controlli", icon: "play.fill") {
                    report = runChecks()
                    Haptics.tap()
                }
                ForEach(Array(report.enumerated()), id: \.offset) { pair in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: pair.element.hasPrefix("OK") ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(pair.element.hasPrefix("OK") ? Palette.positive : Color(hex: 0xFFB020))
                        Text(pair.element)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .padding(.vertical, 3)
                }
            }

            if !report.isEmpty {
                LabShareRow(text: report.joined(separator: "\n"), label: "Condividi report")
            }
        }
    }

    private func runChecks() -> [String] {
        var lines: [String] = []
        lines.append(store.positions.allSatisfy { $0.amount >= 0 } ? "OK · Nessuna quantità negativa" : "Attenzione · Trovata una quantità negativa")
        lines.append(store.cashEntries.allSatisfy { $0.amount.isFinite } ? "OK · Liquidità coerente" : "Attenzione · Valore non finito nella liquidità")
        lines.append(store.payments.allSatisfy { $0.amount >= 0 } ? "OK · Pagamenti validi" : "Attenzione · Pagamento con importo negativo")
        lines.append(store.positions.allSatisfy { $0.costBasis >= 0 } ? "OK · Costi di carico validi" : "Attenzione · Costo di carico negativo")
        if store.positions.isEmpty { lines.append("OK · Portafoglio vuoto, nessun controllo aggiuntivo") }
        return lines
    }
}

// MARK: 19 · Feature flag

struct LabFeatureFlagsView: View {
    @State private var haptics = Haptics.enabled
    @State private var confirmPayments = !Lab.flag("skipConfirm")
    @State private var showTips = Lab.flag("showTips")
    @State private var compactNumbers = Lab.flag("compactNumbers")

    var body: some View {
        LabScreen(title: "Feature flag", subtitle: "Interruttori che cambiano il comportamento delle funzioni Lab.") {
            LabBox(title: "Interfaccia", icon: "switch.2") {
                Toggle(isOn: Binding(
                    get: { haptics },
                    set: { value in
                        haptics = value
                        Haptics.enabled = value
                    }
                )) {
                    Text("Feedback aptico")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabDivider()
                Toggle(isOn: Binding(
                    get: { confirmPayments },
                    set: { value in
                        confirmPayments = value
                        Lab.setFlag(!value, "skipConfirm")
                    }
                )) {
                    Text("Chiedi conferma prima di pagare")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabDivider()
                Toggle(isOn: Binding(
                    get: { showTips },
                    set: { value in
                        showTips = value
                        Lab.setFlag(value, "showTips")
                    }
                )) {
                    Text("Mostra suggerimenti nelle schermate")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabDivider()
                Toggle(isOn: Binding(
                    get: { compactNumbers },
                    set: { value in
                        compactNumbers = value
                        Lab.setFlag(value, "compactNumbers")
                    }
                )) {
                    Text("Numeri compatti ovunque")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
            }

            if showTips {
                InlineBanner(kind: .info, message: "Suggerimento: le funzioni Lab funzionano anche in modalità aereo, perché non usano la rete.")
            }

            LabBox(title: "Stato corrente", icon: "info.circle.fill") {
                LabRow(title: "Aptica", trailing: haptics ? "Attiva" : "Spenta")
                LabDivider()
                LabRow(title: "Conferme", trailing: confirmPayments ? "Sempre" : "Mai")
                LabDivider()
                LabRow(title: "Suggerimenti", trailing: showTips ? "Visibili" : "Nascosti")
            }
        }
    }
}

// MARK: 20 · Sigillo owner

struct LabOwnerSealView: View {
    @EnvironmentObject private var store: AppStore
    @State private var issuedAt = Lab.text("sealDate")

    private var sealText: String {
        let name = store.profile.username.isEmpty ? "ABT Owner" : store.profile.username
        let date = issuedAt.isEmpty ? LabDate.stamp() : issuedAt
        return "ABT WALLET · SIGILLO OWNER\nTitolare: " + name + "\nEmail: " + store.profile.email + "\nEmesso: " + date + "\nCodice: " + LabGen.shortHash(name + date) + "\nVerifica: " + LabGen.hash(name + store.profile.email).prefix(32).uppercased()
    }

    var body: some View {
        LabScreen(title: "Sigillo owner", subtitle: "Un certificato locale che prova l'identità owner del profilo.") {
            VStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Palette.accent.opacity(0.18))
                        .frame(height: 190)
                    VStack(spacing: 8) {
                        Image(systemName: "seal.fill")
                            .font(.system(size: 44, weight: .light))
                            .foregroundStyle(Color(hex: 0xFFD166))
                        Text("ABT OWNER")
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .tracking(3)
                            .foregroundStyle(Palette.text)
                        Text(store.profile.username.isEmpty ? "Profilo locale" : store.profile.username)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        Text(store.profile.isOwner ? "VERIFICATO" : "NON VERIFICATO")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1)
                            .foregroundStyle(store.profile.isOwner ? Palette.positive : Palette.negative)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
            }

            LabBox(title: "Dettagli", icon: "doc.text.fill") {
                Text(sealText)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 8) {
                    LabSmallButton(title: "Copia", icon: "doc.on.doc") {
                        LabClipboard.copy(sealText)
                    }
                    LabSmallButton(title: "Nuovo sigillo", icon: "arrow.clockwise") {
                        issuedAt = LabDate.stamp()
                        Lab.setText(issuedAt, "sealDate")
                    }
                    Spacer()
                }
            }

            LabShareRow(text: sealText, label: "Condividi il sigillo")
        }
    }
}
