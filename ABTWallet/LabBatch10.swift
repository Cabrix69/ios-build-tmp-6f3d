import SwiftUI
import UIKit

// MARK: - Batch 10 · Extra e rifiniture (10 funzioni)

struct LabBatch10Section: View {
    var body: some View {
        LabGroup(title: "10 · Extra e rifiniture") {
            LabLink(icon: "rectangle.3.group.fill", title: "Dashboard personale", subtitle: "Scegli cosa vedere in alto") { LabDashboardView() }
            LabDivider()
            LabLink(icon: "paintpalette.fill", title: "Temi premium", subtitle: "Combinazioni di colore pronte") { LabThemesView() }
            LabDivider()
            LabLink(icon: "speaker.wave.2.fill", title: "Suoni e aptica", subtitle: "Prova feedback e vibrazioni") { LabSoundStudioView() }
            LabDivider()
            LabLink(icon: "hand.wave.fill", title: "Tour dell'app", subtitle: "Le funzioni principali in quattro passi") { LabTourView() }
            LabDivider()
            LabLink(icon: "questionmark.circle.fill", title: "Domande frequenti", subtitle: "Risposte rapide sull'uso") { LabFAQView() }
            LabDivider()
            LabLink(icon: "sparkles.rectangle.stack.fill", title: "Modalità segreta", subtitle: "Un extra nascosto da sbloccare") { LabSecretView() }
            LabDivider()
            LabLink(icon: "list.star", title: "Novità della versione", subtitle: "Le 110 funzioni aggiunte") { LabChangelogView() }
            LabDivider()
            LabLink(icon: "chart.bar.fill", title: "Statistiche d'uso", subtitle: "Aperture, costanza e anzianità") { LabUsageStatsView() }
            LabDivider()
            LabLink(icon: "sparkles", title: "ABT Wrapped", subtitle: "Il tuo anno in cinque schede") { LabWrappedView() }
            LabDivider()
            LabLink(icon: "info.circle.fill", title: "Informazioni su Lab", subtitle: "Crediti e azzeramento dati") { LabAboutView() }
        }
    }
}

// MARK: 91 · Dashboard personale

struct LabDashboardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showBalance = Lab.flag("dashBalance")
    @State private var showTop = Lab.flag("dashTop")
    @State private var showLast = Lab.flag("dashLast")
    @State private var showGoal = Lab.flag("dashGoal")
    @State private var compact = Lab.flag("dashCompact")

    var body: some View {
        LabScreen(title: "Dashboard personale", subtitle: "Anteprima dei blocchi che vuoi vedere per primi.") {
            VStack(spacing: 10) {
                if showBalance {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Patrimonio")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Text(Fmt.fiat(store.totalValue))
                            .font(.system(size: compact ? 24 : 32, weight: .heavy, design: .rounded))
                            .foregroundStyle(Palette.text)
                        ChangePill(percent: store.profitPercent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .abtCard()
                }
                if showTop {
                    LabBox(title: "Top asset", icon: "chart.pie.fill") {
                        ForEach(store.sortedPositions.prefix(3)) { position in
                            LabRow(title: position.symbol, subtitle: Fmt.amount(position.amount, decimals: 4), trailing: Fmt.fiat(store.value(of: position)))
                        }
                    }
                }
                if showLast {
                    LabBox(title: "Ultimo pagamento", icon: "creditcard.fill") {
                        if let last = store.payments.first {
                            LabRow(title: last.merchant ?? last.symbol, subtitle: LabDate.long(last.date), trailing: last.formatted)
                        } else {
                            LabEmpty(text: "Nessun pagamento registrato.")
                        }
                    }
                }
                if showGoal {
                    LabBox(title: "Obiettivo", icon: "target") {
                        if store.goalUSD > 0 {
                            LabBar(ratio: min(1, store.totalValue / store.goalUSD), tint: Palette.positive, height: 7)
                            Text(Fmt.fiat(store.totalValue) + " di " + Fmt.fiat(store.goalUSD))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        } else {
                            LabEmpty(text: "Nessun obiettivo impostato.")
                        }
                    }
                }
            }

            LabBox(title: "Blocchi", icon: "rectangle.3.group.fill") {
                block("Patrimonio", value: $showBalance, key: "dashBalance")
                LabDivider()
                block("Top asset", value: $showTop, key: "dashTop")
                LabDivider()
                block("Ultimo pagamento", value: $showLast, key: "dashLast")
                LabDivider()
                block("Obiettivo", value: $showGoal, key: "dashGoal")
                LabDivider()
                Toggle(isOn: Binding(
                    get: { compact },
                    set: { value in
                        compact = value
                        Lab.setFlag(value, "dashCompact")
                    }
                )) {
                    Text("Importi compatti")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                .padding(.vertical, 6)
            }
        }
    }

    private func block(_ title: String, value: Binding<Bool>, key: String) -> some View {
        Toggle(isOn: Binding(
            get: { value.wrappedValue },
            set: { newValue in
                value.wrappedValue = newValue
                Lab.setFlag(newValue, key)
            }
        )) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.text)
        }
        .tint(Palette.accent)
        .padding(.vertical, 6)
    }
}

// MARK: 92 · Temi premium

struct LabThemesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var active = Lab.text("themePreset")

    private struct Preset: Identifiable {
        let id: String
        let name: String
        let hex: UInt32
        let mode: Int
        let detail: String
    }

    private let presets: [Preset] = [
        Preset(id: "aurora", name: "Aurora", hex: 0x2E7BFF, mode: 0, detail: "Blu profondo, tema scuro"),
        Preset(id: "midnight", name: "Midnight", hex: 0xAF52DE, mode: 1, detail: "Viola su nero assoluto"),
        Preset(id: "smeraldo", name: "Smeraldo", hex: 0x35D07F, mode: 0, detail: "Verde fresco, tema scuro"),
        Preset(id: "tramonto", name: "Tramonto", hex: 0xFF7A45, mode: 0, detail: "Arancio caldo, tema scuro"),
        Preset(id: "ghiaccio", name: "Ghiaccio", hex: 0x2E7BFF, mode: 2, detail: "Blu su tema chiaro"),
        Preset(id: "rosa", name: "Rosa", hex: 0xFF2D95, mode: 2, detail: "Rosa acceso su chiaro")
    ]

    var body: some View {
        LabScreen(title: "Temi premium", subtitle: "Applica colore di accento e modalità in un tocco.") {
            ForEach(presets) { preset in
                Button {
                    active = preset.id
                    Lab.setText(preset.id, "themePreset")
                    store.setAccentColor(Color(hex: preset.hex))
                    store.setThemeMode(preset.mode)
                    Haptics.success()
                } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Color(hex: preset.hex).darkened(0.15), Color(hex: preset.hex).lightened(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 46, height: 46)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(preset.detail)
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        if active == preset.id {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 17))
                                .foregroundStyle(Palette.positive)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .abtCard(radius: 16)
                }
                .buttonStyle(ABTPressableStyle())
            }
            InlineBanner(kind: .info, message: "I temi cambiano solo l'aspetto: dati e funzioni restano identici.")
        }
    }
}

// MARK: 93 · Suoni e aptica

struct LabSoundStudioView: View {
    @State private var haptics = Haptics.enabled
    @State private var sound = Lab.flag("soundEnabled")

    var body: some View {
        LabScreen(title: "Suoni e aptica", subtitle: "Prova i feedback e decidi quali usare.") {
            LabBox(title: "Preferenze", icon: "speaker.wave.2.fill") {
                Toggle(isOn: Binding(
                    get: { haptics },
                    set: { value in
                        haptics = value
                        Haptics.enabled = value
                    }
                )) {
                    Text("Vibrazione")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabDivider()
                Toggle(isOn: Binding(
                    get: { sound },
                    set: { value in
                        sound = value
                        Lab.setFlag(value, "soundEnabled")
                    }
                )) {
                    Text("Suono nei tocchi")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
            }

            LabBox(title: "Prova", icon: "waveform") {
                LabButton(title: "Tocco leggero", icon: "hand.tap.fill", tint: Palette.cardAlt) {
                    Haptics.tap()
                    if sound { UISound.play() }
                }
                LabButton(title: "Conferma pagamento", icon: "checkmark.circle.fill", tint: Palette.positive) {
                    Haptics.paymentConfirmed()
                    if sound { UISound.play() }
                }
                LabButton(title: "Avviso", icon: "exclamationmark.triangle.fill", tint: Palette.negative) {
                    Haptics.warning()
                }
            }

            LabBox(title: "Nota", icon: "info.circle.fill") {
                LabNote(text: "Il sistema può ridurre le vibrazioni in base alle impostazioni di accessibilità dell'iPhone.")
            }
        }
    }
}

// MARK: 94 · Tour

struct LabTourView: View {
    @State private var page = 0

    private struct Page: Identifiable {
        let id: Int
        let icon: String
        let title: String
        let text: String
    }

    private let pages: [Page] = [
        Page(id: 0, icon: "wallet.pass.fill", title: "Il portafoglio", text: "Asset, liquidità e pagamenti in un'unica vista. Le cifre si aggiornano dai prezzi salvati."),
        Page(id: 1, icon: "creditcard.fill", title: "Pagare", text: "Usa la carta, il Tap to Pay o una richiesta con QR. Ogni pagamento scala davvero il saldo."),
        Page(id: 2, icon: "lock.shield.fill", title: "Proteggere", text: "Face ID, PIN pagamenti, cassaforte cifrata e codice di coercizione sono nel laboratorio."),
        Page(id: 3, icon: "flask.fill", title: "Il laboratorio", text: "Centodieci funzioni sperimentali. Quelle classiche restano offline; AI e MCP usano solo i server che configuri.")
    ]

    var body: some View {
        LabScreen(title: "Tour dell'app", subtitle: "Quattro passi per orientarsi.") {
            TabView(selection: $page) {
                ForEach(pages) { item in
                    VStack(spacing: 14) {
                        Image(systemName: item.icon)
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 110, height: 110)
                            .background(Palette.accentDim.opacity(0.5), in: Circle())
                        Text(item.title)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Palette.text)
                        Text(item.text)
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.textSecondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 24)
                    .tag(item.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 330)

            HStack(spacing: 10) {
                LabButton(title: page == 0 ? "Inizia" : "Indietro", icon: "chevron.left", tint: Palette.cardAlt, enabled: page > 0) {
                    page = max(0, page - 1)
                }
                LabButton(title: page == pages.count - 1 ? "Fine" : "Avanti", icon: "chevron.right", enabled: page < pages.count - 1) {
                    page = min(pages.count - 1, page + 1)
                }
            }
        }
    }
}

// MARK: 95 · FAQ

struct LabFAQView: View {
    @State private var open: Int?

    private let items: [(String, String)] = [
        ("Serve la connessione?", "Solo per prezzi, notizie, AI e MCP. Tutte le altre funzioni Lab restano offline."),
        ("I dati vanno su un server?", "Il portafoglio resta su questo iPhone. Se attivi AI o MCP, il contesto che scegli viene inviato al server configurato."),
        ("Perché un pagamento scala il saldo?", "È una simulazione realistica: i pagamenti consumano la liquidità o la quantità dell'asset selezionato."),
        ("Come funziona il codice di coercizione?", "È un secondo codice salvato nel Portachiavi: serve a mostrare una vista vuota in una situazione di emergenza."),
        ("I backup Lab dove finiscono?", "Nella cartella documenti dell'app, in LabBackups. Restano sul dispositivo."),
        ("Posso esportare i dati?", "Sì: il Centro esportazione genera CSV e JSON pronti da condividere."),
        ("Perché alcune funzioni sono solo owner?", "Il profilo owner è riconosciuto dall'email: le funzioni restano visibili ma in sola lettura per gli altri."),
        ("Come azzero i dati Lab?", "Da Informazioni su Lab puoi cancellare solo le chiavi del laboratorio, senza toccare il portafoglio.")
    ]

    var body: some View {
        LabScreen(title: "Domande frequenti", subtitle: "Risposte brevi sulle funzioni nuove.") {
            LabBox(title: "FAQ", icon: "questionmark.circle.fill") {
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 5) {
                        Button {
                            open = open == pair.offset ? nil : pair.offset
                            Haptics.tap()
                        } label: {
                            HStack {
                                Text(pair.element.0)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: open == pair.offset ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .buttonStyle(ABTPressableStyle())
                        if open == pair.offset {
                            Text(pair.element.1)
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 8)
                    if pair.offset < items.count - 1 { LabDivider() }
                }
            }
        }
    }
}

// MARK: 96 · Modalità segreta

struct LabSecretView: View {
    @State private var taps = 0
    @State private var unlocked = Lab.flag("secretUnlocked")

    var body: some View {
        LabScreen(title: "Modalità segreta", subtitle: "Un piccolo extra nascosto nel laboratorio.") {
            VStack(spacing: 14) {
                Button {
                    taps += 1
                    Haptics.tap()
                    if taps >= 7 {
                        unlocked = true
                        Lab.setFlag(true, "secretUnlocked")
                        Haptics.paymentConfirmed()
                    }
                } label: {
                    Image(systemName: unlocked ? "sparkles" : "circle.dashed")
                        .font(.system(size: 56, weight: .light))
                        .foregroundStyle(unlocked ? Color(hex: 0xFFD166) : Palette.textTertiary)
                        .frame(width: 130, height: 130)
                        .background((unlocked ? Color(hex: 0xFFD166) : Palette.textTertiary).opacity(0.10), in: Circle())
                }
                .buttonStyle(ABTPressableStyle())
                Text(unlocked ? "Sbloccata" : "Tocca \(max(0, 7 - taps)) volte")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)

            if unlocked {
                LabBox(title: "Contenuto segreto", icon: "sparkles.rectangle.stack.fill") {
                    LabRow(title: "Tema Oro", subtitle: "Applica l'accento dorato", trailing: "Sbloccato", icon: "paintpalette.fill", tint: Color(hex: 0xFFD166))
                    LabButton(title: "Applica tema Oro", icon: "wand.and.stars", tint: Color(hex: 0xE0A61A)) {
                        AppStore.shared.setAccentColor(Color(hex: 0xFFD166))
                        Haptics.success()
                    }
                    LabDivider()
                    LabRow(title: "Codice", subtitle: "Condividilo con chi vuoi", trailing: "ABT-SECRET")
                    LabShareRow(text: "Ho sbloccato la modalità segreta di ABT Wallet: ABT-SECRET", label: "Condividi")
                }
            } else {
                InlineBanner(kind: .info, message: "Il conteggio si azzera quando esci da questa schermata.")
            }
        }
    }
}

// MARK: 97 · Novità

struct LabChangelogView: View {
    private let groups: [(String, String)] = [
        ("Pagamenti", "richieste con QR, divisione conto, rate, carte regalo, escrow, Tap to Pay, bonifici, abbonamenti, contestazioni, cashback"),
        ("Owner", "console, broadcast, badge studio, gift drop, insights, accessi anticipati, modalità fantasma, diagnostica, feature flag, sigillo"),
        ("Sicurezza", "cassaforte AES, audit protezioni, schermata privacy, codice coercizione, dispositivi, anti-phishing, appunti protetti, conservazione, integrità, kit recupero"),
        ("Portafoglio", "ribilanciamento, piano di accumulo, Monte Carlo, report fiscale, attribuzione, rischio, correlazione, whale watch, target, profili"),
        ("Carte", "notifica di pagamento, limiti, carta virtuale, blocco programmato, viaggio, perk, estratto conto, PIN, sostituzione, insight"),
        ("Social", "profilo pubblico, amici, classifica, sfide, regali crypto, messaggi, feed, referral, badge, eventi"),
        ("Automazioni", "regole, assistente locale, notifiche smart, backup, report settimanale, categorizzazione, consigli budget, previsione, arrotondamenti plus, attività"),
        ("AI e server", "assistente AI, endpoint, MCP, webhook, prompt, diagnostica, modelli, privacy, export, glass"),
        ("Finanza", "prestito, interesse composto, pensione, cambi, fatture, IVA, debiti, deposito, protezione, budget familiare"),
        ("Dati", "screener, confronto, mappa di calore, calendario, sentiment, indice, statistiche, esportazione, importazione, documenti"),
        ("Extra", "dashboard, temi, suoni, tour, FAQ, modalità segreta, changelog, statistiche d'uso, Wrapped, informazioni")
    ]

    var body: some View {
        LabScreen(title: "Novità della versione", subtitle: "Centodieci funzioni nuove, undici gruppi, quasi tutte locali.") {
            LabBox(title: "Versione", icon: "list.star") {
                LabRow(title: "ABT Wallet", subtitle: "ABT Lab", trailing: (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—") + " (" + (Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—") + ")")
                LabDivider()
                LabRow(title: "Funzioni aggiunte", trailing: "110", tint: Palette.accentBright)
                LabDivider()
                LabRow(title: "Nuove build", trailing: "11")
            }

            ForEach(Array(groups.enumerated()), id: \.offset) { pair in
                LabBox(title: pair.element.0, icon: "checkmark.seal.fill") {
                    Text(pair.element.1)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

// MARK: 98 · Statistiche d'uso

struct LabUsageStatsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var launches = 0
    @State private var loaded = false

    private var memberDays: Int {
        let days = Calendar.current.dateComponents([.day], from: store.profile.createdAt, to: Date()).day ?? 0
        return max(0, days)
    }

    var body: some View {
        LabScreen(title: "Statistiche d'uso", subtitle: "Quanto usi l'app, senza alcun tracciamento esterno.") {
            LabBox(title: "Utilizzo", icon: "chart.bar.fill") {
                LabStatRow {
                    LabStat(label: "Visite", value: "\(launches)", tint: Palette.accentBright)
                    LabStat(label: "Giorni", value: "\(memberDays)")
                    LabStat(label: "Eventi", value: "\(store.payments.count + store.conversions.count)")
                }
                LabDivider()
                LabRow(title: "Prima apertura", subtitle: store.profile.createdAt > Date(timeIntervalSince1970: 0) ? LabDate.long(store.profile.createdAt) : "—", trailing: store.profile.username.isEmpty ? "Profilo locale" : store.profile.username)
                LabDivider()
                LabRow(title: "Media eventi al giorno", trailing: memberDays > 0 ? String(format: "%.1f", Double(store.payments.count + store.conversions.count) / Double(memberDays)) : "—")
            }

            LabBox(title: "Costanza", icon: "flame.fill") {
                let active = store.history.count
                LabBar(ratio: min(1, Double(active) / 30), tint: Color(hex: 0xFF9F0A), height: 7)
                Text("\(active) giorni di storico salvati su 30")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }

            LabBox(title: "Attività del laboratorio", icon: "flask.fill") {
                LabRow(title: "Chiavi Lab", trailing: "\(Lab.storedKeyCount)")
                LabDivider()
                LabRow(title: "Notifiche lette", trailing: "\(store.readAnnouncementIDs.count)")
                LabDivider()
                LabRow(title: "Preferiti", trailing: "\(store.favoriteIDs.count)")
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            launches = Int(Lab.number("launchCount")) + 1
            Lab.setNumber(Double(launches), "launchCount")
        }
    }
}

// MARK: 99 · ABT Wrapped

struct LabWrappedView: View {
    @EnvironmentObject private var store: AppStore

    private var topCategory: (String, Double) {
        let rows = PaymentCategory.allCases.map { category in
            (category.label, store.payments.filter { PaymentCategory.from($0.category) == category }.count)
        }
        let best = rows.max { $0.1 < $1.1 }
        return (best?.0 ?? "—", Double(best?.1 ?? 0))
    }

    private var totalSpent: Double {
        return store.payments.filter { $0.refunded != true }.reduce(0) {
            $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency))
        }
    }

    private var bestAsset: Position? {
        return store.positions.max { store.value(of: $0) < store.value(of: $1) }
    }

    var body: some View {
        LabScreen(title: "ABT Wrapped", subtitle: "Il tuo anno raccontato in cinque schede.") {
            wrappedCard(title: "Il tuo anno", big: Fmt.fiat(store.totalValue), caption: "patrimonio attuale", color: Palette.accent)
            wrappedCard(title: "Spese", big: Fmt.currency(totalSpent, code: "USD", decimals: 0), caption: "in \(store.payments.count) pagamenti", color: Palette.negative)
            wrappedCard(title: "Categoria top", big: topCategory.0, caption: "\(Int(topCategory.1)) pagamenti", color: Color(hex: 0xFFB020))
            wrappedCard(title: "Asset principale", big: bestAsset?.symbol ?? "—", caption: bestAsset.map { Fmt.amount($0.amount, decimals: 4) } ?? "nessuna posizione", color: Palette.positive)
            wrappedCard(title: "Badge", big: "\(unlockedBadges())", caption: "traguardi sbloccati su 12", color: Color(hex: 0xAF52DE))

            LabBox(title: "Condividi", icon: "square.and.arrow.up.fill") {
                LabShareRow(text: "Il mio ABT Wrapped: " + Fmt.fiat(store.totalValue) + " di patrimonio, " + Fmt.currency(totalSpent, code: "USD", decimals: 0) + " spesi in \(store.payments.count) pagamenti.", label: "Condividi il riepilogo")
            }
        }
    }

    private func unlockedBadges() -> Int {
        var count = 0
        if !store.payments.isEmpty { count += 1 }
        if store.payments.count >= 10 { count += 1 }
        if store.positions.count >= 5 { count += 1 }
        if store.totalValue >= 1000 { count += 1 }
        if store.faceIDEnabled { count += 1 }
        if store.conversions.count >= 3 { count += 1 }
        if !store.savingsGoals.isEmpty { count += 1 }
        if store.history.count >= 7 { count += 1 }
        if !Lab.list("vaultNotes").isEmpty { count += 1 }
        if store.profile.isOwner { count += 1 }
        if !Lab.list("portfolioProfiles").isEmpty { count += 1 }
        if Lab.list("friends").count >= 3 { count += 1 }
        return count
    }

    private func wrappedCard(title: String, big: String, caption: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .tracking(2)
                .foregroundStyle(color)
            Text(big)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.text)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(caption)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(colors: [color.opacity(0.22), color.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(color.opacity(0.3), lineWidth: 1))
    }
}

// MARK: 100 · Informazioni su Lab

struct LabAboutView: View {
    @State private var confirming = false
    @State private var message: String?

    var body: some View {
        LabScreen(title: "Informazioni su Lab", subtitle: "Come funziona il laboratorio e come azzerarlo.") {
            VStack(spacing: 10) {
                Image(systemName: "flask.fill")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Palette.accentBright)
                Text("ABT Lab")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.text)
                Text("110 funzioni · 11 gruppi · offline di base")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)

            LabBox(title: "Come funziona", icon: "info.circle.fill") {
                LabNote(text: "Le funzioni del laboratorio usano un archivio separato (UserDefaults) per non toccare il file del portafoglio. Le azioni che riguardano denaro passano dagli stessi metodi dell'app, quindi lo storico e i saldi restano coerenti.")
                LabDivider()
                LabRow(title: "Chiavi salvate", trailing: "\(Lab.storedKeyCount)")
                LabDivider()
                LabRow(title: "Funzioni", trailing: "110")
                LabDivider()
                LabRow(title: "Rete", trailing: "Solo AI/MCP se attivi")
            }

            LabBox(title: "Azzeramento", icon: "trash.fill") {
                LabNote(text: "Cancella solo le chiavi del laboratorio: portafoglio, pagamenti, carte e profilo restano intatti.")
                LabButton(title: "Azzera i dati Lab", icon: "trash", tint: Palette.negative) {
                    confirming = true
                }
                if let message {
                    InlineBanner(kind: .success, message: message)
                }
            }

            LabBox(title: "Crediti", icon: "heart.fill") {
                LabRow(title: "Design e sviluppo", trailing: "ABT")
                LabDivider()
                LabRow(title: "Interfaccia", trailing: "SwiftUI")
                LabDivider()
                LabRow(title: "Cifratura", trailing: "CryptoKit")
                LabDivider()
                LabRow(title: "Anno", trailing: "2026")
            }
        }
        .alert("Azzerare i dati del laboratorio?", isPresented: $confirming) {
            Button("Azzera", role: .destructive) {
                Lab.resetAll()
                message = "Dati del laboratorio azzerati."
                Haptics.success()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Le impostazioni e i dati delle centodieci funzioni verranno rimossi. Il portafoglio non viene toccato.")
        }
    }
}
