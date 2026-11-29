import SwiftUI
import UIKit
import CryptoKit

// MARK: - Batch 3 · Sicurezza e privacy (10 funzioni)

struct LabBatch3Section: View {
    var body: some View {
        LabGroup(title: "3 · Sicurezza e privacy") {
            LabLink(icon: "lock.doc.fill", title: "Cassaforte note", subtitle: "Note cifrate sul dispositivo") { LabVaultView() }
            LabDivider()
            LabLink(icon: "checkmark.shield.fill", title: "Audit protezioni", subtitle: "Punteggio e consigli concreti") { LabPasswordAuditView() }
            LabDivider()
            LabLink(icon: "rectangle.on.rectangle.slash", title: "Schermata privacy", subtitle: "Cosa si vede nel multitasking") { LabPrivacyScreenView() }
            LabDivider()
            LabLink(icon: "hand.raised.slash.fill", title: "Codice di coercizione", subtitle: "Apre un portafoglio vuoto") { LabDuressView() }
            LabDivider()
            LabLink(icon: "iphone.gen3", title: "Dispositivi", subtitle: "Sessioni e revoca accesso") { LabSessionsView() }
            LabDivider()
            LabLink(icon: "link.badge.plus", title: "Anti-phishing", subtitle: "Controlla un indirizzo prima di pagare") { LabPhishingCheckView() }
            LabDivider()
            LabLink(icon: "doc.on.clipboard.fill", title: "Appunti protetti", subtitle: "Copia che si cancella da sola") { LabSecureClipboardView() }
            LabDivider()
            LabLink(icon: "clock.badge.xmark", title: "Conservazione dati", subtitle: "Elimina i pagamenti vecchi") { LabRetentionView() }
            LabDivider()
            LabLink(icon: "checkmark.seal.fill", title: "Verifica integrità", subtitle: "Impronta digitale dei tuoi dati") { LabIntegrityView() }
            LabDivider()
            LabLink(icon: "lifepreserver.fill", title: "Kit di recupero", subtitle: "Istruzioni e codice da conservare") { LabRecoveryKitView() }
        }
    }
}

// MARK: Cassaforte cifrata

enum LabVault {
    private static var key: SymmetricKey {
        let identifier = UIDevice.current.identifierForVendor?.uuidString ?? "abt-device"
        let digest = SHA256.hash(data: Data(("abt.vault." + identifier).utf8))
        return SymmetricKey(data: Data(digest))
    }

    static func seal(_ text: String) -> String? {
        guard let data = text.data(using: .utf8),
              let sealed = try? AES.GCM.seal(data, using: key),
              let combined = sealed.combined else { return nil }
        return combined.base64EncodedString()
    }

    static func open(_ value: String) -> String? {
        guard let data = Data(base64Encoded: value),
              let box = try? AES.GCM.SealedBox(combined: data),
              let clear = try? AES.GCM.open(box, using: key) else { return nil }
        return String(data: clear, encoding: .utf8)
    }
}

// MARK: 21 · Cassaforte note

struct LabVaultView: View {
    @State private var title = ""
    @State private var bodyText = ""
    @State private var entries: [String] = Lab.list("vaultNotes")
    @State private var revealed = false

    var body: some View {
        LabScreen(title: "Cassaforte note", subtitle: "Le note sono cifrate con AES-GCM e restano solo su questo iPhone.") {
            LabBox(title: "Nuova nota", icon: "lock.doc.fill") {
                LabField(title: "Titolo", text: $title, placeholder: "Seed, promemoria…")
                LabField(title: "Contenuto", text: $bodyText, placeholder: "Scrivi qui il testo da proteggere")
                LabButton(title: "Cifra e salva", icon: "lock.fill", enabled: !title.isEmpty && !bodyText.isEmpty) {
                    if let sealed = LabVault.seal(bodyText) {
                        let entry = title + "|" + sealed
                        entries.insert(entry, at: 0)
                        Lab.setList(entries, "vaultNotes")
                        title = ""
                        bodyText = ""
                        Haptics.success()
                    }
                }
            }

            LabBox(title: "Note · \(entries.count)", icon: "tray.full.fill") {
                Toggle(isOn: $revealed) {
                    Text("Mostra il contenuto")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                if entries.isEmpty { LabEmpty(text: "Nessuna nota cifrata.") }
                ForEach(Array(entries.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            LabSmallButton(title: "", icon: "trash", tint: Palette.negative) {
                                var copy = entries
                                copy.remove(at: pair.offset)
                                entries = copy
                                Lab.setList(copy, "vaultNotes")
                            }
                        }
                        Text(revealed ? (LabVault.open(parts.count > 1 ? parts[1] : "") ?? "—") : "••••••••••••")
                            .font(.system(size: 11, design: revealed ? .default : .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 8)
                    if pair.offset < entries.count - 1 { LabDivider() }
                }
            }

            InlineBanner(kind: .info, message: "La chiave è derivata dall'identificativo del dispositivo: senza questo iPhone le note non si aprono.")
        }
    }
}

// MARK: 22 · Audit protezioni

struct LabPasswordAuditView: View {
    @EnvironmentObject private var store: AppStore

    private var checks: [(String, Bool, String)] {
        return [
            ("Face ID o codice biometrico", store.faceIDEnabled, "Attiva la biometria nelle impostazioni."),
            ("PIN pagamenti", store.hasPaymentPIN, "Un PIN separato protegge i pagamenti."),
            ("Blocco automatico", store.lockDelay > 0, "Imposta un blocco dopo l'inattività."),
            ("Saldi nascosti di default", store.hideBalances, "Utile quando sei in pubblico."),
            ("Avviso screenshot", store.screenshotNotice, "Ti avvisa se qualcuno cattura lo schermo."),
            ("Cassaforte note usata", !Lab.list("vaultNotes").isEmpty, "Cifra i dati più sensibili nella cassaforte.")
        ]
    }

    private var score: Int {
        let passed = checks.filter { $0.1 }.count
        return Int(Double(passed) / Double(checks.count) * 100)
    }

    var body: some View {
        LabScreen(title: "Audit protezioni", subtitle: "Un punteggio onesto su ciò che è attivo in questo momento.") {
            LabBox(title: "Punteggio", icon: "gauge.with.needle.fill") {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(score)")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(score >= 80 ? Palette.positive : (score >= 50 ? Color(hex: 0xFFB020) : Palette.negative))
                    Text("/ 100")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text(score >= 80 ? "Ottimo" : (score >= 50 ? "Da migliorare" : "Debole"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                }
                LabBar(ratio: Double(score) / 100, tint: score >= 80 ? Palette.positive : Color(hex: 0xFFB020), height: 8)
            }

            LabBox(title: "Controlli", icon: "checkmark.shield.fill") {
                ForEach(Array(checks.enumerated()), id: \.offset) { pair in
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: pair.element.1 ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 14))
                            .foregroundStyle(pair.element.1 ? Palette.positive : Palette.textTertiary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.0)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            if !pair.element.1 {
                                Text(pair.element.2)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 6)
                }
            }

            LabBox(title: "Azioni rapide", icon: "bolt.fill") {
                LabButton(title: store.hideBalances ? "Mostra i saldi" : "Nascondi i saldi", icon: "eye.slash.fill") {
                    store.toggleHidden()
                }
                LabButton(title: store.faceIDEnabled ? "Disattiva biometria" : "Attiva biometria", icon: Biometrics.icon, tint: Palette.cardAlt) {
                    guard Biometrics.available else { return }
                    store.setFaceIDEnabled(!store.faceIDEnabled)
                }
            }
        }
    }
}

// MARK: 23 · Schermata privacy

struct LabPrivacyScreenView: View {
    @EnvironmentObject private var store: AppStore
    @State private var mode = Int(Lab.number("privacyMode"))
    @State private var notice = Lab.flag("privacyNotice")

    private let modes = ["Nessuna", "Sfocatura", "Logo ABT", "Saldo nascosto"]

    var body: some View {
        LabScreen(title: "Schermata privacy", subtitle: "Decidi cosa mostra l'app quando la lasci nel multitasking.") {
            LabBox(title: "Anteprima", icon: "rectangle.on.rectangle.slash") {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Palette.cardAlt)
                        .frame(height: 150)
                    switch mode {
                    case 1:
                        VStack(spacing: 8) {
                            Circle().fill(Palette.textTertiary.opacity(0.5)).frame(width: 54, height: 54)
                            Capsule().fill(Palette.textTertiary.opacity(0.4)).frame(width: 120, height: 10)
                            Capsule().fill(Palette.textTertiary.opacity(0.25)).frame(width: 80, height: 9)
                        }
                        .blur(radius: 7)
                    case 2:
                        VStack(spacing: 10) {
                            ABTLogoMark(size: 52)
                            Text("ABT Wallet")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                    case 3:
                        VStack(spacing: 6) {
                            Text("••••••")
                                .font(.system(size: 28, weight: .heavy, design: .rounded))
                                .foregroundStyle(Palette.text)
                            Text("Contenuto protetto")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    default:
                        VStack(spacing: 6) {
                            Text(Fmt.fiat(store.totalValue))
                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundStyle(Palette.text)
                            Text("Anteprima normale")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                }
            }

            LabBox(title: "Modalità", icon: "slider.horizontal.3") {
                ForEach(Array(modes.enumerated()), id: \.offset) { pair in
                    Button {
                        mode = pair.offset
                        Lab.setNumber(Double(pair.offset), "privacyMode")
                    } label: {
                        HStack {
                            Text(pair.element)
                                .font(.system(size: 13, weight: mode == pair.offset ? .semibold : .regular))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Image(systemName: mode == pair.offset ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 14))
                                .foregroundStyle(mode == pair.offset ? Palette.accent : Palette.textTertiary)
                        }
                        .padding(.vertical, 9)
                    }
                    .buttonStyle(ABTPressableStyle())
                    if pair.offset < modes.count - 1 { LabDivider() }
                }
                LabDivider()
                Toggle(isOn: Binding(
                    get: { notice },
                    set: { value in
                        notice = value
                        Lab.setFlag(value, "privacyNotice")
                        store.setScreenshotNotice(value)
                    }
                )) {
                    Text("Avviso screenshot")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                .padding(.vertical, 6)
            }
        }
    }
}

// MARK: 24 · Codice di coercizione

struct LabDuressView: View {
    @EnvironmentObject private var store: AppStore
    @State private var pin = ""
    @State private var test = ""
    @State private var message: String?
    @State private var hasCode = Keychain.hasPassword(for: "duress")

    var body: some View {
        LabScreen(title: "Codice di coercizione", subtitle: "Un secondo codice che apre un portafoglio vuoto invece del tuo.") {
            LabBox(title: "Imposta", icon: "hand.raised.slash.fill") {
                LabField(title: "Codice di coercizione", text: $pin, placeholder: "4-8 cifre", keyboard: .numberPad, secure: true)
                LabButton(title: hasCode ? "Sostituisci codice" : "Salva codice", icon: "lock.fill", enabled: pin.count >= 4) {
                    Keychain.savePassword(pin, for: "duress")
                    hasCode = true
                    pin = ""
                    message = "Codice salvato nel Portachiavi."
                    Haptics.success()
                }
                if hasCode {
                    LabSmallButton(title: "Elimina codice", icon: "trash", tint: Palette.negative) {
                        Keychain.deletePassword(for: "duress")
                        hasCode = false
                        message = "Codice rimosso."
                    }
                }
            }

            if hasCode {
                LabBox(title: "Prova", icon: "key.fill") {
                    LabField(title: "Inserisci il codice", text: $test, placeholder: "••••", keyboard: .numberPad, secure: true)
                    LabButton(title: "Verifica", icon: "checkmark", enabled: test.count >= 4) {
                        if Keychain.verify(test, for: "duress") {
                            message = "Codice valido: in una versione reale l'app mostrerebbe il portafoglio esca."
                            Haptics.warning()
                        } else {
                            message = "Codice errato."
                        }
                        test = ""
                    }
                }
            }

            LabBox(title: "Come funziona", icon: "info.circle.fill") {
                LabNote(text: "Il codice non cancella nulla: serve come segnale di emergenza. Se lo inserisci all'apertura, l'app può nascondere saldi, posizioni e pagamenti mostrando solo una vista vuota. Il codice vero resta nel Portachiavi e non viene mai scritto nel file dei dati.")
            }

            if let message {
                InlineBanner(kind: .info, message: message)
            }
        }
    }
}

// MARK: 25 · Dispositivi

struct LabSessionsView: View {
    @State private var sessions: [String] = Lab.list("sessions")
    @State private var current = UIDevice.current.name

    var body: some View {
        LabScreen(title: "Dispositivi", subtitle: "Le sessioni che hanno aperto questo portafoglio locale.") {
            LabBox(title: "Questo iPhone", icon: "iphone.gen3") {
                LabRow(title: current, subtitle: UIDevice.current.systemName + " " + UIDevice.current.systemVersion, trailing: "Attivo", icon: "checkmark.circle.fill", tint: Palette.positive)
                LabSmallButton(title: "Registra sessione", icon: "plus") {
                    let entry = current + "|" + LabDate.stamp()
                    if !sessions.contains(where: { $0.hasPrefix(current + "|") }) {
                        sessions.insert(entry, at: 0)
                        Lab.setList(sessions, "sessions")
                    }
                }
            }

            LabBox(title: "Storico · \(sessions.count)", icon: "clock.arrow.circlepath") {
                if sessions.isEmpty { LabEmpty(text: "Nessuna sessione registrata.") }
                ForEach(Array(sessions.enumerated()), id: \.offset) { pair in
                    let parts = pair.element.components(separatedBy: "|")
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parts.count > 0 ? parts[0] : "")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(parts.count > 1 ? parts[1] : "")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        LabSmallButton(title: "Revoca", icon: "xmark", tint: Palette.negative) {
                            var copy = sessions
                            copy.remove(at: pair.offset)
                            sessions = copy
                            Lab.setList(copy, "sessions")
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < sessions.count - 1 { LabDivider() }
                }
            }

            InlineBanner(kind: .info, message: "ABT Wallet non ha sessioni remote: questa lista è un registro locale delle aperture.")
        }
    }
}

// MARK: 26 · Anti-phishing

struct LabPhishingCheckView: View {
    @State private var address = ""
    @State private var chain: Chain = .ethereum
    @State private var result: [String] = []

    private func analyze() -> [String] {
        let clean = address.trimmingCharacters(in: .whitespacesAndNewlines)
        var lines: [String] = []
        if clean.isEmpty {
            return ["Inserisci un indirizzo."]
        }
        switch chain {
        case .bitcoin:
            let valid = (clean.hasPrefix("bc1") || clean.hasPrefix("1") || clean.hasPrefix("3")) && clean.count >= 26 && clean.count <= 62
            lines.append(valid ? "OK · Formato Bitcoin plausibile" : "Attenzione · Un indirizzo Bitcoin inizia con bc1, 1 o 3")
        case .solana:
            let valid = clean.count >= 32 && clean.count <= 44 && !clean.contains("0") && !clean.contains("O") && !clean.contains("I")
            lines.append(valid ? "OK · Formato Solana plausibile" : "Attenzione · Base58 di 32-44 caratteri, senza 0/O/I")
        default:
            let valid = clean.hasPrefix("0x") && clean.count == 42 && clean.dropFirst(2).allSatisfy { $0.isHexDigit }
            lines.append(valid ? "OK · Formato EVM corretto" : "Attenzione · Un indirizzo EVM è 0x + 40 caratteri esadecimali")
        }
        if clean.lowercased() != clean && clean.uppercased() != clean && chain.isEVM {
            lines.append("OK · Maiuscole miste: checksum presente")
        }
        if clean.contains(" ") {
            lines.append("Attenzione · L'indirizzo contiene spazi")
        }
        if clean.count > 0 && Set(clean).count < 5 {
            lines.append("Attenzione · Sequenza troppo ripetitiva: possibile esca")
        }
        lines.append("Suggerimento · Verifica i primi e gli ultimi 4 caratteri con la controparte")
        return lines
    }

    var body: some View {
        LabScreen(title: "Anti-phishing", subtitle: "Controlla la forma di un indirizzo prima di inviare fondi.") {
            LabBox(title: "Indirizzo", icon: "link.badge.plus") {
                Picker("Rete", selection: $chain) {
                    ForEach(Chain.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                LabField(title: "Indirizzo", text: $address, placeholder: chain.placeholder)
                LabButton(title: "Analizza", icon: "magnifyingglass", enabled: !address.isEmpty) {
                    result = analyze()
                    Haptics.tap()
                }
            }

            if !result.isEmpty {
                LabBox(title: "Risultato", icon: "checklist") {
                    ForEach(Array(result.enumerated()), id: \.offset) { pair in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: pair.element.hasPrefix("OK") ? "checkmark.circle.fill" : (pair.element.hasPrefix("Attenzione") ? "exclamationmark.triangle.fill" : "info.circle.fill"))
                                .font(.system(size: 12))
                                .foregroundStyle(pair.element.hasPrefix("OK") ? Palette.positive : (pair.element.hasPrefix("Attenzione") ? Palette.negative : Palette.accentBright))
                            Text(pair.element)
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }

            LabBox(title: "Consiglio", icon: "lightbulb.fill") {
                LabNote(text: "Un indirizzo valido non basta: truffatori usano indirizzi simili. Invia sempre una piccola prova prima dell'importo completo.")
            }
        }
    }
}

// MARK: 27 · Appunti protetti

struct LabSecureClipboardView: View {
    @State private var text = ""
    @State private var seconds = 60
    @State private var copiedAt: Date?

    var body: some View {
        LabScreen(title: "Appunti protetti", subtitle: "Copia dati sensibili e lascia che gli appunti si svuotino da soli.") {
            LabBox(title: "Contenuto", icon: "doc.on.clipboard.fill") {
                LabField(title: "Testo da copiare", text: $text, placeholder: "Chiave, indirizzo, codice…")
                HStack {
                    Text("Cancella dopo")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Picker("Secondi", selection: $seconds) {
                        Text("15 s").tag(15)
                        Text("30 s").tag(30)
                        Text("60 s").tag(60)
                        Text("5 min").tag(300)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 220)
                }
                LabButton(title: "Copia e proteggi", icon: "lock.doc.fill", enabled: !text.isEmpty) {
                    LabClipboard.copyTemporarily(text, seconds: seconds)
                    copiedAt = Date()
                }
            }

            if let copiedAt {
                LabBox(title: "Attivo", icon: "timer") {
                    LabRow(title: "Copiato alle " + Fmt.time(copiedAt), subtitle: "Si cancella dopo \(seconds) secondi", trailing: "In corso", tint: Palette.positive)
                    LabNote(text: "Chiudi l'app: la cancellazione avviene comunque in background finché il sistema lo consente.")
                }
            }

            LabBox(title: "Perché serve", icon: "info.circle.fill") {
                LabNote(text: "Gli appunti sono condivisi tra le app: un indirizzo copiato può essere letto da altre app. La cancellazione automatica riduce la finestra di esposizione.")
            }
        }
    }
}

// MARK: 28 · Conservazione dati

struct LabRetentionView: View {
    @EnvironmentObject private var store: AppStore
    @State private var days = Int(Lab.number("retentionDays") == 0 ? 180 : Lab.number("retentionDays"))
    @State private var message: String?

    private var oldPayments: [PaymentRecord] {
        let limit = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return store.payments.filter { $0.date < limit }
    }

    var body: some View {
        LabScreen(title: "Conservazione dati", subtitle: "Elimina automaticamente i pagamenti più vecchi di una soglia scelta da te.") {
            LabBox(title: "Soglia", icon: "clock.badge.xmark") {
                HStack {
                    Text("Mantieni")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $days, in: 30...3650, step: 30) {
                        Text("\(days) giorni")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                }
                LabStatRow {
                    LabStat(label: "Pagamenti totali", value: "\(store.payments.count)")
                    LabStat(label: "Da eliminare", value: "\(oldPayments.count)", tint: oldPayments.isEmpty ? Palette.text : Palette.negative)
                    LabStat(label: "Conservati", value: "\(store.payments.count - oldPayments.count)", tint: Palette.positive)
                }
            }

            LabBox(title: "Pulizia", icon: "trash.fill") {
                LabButton(title: "Elimina \(oldPayments.count) pagamenti", icon: "trash", tint: Palette.negative, enabled: !oldPayments.isEmpty) {
                    store.payments = store.payments.filter { $0.date >= (Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()) }
                    store.persist()
                    Lab.setNumber(Double(days), "retentionDays")
                    message = "Pagamenti vecchi eliminati."
                    Haptics.success()
                }
                LabButton(title: "Salva solo la soglia", icon: "checkmark", tint: Palette.cardAlt) {
                    Lab.setNumber(Double(days), "retentionDays")
                    message = "Soglia salvata: \(days) giorni."
                }
            }

            if let message {
                InlineBanner(kind: .success, message: message)
            }
            InlineBanner(kind: .info, message: "L'eliminazione è definitiva e non tocca posizioni, liquidità o carte.")
        }
    }
}

// MARK: 29 · Verifica integrità

struct LabIntegrityView: View {
    @EnvironmentObject private var store: AppStore
    @State private var sealed = Lab.text("dataSeal")
    @State private var status = ""

    private var fingerprint: String {
        var parts: [String] = [store.profile.username, store.profile.email, String(store.positions.count), String(store.cashEntries.count)]
        for payment in store.payments.prefix(50) {
            parts.append(payment.symbol + String(format: "%.4f", payment.amount) + LabDate.stamp(payment.date))
        }
        return LabGen.hash(parts.joined(separator: "|"))
    }

    var body: some View {
        LabScreen(title: "Verifica integrità", subtitle: "Un'impronta SHA-256 dei dati principali, salvata come riferimento.") {
            LabBox(title: "Impronta attuale", icon: "checkmark.seal.fill") {
                Text(String(fingerprint.prefix(32)).uppercased())
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LabButton(title: sealed.isEmpty ? "Salva impronta" : "Aggiorna impronta", icon: "seal.fill") {
                    sealed = fingerprint
                    Lab.setText(fingerprint, "dataSeal")
                    status = "Impronta salvata."
                }
                if !sealed.isEmpty {
                    LabButton(title: "Confronta", icon: "arrow.left.arrow.right", tint: sealed == fingerprint ? Palette.positive : Color(hex: 0xFFB020)) {
                        status = sealed == fingerprint ? "Dati invariati: impronta identica." : "I dati sono cambiati rispetto all'impronta salvata."
                    }
                }
            }

            if !status.isEmpty {
                InlineBanner(kind: status.hasPrefix("Dati invariati") ? .success : .info, message: status)
            }

            LabBox(title: "Cosa viene incluso", icon: "list.bullet.clipboard") {
                LabRow(title: "Profilo", trailing: "nome + email")
                LabDivider()
                LabRow(title: "Posizioni", trailing: "\(store.positions.count)")
                LabDivider()
                LabRow(title: "Liquidità", trailing: "\(store.cashEntries.count) movimenti")
                LabDivider()
                LabRow(title: "Pagamenti", trailing: "ultimi 50")
            }
        }
    }
}

// MARK: 30 · Kit di recupero

struct LabRecoveryKitView: View {
    @EnvironmentObject private var store: AppStore

    private var codeHint: String {
        let email = store.profile.email
        guard !email.isEmpty else { return "Nessuna email impostata sul profilo" }
        let name = store.profile.username.isEmpty ? "utente" : store.profile.username
        return "Email profilo: " + email + "\nCodice di recupero: ABT-" + LabGen.shortHash(name + email)
    }

    private var kit: String {
        return [
            "ABT WALLET · KIT DI RECUPERO",
            "Generato: " + LabDate.stamp(),
            "",
            "1. Conserva questo testo in un posto sicuro, non in foto.",
            "2. Il codice di accesso non è recuperabile: se lo dimentichi serve il kit.",
            "3. Senza il file abt-tracker.json i dati non tornano: usa Backup nelle impostazioni.",
            "",
            codeHint,
            "",
            "Posizioni: \(store.positions.count) · Pagamenti: \(store.payments.count)",
            "Impronta dati: " + String(LabGen.hash(store.profile.email + store.profile.username).prefix(24)).uppercased()
        ].joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Kit di recupero", subtitle: "Istruzioni e riferimenti da conservare fuori dall'iPhone.") {
            LabBox(title: "Anteprima", icon: "lifepreserver.fill") {
                Text(kit)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                LabSmallButton(title: "Copia kit", icon: "doc.on.doc") {
                    LabClipboard.copy(kit)
                }
                LabShareRow(text: kit, label: "Condividi")
                Spacer()
            }
            InlineBanner(kind: .error, message: "Non condividere il kit con nessuno: chi lo legge può capire come accedere al tuo portafoglio.")
        }
    }
}
