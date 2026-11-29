import SwiftUI
import PhotosUI
import UIKit

// MARK: - Onboarding

struct OnboardingView: View {
    @EnvironmentObject private var store: AppStore

    private enum Step {
        case welcome, profile, biometrics
    }

    @State private var step: Step = .welcome
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var error: String?
    @State private var avatarImage: UIImage?
    @State private var pickerItem: PhotosPickerItem?
    @State private var useFaceID = true
    @State private var showRestore = false

    var body: some View {
        Group {
            switch step {
            case .welcome:
                WelcomeStep(onContinue: {
                    withAnimation(.easeInOut(duration: 0.2)) { step = .profile }
                }, onRestore: {
                    showRestore = true
                })
            case .profile:
                profileForm
            case .biometrics:
                biometricsStep
            }
        }
        .abtScreen()
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showRestore) {
            AccountRecoveryView(mode: .restore)
                .environmentObject(store)
        }
    }

    private var profileForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                HStack {
                    Spacer()
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        avatarPicker
                    }
                    Spacer()
                }
                .padding(.vertical, 6)

                field(title: "Nome utente") {
                    TextField("", text: $username, prompt: Text("il tuo nome").foregroundStyle(Palette.textTertiary))
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Palette.text)
                }

                field(title: "Email") {
                    TextField("", text: $email, prompt: Text("La tua email").foregroundStyle(Palette.textTertiary))
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Palette.text)
                }

                field(title: "Codice a 6 cifre") {
                    SecureField("", text: $password, prompt: Text("6 cifre").foregroundStyle(Palette.textTertiary))
                        .keyboardType(.numberPad)
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundStyle(Palette.text)
                        .onChange(of: password) { _, value in
                            let filtered = String(value.filter { $0.isNumber }.prefix(6))
                            if filtered != value { password = filtered }
                        }
                }

                field(title: "Conferma codice") {
                    SecureField("", text: $confirm, prompt: Text("ripeti il codice").foregroundStyle(Palette.textTertiary))
                        .keyboardType(.numberPad)
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundStyle(Palette.text)
                        .onChange(of: confirm) { _, value in
                            let filtered = String(value.filter { $0.isNumber }.prefix(6))
                            if filtered != value { confirm = filtered }
                        }
                }

                if let error = error {
                    InlineBanner(kind: .error, message: error)
                }

                Button("Continua") {
                    validate()
                }
                .buttonStyle(ABTPrimaryButtonStyle())

                Text("Il codice resta sul dispositivo, salvato come hash nel Portachiavi di iOS. Non viene inviato da nessuna parte.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 24)
        }
        .onChange(of: pickerItem) { _, item in
            guard let item = item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    avatarImage = image
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CREA IL TUO PROFILO")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Palette.accentBright)
            Text("Come vuoi essere chiamato?")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Palette.text)
            Text("Servono nome, email e un codice a 6 cifre: nessuna frase di recupero, nessun wallet.")
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 10)
    }

    private var avatarPicker: some View {
        ZStack {
            if let image = avatarImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 92, height: 92)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Palette.cardAlt)
                    .frame(width: 92, height: 92)
                Image(systemName: "camera.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Palette.accent, in: Circle())
                .overlay(Circle().stroke(Palette.bg, lineWidth: 2))
        }
    }

    private func field<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            content()
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
        }
    }

    private func validate() {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.count < 2 {
            error = "Il nome utente deve avere almeno 2 caratteri."
            Haptics.warning()
            return
        }
        if !email.isEmpty && !email.contains("@") {
            error = "Inserisci un indirizzo email valido."
            Haptics.warning()
            return
        }
        if password.count != 6 || !password.allSatisfy({ $0.isNumber }) {
            error = "Il codice deve avere esattamente 6 cifre."
            Haptics.warning()
            return
        }
        if password != confirm {
            error = "I codici non coincidono."
            Haptics.warning()
            return
        }
        error = nil
        withAnimation(.easeInOut(duration: 0.2)) { step = .biometrics }
    }

    private var biometricsStep: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: Biometrics.icon)
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(Palette.accentBright)
            Text(Biometrics.available ? "Attiva \(Biometrics.label)?" : "Biometria non disponibile")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Palette.text)
                .padding(.top, 18)
            Text(Biometrics.available
                 ? "Sblocca ABT Wallet con \(Biometrics.label) invece di digitare il codice a 6 cifre. Puoi cambiare questa scelta dalle impostazioni."
                 : "Questo dispositivo non ha sensori biometrici configurati. Userai il codice a 6 cifre per sbloccare l'app.")
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
                .padding(.top, 8)
            Spacer()
            VStack(spacing: 10) {
                if Biometrics.available {
                    Button("Attiva \(Biometrics.label)") {
                        finish(withBiometrics: true)
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                }
                Button(Biometrics.available ? "Non ora" : "Continua") {
                    finish(withBiometrics: false)
                }
                .buttonStyle(ABTSecondaryButtonStyle())
            }
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 22)
    }

    private func finish(withBiometrics: Bool) {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let mail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        store.createProfile(username: name, email: mail, code: password, faceID: withBiometrics, avatar: avatarImage)
        if withBiometrics {
            Task {
                _ = await Biometrics.authenticate(reason: "Conferma l'attivazione di \(Biometrics.label)")
            }
        }
        Haptics.success()
    }
}

private struct WelcomeStep: View {
    var onContinue: () -> Void
    var onRestore: () -> Void

    private let features: [(String, String, String)] = [
        ("chart.line.uptrend.xyaxis", "Prezzi in tempo reale", "Dati di mercato CoinGecko aggiornati automaticamente."),
        ("wallet.pass", "Portafoglio vero", "Inserisci le posizioni che possiedi o collega un indirizzo pubblico."),
        ("faceid", "Protetto da \(Biometrics.label)", "Blocco all'avvio con \(Biometrics.label) e codice a 6 cifre."),
        ("flask.fill", "\(LabCatalog.total) funzioni nel Lab", "Budget, conti, import, fisco e connettori, con stato salvato sul dispositivo.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 20)
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Palette.accentGradient)
                    .frame(width: 84, height: 84)
                    .shadow(color: Palette.accent.opacity(0.4), radius: 26, y: 10)
                Text("A")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            Text("ABT Wallet")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Palette.text)
                .padding(.top, 22)
            Text("Il tuo portafoglio crittografico, con prezzi reali e dati veri.")
                .font(.system(size: 15))
                .foregroundStyle(Palette.textSecondary)
                .padding(.top, 8)
            Spacer(minLength: 20)
            VStack(alignment: .leading, spacing: 16) {
                ForEach(features.indices, id: \.self) { index in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: features[index].0)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 32, height: 32)
                            .background(Palette.accentDim, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(features[index].1)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(features[index].2)
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            Spacer(minLength: 24)
            Button("Inizia", action: onContinue)
                .buttonStyle(ABTPrimaryButtonStyle())

            Button("Ho già un account", action: onRestore)
                .buttonStyle(ABTSecondaryButtonStyle())
                .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
    }
}

// MARK: - Lock screen

struct LockView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("abt.code.configured") private var codeConfigured = false
    @State private var code = ""
    @State private var currentSecret = ""
    @State private var setupCode = ""
    @State private var setupConfirm = ""
    @State private var error: String?
    @State private var isAuthenticating = false
    @State private var showReset = false
    @State private var failedAttempts = UserDefaults.standard.integer(forKey: "abt.failed.unlocks")
    @State private var lockedUntil: Date?
    @State private var now = Date()
    @State private var showRecovery = false

    var body: some View {
        Group {
            if codeConfigured {
                unlockScreen
            } else {
                setupScreen
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { date in
            now = date
            if let until = lockedUntil, until <= date {
                lockedUntil = nil
                error = nil
            }
        }
        .alert("Ripartire da zero?", isPresented: $showReset) {
            Button("Elimina e ricomincia", role: .destructive) {
                store.resetAll()
                Haptics.success()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Verranno eliminati il profilo, il codice salvato e i dati di questo portafoglio sul dispositivo, così potrai creare un nuovo account.")
        }
        .sheet(isPresented: $showRecovery) {
            AccountRecoveryView().environmentObject(store)
        }
        .abtScreen()
        .preferredColorScheme(.dark)
        .onAppear {
            if codeConfigured && store.faceIDEnabled && Biometrics.available {
                authenticate()
            }
        }
    }

    private var unlockScreen: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 30)
            AvatarView(image: store.avatar, initials: store.initials, size: 74)
            Text(store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.text)
                .padding(.top, 14)
            Text(store.faceIDEnabled && Biometrics.available ? "Inserisci il codice a 6 cifre o usa \(Biometrics.label)" : "Inserisci il codice a 6 cifre")
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, 3)
                .padding(.horizontal, 24)

            VStack(spacing: 10) {
                SecureField("", text: $code, prompt: Text("Codice a 6 cifre").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    .onChange(of: code) { _, value in
                        let filtered = String(value.filter { $0.isNumber }.prefix(6))
                        if filtered != value { code = filtered }
                        if filtered.count == 6, lockoutRemaining == 0 { unlock() }
                    }

                Button("Sblocca") {
                    unlock()
                }
                .buttonStyle(ABTPrimaryButtonStyle())
                .disabled(lockoutRemaining > 0 || code.count < 6)
                .opacity(lockoutRemaining > 0 || code.count < 6 ? 0.5 : 1)

                if let error = error {
                    Text(error)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.negative)
                }

                if store.faceIDEnabled && Biometrics.available {
                    Button {
                        authenticate()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: Biometrics.icon)
                            Text("Usa \(Biometrics.label)")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                    }
                    .buttonStyle(ABTPressableStyle())
                    .disabled(isAuthenticating)
                    .padding(.top, 4)
                }

                Button {
                    showRecovery = true
                    Haptics.tap()
                } label: {
                    Label("Recupera con email", systemImage: "envelope.badge")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
                .buttonStyle(ABTPressableStyle())
                .padding(.top, 8)

                Button("Non ho accesso all'email") {
                    showReset = true
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
                .padding(.top, 12)
            }
            .padding(.horizontal, 24)
            .padding(.top, 30)

            if lockoutRemaining > 0 {
                Text("Riprova tra \(lockoutRemaining) s")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.negative)
            }

            Spacer()
        }
    }

    private var setupScreen: some View {
        ScrollView {
            VStack(spacing: 0) {
                AvatarView(image: store.avatar, initials: store.initials, size: 74)
                    .padding(.top, 40)
                Text(store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .padding(.top, 14)
                Text("Prima di entrare imposta il codice a 6 cifre che userai per sbloccare l'app.")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                    .padding(.horizontal, 28)

                VStack(spacing: 10) {
                    setupField("Codice o password attuale", $currentSecret, numeric: false)
                    setupField("Nuovo codice a 6 cifre", $setupCode, numeric: true)
                    setupField("Conferma nuovo codice", $setupConfirm, numeric: true)

                    if let error = error {
                        Text(error)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.negative)
                            .multilineTextAlignment(.center)
                    }

                    Button("Salva codice e continua") {
                        completeFirstSetup()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(setupCode.count < 6 || setupConfirm.count < 6 || currentSecret.isEmpty)
                    .opacity(setupCode.count < 6 || setupConfirm.count < 6 || currentSecret.isEmpty ? 0.5 : 1)

                    Text("Se arrivi da una versione con password, inseriscila qui una sola volta: verrà sostituita dal codice.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)

                    Button("Non ho accesso all'email") {
                        showReset = true
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 24)
                .padding(.top, 26)
                .padding(.bottom, 30)
            }
        }
    }

    private func setupField(_ title: String, _ text: Binding<String>, numeric: Bool) -> some View {
        SecureField("", text: text, prompt: Text(title).foregroundStyle(Palette.textTertiary))
            .keyboardType(numeric ? .numberPad : .default)
            .multilineTextAlignment(.center)
            .font(.system(size: numeric ? 22 : 16, weight: .bold, design: numeric ? .monospaced : .default))
            .foregroundStyle(Palette.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            .onChange(of: text.wrappedValue) { _, value in
                guard numeric else { return }
                let filtered = String(value.filter { $0.isNumber }.prefix(6))
                if filtered != value { text.wrappedValue = filtered }
            }
    }

    private var lockoutRemaining: Int {
        guard let lockedUntil else { return 0 }
        return max(0, Int(lockedUntil.timeIntervalSince(now).rounded(.up)))
    }

    private func unlock() {
        guard lockoutRemaining == 0 else { return }
        if store.unlock(with: code) {
            Haptics.success()
            code = ""
            error = nil
            failedAttempts = 0
            UserDefaults.standard.set(0, forKey: "abt.failed.unlocks")
        } else {
            failedAttempts += 1
            if failedAttempts >= 5 {
                failedAttempts = 0
                lockedUntil = Date().addingTimeInterval(60)
                error = "Troppi tentativi: sblocco bloccato per 60 secondi."
            } else {
                error = "Codice errato. Tentativi rimasti: \(5 - failedAttempts)."
                code = ""
            }
            UserDefaults.standard.set(failedAttempts, forKey: "abt.failed.unlocks")
            Haptics.warning()
        }
    }

    private func completeFirstSetup() {
        guard lockoutRemaining == 0 else { return }
        guard setupCode.count == 6, setupCode.allSatisfy({ $0.isNumber }) else {
            error = "Il nuovo codice deve avere esattamente 6 cifre."
            return
        }
        guard setupCode == setupConfirm else {
            error = "I codici non coincidono."
            return
        }
        guard !currentSecret.isEmpty else {
            error = "Inserisci il codice o la password attuale."
            return
        }
        guard store.unlock(with: currentSecret) else {
            failedAttempts += 1
            error = "Codice o password attuale errato."
            Haptics.warning()
            return
        }
        store.isUnlocked = false
        guard store.changePassword(current: currentSecret, new: setupCode) else {
            error = "Impossibile aggiornare il codice."
            return
        }
        codeConfigured = true
        currentSecret = ""
        setupCode = ""
        setupConfirm = ""
        code = ""
        error = nil
        failedAttempts = 0
        UserDefaults.standard.set(0, forKey: "abt.failed.unlocks")
        store.isUnlocked = true
        Haptics.success()
    }

    private func authenticate() {
        isAuthenticating = true
        Task {
            let success = await Biometrics.authenticate(reason: "Sblocca ABT Wallet")
            isAuthenticating = false
            if success {
                store.isUnlocked = true
                Haptics.success()
            }
        }
    }
}
