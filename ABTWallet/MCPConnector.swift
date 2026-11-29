import SwiftUI
import Foundation

// MARK: - Client MCP (Streamable HTTP)

struct MCPToolInfo: Identifiable {
    let name: String
    let description: String
    let schema: String
    var id: String { name }
}

private struct MCPFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
final class MCPClient: ObservableObject {
    @Published private(set) var status = "Non connesso"
    @Published private(set) var tools: [MCPToolInfo] = []
    @Published private(set) var isBusy = false
    @Published var error: String?
    @Published private(set) var serverName = ""

    private var endpoint: URL?
    private var token = ""
    private var sessionID: String?
    private var protocolVersion = "2025-06-18"
    private var nextID = 1

    func connect(urlString: String, token: String) async {
        let clean = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: clean) else {
            error = "URL del server non valido."
            return
        }
        endpoint = url
        self.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        tools = []
        error = nil
        sessionID = nil
        protocolVersion = "2025-06-18"
        nextID = 1
        serverName = ""
        status = "Connessione…"
        isBusy = true
        defer { isBusy = false }

        do {
            let initialized = try await rpc("initialize", params: [
                "protocolVersion": "2025-06-18",
                "capabilities": [:] as [String: Any],
                "clientInfo": ["name": "ABT Wallet", "version": "2.54"]
            ])
            protocolVersion = initialized["protocolVersion"] as? String ?? protocolVersion
            if let info = initialized["serverInfo"] as? [String: Any],
               let name = info["name"] as? String, !name.isEmpty {
                serverName = name
            } else {
                serverName = url.host ?? "Server MCP"
            }
            try await notify("notifications/initialized")
            let listed = try await rpc("tools/list", params: [:])
            let raw = listed["tools"] as? [[String: Any]] ?? []
            tools = raw.compactMap { item in
                guard let name = item["name"] as? String, !name.isEmpty else { return nil }
                return MCPToolInfo(
                    name: name,
                    description: item["description"] as? String ?? "",
                    schema: pretty(item["inputSchema"])
                )
            }
            status = tools.isEmpty ? "Connesso · nessun tool" : "Connesso · \(tools.count) tool"
            Haptics.success()
        } catch {
            status = "Connessione non riuscita"
            self.error = error.localizedDescription
        }
    }

    func call(tool: String, arguments: String) async -> String {
        isBusy = true
        defer { isBusy = false }
        do {
            let parsed = try parse(arguments)
            let result = try await rpc("tools/call", params: ["name": tool, "arguments": parsed])
            if let content = result["content"] as? [[String: Any]] {
                let texts = content.compactMap { $0["text"] as? String }
                if !texts.isEmpty { return texts.joined(separator: "\n") }
            }
            return pretty(result)
        } catch {
            return "Errore: \(error.localizedDescription)"
        }
    }

    private func rpc(_ method: String, params: [String: Any]) async throws -> [String: Any] {
        let id = nextID
        nextID += 1
        let object = try await post([
            "jsonrpc": "2.0",
            "id": id,
            "method": method,
            "params": params
        ])
        if let error = object["error"] as? [String: Any] {
            throw MCPFailure(message: error["message"] as? String ?? "Errore JSON-RPC.")
        }
        guard let result = object["result"] as? [String: Any] else {
            throw MCPFailure(message: "Risposta senza result.")
        }
        return result
    }

    private func notify(_ method: String) async throws {
        _ = try? await post(["jsonrpc": "2.0", "method": method])
    }

    private func post(_ payload: [String: Any]) async throws -> [String: Any] {
        guard let endpoint else { throw MCPFailure(message: "Server non impostato.") }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json, text/event-stream", forHTTPHeaderField: "Accept")
        if let sessionID {
            request.setValue(sessionID, forHTTPHeaderField: "Mcp-Session-Id")
            request.setValue(protocolVersion, forHTTPHeaderField: "MCP-Protocol-Version")
        }
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw MCPFailure(message: "Risposta non valida.")
        }
        if let session = http.value(forHTTPHeaderField: "Mcp-Session-Id") {
            sessionID = session
        }
        guard (200..<300).contains(http.statusCode) || http.statusCode == 202 else {
            throw MCPFailure(message: "Server MCP: HTTP \(http.statusCode).")
        }
        if data.isEmpty { return [:] }
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return object
        }
        let text = String(decoding: data, as: UTF8.self)
        for line in text.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("data:") else { continue }
            let json = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
            guard json != "[DONE]" else { continue }
            if let payload = json.data(using: .utf8),
               let object = try? JSONSerialization.jsonObject(with: payload) as? [String: Any] {
                return object
            }
        }
        throw MCPFailure(message: "Risposta MCP non leggibile: il server non ha inviato JSON né eventi SSE.")
    }

    private func parse(_ text: String) throws -> Any {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [:] }
        guard let data = trimmed.data(using: .utf8) else {
            throw MCPFailure(message: "JSON non valido.")
        }
        do {
            return try JSONSerialization.jsonObject(with: data)
        } catch {
            throw MCPFailure(message: "Argomenti JSON non validi.")
        }
    }

    private func pretty(_ value: Any?) -> String {
        guard let value,
              JSONSerialization.isValidJSONObject(value),
              let data = try? JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: data, encoding: .utf8) else {
            return "—"
        }
        return text
    }
}

// MARK: - Schermata connettore

struct MCPConnectorView: View {
    @StateObject private var client = MCPClient()
    @State private var url = UserDefaults.standard.string(forKey: "abt.mcp.url") ?? ""
    @State private var token = Keychain.readSecret(for: "abt.mcp.token") ?? ""
    @State private var selected: MCPToolInfo?
    @State private var saved = false

    var body: some View {
        LabScreen(title: "Connettori MCP", subtitle: "Collega un server MCP via Streamable HTTP e usa i suoi tool.") {
            LabBox(title: "Server", icon: "server.rack") {
                LabField(title: "URL MCP", text: $url, placeholder: "https://server.example/mcp", keyboard: .URL)
                LabField(title: "Token (opzionale)", text: $token, placeholder: "Bearer token", secure: true)
                HStack(spacing: 8) {
                    LabButton(title: client.isBusy ? "Connessione…" : "Connetti", icon: "link", enabled: !client.isBusy) {
                        save()
                        Task { await client.connect(urlString: url, token: token) }
                    }
                    LabButton(title: saved ? "Salvato" : "Salva", icon: "checkmark") {
                        save()
                        saved = true
                        Haptics.success()
                    }
                }
                HStack(spacing: 6) {
                    Circle()
                        .fill(client.tools.isEmpty && !client.isBusy ? Palette.textTertiary : Palette.positive)
                        .frame(width: 6, height: 6)
                    Text(client.status)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    if !client.serverName.isEmpty {
                        Text(client.serverName)
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                            .lineLimit(1)
                    }
                }
                if let error = client.error {
                    InlineBanner(kind: .error, message: error)
                }
            }

            if !client.tools.isEmpty {
                LabBox(title: "Tool disponibili", icon: "wrench.and.screwdriver.fill") {
                    ForEach(client.tools) { tool in
                        Button {
                            selected = tool
                            Haptics.tap()
                        } label: {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tool.name)
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(Palette.text)
                                    if !tool.description.isEmpty {
                                        Text(tool.description)
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textSecondary)
                                            .lineLimit(2)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(ABTPressableStyle())
                        if tool.id != client.tools.last?.id { LabDivider() }
                    }
                }
            }

            LabBox(title: "Come funziona", icon: "info.circle.fill") {
                LabNote(text: "Il client esegue initialize, notifications/initialized e tools/list. La sessione Mcp-Session-Id viene mantenuta. Funziona con server MCP che espongono Streamable HTTP.")
            }
        }
        .sheet(item: $selected) { tool in
            MCPCallSheet(client: client, tool: tool)
        }
    }

    private func save() {
        UserDefaults.standard.set(url.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "abt.mcp.url")
        let clean = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            Keychain.deletePassword(for: "abt.mcp.token")
        } else {
            Keychain.saveSecret(clean, for: "abt.mcp.token")
        }
    }
}

private struct MCPCallSheet: View {
    @ObservedObject var client: MCPClient
    let tool: MCPToolInfo

    @Environment(\.dismiss) private var dismiss
    @State private var arguments = "{}"
    @State private var result = ""
    @State private var running = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if !tool.description.isEmpty {
                        Text(tool.description)
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    LabBox(title: "Schema", icon: "curlybraces") {
                        Text(tool.schema)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    LabBox(title: "Argomenti JSON", icon: "square.and.pencil") {
                        TextEditor(text: $arguments)
                            .font(.system(size: 11, design: .monospaced))
                            .frame(minHeight: 130)
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    LabButton(title: running ? "Esecuzione…" : "Esegui tool", icon: "play.fill", enabled: !running) {
                        running = true
                        Task {
                            result = await client.call(tool: tool.name, arguments: arguments)
                            running = false
                        }
                    }
                    if !result.isEmpty {
                        LabBox(title: "Risultato", icon: "text.alignleft") {
                            Text(result)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(Palette.text)
                                .fixedSize(horizontal: false, vertical: true)
                            ShareLink(item: result) {
                                Label("Condividi", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Palette.accentBright)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle(tool.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
            }
        }
        .tint(Palette.accentBright)
    }
}
