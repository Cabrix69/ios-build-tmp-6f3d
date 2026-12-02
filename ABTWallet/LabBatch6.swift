import SwiftUI

// MARK: - Batch 6 · Social e community (10 funzioni)

struct LabBatch6Section: View {
    var body: some View {
        LabGroup(title: "6 · Social e community") {
            LabLink(icon: "person.text.rectangle.fill", title: "Profilo pubblico", subtitle: "Bio, città e visibilità") { LabPublicProfileView() }
            LabDivider()
            LabLink(icon: "person.2.badge.plus.fill", title: "Amici", subtitle: "Rubrica locale con note") { LabFriendsView() }
            LabDivider()
            LabLink(icon: "list.number", title: "Classifica", subtitle: "Tu e i tuoi amici per valore") { LabFriendLeaderboardView() }
            LabDivider()
            LabLink(icon: "flag.checkered", title: "Sfide di risparmio", subtitle: "Obiettivi condivisi e progresso") { LabChallengesView() }
            LabDivider()
            LabLink(icon: "gift.and.ribbon.fill", title: "Regala crypto", subtitle: "Codice riscatto con importo") { LabGiftCryptoView() }
            LabDivider()
            LabLink(icon: "bubble.left.and.bubble.right.fill", title: "Messaggi", subtitle: "Conversazioni salvate in locale") { LabMessagesView() }
            LabDivider()
            LabLink(icon: "bolt.horizontal.circle.fill", title: "Feed attività", subtitle: "Pagamenti e conversioni insieme") { LabActivityFeedView() }
            LabDivider()
            LabLink(icon: "megaphone.arrow.up", title: "Inviti e referral", subtitle: "Codice personale e premi") { LabReferralView() }
            LabDivider()
            LabLink(icon: "trophy.fill", title: "Obiettivi e badge", subtitle: "Dodici traguardi sbloccabili") { LabAchievementsView() }
            LabDivider()
            LabLink(icon: "calendar.badge.plus", title: "Eventi community", subtitle: "Partecipa con un tocco") { LabEventsView() }
        }
    }
}

// MARK: 51 · Profilo pubblico

struct LabPublicProfileView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var profileStyle = ProfileStyleStore.shared
    @State private var bio = Lab.text("publicBio")
    @State private var city = Lab.text("publicCity")
    @State private var link = Lab.text("publicLink")
    @State private var showValue = Lab.flag("publicShowValue")
    @State private var showBadge = Lab.flag("publicShowBadge")

    private var profileCard: String {
        var lines: [String] = []
        lines.append(store.profile.username.isEmpty ? "Utente ABT" : store.profile.username)
        if !city.isEmpty { lines.append(city) }
        if !bio.isEmpty { lines.append(bio) }
        if showValue { lines.append("Portafoglio: " + Fmt.fiat(store.totalValue)) }
        if !link.isEmpty { lines.append(link) }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Profilo pubblico", subtitle: "Una scheda condivisibile con quello che scegli di mostrare.") {
            VStack(spacing: 12) {
                CosmeticAvatar(image: store.avatar, initials: store.initials, size: 64, frame: profileStyle.frame)
                HStack(spacing: 6) {
                    StyledName(
                        text: store.profile.username.isEmpty ? "Utente ABT" : store.profile.username,
                        style: profileStyle.nameStyle,
                        size: 17
                    )
                    if profileStyle.title != .none {
                        ProfileTitleBadge(
                            title: profileStyle.title,
                            size: 7.5,
                            customText: profileStyle.customTitle,
                            customIcon: profileStyle.customIcon
                        )
                    }
                    if showBadge, let tag = store.displayOwnerTag {
                        LabTag(text: tag, color: Color(hex: store.ownerTagColorHex))
                    }
                }
                if !city.isEmpty {
                    Text(city)
                        .font(.pro(11, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                if !bio.isEmpty {
                    Text(bio)
                        .font(.pro(12, .regular))
                        .foregroundStyle(Palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                if showValue {
                    Text(Fmt.fiat(store.totalValue))
                        .font(.pro(22, .heavy))
                        .foregroundStyle(Palette.accentBright)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(18)
            .profileBackdropCard(profileStyle.backdrop)

            LabBox(title: "Dettagli", icon: "person.text.rectangle.fill") {
                LabField(title: "Bio", text: $bio, placeholder: "Due righe su di te")
                LabField(title: "Città", text: $city, placeholder: "Milano")
                LabField(title: "Link", text: $link, placeholder: "https://…", keyboard: .URL)
                Toggle(isOn: Binding(
                    get: { showValue },
                    set: { value in
                        showValue = value
                        Lab.setFlag(value, "publicShowValue")
                    }
                )) {
                    Text("Mostra il valore del portafoglio")
                        .font(.pro(12, .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                Toggle(isOn: Binding(
                    get: { showBadge },
                    set: { value in
                        showBadge = value
                        Lab.setFlag(value, "publicShowBadge")
                    }
                )) {
                    Text("Mostra il badge owner")
                        .font(.pro(12, .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabButton(title: "Salva profilo", icon: "checkmark") {
                    Lab.setText(bio, "publicBio")
                    Lab.setText(city, "publicCity")
                    Lab.setText(link, "publicLink")
                    Haptics.success()
                }
            }

            LabShareRow(text: profileCard, label: "Condividi scheda")
        }
    }
}

// MARK: 52 · Amici

struct LabFriendsView: View {
    @State private var name = ""
    @State private var note = ""
    @State private var friends: [String] = Lab.list("friends")

    var body: some View {
        LabScreen(title: "Amici", subtitle: "Rubrica locale: nessun contatto viene inviato a un server.") {
            LabBox(title: "Aggiungi amico", icon: "person.2.badge.plus.fill") {
                LabField(title: "Nome", text: $name, placeholder: "Nome o @nick")
                LabField(title: "Nota", text: $note, placeholder: "Come lo conosci")
                LabButton(title: "Aggiungi", icon: "plus", enabled: !name.isEmpty) {
                    let entry = name + "|" + note + "|" + LabDate.stamp()
                    if !friends.contains(where: { $0.hasPrefix(name + "|") }) {
                        friends.append(entry)
                        Lab.setList(friends, "friends")
                    }
                    name = ""
                    note = ""
                    Haptics.success()
                }
            }

            LabBox(title: "Amici · \(friends.count)", icon: "person.2.fill") {
                if friends.isEmpty { LabEmpty(text: "Nessun amico salvato.") }
                ForEach(Array(friends.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack(spacing: 10) {
                        ZStack {
                            Circle().fill(Palette.accentDim.opacity(0.6))
                            Text(String((parts.count > 0 ? parts[0] : "?").prefix(1)).uppercased())
                                .font(.pro(13, .bold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        .frame(width: 32, height: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.pro(13, .medium))
                                .foregroundStyle(Palette.text)
                            Text(parts.count > 1 && !parts[1].isEmpty ? parts[1] : "Nessuna nota")
                                .font(.pro(10, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                            var copy = friends
                            copy.remove(at: pair.offset)
                            friends = copy
                            Lab.setList(copy, "friends")
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < friends.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 53 · Classifica tra amici

struct LabFriendLeaderboardView: View {
    @EnvironmentObject private var store: AppStore

    private struct Entry: Identifiable {
        let id: String
        let name: String
        let value: Double
        let isMe: Bool
    }

    private var entries: [Entry] {
        var list: [Entry] = []
        let me = store.profile.username.isEmpty ? "Tu" : store.profile.username
        list.append(Entry(id: "me", name: me, value: store.totalValue, isMe: true))
        for item in Lab.list("friends") {
            let name = item.components(separatedBy: "|").first ?? item
            guard !name.isEmpty else { continue }
            let seed = LabGen.stableSeed(name.lowercased())
            let value = Double(seed % 900_000) / 10 + 250
            list.append(Entry(id: name, name: name, value: value, isMe: false))
        }
        return list.sorted { $0.value > $1.value }
    }

    var body: some View {
        LabScreen(title: "Classifica", subtitle: "Confronto locale: i valori degli amici sono simulati in modo stabile dal nome.") {
            LabBox(title: "Posizioni", icon: "list.number") {
                ForEach(Array(entries.enumerated()), id: \.element.id) { pair in
                    HStack(spacing: 10) {
                        Text("\(pair.offset + 1)")
                            .font(.pro(13, .heavy))
                            .foregroundStyle(pair.offset < 3 ? Color(hex: 0xFFD166) : Palette.textTertiary)
                            .frame(width: 22)
                        ZStack {
                            Circle().fill(pair.element.isMe ? Palette.accentDim.opacity(0.8) : Palette.cardAlt)
                            Text(String(pair.element.name.prefix(1)).uppercased())
                                .font(.pro(12, .bold))
                                .foregroundStyle(pair.element.isMe ? Palette.accentBright : Palette.textSecondary)
                        }
                        .frame(width: 30, height: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(pair.element.name)
                                .font(.system(size: 13, weight: pair.element.isMe ? .bold : .medium))
                                .foregroundStyle(Palette.text)
                            if pair.element.isMe {
                                Text("Tu")
                                    .font(.pro(9, .regular))
                                    .foregroundStyle(Palette.accentBright)
                            }
                        }
                        Spacer()
                        Text(Fmt.currency(pair.element.value, code: "USD", decimals: 0))
                            .font(.pro(12, .semibold))
                            .foregroundStyle(pair.element.isMe ? Palette.accentBright : Palette.textSecondary)
                            .monospacedDigit()
                    }
                    .padding(.vertical, 8)
                    if pair.offset < entries.count - 1 { LabDivider() }
                }
            }
            LabNote(text: "Aggiungi amici dalla funzione Amici per vederli comparire qui.")
        }
    }
}

// MARK: 54 · Sfide di risparmio

struct LabChallengesView: View {
    @State private var joined: [String] = Lab.list("challenges")
    @State private var progress: [String: Double] = [:]

    private let challenges: [(String, Double, String)] = [
        ("Settimana senza extra", 50, "flag.checkered"),
        ("Un mese di caffè a casa", 120, "cup.and.saucer.fill"),
        ("Fondo emergenze", 500, "shield.lefthalf.filled"),
        ("Vacanza estiva", 900, "beach.umbrella.fill"),
        ("Nuovo dispositivo", 1200, "iphone.gen3")
    ]

    private func saved(_ name: String) -> Double {
        return Lab.number("challenge." + LabGen.stableSeed(name).description)
    }

    var body: some View {
        LabScreen(title: "Sfide di risparmio", subtitle: "Piccoli traguardi che rendono tangibile il progresso.") {
            LabBox(title: "Progresso totale", icon: "flag.checkered") {
                let total = joined.reduce(0.0) { $0 + saved($1) }
                let target = joined.reduce(0.0) { sum, name in
                    sum + (challenges.first(where: { $0.0 == name })?.1 ?? 0)
                }
                LabStatRow {
                    LabStat(label: "Messe da parte", value: Fmt.currency(total, code: "USD", decimals: 2), tint: Palette.positive)
                    LabStat(label: "Obiettivo", value: Fmt.currency(target, code: "USD", decimals: 2))
                    LabStat(label: "Sfide", value: "\(joined.count)")
                }
                LabBar(ratio: target > 0 ? total / target : 0, tint: Palette.positive, height: 7)
            }

            ForEach(Array(challenges.enumerated()), id: \.offset) { pair in
                let name = pair.element.0
                let isJoined = joined.contains(name)
                LabBox(title: name, icon: pair.element.2) {
                    Text(Fmt.currency(pair.element.1, code: "USD", decimals: 0) + " entro la scadenza")
                        .font(.pro(11, .regular))
                        .foregroundStyle(Palette.textSecondary)
                    if isJoined {
                        LabBar(ratio: min(1, saved(name) / max(pair.element.1, 1)), tint: saved(name) >= pair.element.1 ? Palette.positive : Palette.accent)
                        HStack {
                            Text(Fmt.currency(saved(name), code: "USD", decimals: 2) + " di " + Fmt.currency(pair.element.1, code: "USD", decimals: 0))
                                .font(.pro(10, .regular))
                                .foregroundStyle(Palette.textTertiary)
                            Spacer()
                            LabSmallButton(title: "+10", icon: "plus", tint: Palette.positive) {
                                let key = "challenge." + LabGen.stableSeed(name).description
                                Lab.setNumber(saved(name) + 10, key)
                                progress[name] = saved(name) + 10
                                Haptics.tap()
                            }
                            LabSmallButton(title: "Lascia", icon: "xmark", tint: Palette.negative) {
                                joined.removeAll { $0 == name }
                                Lab.setList(joined, "challenges")
                            }
                        }
                    } else {
                        LabButton(title: "Partecipa", icon: "plus") {
                            joined.append(name)
                            Lab.setList(joined, "challenges")
                        }
                    }
                }
            }
        }
    }
}

// MARK: 55 · Regala crypto

struct LabGiftCryptoView: View {
    @EnvironmentObject private var store: AppStore
    @State private var symbol = "BTC"
    @State private var amount: Double = 20
    @State private var recipient = ""
    @State private var gifts: [String] = Lab.list("cryptoGifts")
    @State private var message: String?

    var body: some View {
        LabScreen(title: "Regala crypto", subtitle: "Crea un codice regalo per un importo in crypto, da riscattare in app.") {
            LabBox(title: "Nuovo regalo", icon: "gift.and.ribbon.fill") {
                LabField(title: "Asset", text: $symbol, placeholder: "BTC")
                LabNumberField(title: "Valore in dollari", value: $amount)
                LabField(title: "Destinatario", text: $recipient, placeholder: "Nome")
                LabButton(title: "Genera regalo", icon: "sparkles", enabled: amount > 0) {
                    let code = "GIFT-" + LabGen.groupedCode(8)
                    let entry = [code, symbol.uppercased(), String(format: "%.2f", amount), recipient.isEmpty ? "Amico" : recipient, "Disponibile", LabDate.stamp()].joined(separator: "|")
                    gifts.insert(entry, at: 0)
                    Lab.setList(gifts, "cryptoGifts")
                    message = "Codice creato: " + code
                    Haptics.success()
                }
            }

            LabBox(title: "Regali · \(gifts.count)", icon: "tray.full.fill") {
                if gifts.isEmpty { LabEmpty(text: "Nessun regalo creato.") }
                ForEach(Array(gifts.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.proMono(12, .bold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Text(parts.count > 4 ? parts[4] : "")
                                .font(.pro(9, .bold))
                                .foregroundStyle(parts.count > 4 && parts[4] == "Riscattato" ? Palette.positive : Palette.textTertiary)
                        }
                        Text((parts.count > 2 ? Fmt.currency(Double(parts[2]) ?? 0, code: "USD", decimals: 2) : "") + " in " + (parts.count > 1 ? parts[1] : "") + " · " + (parts.count > 3 ? parts[3] : ""))
                            .font(.pro(10, .regular))
                            .foregroundStyle(Palette.textSecondary)
                        HStack(spacing: 8) {
                            LabSmallButton(title: "Copia", icon: "doc.on.doc") {
                                LabClipboard.copy(parts.count > 0 ? parts[0] : pair.element)
                            }
                            if parts.count > 4 && parts[4] == "Disponibile" {
                                LabSmallButton(title: "Segna riscattato", icon: "checkmark", tint: Palette.positive) {
                                    var copy = gifts
                                    var fields = copy[pair.offset].components(separatedBy: "|")
                                    while fields.count < 6 { fields.append("") }
                                    fields[4] = "Riscattato"
                                    copy[pair.offset] = fields.joined(separator: "|")
                                    gifts = copy
                                    Lab.setList(copy, "cryptoGifts")
                                }
                            }
                            LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                                var copy = gifts
                                copy.remove(at: pair.offset)
                                gifts = copy
                                Lab.setList(copy, "cryptoGifts")
                            }
                            Spacer()
                        }
                    }
                    .padding(.vertical, 8)
                    if pair.offset < gifts.count - 1 { LabDivider() }
                }
            }

            if let message {
                InlineBanner(kind: .success, message: message)
                LabShareRow(text: message + " · riscattalo in ABT Vault", label: "Condividi codice")
            }
        }
    }
}

// MARK: 56 · Messaggi

struct LabMessagesView: View {
    @State private var friend = ""
    @State private var text = ""
    @State private var all: [String] = Lab.list("messages")

    private var friends: [String] {
        let list = Lab.list("friends").map { $0.components(separatedBy: "|").first ?? $0 }.filter { !$0.isEmpty }
        return list.isEmpty ? ["Supporto ABT"] : list
    }

    private var thread: [String] {
        return all.filter { $0.hasPrefix(friend + "|") }
    }

    var body: some View {
        LabScreen(title: "Messaggi", subtitle: "Conversazioni di prova salvate sul dispositivo.") {
            LabBox(title: "Conversazione", icon: "bubble.left.and.bubble.right.fill") {
                Picker("Amico", selection: Binding(
                    get: { friend.isEmpty ? (friends.first ?? "Supporto ABT") : friend },
                    set: { friend = $0 }
                )) {
                    ForEach(friends, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                .frame(maxWidth: .infinity, alignment: .leading)

                if thread.isEmpty {
                    LabEmpty(text: "Nessun messaggio: inizia la conversazione.")
                }
                ForEach(Array(thread.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        if parts.count > 3 && parts[3] == "1" { Spacer() }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 1 ? parts[1] : "")
                                .font(.pro(12, .regular))
                                .foregroundStyle(Palette.text)
                                .fixedSize(horizontal: false, vertical: true)
                            if parts.count > 2 {
                                Text(parts[2])
                                    .font(.pro(8, .regular))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(parts.count > 3 && parts[3] == "1" ? Palette.accentDim.opacity(0.7) : Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if !(parts.count > 3 && parts[3] == "1") { Spacer() }
                    }
                    .padding(.vertical, 2)
                }

                HStack(spacing: 8) {
                    TextField("", text: $text, prompt: Text("Scrivi un messaggio").foregroundStyle(Palette.textTertiary))
                        .font(.pro(13, .regular))
                        .foregroundStyle(Palette.text)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Palette.cardAlt, in: Capsule())
                    Button {
                        let target = friend.isEmpty ? (friends.first ?? "Supporto ABT") : friend
                        let outgoing = text
                        guard !outgoing.isEmpty else { return }
                        all.append(target + "|" + outgoing + "|" + Fmt.time(Date()) + "|1")
                        Lab.setList(all, "messages")
                        text = ""
                        Haptics.tap()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            all.append(target + "|" + reply(to: outgoing) + "|" + Fmt.time(Date()) + "|0")
                            Lab.setList(all, "messages")
                        }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.pro(30, .regular))
                            .foregroundStyle(Palette.accent)
                    }
                    .buttonStyle(ABTPressableStyle())
                }
                .padding(.top, 8)
            }

            LabNote(text: "Le risposte sono generate localmente: nessun messaggio lascia il dispositivo.")
        }
    }

    private func reply(to message: String) -> String {
        let lower = message.lowercased()
        if lower.contains("saldo") { return "Il saldo lo vedi nella schermata principale, aggiornato in tempo reale." }
        if lower.contains("ciao") { return "Ciao! Come va il portafoglio?" }
        if lower.contains("grazie") { return "Figurati!" }
        return "Ricevuto. Ti rispondo appena possibile."
    }
}

// MARK: 57 · Feed attività

struct LabActivityFeedView: View {
    @EnvironmentObject private var store: AppStore

    private struct Item: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let amount: String
        let icon: String
        let date: Date
        let positive: Bool
    }

    private var items: [Item] {
        var list: [Item] = []
        for payment in store.payments {
            list.append(Item(
                id: payment.id.uuidString,
                title: payment.merchant ?? payment.symbol,
                subtitle: "Pagamento · " + PaymentCategory.from(payment.category).label,
                amount: payment.formatted,
                icon: "creditcard.fill",
                date: payment.date,
                positive: false
            ))
        }
        for conversion in store.conversions {
            list.append(Item(
                id: conversion.id.uuidString,
                title: conversion.fromLabel + " → " + conversion.toLabel,
                subtitle: "Conversione · fee " + Fmt.currency(conversion.feeUSD, code: "USD", decimals: 2),
                amount: Fmt.amount(conversion.received, decimals: 4),
                icon: "arrow.left.arrow.right",
                date: conversion.date,
                positive: true
            ))
        }
        return list.sorted { $0.date > $1.date }
    }

    var body: some View {
        LabScreen(title: "Feed attività", subtitle: "Pagamenti e conversioni in un'unica cronologia.") {
            LabBox(title: "Riepilogo", icon: "bolt.horizontal.circle.fill") {
                LabStatRow {
                    LabStat(label: "Eventi", value: "\(items.count)")
                    LabStat(label: "Pagamenti", value: "\(store.payments.count)")
                    LabStat(label: "Conversioni", value: "\(store.conversions.count)")
                }
            }

            LabBox(title: "Cronologia", icon: "clock.arrow.circlepath") {
                if items.isEmpty { LabEmpty(text: "Nessuna attività registrata.") }
                ForEach(Array(items.prefix(40).enumerated()), id: \.element.id) { pair in
                    HStack(spacing: 10) {
                        Image(systemName: pair.element.icon)
                            .font(.pro(12, .regular))
                            .foregroundStyle(pair.element.positive ? Palette.positive : Palette.accentBright)
                            .frame(width: 26, height: 26)
                            .background(Palette.cardAlt, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.title)
                                .font(.pro(12, .medium))
                                .foregroundStyle(Palette.text)
                                .lineLimit(1)
                            Text(pair.element.subtitle + " · " + LabDate.short(pair.element.date))
                                .font(.pro(9, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text(pair.element.amount)
                            .font(.pro(11, .semibold))
                            .foregroundStyle(pair.element.positive ? Palette.positive : Palette.textSecondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }
}

// MARK: 58 · Referral

struct LabReferralView: View {
    @EnvironmentObject private var store: AppStore
    @State private var invites = Int(Lab.number("referralInvites"))
    @State private var email = ""

    private var code: String {
        let base = store.profile.username.isEmpty ? "ABT" : store.profile.username
        return "ABT-" + String(LabGen.hash(base).prefix(6)).uppercased()
    }

    private var reward: Double { Double(invites) * 5 }

    var body: some View {
        LabScreen(title: "Inviti e referral", subtitle: "Il tuo codice personale e i premi accumulati.") {
            LabBox(title: "Il tuo codice", icon: "megaphone.arrow.up") {
                Text(code)
                    .font(.proMono(26, .heavy))
                    .foregroundStyle(Palette.accentBright)
                    .frame(maxWidth: .infinity)
                LabButton(title: "Copia codice", icon: "doc.on.doc") {
                    LabClipboard.copy(code)
                }
                LabStatRow {
                    LabStat(label: "Inviti", value: "\(invites)")
                    LabStat(label: "Premio", value: Fmt.currency(reward, code: "USD", decimals: 2), tint: Palette.positive)
                }
            }

            LabBox(title: "Registra invito", icon: "person.badge.plus") {
                LabField(title: "Email invitato", text: $email, placeholder: "nome@esempio.com", keyboard: .emailAddress)
                LabButton(title: "Segna come invitato", icon: "checkmark", enabled: email.contains("@")) {
                    invites += 1
                    Lab.setNumber(Double(invites), "referralInvites")
                    Lab.push(email.lowercased(), "referralList")
                    email = ""
                    Haptics.success()
                }
                ForEach(Array(Lab.list("referralList").prefix(6).enumerated()), id: \.offset) { pair in
                    LabRow(title: pair.element, subtitle: "Invitato", icon: "envelope.fill")
                }
            }

            LabShareRow(text: "Ti invito su ABT Vault. Codice: " + code, label: "Condividi invito")
        }
    }
}

// MARK: 59 · Obiettivi e badge

struct LabAchievementsView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var profileStyle = ProfileStyleStore.shared
    @ObservedObject private var trading = TradingStore.shared

    private var unlockedCosmetics: Int {
        let frames = AvatarFrame.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count
        let backdrops = ProfileBackdrop.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count
        let names = NameStyle.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count
        let titles = ProfileTitle.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count
        return frames + backdrops + names + titles
    }

    private var totalCosmetics: Int {
        AvatarFrame.allCases.count + ProfileBackdrop.allCases.count + NameStyle.allCases.count + ProfileTitle.allCases.count
    }

    private struct Badge: Identifiable {
        let id: String
        let title: String
        let detail: String
        let icon: String
        let unlocked: Bool
    }

    private var badges: [Badge] {
        return [
            Badge(id: "first", title: "Primo pagamento", detail: "Registra un pagamento", icon: "creditcard.fill", unlocked: !store.payments.isEmpty),
            Badge(id: "ten", title: "Dieci pagamenti", detail: "Usa la carta dieci volte", icon: "10.circle.fill", unlocked: store.payments.count >= 10),
            Badge(id: "assets", title: "Collezionista", detail: "Possiedi cinque asset", icon: "square.stack.3d.up.fill", unlocked: store.positions.count >= 5),
            Badge(id: "k", title: "Primo migliaio", detail: "Supera 1.000 di valore", icon: "banknote.fill", unlocked: store.totalValue >= 1000),
            Badge(id: "face", title: "Protetto", detail: "Attiva la biometria", icon: "faceid", unlocked: store.faceIDEnabled),
            Badge(id: "convert", title: "Cambiavalute", detail: "Tre conversioni", icon: "arrow.left.arrow.right", unlocked: store.conversions.count >= 3),
            Badge(id: "goal", title: "Obiettivo", detail: "Crea un obiettivo di risparmio", icon: "target", unlocked: !store.savingsGoals.isEmpty),
            Badge(id: "history", title: "Storico", detail: "Sette giorni di storico", icon: "chart.xyaxis.line", unlocked: store.history.count >= 7),
            Badge(id: "vault", title: "Cassaforte", detail: "Salva una nota cifrata", icon: "lock.doc.fill", unlocked: !Lab.list("vaultNotes").isEmpty),
            Badge(id: "owner", title: "Owner", detail: "Badge owner attivo", icon: "crown.fill", unlocked: store.profile.isOwner),
            Badge(id: "backup", title: "Al sicuro", detail: "Salva un profilo di portafoglio", icon: "externaldrive.fill", unlocked: !Lab.list("portfolioProfiles").isEmpty),
            Badge(id: "friends", title: "In compagnia", detail: "Aggiungi tre amici", icon: "person.3.fill", unlocked: Lab.list("friends").count >= 3)
        ]
    }

    private var unlockedCount: Int { badges.filter { $0.unlocked }.count }

    var body: some View {
        LabScreen(title: "Obiettivi e badge", subtitle: "Dodici traguardi calcolati dai tuoi dati reali.") {
            LabBox(title: "Progresso", icon: "trophy.fill") {
                LabStatRow {
                    LabStat(label: "Sbloccati", value: "\(unlockedCount)/\(badges.count)", tint: Palette.accentBright)
                    LabStat(label: "Percentuale", value: String(format: "%.0f%%", Double(unlockedCount) / Double(badges.count) * 100))
                }
                LabBar(ratio: Double(unlockedCount) / Double(badges.count), tint: Color(hex: 0xFFD166), height: 7)
            }

            LabBox(title: "Personalizzazione", icon: "paintbrush.pointed.fill") {
                LabStatRow {
                    LabStat(label: "Stili sbloccati", value: "\(unlockedCosmetics)/\(totalCosmetics)", tint: Palette.accentBright)
                    LabStat(label: "Owner", value: store.profile.isOwner ? "tutto" : "standard")
                }
                LabBar(ratio: Double(unlockedCosmetics) / Double(max(1, totalCosmetics)), tint: Palette.accentBright, height: 7)
                NavigationLink {
                    ProfileStudioView()
                        .environmentObject(store)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "paintpalette.fill")
                            .font(.pro(11, .semibold))
                        Text("Apri lo studio del profilo")
                            .font(.pro(11.5, .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.pro(9, .bold))
                    }
                    .foregroundStyle(Palette.accentBright)
                    .padding(.top, 4)
                }
            }

            LabBox(title: "Badge", icon: "rosette") {
                ForEach(Array(badges.enumerated()), id: \.element.id) { pair in
                    HStack(spacing: 10) {
                        Image(systemName: pair.element.icon)
                            .font(.pro(15, .regular))
                            .foregroundStyle(pair.element.unlocked ? Color(hex: 0xFFD166) : Palette.textTertiary)
                            .frame(width: 30, height: 30)
                            .background((pair.element.unlocked ? Color(hex: 0xFFD166) : Palette.textTertiary).opacity(0.12), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.title)
                                .font(.pro(12, .semibold))
                                .foregroundStyle(pair.element.unlocked ? Palette.text : Palette.textSecondary)
                            Text(pair.element.detail)
                                .font(.pro(9, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        if pair.element.unlocked {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.pro(14, .regular))
                                .foregroundStyle(Palette.positive)
                        } else {
                            Image(systemName: "lock.fill")
                                .font(.pro(11, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .padding(.vertical, 6)
                    if pair.offset < badges.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 60 · Eventi community

struct LabEventsView: View {
    @State private var rsvps: [String] = Lab.list("eventRsvps")

    private struct Event: Identifiable {
        let id: String
        let title: String
        let detail: String
        let date: Date
        let icon: String
    }

    private var events: [Event] {
        let calendar = Calendar.current
        let base = Date()
        return [
            Event(id: "meetup", title: "ABT Meetup", detail: "Incontro della community, online", date: calendar.date(byAdding: .day, value: 6, to: base) ?? base, icon: "person.3.fill"),
            Event(id: "ama", title: "Sessione domande", detail: "Risposte sull'uso del wallet", date: calendar.date(byAdding: .day, value: 13, to: base) ?? base, icon: "questionmark.bubble.fill"),
            Event(id: "security", title: "Laboratorio sicurezza", detail: "Proteggere il proprio portafoglio", date: calendar.date(byAdding: .day, value: 21, to: base) ?? base, icon: "lock.shield.fill"),
            Event(id: "owner", title: "Anteprima owner", detail: "Nuove funzioni in arrivo", date: calendar.date(byAdding: .day, value: 30, to: base) ?? base, icon: "crown.fill")
        ]
    }

    var body: some View {
        LabScreen(title: "Eventi community", subtitle: "Calendario locale con conferma di partecipazione.") {
            LabBox(title: "Prossimi eventi", icon: "calendar.badge.plus") {
                ForEach(Array(events.enumerated()), id: \.element.id) { pair in
                    HStack(spacing: 10) {
                        Image(systemName: pair.element.icon)
                            .font(.pro(14, .regular))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 30, height: 30)
                            .background(Palette.accentDim.opacity(0.5), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.title)
                                .font(.pro(13, .semibold))
                                .foregroundStyle(Palette.text)
                            Text(pair.element.detail)
                                .font(.pro(10, .regular))
                                .foregroundStyle(Palette.textSecondary)
                            Text(LabDate.long(pair.element.date))
                                .font(.pro(9, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        if rsvps.contains(pair.element.id) {
                            LabTag(text: "PARTECIPO", color: Palette.positive)
                        } else {
                            LabSmallButton(title: "Partecipa", icon: "checkmark") {
                                rsvps.append(pair.element.id)
                                Lab.setList(rsvps, "eventRsvps")
                            }
                        }
                    }
                    .padding(.vertical, 8)
                    if pair.offset < events.count - 1 { LabDivider() }
                }
            }

            LabBox(title: "Le tue conferme · \(rsvps.count)", icon: "checkmark.seal.fill") {
                if rsvps.isEmpty { LabEmpty(text: "Nessun evento confermato.") }
                ForEach(Array(rsvps.enumerated()), id: \.offset) { pair in
                    HStack {
                        Text(events.first(where: { $0.id == pair.element })?.title ?? pair.element)
                            .font(.pro(12, .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        LabSmallButton(title: "Annulla", icon: "xmark", tint: Palette.negative) {
                            rsvps.removeAll { $0 == pair.element }
                            Lab.setList(rsvps, "eventRsvps")
                        }
                    }
                    .padding(.vertical, 5)
                }
            }
        }
    }
}
