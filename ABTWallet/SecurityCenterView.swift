import SwiftUI
import UIKit

/// Centro sicurezza: punteggio locale, controlli rapidi e stato del dispositivo.
struct SecurityCenterView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var biometricMessage: String?

    private struct Check: Identifiable {
        let id: String
        let title: String
        let detail: String
        let passed: Bool
        let icon: String
        let weight: Int
    }

    private var checks: [Check] {
        [
            Check(
                id: "faceid",
                title: Biometrics.label,
                detail: store.faceIDEnabled ? "Sblocco biometrico attivo" : "Non attivo: sblocchi solo col codice",
                passed: store.faceIDEnabled,
                icon: Biometrics.icon,
                weight: 30
            ),
            Check(
                id: "pin",
                title: "PIN pagamenti",
                detail: store.hasPaymentPIN ? "Richiesto a ogni pagamento" : "Non impostato",
                passed: store.hasPaymentPIN,
                icon: "number.square",
                weight: 20
            ),
            Check(
                id: "lock",
                title: "Blocco automatico",
                detail: store.lockDelay == 0 ? "Bloccato subito all'uscita" : "Dopo \(lockLabel)",
                passed: store.lockDelay == 0,
                icon: "lock.badge.clock",
                weight: 20
            ),
            Check(
                id: "hide",
                title: "Saldi nascosti",
                detail: store.hideBalances ? "Importi coperti nelle schermate pubbliche" : "Importi sempre visibili",
                passed: store.hideBalances,
                icon: "eye.slash",
                weight: 15
            ),
            Check(
                id: "shot",
                title: "Avviso screenshot",
                detail: store.screenshotNotice ? "Ti avvisa quando fai uno screenshot" : "Nessun avviso",
                passed: store.screenshotNotice,
                icon: "camera.viewfinder",
                weight: 15
            )
        ]
    }

    private var score: Int {
        checks.reduce(0) { $0 + ($1.passed ? $1.weight : 0) }
    }

    private var scoreColor: Color {
        score >= 85 ? Palette.positive : (score >= 55 ? Palette.accentBright : Palette.negative)
    }

    private var scoreLabel: String {
        score >= 85 ? "Ottima" : (score >= 55 ? "Buona" : "Da migliorare")
    }

    private var lockLabel: String {
        switch store.lockDelay {
        case 0: return "subito"
        case 30: return "30 secondi"
        case 60: return "1 minuto"
        case 300: return "5 minuti"
        default: return "\(store.lockDelay) secondi"
        }
    }

    private var appVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(short) (\(build))"
    }

    var body: some View {
        SheetShell(title: "Centro sicurezza", subtitle: "Protezione locale del portafoglio") {
            ScrollView {
                VStack(spacing: 16) {
                    scoreCard
                    checksCard
                    deviceCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .alert("Sicurezza", isPresented: Binding(
            get: { biometricMessage != nil },
            set: { if !$0 { biometricMessage = nil } }
        )) {
            Button("OK", role: .cancel) { biometricMessage = nil }
        } message: {
            Text(biometricMessage ?? "")
        }
    }

    private var scoreCard: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Palette.stroke, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(score) / 100)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(score)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()
                    Text("/ 100")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .frame(width: 92, height: 92)

            VStack(alignment: .leading, spacing: 5) {
                Text("Protezione \(scoreLabel.lowercased())")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text("Il punteggio considera biometrici, PIN, blocco automatico e privacy dello schermo.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .abtCard()
    }

    private var checksCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(checks.enumerated()), id: \.element.id) { index, check in
                Button {
                    Haptics.tap()
                    perform(check.id)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: check.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(check.passed ? Palette.positive : Palette.accentBright)
                            .frame(width: 26)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(check.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(check.detail)
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 6)

                        Image(systemName: check.passed ? "checkmark.circle.fill" : "arrow.right.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(check.passed ? Palette.positive : Palette.accentBright)
                    }
                    .padding(.vertical, 11)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if index < checks.count - 1 {
                    Rectangle().fill(Palette.stroke).frame(height: 1)
                }
            }
        }
        .padding(.horizontal, 14)
        .abtCard()
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DISPOSITIVO")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Palette.textTertiary)

            infoRow("Modello", UIDevice.current.model)
            infoRow("Sistema", "iOS \(UIDevice.current.systemVersion)")
            infoRow("App", appVersion)
            infoRow("Dati", "Solo su questo iPhone")
            infoRow("Sincronizzazione", "Nessun server")

            HStack(spacing: 7) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.positive)
                Text("Nessuna chiave o saldo lascia il dispositivo.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text)
                .lineLimit(1)
        }
    }

    private func perform(_ id: String) {
        switch id {
        case "faceid":
            toggleBiometrics()
        case "pin":
            biometricMessage = "Il PIN pagamenti si imposta da Impostazioni → Sicurezza → PIN pagamenti."
        case "lock":
            store.setLockDelay(store.lockDelay == 0 ? 30 : (store.lockDelay == 30 ? 60 : (store.lockDelay == 60 ? 300 : 0)))
        case "hide":
            store.toggleHidden()
        case "shot":
            store.setScreenshotNotice(!store.screenshotNotice)
        default:
            break
        }
    }

    private func toggleBiometrics() {
        guard Biometrics.available else {
            biometricMessage = "Questo dispositivo non ha \(Biometrics.label) configurato. Puoi usare il codice a 6 cifre."
            return
        }
        if store.faceIDEnabled {
            store.setFaceIDEnabled(false)
            Haptics.tap()
            return
        }
        Task {
            let success = await Biometrics.authenticate(reason: "Attiva \(Biometrics.label) per ABT Wallet")
            if success {
                store.setFaceIDEnabled(true)
                Haptics.success()
            } else {
                biometricMessage = "Autenticazione non riuscita: \(Biometrics.label) non è stato attivato."
            }
        }
    }
}
