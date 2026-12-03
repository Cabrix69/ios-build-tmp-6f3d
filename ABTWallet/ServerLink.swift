import Foundation
import SwiftUI

// MARK: - Configurazione server

/// Backend gratuito dell'app: un Cloudflare Worker con database D1 e archivio R2,
/// pubblicato su Freebuff Sites. L'app funziona anche offline usando i dati locali.
enum ServerConfig {
    static let defaultBaseURL = "https://abt-wallet-annunci-ogku30.freebuff.site"
    static let stackLabel = "Cloudflare Worker · database D1 · archivio R2 · piano gratuito"

    private static let baseKey = "abt.server.baseURL"
    private static let enabledKey = "abt.server.enabled"

    static var baseURLString: String {
        get {
            let value = UserDefaults.standard.string(forKey: baseKey) ?? ""
            return value.isEmpty ? defaultBaseURL : value
        }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty {
                UserDefaults.standard.removeObject(forKey: baseKey)
            } else {
                UserDefaults.standard.set(clean, forKey: baseKey)
            }
        }
    }

    static var isEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: enabledKey) == nil { return false }
            return UserDefaults.standard.bool(forKey: enabledKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: enabledKey)
        }
    }

    static var baseURL: URL? {
        guard isEnabled else { return nil }
        let raw = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: raw), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http", url.host != nil else { return nil }
        return url
    }

    static var ownerKey: String? { AccountSyncService.ownerKey }
}

// MARK: - Errori

enum ServerError: LocalizedError {
    case disabled
    case invalidURL
    case invalidResponse
    case decoding
    case unreachable
    case rejected(status: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .disabled:
            return "Server disattivato nelle impostazioni."
        case .invalidURL:
            return "Indirizzo del server non valido."
        case .invalidResponse:
            return "Il server ha risposto in modo inatteso."
        case .decoding:
            return "Risposta del server non leggibile."
        case .unreachable:
            return "Server non raggiungibile: controllo la connessione."
        case .rejected(_, let message):
            return message
        }
    }
}

// MARK: - Risposte

struct ServerHealth: Decodable {
    let ok: Bool
    let service: String?
    let time: String?
}

// MARK: - Client HTTP

/// Client del backend gratuito. Tutte le chiamate sono facoltative:
/// se il server non risponde l'app continua con profilo, annunci e classifica locali.
actor ABTServerClient {
    static let shared = ABTServerClient()

    private let session: URLSession

    private init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 12
        configuration.timeoutIntervalForResource = 20
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration)
    }

    func health() async throws -> ServerHealth {
        try await request(path: "/api/health")
    }

    func announcements() async throws -> [Announcement] {
        struct Envelope: Decodable { let items: [Announcement] }
        let envelope: Envelope = try await request(path: "/api/announcements")
        return envelope.items
    }

    func publishAnnouncement(title: String, body: String, expiresAt: String?, ownerKey: String) async throws -> Announcement {
        struct Envelope: Decodable { let item: Announcement }
        var payload: [String: Any] = ["title": title, "body": body]
        if let expiresAt { payload["expiresAt"] = expiresAt }
        let envelope: Envelope = try await request(
            path: "/api/announcements",
            method: "POST",
            body: payload,
            headers: ["x-owner-key": ownerKey]
        )
        return envelope.item
    }

    func deleteAnnouncement(id: String, ownerKey: String) async throws {
        struct Reply: Decodable {}
        let _: Reply = try await request(
            path: "/api/announcements/\(id)",
            method: "DELETE",
            headers: ["x-owner-key": ownerKey]
        )
    }

    func profiles() async throws -> [GlobalProfile] {
        struct Envelope: Decodable { let items: [GlobalProfile] }
        let envelope: Envelope = try await request(path: "/api/profiles")
        return envelope.items
    }

    func publishProfile(name: String, valueUSD: Double, currency: String, token: String) async throws {
        struct Reply: Decodable {}
        let _: Reply = try await request(
            path: "/api/profiles",
            method: "POST",
            body: ["name": name, "valueUSD": valueUSD, "currency": currency],
            headers: ["x-profile-token": token]
        )
    }

    func removeProfile(token: String) async throws {
        struct Reply: Decodable {}
        let _: Reply = try await request(
            path: "/api/profiles",
            method: "DELETE",
            headers: ["x-profile-token": token]
        )
    }

    func requestRecoveryCode(email: String) async throws {
        struct Reply: Decodable {}
        let _: Reply = try await request(path: "/api/recovery/request", method: "POST", body: ["email": email])
    }

    func verifyRecoveryCode(email: String, code: String) async throws -> String {
        struct Reply: Decodable { let restoreToken: String }
        let reply: Reply = try await request(
            path: "/api/recovery/verify",
            method: "POST",
            body: ["email": email, "code": code]
        )
        return reply.restoreToken
    }

    func saveAccount(email: String, token: String, payload: BackupPayload) async throws {
        struct Reply: Decodable {}
        let data = try JSONEncoder().encode(payload)
        let object = try JSONSerialization.jsonObject(with: data)
        let _: Reply = try await request(
            path: "/api/account/save",
            method: "POST",
            body: ["email": email, "token": token, "payload": object]
        )
    }

    func restoreAccount(email: String, restoreToken: String) async throws -> (token: String, payload: BackupPayload) {
        struct Reply: Decodable {
            let token: String
            let payload: BackupPayload
        }
        let reply: Reply = try await request(
            path: "/api/account/restore",
            method: "POST",
            body: ["email": email, "restoreToken": restoreToken]
        )
        return (reply.token, reply.payload)
    }

    func deleteAccount(email: String, token: String) async throws {
        struct Reply: Decodable {}
        let _: Reply = try await request(
            path: "/api/account",
            method: "DELETE",
            body: ["email": email, "token": token]
        )
    }

    // MARK: Trasporto

    private func request<T: Decodable>(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        headers: [String: String] = [:]
    ) async throws -> T {
        guard let base = ServerConfig.baseURL else { throw ServerError.disabled }
        guard let url = URL(string: path, relativeTo: base) else { throw ServerError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "accept")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "content-type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ServerError.unreachable
        }

        guard let http = response as? HTTPURLResponse else { throw ServerError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            throw ServerError.rejected(status: http.statusCode, message: Self.message(from: data, status: http.statusCode))
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw ServerError.decoding
        }
    }

    private static func message(from data: Data, status: Int) -> String {
        if let object = try? JSONSerialization.jsonObject(with: data),
           let dictionary = object as? [String: Any],
           let message = dictionary["error"] as? String,
           !message.isEmpty {
            return message
        }
        return "Il server ha rifiutato la richiesta (\(status))."
    }
}

// MARK: - Stato del server

@MainActor
final class ServerStatusStore: ObservableObject {
    static let shared = ServerStatusStore()

    @Published private(set) var isChecking = false
    @Published private(set) var isOnline = false
    @Published private(set) var latencyMS: Int?
    @Published private(set) var lastCheck: Date?
    @Published private(set) var lastError: String?
    @Published private(set) var announcementCount = 0
    @Published private(set) var profileCount = 0

    var summary: String {
        if isChecking { return "Controllo in corso…" }
        if lastCheck == nil { return "Mai contattato" }
        if isOnline {
            let latency = latencyMS.map { " · \($0) ms" } ?? ""
            return "Online\(latency)"
        }
        return "Offline · dati locali"
    }

    func refresh() async {
        guard !isChecking else { return }
        isChecking = true
        let started = Date()
        do {
            let health = try await ABTServerClient.shared.health()
            isOnline = health.ok
            latencyMS = Int(Date().timeIntervalSince(started) * 1000)
            lastError = nil
            announcementCount = (try? await ABTServerClient.shared.announcements())?.count ?? 0
            profileCount = (try? await ABTServerClient.shared.profiles())?.count ?? 0
        } catch {
            isOnline = false
            latencyMS = nil
            lastError = error.localizedDescription
        }
        lastCheck = Date()
        isChecking = false
    }
}

// MARK: - Backup automatico nel cloud

@MainActor
final class ServerAccountBackup {
    static let shared = ServerAccountBackup()

    private var pending: Task<Void, Never>?

    /// Programma un salvataggio del profilo sul server, con debounce.
    func scheduleSave(store: AppStore) {
        guard ServerConfig.isEnabled else { return }
        guard !store.profile.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        pending?.cancel()
        pending = Task { [weak store] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled, let store else { return }
            try? await Self.upload(store: store)
        }
    }

    static func upload(store: AppStore) async throws {
        let email = store.profile.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !email.isEmpty else {
            throw ServerError.rejected(status: 400, message: "Aggiungi un'email al profilo per il backup sul server.")
        }
        // I dati della carta non lasciano il dispositivo, nemmeno col backup
        // cloud attivo: sul server restano solo profilo e portafoglio.
        var payload = BackupService.makePayload(store: store)
        payload.savedCardLast4 = ""
        payload.savedCardHolder = ""
        payload.savedCardExpiry = ""
        try await ABTServerClient.shared.saveAccount(
            email: email,
            token: AccountSyncService.accountToken,
            payload: payload
        )
    }

    static func delete(store: AppStore) async {
        guard ServerConfig.isEnabled else { return }
        let email = store.profile.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !email.isEmpty else { return }
        try? await ABTServerClient.shared.deleteAccount(email: email, token: AccountSyncService.accountToken)
    }
}

// MARK: - Schermata server

struct ServerStatusView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var status = ServerStatusStore.shared

    @State private var enabled = ServerConfig.isEnabled
    @State private var address = ServerConfig.baseURLString
    @State private var busy = false
    @State private var feedback: String?
    @State private var feedbackIsError = false
    @State private var email = ""
    @State private var code = ""
    @State private var recoverySent = false

    var body: some View {
        SheetShell(title: "Server", subtitle: "Sincronizzazione gratuita nel cloud") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    statusCard
                    configCard
                    syncCard
                    backupCard
                    stackCard
                    if let feedback {
                        InlineBanner(kind: feedbackIsError ? .error : .success, message: feedback)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .task {
            if email.isEmpty { email = store.profile.email }
            await status.refresh()
        }
    }

    // MARK: Stato

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(status.isOnline ? Palette.positive : (status.lastCheck == nil ? Palette.textTertiary : Palette.negative))
                    .frame(width: 9, height: 9)
                Text(status.isOnline ? "Server online" : "Server offline")
                    .font(.pro(16, .bold))
                    .foregroundStyle(Palette.text)
                Spacer()
                if status.isChecking {
                    ProgressView().tint(Palette.accentBright)
                }
            }
            Text(status.isOnline
                 ? "Annunci e classifica arrivano dal cloud. L'app resta usabile anche senza rete."
                 : "L'app usa i dati salvati su questo dispositivo e riprova appena torna la rete.")
                .font(.pro(11, .regular))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 14) {
                Text("Ultimo controllo: \(Fmt.refreshLabel(status.lastCheck))")
                    .font(.pro(10, .regular))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text("Annunci \(status.announcementCount) · Classifica \(status.profileCount)")
                    .font(.pro(10, .regular))
                    .foregroundStyle(Palette.textTertiary)
            }
            if let error = status.lastError {
                Text(error)
                    .font(.pro(10, .regular))
                    .foregroundStyle(Palette.negative)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    // MARK: Configurazione

    private var configCard: some View {
        SettingsCard(title: "Connessione") {
            Toggle(isOn: Binding(
                get: { enabled },
                set: { value in
                    enabled = value
                    ServerConfig.isEnabled = value
                    if value {
                        run { await status.refresh() }
                    } else {
                        statusCardOff()
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Usa il server")
                        .font(.pro(14, .medium))
                        .foregroundStyle(Palette.text)
                    Text(enabled ? "Annunci, classifica e backup nel cloud" : "Solo dati locali")
                        .font(.pro(10, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .tint(Palette.accent)
            .padding(.vertical, 8)
            divider
            VStack(alignment: .leading, spacing: 8) {
                Text("Indirizzo del server")
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                TextField("https://…", text: $address)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.proMono(12, .regular))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                HStack(spacing: 10) {
                    Button("Salva indirizzo") {
                        ServerConfig.baseURLString = address
                        address = ServerConfig.baseURLString
                        run { await status.refresh() }
                    }
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.accentBright)
                    .buttonStyle(ABTPressableStyle())
                    Button("Predefinito") {
                        ServerConfig.baseURLString = ServerConfig.defaultBaseURL
                        address = ServerConfig.defaultBaseURL
                        run { await status.refresh() }
                    }
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.vertical, 10)
        }
    }

    private func statusCardOff() {
        feedback = "Server disattivato: l'app lavora solo con i dati locali."
        feedbackIsError = false
    }

    // MARK: Sincronizzazione

    private var syncCard: some View {
        SettingsCard(title: "Sincronizzazione") {
            SettingsRow(icon: "arrow.triangle.2.circlepath", title: "Sincronizza ora", trailing: busy ? "…" : "Cloud",
                        subtitle: "Annunci, classifica e backup del profilo") {
                synchronize()
            }
            divider
            SettingsRow(icon: "waveform.path.ecg", title: "Prova connessione", trailing: status.isOnline ? "Online" : "Offline") {
                run { await status.refresh() }
            }
            divider
            SettingsRow(icon: "megaphone.fill", title: "Messaggi dal server", trailing: "\(store.announcements.count)") {
                run {
                    await store.refreshAnnouncements()
                    feedback = "Messaggi aggiornati dal server."
                    feedbackIsError = false
                }
            }
        }
    }

    // MARK: Account nel cloud

    private var backupCard: some View {
        SettingsCard(title: "Account nel cloud") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Il profilo viene salvato sul server quando l'app va in background. Per ripristinarlo su un nuovo iPhone serve il codice inviato via email.")
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                TextField("Email del profilo", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.pro(13, .regular))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Palette.stroke, lineWidth: 1))

                Button {
                    saveAccount()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "icloud.and.arrow.up.fill")
                        Text("Salva account sul server")
                    }
                }
                .buttonStyle(ABTPrimaryButtonStyle())
                .disabled(busy)

                if recoverySent {
                    HStack(spacing: 8) {
                        TextField("Codice a 6 cifre", text: $code)
                            .keyboardType(.numberPad)
                            .font(.proMono(20, .bold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                            .onChange(of: code) { _, value in
                                let filtered = String(value.filter { $0.isNumber }.prefix(6))
                                if filtered != value { code = filtered }
                            }
                        Button("Ripristina") {
                            restoreAccount()
                        }
                        .font(.pro(12, .semibold))
                        .foregroundStyle(Palette.accentBright)
                        .buttonStyle(ABTPressableStyle())
                        .disabled(busy || code.count != 6)
                    }
                } else {
                    Button {
                        sendRecoveryCode()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "envelope.fill")
                            Text("Invia codice di ripristino")
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())
                    .disabled(busy || normalizedEmail.isEmpty)
                }
            }
            .padding(.vertical, 10)
        }
    }

    private var stackCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("COME FUNZIONA")
                .font(.pro(10, .bold))
                .tracking(1.1)
                .foregroundStyle(Palette.textTertiary)
            Text(ServerConfig.stackLabel)
                .font(.pro(12, .semibold))
                .foregroundStyle(Palette.text)
            Text("Il server è facoltativo: se non risponde, profilo, portafoglio e laboratorio continuano a funzionare in locale e la sincronizzazione riparte da sola.")
                .font(.pro(10, .regular))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Text(ServerConfig.defaultBaseURL)
                .font(.proMono(10, .regular))
                .foregroundStyle(Palette.textTertiary)
                .textSelection(.enabled)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    // MARK: Azioni

    private var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func synchronize() {
        run {
            await status.refresh()
            await store.refreshAnnouncements()
            await store.refreshGlobalRanking()
            do {
                try await ServerAccountBackup.upload(store: store)
                feedback = "Sincronizzato: annunci, classifica e account nel cloud."
                feedbackIsError = false
                Haptics.success()
            } catch {
                feedback = "Annunci e classifica aggiornati. Account non salvato: \(error.localizedDescription)"
                feedbackIsError = true
            }
        }
    }

    private func saveAccount() {
        run {
            do {
                try await ServerAccountBackup.upload(store: store)
                feedback = "Account salvato sul server."
                feedbackIsError = false
                Haptics.success()
            } catch {
                feedback = error.localizedDescription
                feedbackIsError = true
            }
        }
    }

    private func sendRecoveryCode() {
        let clean = normalizedEmail
        guard clean.contains("@"), clean.contains(".") else {
            feedback = "Inserisci un indirizzo email valido."
            feedbackIsError = true
            return
        }
        run {
            do {
                try await ABTServerClient.shared.requestRecoveryCode(email: clean)
                recoverySent = true
                feedback = "Codice inviato a \(clean). Scade tra 10 minuti."
                feedbackIsError = false
                Haptics.success()
            } catch {
                feedback = error.localizedDescription
                feedbackIsError = true
            }
        }
    }

    private func restoreAccount() {
        let clean = normalizedEmail
        run {
            do {
                let token = try await ABTServerClient.shared.verifyRecoveryCode(email: clean, code: code)
                let result = try await ABTServerClient.shared.restoreAccount(email: clean, restoreToken: token)
                BackupService.applyPayload(result.payload, to: store)
                AccountSyncService.saveAccountToken(result.token)
                recoverySent = false
                code = ""
                feedback = "Account ripristinato dal server."
                feedbackIsError = false
                Haptics.success()
            } catch {
                feedback = error.localizedDescription
                feedbackIsError = true
            }
        }
    }

    private func run(_ work: @escaping () async -> Void) {
        guard !busy else { return }
        busy = true
        Task {
            await work()
            busy = false
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }
}
