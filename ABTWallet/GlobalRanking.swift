import Foundation
import SwiftUI

// MARK: - Modello

struct GlobalProfile: Codable, Identifiable, Hashable {
    let name: String
    let value_usd: Double
    let currency: String?
    let updated_at: String?

    var id: String {
        return name + "|" + (updated_at ?? "") + "|" + String(value_usd)
    }
}

// MARK: - Servizio

enum GlobalRankingService {
    private static var baseURL: URL { AnnouncementService.baseURL }

    /// Token casuale del dispositivo: identifica la propria riga senza email.
    static var token: String {
        if let saved = Keychain.readSecret(for: "global.ranking.token"), !saved.isEmpty {
            return saved
        }
        let generated = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            + UUID().uuidString.replacingOccurrences(of: "-", with: "")
        Keychain.saveSecret(generated, for: "global.ranking.token")
        return generated
    }

    private struct ListResponse: Decodable { let items: [GlobalProfile] }
    private struct ServerError: Decodable { let error: String? }

    static func fetch() async throws -> [GlobalProfile] {
        guard let url = URL(string: "/api/profiles", relativeTo: baseURL) else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AnnouncementError.message("Classifica non disponibile.")
        }
        return try JSONDecoder().decode(ListResponse.self, from: data).items
    }

    static func publish(name: String, valueUSD: Double) async throws {
        var request = try makeRequest(method: "POST")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "name": name,
            "valueUSD": valueUSD,
            "currency": "USD"
        ])
        try await run(request)
    }

    static func remove() async throws {
        var request = try makeRequest(method: "DELETE")
        request.httpMethod = "DELETE"
        try await run(request)
    }

    private static func makeRequest(method: String) throws -> URLRequest {
        guard let url = URL(string: "/api/profiles", relativeTo: baseURL) else {
            throw AnnouncementError.message("Indirizzo server non valido.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue(token, forHTTPHeaderField: "x-profile-token")
        return request
    }

    private static func run(_ request: URLRequest) async throws {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AnnouncementError.message("Risposta server non valida.")
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ServerError.self, from: data))?.error
            throw AnnouncementError.message(message ?? "Errore server (\(http.statusCode)).")
        }
    }
}

// MARK: - Store

extension AppStore {
    func refreshGlobalRanking() async {
        if let items = try? await GlobalRankingService.fetch() {
            globalProfiles = items
        }
    }
}

// MARK: - Impostazioni classifica

struct GlobalRankingSettingsView: View {
    @EnvironmentObject private var store: AppStore

    @AppStorage("abt.globalRanking.enabled") private var enabled = false
    @AppStorage("abt.globalRanking.name") private var name = ""
    @State private var isSending = false
    @State private var status: String?
    @State private var isError = false

    private var effectiveName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? store.profile.username : trimmed
    }

    var body: some View {
        SheetShell(title: "Classifica globale", subtitle: "Utenti reali, sincronizzata dal server") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: Binding(
                        get: { enabled },
                        set: { value in
                            enabled = value
                            if value { push() } else { remove() }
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
                        push()
                    } label: {
                        HStack(spacing: 8) {
                            if isSending {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                            Text(isSending ? "Invio…" : "Pubblica ora")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(isSending || effectiveName.isEmpty)

                    if let status {
                        InlineBanner(kind: isError ? .error : .success, message: status)
                    }

                    Text("Il nome e il valore vengono salvati sul server pubblico degli annunci. Nessuna email, nessun indirizzo, nessun movimento viene inviato. Puoi uscire dalla classifica in qualsiasi momento.")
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
        .task {
            await store.refreshGlobalRanking()
        }
    }

    private func push() {
        guard !isSending, !effectiveName.isEmpty else { return }
        isSending = true
        status = nil
        Task {
            do {
                try await GlobalRankingService.publish(name: effectiveName, valueUSD: store.totalValue)
                enabled = true
                await store.refreshGlobalRanking()
                status = "Posizione aggiornata: \(effectiveName) · \(Fmt.fiat(store.totalValue))"
                isError = false
                Haptics.success()
            } catch {
                status = error.localizedDescription
                isError = true
                Haptics.warning()
            }
            isSending = false
        }
    }

    private func remove() {
        isSending = true
        status = nil
        Task {
            do {
                try await GlobalRankingService.remove()
                await store.refreshGlobalRanking()
                status = "Non sei più in classifica."
                isError = false
            } catch {
                status = error.localizedDescription
                isError = true
            }
            isSending = false
        }
    }
}
