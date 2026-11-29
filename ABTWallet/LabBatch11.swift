import SwiftUI
import UIKit

// MARK: - Batch 11 · AI, server e connettori (10 funzioni)

struct LabBatch11Section: View {
    var body: some View {
        LabGroup(title: "11 · AI e connettori") {
            LabLink(icon: "sparkles", title: "Assistente AI", subtitle: "Chat con un server OpenAI-compatible") { AIStudioView() }
            LabDivider()
            LabLink(icon: "server.rack", title: "Server AI", subtitle: "Endpoint, modello e chiave nel Keychain") { AIServerSettingsView() }
            LabDivider()
            LabLink(icon: "point.3.connected.trianglepath.dotted", title: "Connettori MCP", subtitle: "Tool da server MCP esterni") { MCPConnectorView() }
            LabDivider()
            LabLink(icon: "curlybraces", title: "Webhook tester", subtitle: "Invia un JSON e leggi la risposta") { WebhookTesterView() }
            LabDivider()
            LabLink(icon: "text.book.closed.fill", title: "Prompt pronti", subtitle: "Domande utili per il portafoglio") { PromptLibraryView() }
            LabDivider()
            LabLink(icon: "stethoscope", title: "Diagnostica AI", subtitle: "Endpoint, chiave e rete") { AIDiagnosticsView() }
            LabDivider()
            LabLink(icon: "cpu", title: "Modelli consigliati", subtitle: "Preset per provider e server locali") { AIModelsView() }
            LabDivider()
            LabLink(icon: "hand.raised.fill", title: "Privacy AI", subtitle: "Scegli cosa inviare al server") { AIPrivacyView() }
            LabDivider()
            LabLink(icon: "square.and.arrow.up", title: "Esporta chat", subtitle: "Condividi la conversazione") { AIChatExportView() }
            LabDivider()
            LabLink(icon: "rectangle.on.rectangle.angled", title: "Prova Liquid Glass", subtitle: "Vetro reale su sfondo colorato") { LiquidGlassPreviewView() }
        }
    }
}

// MARK: - Webhook

struct WebhookTesterView: View {
    @State private var url = UserDefaults.standard.string(forKey: "abt.webhook.url") ?? ""
    @State private var bodyText = "{\n  \"event\": \"test\",\n  \"source\": \"ABT Wallet\"\n}"
    @State private var running = false
    @State private var status = ""
    @State private var response = ""
    @State private var ok = false

    var body: some View {
        LabScreen(title: "Webhook tester", subtitle: "Invia un POST JSON a un endpoint tuo e controlla la risposta.") {
            LabBox(title: "Richiesta", icon: "paperplane.fill") {
                LabField(title: "URL", text: $url, placeholder: "https://example.com/webhook", keyboard: .URL)
                TextEditor(text: $bodyText)
                    .font(.system(size: 11, design: .monospaced))
                    .frame(minHeight: 120)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                LabButton(title: running ? "Invio…" : "Invia POST", icon: "arrow.up.right", enabled: !running && URL(string: url) != nil) {
                    send()
                }
                if !status.isEmpty {
                    InlineBanner(kind: ok ? .success : .error, message: status)
                }
            }

            if !response.isEmpty {
                LabBox(title: "Risposta", icon: "text.alignleft") {
                    Text(response)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    ShareLink(item: response) {
                        Label("Condividi", systemImage: "square.and.arrow.up")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                    }
                }
            }

            LabNote(text: "Il corpo deve essere JSON valido. Il timeout è di 20 secondi. L'URL viene ricordato sul dispositivo.")
        }
    }

    private func send() {
        guard let endpoint = URL(string: url.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            ok = false
            status = "URL non valido."
            return
        }
        guard let data = bodyText.data(using: .utf8),
              (try? JSONSerialization.jsonObject(with: data)) != nil else {
            ok = false
            status = "Il corpo non è JSON valido."
            return
        }
        UserDefaults.standard.set(endpoint.absoluteString, forKey: "abt.webhook.url")
        running = true
        status = ""
        response = ""
        Task {
            var request = URLRequest(url: endpoint)
            request.httpMethod = "POST"
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = data
            let started = Date()
            do {
                let (reply, http) = try await URLSession.shared.data(for: request)
                let code = (http as? HTTPURLResponse)?.statusCode ?? 0
                let elapsed = Int(Date().timeIntervalSince(started) * 1000)
                let text = String(decoding: reply.prefix(6000), as: UTF8.self)
                await MainActor.run {
                    running = false
                    ok = (200..<300).contains(code)
                    status = "HTTP \(code) · \(elapsed) ms"
                    response = text.isEmpty ? "(risposta vuota)" : text
                    if ok { Haptics.success() } else { Haptics.warning() }
                }
            } catch {
                await MainActor.run {
                    running = false
                    ok = false
                    status = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Prompt pronti

struct PromptLibraryView: View {
    private struct Prompt: Identifiable {
        let id = UUID()
        let title: String
        let text: String
        let icon: String
    }

    private let prompts: [Prompt] = [
        Prompt(title: "Riassunto del portafoglio", text: "Riassumi il mio portafoglio in cinque punti: valore, liquidità, asset principali, rischi e una cosa da controllare.", icon: "chart.pie.fill"),
        Prompt(title: "Spese del mese", text: "Analizza i pagamenti di questo mese, raggruppali per categoria e dimmi dove sto spendendo troppo.", icon: "creditcard.fill"),
        Prompt(title: "Piano di risparmio", text: "Proponimi un piano di risparmio realistico per i prossimi tre mesi, partendo dai miei dati.", icon: "banknote.fill"),
        Prompt(title: "Diversificazione", text: "La mia allocazione è diversificata? Spiega concentrazione e possibili squilibri senza dare consigli di investimento.", icon: "circle.grid.3x3.fill"),
        Prompt(title: "Spiegazione semplice", text: "Spiegami in parole semplici come si è mosso il valore del mio portafoglio nelle ultime settimane.", icon: "text.book.closed.fill"),
        Prompt(title: "Controllo pagamenti", text: "Elenca i pagamenti insoliti degli ultimi 30 giorni e spiega perché potrebbero meritare un controllo.", icon: "magnifyingglass")
    ]

    @State private var copied: UUID?

    var body: some View {
        LabScreen(title: "Prompt pronti", subtitle: "Domande già scritte: copiale e incollale nell'assistente.") {
            ForEach(prompts) { prompt in
                LabBox(title: prompt.title, icon: prompt.icon) {
                    Text(prompt.text)
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    LabButton(title: copied == prompt.id ? "Copiato" : "Copia prompt", icon: "doc.on.doc.fill") {
                        UIPasteboard.general.string = prompt.text
                        copied = prompt.id
                        Haptics.success()
                    }
                }
            }
        }
    }
}

// MARK: - Prova Liquid Glass

struct LiquidGlassPreviewView: View {
    @State private var tintIndex = 0

    private let tints: [Color?] = [nil, Palette.accent, Palette.positive, Color(hex: 0xFF9F0A)]

    var body: some View {
        LabScreen(title: "Prova Liquid Glass", subtitle: "Il vetro vero sopra un fondo colorato, con il tint opzionale.") {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0x1B2A6B), Color(hex: 0x0A84FF), Color(hex: 0x8B5CF6), Color(hex: 0xFF9F0A)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

                Circle()
                    .fill(Color.white.opacity(0.22))
                    .frame(width: 160, height: 160)
                    .blur(radius: 12)
                    .offset(x: -60, y: -50)
                Circle()
                    .fill(Color(hex: 0x35D07F).opacity(0.35))
                    .frame(width: 130, height: 130)
                    .blur(radius: 18)
                    .offset(x: 70, y: 60)

                VStack(spacing: 10) {
                    Text("Liquid Glass")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Questo pannello è una superficie di vetro reale.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                        Text("Blur + riflesso + bordo")
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .abtGlass(Capsule(), tint: tints[tintIndex], interactive: true)
                }
                .padding(18)
                .abtGlass(RoundedRectangle(cornerRadius: 24, style: .continuous), tint: tints[tintIndex])
            }
            .frame(height: 300)

            LabBox(title: "Tint", icon: "paintpalette.fill") {
                Picker("Tint", selection: $tintIndex) {
                    Text("Nessuno").tag(0)
                    Text("Blu").tag(1)
                    Text("Verde").tag(2)
                    Text("Ambra").tag(3)
                }
                .pickerStyle(.segmented)
                LabNote(text: "Su iOS 26 usa il Liquid Glass di sistema (glassEffect). Sulle versioni precedenti il fallback usa UIVisualEffectView con blur reale, non un gradiente finto.")
            }

            LabBox(title: "Dove viene usato", icon: "square.stack.3d.up.fill") {
                LabRow(title: "Barra di ricerca", subtitle: "Capsula interattiva in basso", icon: "magnifyingglass")
                LabDivider()
                LabRow(title: "Bottoni di pagamento", subtitle: "Tint e pressione nativa", icon: "creditcard.fill")
                LabDivider()
                LabRow(title: "Pannelli e ricevute", subtitle: "Vetro raggruppato con GlassEffectContainer", icon: "rectangle.on.rectangle")
            }
        }
    }
}
