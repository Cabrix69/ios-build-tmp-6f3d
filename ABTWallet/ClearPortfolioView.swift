import SwiftUI

/// Rimuove tutti gli asset e la liquidità dall'account.
/// Richiede Face ID / Touch ID oppure il codice a 6 cifre dell'app.
struct ClearPortfolioView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var appCode = ""
    @State private var error: String?
    @State private var done = false
    @State private var working = false
    @FocusState private var codeFocused: Bool

    private var assetsCount: Int { store.positions.count }
    private var cashCount: Int { store.cashEntries.count }

    var body: some View {
        SheetShell(title: "Svuota portafoglio", subtitle: "Rimuove asset e liquidità") {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    InlineBanner(
                        kind: .info,
                        message: "Vengono eliminati \(assetsCount) asset, \(cashCount) movimenti di liquidità e gli storici collegati. Profilo, carte e pagamenti restano."
                    )

                    if done {
                        successPanel
                    } else {
                        confirmPanel
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
    }

    private var successPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            InlineBanner(kind: .success, message: "Portafoglio svuotato: asset e liquidità sono stati rimossi.")
            Button("Fine") { dismiss() }
                .buttonStyle(ABTPrimaryButtonStyle())
        }
    }

    private var confirmPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            if Biometrics.canAuthenticateOrPasscode {
                Button {
                    authorizeWithBiometrics()
                } label: {
                    HStack(spacing: 10) {
                        if working {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: Biometrics.icon)
                        }
                        Text("Autorizza con \(Biometrics.label)")
                    }
                }
                .buttonStyle(ABTPrimaryButtonStyle())
                .disabled(working)
            }

            HStack(spacing: 10) {
                Rectangle().fill(Palette.stroke).frame(height: 1)
                Text("oppure")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                Rectangle().fill(Palette.stroke).frame(height: 1)
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("Codice dell'app")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                SecureField("", text: $appCode, prompt: Text("6 cifre").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.numberPad)
                    .focused($codeFocused)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    .onChange(of: appCode) { _, value in
                        let filtered = String(value.filter { $0.isNumber }.prefix(6))
                        if filtered != value { appCode = filtered }
                    }
            }

            if let error {
                InlineBanner(kind: .error, message: error)
            }

            Button {
                authorizeWithAppCode()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "lock.open.fill")
                    Text("Svuota il portafoglio")
                }
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(working || appCode.count < 6)

            Button("Annulla") { dismiss() }
                .buttonStyle(ABTSecondaryButtonStyle())

            Text("L'operazione non può essere annullata.")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
        }
    }

    private func authorizeWithBiometrics() {
        guard !working else { return }
        working = true
        error = nil
        Task {
            let ok = await Biometrics.authenticateOrPasscode(reason: "Rimuovi tutti gli asset e la liquidità")
            await MainActor.run {
                working = false
                if ok {
                    store.clearAssetsAndLiquidity()
                    withAnimation(Motion.quick) { done = true }
                    Haptics.success()
                } else {
                    error = "Autorizzazione non riuscita: il portafoglio non è stato modificato."
                    Haptics.warning()
                }
            }
        }
    }

    private func authorizeWithAppCode() {
        guard !working else { return }
        guard appCode.count == 6 else {
            error = "Inserisci il codice a 6 cifre."
            return
        }
        guard store.unlock(with: appCode) else {
            error = "Codice errato: il portafoglio non è stato modificato."
            appCode = ""
            Haptics.warning()
            return
        }
        store.clearAssetsAndLiquidity()
        appCode = ""
        error = nil
        withAnimation(Motion.quick) { done = true }
        Haptics.success()
    }
}