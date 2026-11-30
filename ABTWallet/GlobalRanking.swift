import Foundation
import SwiftUI

// MARK: - Modello
// Profilo classifica globale: memorizzato localmente su questo dispositivo.
struct GlobalProfile: Codable, Identifiable, Hashable {
    let name: String
    let value_usd: Double
    let currency: String?
    let created_at: String?

    var id: String {
        return name + "|" + (created_at ?? "") + "|" + String(value_usd)
    }
}

// MARK: - Store (local-only)

extension AppStore {
    var localGlobalProfiles: [GlobalProfile] {
        get {
            guard let data = UserDefaults.standard.data(forKey: "abt.localGlobalProfiles") else { return [] }
            return (try? JSONDecoder().decode([GlobalProfile].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(data, forKey: "abt.localGlobalProfiles")
            }
            globalProfiles = newValue
        }
    }

    /// Carica la classifica dal server; se non risponde usa la copia locale.
    func refreshGlobalRanking() async {
        if ServerConfig.isEnabled {
            do {
                let remote = try await ABTServerClient.shared.profiles()
                if !remote.isEmpty {
                    let sorted = remote.sorted { $0.value_usd > $1.value_usd }
                    globalProfiles = sorted
                    if let data = try? JSONEncoder().encode(sorted) {
                        UserDefaults.standard.set(data, forKey: "abt.localGlobalProfiles")
                    }
                    return
                }
            } catch {
                // Offline: si continua con la cache locale.
            }
        }
        globalProfiles = localGlobalProfiles.sorted { $0.value_usd > $1.value_usd }
    }

    /// Pubblica il profilo nella classifica del server.
    func submitGlobalProfile(name: String) async throws {
        try await ABTServerClient.shared.publishProfile(
            name: name,
            valueUSD: totalValue,
            currency: Fmt.code,
            token: AccountSyncService.rankingToken
        )
        await refreshGlobalRanking()
    }

    /// Rimuove il profilo dalla classifica del server.
    func removeGlobalProfile() async {
        try? await ABTServerClient.shared.removeProfile(token: AccountSyncService.rankingToken)
        await refreshGlobalRanking()
    }
}

// MARK: - Impostazioni classifica (locale)

struct GlobalRankingSettingsView: View {
    @EnvironmentObject private var store: AppStore

    @AppStorage("abt.globalRanking.enabled") private var enabled = false
    @AppStorage("abt.globalRanking.name") private var name = ""
    @State private var status: String?
    @State private var isError = false
    @State private var isWorking = false

    private var effectiveName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? store.profile.username : trimmed
    }

    var body: some View {
        SheetShell(title: "Classifica globale", subtitle: "Condivisa con il server dell'app") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: Binding(
                        get: { enabled },
                        set: { value in
                            enabled = value
                            if value { publish() } else { unpublish() }
                        }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Partecipa alla classifica")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("Mostra solo il nome scelto e il valore del portafoglio")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .tint(Palette.accent)
                    .padding(14)
                    .abtCard()

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Nome in classifica")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("Il tuo nome", text: $name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }

                    Button {
                        publish()
                    } label: {
                        HStack(spacing: 8) {
                            if isWorking {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "paperplane.fill")
                            }
                            Text(isWorking ? "Invio…" : "Pubblica sul server")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(effectiveName.isEmpty || isWorking)

                    if let status {
                        InlineBanner(kind: isError ? .error : .success, message: status)
                    }

                    Text("Vengono inviati al server solo il nome scelto e il valore del portafoglio, con un token anonimo del dispositivo. Se il server non risponde il profilo resta salvato in locale.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)

                    if !store.globalProfiles.isEmpty {
                        Text("TOP 10")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(Palette.textTertiary)
                            .padding(.top, 4)
                        VStack(spacing: 0) {
                            ForEach(Array(store.globalProfiles.prefix(10).enumerated()), id: \.element.id) { index, profile in
                                HStack(spacing: 10) {
                                    Text("#\(index + 1)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(index == 0 ? Palette.accentBright : Palette.textTertiary)
                                        .frame(width: 26, alignment: .leading)
                                    Text(profile.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(Fmt.fiat(profile.value_usd))
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Palette.textSecondary)
                                        .monospacedDigit()
                                }
                                .padding(.vertical, 10)
                                if index < min(10, store.globalProfiles.count) - 1 {
                                    Rectangle().fill(Palette.stroke).frame(height: 1)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .abtCard()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .task { await store.refreshGlobalRanking() }
    }

    private func publish() {
        guard !effectiveName.isEmpty, !isWorking else { return }
        isWorking = true
        Task {
            do {
                try await store.submitGlobalProfile(name: effectiveName)
                status = "Profilo pubblicato sul server: \(effectiveName) · \(Fmt.fiat(store.totalValue))"
                isError = false
                Haptics.success()
            } catch {
                addLocalProfile()
                status = "Server non raggiungibile: profilo salvato localmente."
                isError = true
            }
            isWorking = false
        }
    }

    private func unpublish() {
        guard !isWorking else { return }
        isWorking = true
        Task {
            await store.removeGlobalProfile()
            status = "Profilo rimosso dalla classifica del server."
            isError = false
            isWorking = false
        }
    }

    private func addLocalProfile() {
        guard !effectiveName.isEmpty else { return }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let profile = GlobalProfile(
            name: effectiveName,
            value_usd: store.totalValue,
            currency: Fmt.code,
            created_at: formatter.string(from: Date())
        )

        var profiles = store.localGlobalProfiles
        profiles.removeAll { $0.name.caseInsensitiveCompare(effectiveName) == .orderedSame }
        profiles.insert(profile, at: 0)
        if profiles.count > 50 { profiles = Array(profiles.prefix(50)) }
        store.localGlobalProfiles = profiles

        status = "Profilo salvato localmente: \(effectiveName) · \(Fmt.fiat(store.totalValue))"
        isError = false
        Haptics.success()
    }
}