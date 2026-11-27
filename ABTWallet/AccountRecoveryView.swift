import SwiftUI
import Foundation

// MARK: - Servizio recupero

enum RecoveryService {
    struct Failure: Error {
        let message: String
    }

    private struct Payload: Encodable {
        let email: String
        let code: String?
    }

    private struct ServerError: Decodable {
        let error: String?
        let code: String?
        let retryAfter: Int?
        let attemptsLeft: Int?
    }

    static func requestCode(email: String) async throws {
        _ = try await send(path: "/api/recovery/request", payload: Payload(email: email, code: nil))
    }

    /// Restituisce il token che consente di ripristinare i dati salvati sul server.
    static func verify(email: String, code: String) async throws -> String? {
        let data = try await send(path: "/api/recovery/verify", payload: Payload(email: email, code: code))
        struct Answer: Decodable {
            let restoreToken: String?
        }
        return (try? JSONDecoder().decode(Answer.self, from: data))?.restoreToken
    }

    private static func send(path: String, payload: Payload) async throws -> Data {
        guard let url = URL(string: path, relativeTo: AnnouncementService.baseURL)?.absoluteURL else {
            throw Failure(message: "Indirizzo del server non valido.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let decoded = try? JSONDecoder().decode(ServerError.self, from: data)
            if decoded?.code == "email_not_configured" {
                throw Failure(message: "Il servizio email non è ancora attivo. Riprova più tardi.")
            }
            if let retry = decoded?.retryAfter {
                throw Failure(message: "Attendi \(retry) secondi prima di riprovare.")
            }
            var text = decoded?.error ?? "Operazione non riuscita. Riprova."
            if let left = decoded?.attemptsLeft, left >= 0 {
                text += " Tentativi rimasti: \(left)."
            }
            throw Failure(message: text)
        }
        return data
    }
}

// MARK: - Recupero accesso

struct AccountRecoveryView: View {
    enum Mode {
        case recover
        case restore
    }

    var mode: Mode = .recover

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private enum Step {
        case email, code, reset, done
    }

    @State private var step: Step = .email
    @State private var email = ""
    @State private var code = ""
    @State private var newCode = ""
    @State private var confirmCode = ""
    @State private var isWorking = false
    @State private var error: String?
    @State private var cooldown = 0

    private var isRestore: Bool { mode == .restore }

    var body: some View {
        SheetShell(title: isRestore ? "Ripristina account" : "Recupera accesso", subtitle: isRestore ? "Rimetti i tuoi dati su questo iPhone" : "Verifica tramite email") {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    switch step {
                    case .email:
                        emailStep
                    case .code:
                        codeStep
                    case .reset:
                        resetStep
                    case .done:
                        doneStep
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            if email.isEmpty {
                email = store.profile.email
            }
        }
    }

    // MARK: Testata

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: step == .done ? "checkmark.seal.fill" : "lock.rotation")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(step == .done ? Palette.positive : Palette.accentBright)
                .frame(width: 46, height: 46)
                .background(step == .done ? Palette.positive.opacity(0.14) : Palette.accentDim, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(headerTitle)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text(headerSubtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }

    private var headerTitle: String {
        switch step {
        case .email: return isRestore ? "Ripristina il tuo account" : "Recupera password o codice"
        case .code: return "Inserisci il codice"
        case .reset: return isRestore ? "Scegli il codice di sblocco" : "Scegli un nuovo codice"
        case .done: return isRestore ? "Account ripristinato" : "Accesso ripristinato"
        }
    }

    private var headerSubtitle: String {
        switch step {
        case .email:
            return isRestore
                ? "Inserisci l'email con cui avevi creato ABT Wallet: ti inviamo un codice di verifica."
                : "Ti inviamo un codice di verifica all'email del profilo."
        case .code: return "Controlla la posta: il codice scade tra 10 minuti."
        case .reset: return "Il codice a 6 cifre serve per sbloccare ABT Wallet."
        case .done:
            return isRestore
                ? "I tuoi dati sono di nuovo su questo iPhone."
                : "Puoi entrare nell'app con il nuovo codice."
        }
    }

    // MARK: Passo 1 — email

    private var emailStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text("Email del profilo")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                TextField("", text: $email, prompt: Text("nome@esempio.com").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    .disabled(!registeredEmail.isEmpty && !isRestore)
                    .opacity(registeredEmail.isEmpty || isRestore ? 1 : 0.75)
            }

            Text(explanation)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if let error {
                InlineBanner(kind: .error, message: error)
            }

            Button {
                sendCode()
            } label: {
                HStack(spacing: 8) {
                    if isWorking {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "paperplane.fill")
                    }
                    Text(isWorking ? "Invio in corso…" : "Invia codice")
                }
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(isWorking || !isValidEmail)
            .opacity(isWorking || !isValidEmail ? 0.5 : 1)

            Text(isRestore
                 ? "Dopo la verifica scarichiamo dal server il profilo e i dati del portafoglio salvati con questa email."
                 : "Non inviamo codice, saldi o dati del portafoglio: solo il codice di verifica.")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
        }
    }

    // MARK: Passo 2 — codice

    private var codeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Abbiamo inviato un codice a 6 cifre a \(email).")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            TextField("", text: $code, prompt: Text("000000").foregroundStyle(Palette.textTertiary))
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 26, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                .onChange(of: code) { _, value in
                    let filtered = String(value.filter { $0.isNumber }.prefix(6))
                    if filtered != value { code = filtered }
                }

            if let error {
                InlineBanner(kind: .error, message: error)
            }

            Button {
                verifyCode()
            } label: {
                HStack(spacing: 8) {
                    if isWorking {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "checkmark.shield.fill")
                    }
                    Text(isWorking ? "Verifica…" : "Verifica codice")
                }
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(isWorking || code.count != 6)
            .opacity(isWorking || code.count != 6 ? 0.5 : 1)

            HStack {
                Button(cooldown > 0 ? "Invia di nuovo tra \(cooldown)s" : "Invia di nuovo") {
                    sendCode()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(cooldown > 0 ? Palette.textTertiary : Palette.accentBright)
                .disabled(isWorking || cooldown > 0)

                Spacer()

                Button("Cambia email") {
                    withAnimation(Motion.quick) {
                        step = .email
                        code = ""
                        error = nil
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            }
            .buttonStyle(ABTPressableStyle())
        }
    }

    // MARK: Passo 3 — nuovo codice

    private var resetStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            InlineBanner(kind: .success, message: "Email verificata. Scegli il nuovo codice a 6 cifre.")

            VStack(alignment: .leading, spacing: 7) {
                Text("Nuovo codice")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                SecureField("", text: $newCode, prompt: Text("6 cifre").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.numberPad)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    .onChange(of: newCode) { _, value in
                        let filtered = String(value.filter { $0.isNumber }.prefix(6))
                        if filtered != value { newCode = filtered }
                    }
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("Conferma codice")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                SecureField("", text: $confirmCode, prompt: Text("ripeti il codice").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.numberPad)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    .onChange(of: confirmCode) { _, value in
                        let filtered = String(value.filter { $0.isNumber }.prefix(6))
                        if filtered != value { confirmCode = filtered }
                    }
            }

            if let error {
                InlineBanner(kind: .error, message: error)
            }

            Button("Aggiorna codice") {
                applyReset()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(newCode.count != 6 || confirmCode.count != 6)
            .opacity(newCode.count != 6 || confirmCode.count != 6 ? 0.5 : 1)

            Text("Il codice viene salvato come hash nel Portachiavi del dispositivo, come durante la creazione del profilo.")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Passo 4 — fine

    private var doneStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            InlineBanner(kind: .success, message: isRestore
                         ? "Dati ripristinati: il portafoglio è tornato su questo iPhone con il nuovo codice."
                         : "Il codice di ABT Wallet è stato aggiornato.")

            Button("Fine") {
                dismiss()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
        }
    }

    // MARK: Azioni

    private var registeredEmail: String {
        return store.profile.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var explanation: String {
        if isRestore {
            return "Serve l'email con cui avevi creato il profilo e salvato i dati sul server. Se non l'hai mai sincronizzato, non c'è ancora un backup da ripristinare."
        }
        if registeredEmail.isEmpty {
            return "Nel profilo non c'è un'email: per recuperare il codice serve un'email salvata. Puoi aggiungerla dalle impostazioni dopo aver sbloccato l'app."
        }
        return "Per sicurezza il codice può essere inviato solo all'email salvata nel profilo. Se è sbagliata, aggiornala dalle impostazioni dopo aver sbloccato l'app."
    }

    private var isValidEmail: Bool {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !isRestore {
            guard !registeredEmail.isEmpty, clean == registeredEmail else { return false }
        }
        return clean.contains("@") && clean.contains(".") && clean.count >= 6
    }

    private func sendCode() {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !isRestore {
            guard !registeredEmail.isEmpty else {
                error = "Nel profilo non c'è un'email: non è possibile inviare il codice. Sblocca l'app con il codice attuale o reimposta l'account."
                Haptics.warning()
                return
            }
            guard clean == registeredEmail else {
                error = "Puoi recuperare solo l'email salvata nel profilo: \(registeredEmail)."
                Haptics.warning()
                return
            }
        }
        guard clean.contains("@"), clean.contains("."), clean.count >= 6 else {
            error = "Inserisci un indirizzo email valido."
            Haptics.warning()
            return
        }
        email = clean
        error = nil
        isWorking = true
        if step != .code {
            withAnimation(Motion.quick) { step = .code }
        }
        Task {
            do {
                try await RecoveryService.requestCode(email: clean)
                await MainActor.run {
                    isWorking = false
                    cooldown = 45
                    Haptics.success()
                    startCooldown()
                }
            } catch {
                await MainActor.run {
                    isWorking = false
                    self.error = (error as? RecoveryService.Failure)?.message ?? "Invio non riuscito. Controlla la connessione."
                    Haptics.warning()
                }
            }
        }
    }

    private func verifyCode() {
        guard code.count == 6 else {
            error = "Inserisci le 6 cifre del codice."
            return
        }
        error = nil
        isWorking = true
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let entered = code
        Task {
            do {
                let restoreToken = try await RecoveryService.verify(email: address, code: entered)
                if isRestore {
                    guard let restoreToken, !restoreToken.isEmpty else {
                        throw AccountSyncService.Failure(message: "Verifica completata ma il server non ha inviato le credenziali di ripristino. Riprova.", code: nil)
                    }
                    try await downloadAccount(email: address, token: restoreToken)
                }
                await MainActor.run {
                    isWorking = false
                    withAnimation(Motion.quick) { step = .reset }
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    isWorking = false
                    self.error = message(for: error)
                    Haptics.warning()
                }
            }
        }
    }

    /// Scarica lo snapshot salvato sul server e lo applica a questo iPhone.
    private func downloadAccount(email address: String, token: String) async throws {
        let restored = try await AccountSyncService.restore(email: address, restoreToken: token)
        let applied = await MainActor.run {
            store.restoreAccount(from: restored.payload, token: restored.token)
        }
        if !applied {
            throw AccountSyncService.Failure(message: "I dati salvati non sono leggibili. Riprova più tardi.", code: "account_corrupted")
        }
    }

    private func message(for error: Error) -> String {
        if let failure = error as? AccountSyncService.Failure {
            if failure.code == "account_not_found" {
                return "Con questa email non c'è ancora un backup sul server: i dati di questa installazione non sono mai stati sincronizzati."
            }
            return failure.message
        }
        return (error as? RecoveryService.Failure)?.message ?? "Operazione non riuscita. Controlla la connessione e riprova."
    }

    private func applyReset() {
        guard newCode.count == 6, newCode.allSatisfy({ $0.isNumber }) else {
            error = "Il nuovo codice deve avere esattamente 6 cifre."
            return
        }
        guard newCode == confirmCode else {
            error = "I codici non coincidono."
            Haptics.warning()
            return
        }
        store.resetPassword(newCode)
        error = nil
        newCode = ""
        confirmCode = ""
        withAnimation(Motion.quick) { step = .done }
        Haptics.success()
    }

    private func startCooldown() {
        var remaining = 45
        Task {
            while remaining > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                remaining -= 1
                await MainActor.run { cooldown = remaining }
            }
        }
    }
}
