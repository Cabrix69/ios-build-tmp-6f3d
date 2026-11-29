import SwiftUI
import Foundation

// MARK: - Provider e configurazione

enum AIProvider: String, CaseIterable, Identifiable {
    case openai, openrouter, groq, ollama, lmstudio, custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .openai: return "OpenAI"
        case .openrouter: return "OpenRouter"
        case .groq: return "Groq"
        case .ollama: return "Ollama (locale)"
        case .lmstudio: return "LM Studio (locale)"
        case .custom: return "Personalizzato"
        }
    }

    var baseURL: String {
        switch self {
        case .openai: return "https://api.openai.com/v1"
        case .openrouter: return "https://openrouter.ai/api/v1"
        case .groq: return "https://api.groq.com/openai/v1"
        case .ollama: return "http://localhost:11434/v1"
        case .lmstudio: return "http://localhost:1234/v1"
        case .custom: return "https://api.openai.com/v1"
        }
    }

    var model: String {
        switch self {
        case .openai: return "gpt-4o-mini"
        case .openrouter: return "openai/gpt-4o-mini"
        case .groq: return "llama-3.3-70b-versatile"
        case .ollama: return "llama3.2"
        case .lmstudio: return "local-model"
        case .custom: return "gpt-4o-mini"
        }
    }

    var needsKey: Bool {
        return self != .ollama && self != .lmstudio
    }

    var note: String {
        switch self {
        case .openai: return "Crea una chiave su platform.openai.com e incollala qui."
        case .openrouter: return "Un'unica chiave per molti modelli. Scegli il modello con il formato vendor/modello."
        case .groq: return "Risposte molto veloci sui modelli ospitati da Groq."
        case .ollama: return "Server locale: avvia Ollama e scarica un modello prima di provare."
        case .lmstudio: return "Server locale: attiva il server OpenAI-compatible in LM Studio."
        case .custom: return "Qualsiasi server compatibile con /chat/completions."
        }
    }
}

enum AIConfig {
    static let keyAccount = "abt.ai.apiKey"
    private static let baseKey = "abt.ai.baseURL"
    private static let modelKey = "abt.ai.model"
    private static let contextKey = "abt.ai.includeWallet"

    static var baseURL: String {
        get {
            let value = UserDefaults.standard.string(forKey: baseKey) ?? AIProvider.openai.baseURL
            return value.isEmpty ? AIProvider.openai.baseURL : value
        }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: baseKey) }
    }

    static var model: String {
        get {
            let value = UserDefaults.standard.string(forKey: modelKey) ?? AIProvider.openai.model
            return value.isEmpty ? AIProvider.openai.model : value
        }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: modelKey) }
    }

    static var apiKey: String {
        get { Keychain.readSecret(for: keyAccount) ?? "" }
        set {
            let value = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if value.isEmpty {
                Keychain.deletePassword(for: keyAccount)
            } else {
                Keychain.saveSecret(value, for: keyAccount)
            }
        }
    }

    /// Il contesto del portafoglio viene incluso nel prompt solo se l'utente lo consente.
    static var includeWalletContext: Bool {
        get {
            guard UserDefaults.standard.object(forKey: contextKey) != nil else { return true }
            return UserDefaults.standard.bool(forKey: contextKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: contextKey) }
    }

    static var isLocal: Bool {
        let lower = baseURL.lowercased()
        return lower.contains("localhost") || lower.contains("127.0.0.1") || lower.contains("192.168.") || lower.contains("10.0.2.2")
    }

    static var isConfigured: Bool {
        return !apiKey.isEmpty || isLocal
    }

    static var chatURL: URL? {
        guard var url = URL(string: baseURL.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        if url.path.hasSuffix("/chat/completions") { return url }
        url.appendPathComponent("chat")
        url.appendPathComponent("completions")
        return url
    }

    static var modelsURL: URL? {
        guard var url = URL(string: baseURL.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        if url.path.hasSuffix("/chat/completions") {
            url.deleteLastPathComponent()
            url.deleteLastPathComponent()
        }
        url.appendPathComponent("models")
        return url
    }

    static func reset() {
        apiKey = ""
        UserDefaults.standard.removeObject(forKey: baseKey)
        UserDefaults.standard.removeObject(forKey: modelKey)
        UserDefaults.standard.removeObject(forKey: contextKey)
    }
}

// MARK: - Messaggi

struct AIChatMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable { case user, assistant }

    var id = UUID()
    var role: Role
    var text: String
    var date = Date()
}

private struct AIMessagePayload: Codable {
    let role: String
    let content: String
}

private struct AIRequestBody: Codable {
    let model: String
    let messages: [AIMessagePayload]
    let temperature: Double
}

private struct AIResponseBody: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable { let content: String? }
        let message: Message
    }
    let choices: [Choice]
}

private struct AIErrorBody: Decodable {
    struct APIError: Decodable { let message: String }
    let error: APIError?
}

private struct AIFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

// MARK: - Motore chat

@MainActor
final class AIChatEngine: ObservableObject {
    @Published private(set) var messages: [AIChatMessage] = []
    @Published private(set) var isSending = false
    @Published var error: String?

    private let storageKey = "abt.ai.chat.log"
    private var task: Task<Void, Never>?

    init() {
        load()
    }

    var transcript: String {
        let header = "ABT Wallet · Assistente AI\n\(Fmt.dateGroup(Date()))\n\n"
        return header + messages.map { message in
            (message.role == .user ? "Tu: " : "ABT: ") + message.text
        }.joined(separator: "\n\n")
    }

    func send(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        guard AIConfig.isConfigured else {
            error = "Configura il server AI: serve un endpoint e, se richiesto, una chiave."
            return
        }
        messages.append(AIChatMessage(role: .user, text: text))
        persist()
        isSending = true
        error = nil
        task = Task { [weak self] in
            await self?.request()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        isSending = false
    }

    func clear() {
        stop()
        messages = []
        error = nil
        persist()
    }

    private func request() async {
        defer { isSending = false }
        guard let url = AIConfig.chatURL else {
            error = "L'URL del server non è valido."
            return
        }
        var payload: [AIMessagePayload] = []
        if AIConfig.includeWalletContext {
            payload.append(AIMessagePayload(role: "system", content: systemPrompt))
        }
        payload += messages.suffix(16).map { AIMessagePayload(role: $0.role.rawValue, content: $0.text) }
        let body = AIRequestBody(model: AIConfig.model, messages: payload, temperature: 0.4)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 75
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !AIConfig.apiKey.isEmpty {
            request.setValue("Bearer \(AIConfig.apiKey)", forHTTPHeaderField: "Authorization")
        }

        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, response) = try await URLSession.shared.data(for: request)
            try Task.checkCancellation()
            guard let http = response as? HTTPURLResponse else {
                throw AIFailure(message: "Risposta non valida dal server.")
            }
            guard (200..<300).contains(http.statusCode) else {
                let apiError = try? JSONDecoder().decode(AIErrorBody.self, from: data)
                throw AIFailure(message: apiError?.error?.message ?? "Il server ha risposto HTTP \(http.statusCode).")
            }
            let decoded = try JSONDecoder().decode(AIResponseBody.self, from: data)
            guard let content = decoded.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !content.isEmpty else {
                throw AIFailure(message: "Il server non ha restituito testo.")
            }
            messages.append(AIChatMessage(role: .assistant, text: content))
            persist()
        } catch is CancellationError {
            // Interrotto dall'utente.
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private var systemPrompt: String {
        let store = AppStore.shared
        let assets = store.positions
            .sorted { store.value(of: $0) > store.value(of: $1) }
            .prefix(6)
            .map { "- \($0.symbol): \(Fmt.amount($0.amount)) · valore \(Fmt.fiat(store.value(of: $0)))" }
            .joined(separator: "\n")
        let payments = store.payments.prefix(5).map {
            "- \($0.merchant ?? $0.symbol): \($0.formatted)"
        }.joined(separator: "\n")
        return """
        Sei l'assistente di ABT Wallet, un portafoglio personale. Rispondi in italiano, in modo conciso e concreto.
        Non inventare prezzi, saldi o movimenti: usa solo i dati qui sotto. Se un dato manca, dillo.
        Non chiedere mai la chiave API o dati di accesso. Ricorda che non sei un consulente finanziario.

        Dati del portafoglio:
        - Utente: \(store.profile.username.isEmpty ? "utente" : store.profile.username)
        - Valuta visualizzata: \(Fmt.code.uppercased())
        - Liquidità: \(Fmt.fiat(store.cashBalance))
        - Valore asset: \(Fmt.fiat(store.portfolioValue))
        - Valore totale: \(Fmt.fiat(store.totalValue))
        - Asset principali:
        \(assets.isEmpty ? "- Nessun asset" : assets)
        - Ultimi pagamenti:
        \(payments.isEmpty ? "- Nessun pagamento" : payments)
        """
    }

    private func persist() {
        let recent = Array(messages.suffix(40))
        if let data = try? JSONEncoder().encode(recent) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([AIChatMessage].self, from: data) else { return }
        messages = saved
    }
}

// MARK: - Chat

struct AIStudioView: View {
    @StateObject private var engine = AIChatEngine()
    @State private var input = ""
    @State private var showSettings = false
    @State private var configured = AIConfig.isConfigured
    @FocusState private var focused: Bool

    private let suggestions = [
        "Riassumi il mio portafoglio",
        "Quanto ho speso questo mese?",
        "Dove posso tagliare le spese?",
        "Spiegami la diversificazione dei miei asset"
    ]

    var body: some View {
        VStack(spacing: 0) {
            if !configured {
                setupCard
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 10) {
                        if engine.messages.isEmpty {
                            emptyState
                        }
                        ForEach(engine.messages) { message in
                            bubble(message)
                        }
                        if engine.isSending {
                            typing
                        }
                        if let error = engine.error {
                            InlineBanner(kind: .error, message: error)
                        }
                        Color.clear.frame(height: 1).id("ai.bottom")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .onChange(of: engine.messages.count) { _, _ in
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo("ai.bottom", anchor: .bottom)
                    }
                }
                .onChange(of: engine.isSending) { _, _ in
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo("ai.bottom", anchor: .bottom)
                    }
                }
            }
            composer
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle("Assistente AI")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                    Haptics.tap()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
            }
        }
        .sheet(isPresented: $showSettings, onDismiss: {
            configured = AIConfig.isConfigured
        }) {
            NavigationStack {
                AIServerSettingsView()
            }
            .tint(Palette.accentBright)
        }
        .onAppear { configured = AIConfig.isConfigured }
    }

    private var setupCard: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                Text("Collega un server AI per iniziare")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
            }
            Text("OpenAI, OpenRouter, Groq oppure un server locale come Ollama. La chiave resta nel Keychain.")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            LabButton(title: "Configura server", icon: "server.rack") {
                showSettings = true
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard(radius: 18)
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
            Text("Chiedi qualcosa sul tuo portafoglio")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Palette.text)
            Text("L'assistente riceve solo i dati che gli consenti di vedere.")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
            VStack(spacing: 6) {
                ForEach(suggestions, id: \.self) { prompt in
                    Button {
                        engine.send(prompt)
                        Haptics.tap()
                    } label: {
                        Text(prompt)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 26)
    }

    private func bubble(_ message: AIChatMessage) -> some View {
        HStack {
            if message.role == .user { Spacer(minLength: 32) }
            Text(message.text)
                .font(.system(size: 13))
                .foregroundStyle(Palette.text)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    message.role == .user ? Palette.accentDim.opacity(0.75) : Palette.cardAlt,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            if message.role == .assistant { Spacer(minLength: 32) }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }

    private var typing: some View {
        HStack(spacing: 6) {
            ProgressView().tint(Palette.accentBright)
            Text("Sto pensando…")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 9) {
            TextField("Chiedi qualcosa…", text: $input, axis: .vertical)
                .lineLimit(1...4)
                .font(.system(size: 13))
                .foregroundStyle(Palette.text)
                .focused($focused)
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onSubmit { send() }

            Button {
                if engine.isSending {
                    engine.stop()
                } else {
                    send()
                }
            } label: {
                Image(systemName: engine.isSending ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !engine.isSending ? Palette.textTertiary : Palette.accent)
            }
            .buttonStyle(ABTPressableStyle())
            .accessibilityLabel(engine.isSending ? "Interrompi" : "Invia")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(.ultraThinMaterial)
    }

    private func send() {
        let text = input
        input = ""
        focused = false
        engine.send(text)
        Haptics.tap()
    }
}

// MARK: - Server AI

struct AIServerSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var provider: AIProvider = .openai
    @State private var base = AIConfig.baseURL
    @State private var model = AIConfig.model
    @State private var key = AIConfig.apiKey
    @State private var testing = false
    @State private var testMessage: String?
    @State private var testOK = false
    @State private var saved = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                LabBox(title: "Provider", icon: "point.3.connected.trianglepath.dotted") {
                    Picker("Provider", selection: $provider) {
                        ForEach(AIProvider.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Palette.accentBright)
                    .onChange(of: provider) { _, value in
                        guard value != .custom else { return }
                        base = value.baseURL
                        model = value.model
                    }
                    LabNote(text: provider.note)
                }

                LabBox(title: "Endpoint", icon: "server.rack") {
                    LabField(title: "Base URL", text: $base, placeholder: "https://api.openai.com/v1", keyboard: .URL)
                    LabField(title: "Modello", text: $model, placeholder: "gpt-4o-mini")
                    LabField(title: "API key (se richiesta)", text: $key, placeholder: "sk-…", secure: true)
                    LabNote(text: "La chiave viene salvata nel Keychain e non lascia questo iPhone tranne che verso l'endpoint scelto.")
                }

                if let testMessage {
                    InlineBanner(kind: testOK ? .success : .error, message: testMessage)
                }

                LabBox(title: "Azioni", icon: "wrench.and.screwdriver.fill") {
                    LabButton(title: testing ? "Verifica…" : "Verifica connessione", icon: "antenna.radiowaves.left.and.right", enabled: !testing) {
                        save()
                        test()
                    }
                    LabButton(title: "Salva", icon: "checkmark.seal.fill") {
                        save()
                        saved = true
                        Haptics.success()
                    }
                    if !key.isEmpty || !AIConfig.isConfigured {
                        LabButton(title: "Rimuovi chiave", icon: "key.slash.fill") {
                            key = ""
                            AIConfig.apiKey = ""
                            testMessage = nil
                            Haptics.warning()
                        }
                    }
                }

                if saved {
                    InlineBanner(kind: .success, message: "Impostazioni salvate.")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle("Server AI")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fine") { dismiss() }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
        }
    }

    private func save() {
        AIConfig.baseURL = base
        AIConfig.model = model
        AIConfig.apiKey = key
        saved = false
    }

    private func test() {
        guard let url = AIConfig.modelsURL else {
            testOK = false
            testMessage = "URL non valido."
            return
        }
        testing = true
        testMessage = nil
        Task {
            var request = URLRequest(url: url)
            request.timeoutInterval = 20
            if !AIConfig.apiKey.isEmpty {
                request.setValue("Bearer \(AIConfig.apiKey)", forHTTPHeaderField: "Authorization")
            }
            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                await MainActor.run {
                    testing = false
                    if (200..<300).contains(code) {
                        testOK = true
                        testMessage = "Connessione riuscita · HTTP \(code)."
                    } else if code == 404 {
                        testOK = true
                        testMessage = "Server raggiunto, ma /models non è esposto. Prova una chat."
                    } else if code == 401 || code == 403 {
                        testOK = false
                        testMessage = "Chiave non valida o non autorizzata (HTTP \(code))."
                    } else {
                        testOK = false
                        testMessage = "Il server ha risposto HTTP \(code)."
                    }
                }
            } catch {
                await MainActor.run {
                    testing = false
                    testOK = false
                    testMessage = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Modelli consigliati

struct AIModelsView: View {
    @State private var applied: String?

    var body: some View {
        LabScreen(title: "Modelli consigliati", subtitle: "Preset pronti: scegli un provider e la configurazione viene applicata.") {
            ForEach(AIProvider.allCases) { provider in
                LabBox(title: provider.title, icon: "cpu") {
                    Text(provider.baseURL)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                    Text(provider.model)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    LabButton(title: applied == provider.rawValue ? "Applicato" : "Usa questo", icon: "checkmark.circle.fill") {
                        AIConfig.baseURL = provider.baseURL
                        AIConfig.model = provider.model
                        applied = provider.rawValue
                        Haptics.success()
                    }
                }
            }
            InlineBanner(kind: .info, message: "Puoi cambiare modello e URL in qualsiasi momento da Server AI.")
        }
    }
}

// MARK: - Privacy

struct AIPrivacyView: View {
    @State private var include = AIConfig.includeWalletContext

    var body: some View {
        LabScreen(title: "Privacy AI", subtitle: "Decidi tu cosa viene inviato al server.") {
            LabBox(title: "Contesto", icon: "hand.raised.fill") {
                Toggle(isOn: Binding(
                    get: { include },
                    set: { value in
                        include = value
                        AIConfig.includeWalletContext = value
                    }
                )) {
                    Text("Includi saldi, asset e ultimi pagamenti")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabNote(text: include
                       ? "Il prompt di sistema contiene il riepilogo del portafoglio. Serve per risposte personalizzate."
                       : "Verranno inviati solo i messaggi che scrivi. Le risposte non conosceranno il tuo portafoglio.")
            }
            LabBox(title: "Cosa non parte mai", icon: "lock.shield.fill") {
                LabRow(title: "Chiave API", subtitle: "Resta nel Keychain del dispositivo", icon: "key.fill")
                LabDivider()
                LabRow(title: "Password e PIN", subtitle: "Non sono mai inclusi nel prompt", icon: "lock.fill")
                LabDivider()
                LabRow(title: "Storico completo", subtitle: "Solo gli ultimi 5 pagamenti, se attivi il contesto", icon: "clock.fill")
            }
            InlineBanner(kind: .info, message: "Il server che configuri riceve i messaggi via HTTPS. Controlla la sua informativa privacy.")
        }
    }
}

// MARK: - Export chat

struct AIChatExportView: View {
    @StateObject private var engine = AIChatEngine()

    var body: some View {
        LabScreen(title: "Esporta chat", subtitle: "Condividi la conversazione come testo.") {
            LabBox(title: "Conversazione", icon: "text.bubble.fill") {
                if engine.messages.isEmpty {
                    LabEmpty(text: "Nessun messaggio salvato.")
                } else {
                    Text(engine.transcript)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    ShareLink(item: engine.transcript) {
                        Label("Condividi", systemImage: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                    }
                }
                LabButton(title: "Svuota chat", icon: "trash", tint: Palette.negative) {
                    engine.clear()
                }
            }
            InlineBanner(kind: .info, message: "La chat è salvata solo su questo iPhone.")
        }
    }
}

// MARK: - Diagnostica

struct AIDiagnosticsView: View {
    @State private var results: [(String, Bool, String)] = []
    @State private var running = false

    var body: some View {
        LabScreen(title: "Diagnostica AI", subtitle: "Controlla configurazione, chiave e raggiungibilità del server.") {
            LabBox(title: "Controlli", icon: "stethoscope") {
                ForEach(Array(results.enumerated()), id: \.offset) { pair in
                    HStack(spacing: 8) {
                        Image(systemName: pair.element.1 ? "checkmark.circle.fill" : "xmark.octagon.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(pair.element.1 ? Palette.positive : Palette.negative)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.0)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(pair.element.2)
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                LabButton(title: running ? "Controllo…" : "Esegui diagnostica", icon: "play.fill", enabled: !running) {
                    run()
                }
            }
            LabBox(title: "Configurazione attuale", icon: "gearshape.fill") {
                LabRow(title: "Endpoint", subtitle: AIConfig.baseURL, icon: "server.rack")
                LabDivider()
                LabRow(title: "Modello", subtitle: AIConfig.model, icon: "cpu")
                LabDivider()
                LabRow(title: "Chiave", subtitle: AIConfig.apiKey.isEmpty ? "Nessuna (solo server locali)" : "Presente nel Keychain", icon: "key.fill")
                LabDivider()
                LabRow(title: "Contesto portafoglio", subtitle: AIConfig.includeWalletContext ? "Incluso" : "Escluso", icon: "hand.raised.fill")
            }
        }
    }

    private func run() {
        running = true
        results = []
        Task {
            var checks: [(String, Bool, String)] = []
            checks.append(("Endpoint configurato", AIConfig.chatURL != nil, AIConfig.baseURL))
            checks.append(("Autenticazione", AIConfig.isConfigured, AIConfig.apiKey.isEmpty ? "Nessuna chiave: ammesso solo per server locali" : "Chiave presente"))
            if let url = AIConfig.modelsURL {
                var request = URLRequest(url: url)
                request.timeoutInterval = 15
                if !AIConfig.apiKey.isEmpty {
                    request.setValue("Bearer \(AIConfig.apiKey)", forHTTPHeaderField: "Authorization")
                }
                do {
                    let (_, response) = try await URLSession.shared.data(for: request)
                    let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                    checks.append(("Rete", (200..<500).contains(code), "HTTP \(code) da /models"))
                } catch {
                    checks.append(("Rete", false, error.localizedDescription))
                }
            }
            checks.append(("MCP configurato", !(UserDefaults.standard.string(forKey: "abt.mcp.url") ?? "").isEmpty, "URL del connettore MCP"))
            let final = checks
            await MainActor.run {
                results = final
                running = false
            }
        }
    }
}
