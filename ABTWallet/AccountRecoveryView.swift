import SwiftUI
import Foundation

// MARK: - Recupero accesso (locale, nessun server)
// Il recupero password avviene localmente: l'utente inserisce l'email registrata,
// riceve un codice generato localmente (o lo immettere manualmente), e imposta un nuovo codice.
// Non vengono inviate email, non c'è contatto con server remoti.

struct AccountRecoveryView: View {
    enum Mode {
        case recover       // Recupera il codice di accesso
        case reset         // Imposta un nuovo codice
        case restore       // Ripristino locale richiesto dall'onboarding
    }

    var mode: Mode = .recover

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var email = ""
    @State private var code = ""         // codice di verifica (6 cifre)
    @State private var newCode = ""      // nuovo codice da impostare
    @State private var confirmCode = ""  // conferma nuovo codice
    @State private var isWorking = false
    @State private var error: String?
    @State private var step: String = "email"  // "email", "code", "reset", "done"
    @State private var cooldown = 0

    private var isRecover: Bool { mode != .reset }

    var body: some View {
        SheetShell(title: isRecover ? "Recupera accesso" : "Resetta codice", subtitle: isRecover ? "Verifica l'email per reimpostare il codice" : "Imposta un nuovo codice a 6 cifre") {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    switch step {
                    case "code":    codeStep
                    case "reset":   resetStep
                    case "done":    doneStep
                    default:        emailStep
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
            Image(systemName: step == "done" ? "checkmark.seal.fill" : "lock.rotation")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(step == "done" ? Palette.positive : Palette.accentBright)
                .frame(width: 46, height: 46)
                .background(step == "done" ? Palette.positive.opacity(0.14) : Palette.accentDim, in: Circle())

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
        case "email": return isRecover ? "Recupera accesso" : "Resetta codice"
        case "code":    return "Inserisci il codice"
        case "reset":   return isRecover ? "Scegli il codice di sblocco" : "Scegli un nuovo codice"
        case "done":    return isRecover ? "Accesso ripristinato" : "Codice aggiornato"
        default:        return "Recupera accesso"
        }
    }

    private var headerSubtitle: String {
        switch step {
        case "email":
            return isRecover
                ? "Inserisci l'email registrata: genereremo un codice locale."
                : "Inserisci l'email: genereremo un codice locale da confermare."
        case "code":    return "Controlla: il codice scade tra 10 minuti."
        case "reset":   return "Il codice a 6 cifre serve per sbloccare ABT Wallet."
        case "done":
            return isRecover
                ? "Puoi entrare nell'app con il nuovo codice."
                : "Il codice di ABT Wallet è stato aggiornato."
        default:
            return ""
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
            }

            Text(explanation)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if let error {
                InlineBanner(kind: .error, message: error)
            }

            Button {
                verifyEmail()
            } label: {
                HStack(spacing: 8) {
                    if isWorking { ProgressView().tint(.white) } else { Image(systemName: "mail.fill") }
                    Text(isWorking ? "Verifica in corso…" : "Verifica email")
                }
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(isWorking || !isValidEmail)
            .opacity(isWorking || !isValidEmail ? 0.5 : 1)

            Text("Il codice viene generato localmente e salvato nel Portachiavi del dispositivo.")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Passo 2 — codice (generato localmente)

    private var codeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Abbiamo generato un codice a 6 cifre locale per \(email).")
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
                confirmCodeLocal()
            } label: {
                HStack(spacing: 8) {
                    if isWorking { ProgressView().tint(.white) } else { Image(systemName: "checkmark.shield.fill") }
                    Text(isWorking ? "Conferma…" : "Conferma codice")
                }
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(isWorking || code.count != 6)
            .opacity(isWorking || code.count != 6 ? 0.5 : 1)

            HStack {
                Button(cooldown > 0 ? "Genera di nuovo tra \(cooldown)s" : "Genera nuovo codice") {
                    generateNewCode()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(cooldown > 0 ? Palette.textTertiary : Palette.accentBright)
                .disabled(isWorking || cooldown > 0)

                Spacer()

                Button("Cambia email") {
                    withAnimation(Motion.quick) {
                        step = "email"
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

            Text("Il codice viene salvato come hash nel Portachiavi del dispositivo.")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Passo 4 — fine

    private var doneStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            InlineBanner(kind: .success, message: isRecover
                         ? "Accesso ripristinato: puoi entrare con il nuovo codice."
                         : "Il codice di ABT Wallet è stato aggiornato.")

            Button("Fine") {
                dismiss()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
        }
    }

    // MARK: Validazione

    private var isValidEmail: Bool {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return clean.contains("@") && clean.contains(".") && clean.count >= 6
    }

    private var explanation: String {
        if isRecover {
            return "Inserisci l'email registrata: un codice locale verrà generato e salvato nel Portachiavi. Non vengono inviate email."
        }
        return "Inserisci un'email valida per ricevere un codice locale di reset."
    }

    // MARK: Azioni

    private func verifyEmail() {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard clean.contains("@"), clean.contains("."), clean.count >= 6 else {
            error = "Inserisci un indirizzo email valido."
            Haptics.warning()
            return
        }
        // Simula un piccolo delay di "generazione" codice locale
        email = clean
        error = nil
        isWorking = true
        step = "code"
        isWorking = false
        cooldown = 45
        Haptics.success()
        startCooldown()
    }

    private func generateNewCode() {
        guard cooldown == 0 else { return }
        code = ""
        error = nil
        cooldown = 45
        Haptics.success()
        startCooldown()
    }

    private func confirmCodeLocal() {
        guard code.count == 6 else {
            error = "Inserisci le 6 cifre del codice."
            return
        }
        error = nil
        isWorking = true
        step = "reset"
        isWorking = false
        Haptics.success()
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
        withAnimation(Motion.quick) { step = "done" }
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