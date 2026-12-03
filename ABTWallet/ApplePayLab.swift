import SwiftUI
import UIKit
import SafariServices

// MARK: - Apple Pay Lab

/// Playground locale per esplorare l'interfaccia e il codice di Apple Pay.
/// Non crea sessioni Apple Pay, non usa un Merchant ID e non addebita nulla:
/// il pannello mostrato è una simulazione dichiarata.
struct ApplePayLabView: View {
    @State private var request = "Paga 24,90 EUR con un pulsante nero"
    @State private var amount: Double = 24.90
    @State private var currency = "EUR"
    @State private var merchant = "ABT Vault"
    @State private var buttonType: DemoButtonType = .buy
    @State private var payStyle: DemoButtonStyle = .black
    @State private var shipping = false
    @State private var couponPercent: Int?
    @State private var transcript: [String] = []
    @State private var feedback: String?
    @State private var feedbackIsError = false
    @State private var showingMockSheet = false
    @State private var showingOfficialDemo = false
    @State private var loaded = false

    private let officialDemoURL = URL(string: "https://applepaydemo.apple.com")!

    private let presets = [
        "Paga 24,90 EUR con un pulsante nero",
        "Abbonamento 4,99 EUR",
        "Dona 5 USD con spedizione"
    ]

    var body: some View {
        SheetShell(title: "Apple Pay Lab", subtitle: "Demo locale · nessun addebito") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InlineBanner(
                        kind: .info,
                        message: "Il lab sotto è una simulazione. Per Apple Pay reale apri la demo ufficiale: il pagamento e il doppio clic sono gestiti dal sito Apple in Safari."
                    )

                    officialDemoCard
                    requestCard
                    configurationCard
                    previewCard
                    codeCard
                    transcriptCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showingMockSheet) {
            ApplePayMockSheet(
                amount: amountText,
                merchant: merchant.isEmpty ? "ABT Vault" : merchant,
                buttonLabel: buttonType.buttonLabel
            ) {
                append("Autorizzazione simulata · \(amountText)")
                append("Esito: pagamento demo completato, nessun addebito")
            }
        }
        .fullScreenCover(isPresented: $showingOfficialDemo, onDismiss: {
            append("Demo ufficiale chiusa · pagina web nascosta")
        }) {
            SafariView(url: officialDemoURL)
                .ignoresSafeArea()
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            append("Lab pronto · modalità simulazione")
        }
    }

    // MARK: Demo ufficiale

    private var officialDemoCard: some View {
        SettingsCard(title: "Demo ufficiale Apple") {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    Image(systemName: "safari.fill")
                        .font(.pro(17, .regular))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 30, height: 30)
                        .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("applepaydemo.apple.com")
                            .font(.pro(13, .semibold))
                            .foregroundStyle(Palette.text)
                        Text("Sito ufficiale · Apple Pay web")
                            .font(.pro(9.5, .regular))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                    Text("UFFICIALE")
                        .font(.pro(7.5, .black))
                        .tracking(0.8)
                        .foregroundStyle(Palette.accentBright)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Palette.accent.opacity(0.14), in: Capsule())
                }

                Text("Si apre in Safari. Apple Pay, la carta e il doppio clic del tasto laterale sono gestiti dal sito Apple, non dall'app. I valori si modificano nei blocchi di codice della pagina.")
                    .font(.pro(10, .regular))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Apple non espone un'API per precompilare la demo: copia i valori qui sotto e incollali nei blocchi del sito.")
                    .font(.pro(9, .regular))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button {
                        showingOfficialDemo = true
                        Haptics.tap()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "safari.fill")
                            Text("Apri demo ufficiale")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Button {
                        copyOfficialValues()
                    } label: {
                        Label("Copia valori", systemImage: "doc.on.doc")
                            .font(.pro(10, .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Text("Dopo la chiusura di Safari la pagina web sparisce; il banner e la configurazione restano nell'app.")
                    .font(.pro(9, .regular))
                    .foregroundStyle(Palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 10)
        }
    }

    private func copyOfficialValues() {
        let code = currency.isEmpty ? "EUR" : currency.uppercased()
        let text = """
        amount: \(amountCode)
        currency: \(code)
        merchant: \(merchant.isEmpty ? "ABT Vault" : merchant)
        buttonType: \(buttonType.rawValue)
        buttonStyle: \(payStyle.rawValue)
        shipping: \(shipping)
        """
        UIPasteboard.general.string = text
        append("Valori copiati per la demo ufficiale")
        Haptics.success()
    }

    // MARK: Richiesta

    private var requestCard: some View {
        SettingsCard(title: "Richiesta") {
            VStack(alignment: .leading, spacing: 10) {
                TextField("Descrivi il pagamento", text: $request, axis: .vertical)
                    .font(.pro(14, .medium))
                    .foregroundStyle(Palette.text)
                    .lineLimit(1...3)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 12)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Palette.stroke, lineWidth: 1)
                    )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(presets, id: \.self) { preset in
                            Button {
                                request = preset
                                applyRequest()
                            } label: {
                                Text(preset)
                                    .font(.pro(10, .semibold))
                                    .foregroundStyle(Palette.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(Palette.cardAlt, in: Capsule())
                                    .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }
                }

                if let feedback {
                    InlineBanner(kind: feedbackIsError ? .error : .success, message: feedback)
                }

                Button {
                    applyRequest()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "wand.and.stars")
                        Text("Genera codice e anteprima")
                    }
                }
                .buttonStyle(ABTPrimaryButtonStyle())
            }
            .padding(.vertical, 10)
        }
    }

    // MARK: Configurazione

    private var configurationCard: some View {
        SettingsCard(title: "Configurazione") {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    labeledField("Importo") {
                        TextField("24,90", text: Binding(
                            get: { String(format: "%.2f", amount) },
                            set: { amount = Double($0.replacingOccurrences(of: ",", with: ".")) ?? amount }
                        ))
                        .keyboardType(.decimalPad)
                    }
                    labeledField("Valuta") {
                        TextField("EUR", text: $currency)
                            .textInputAutocapitalization(.characters)
                            .onChange(of: currency) { _, value in
                                let clean = String(value.uppercased().filter { $0.isLetter }.prefix(3))
                                if clean != value { currency = clean }
                            }
                    }
                    .frame(width: 92)
                }

                labeledField("Esercente") {
                    TextField("ABT Vault", text: $merchant)
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tipo pulsante")
                            .font(.pro(9, .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Picker("Tipo", selection: $buttonType) {
                            ForEach(DemoButtonType.allCases) { type in
                                Text(type.label).tag(type)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Palette.text)
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Stile")
                            .font(.pro(9, .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Picker("Stile", selection: $payStyle) {
                            ForEach(DemoButtonStyle.allCases) { style in
                                Text(style.label).tag(style)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Palette.text)
                    }
                }

                Toggle(isOn: $shipping) {
                    HStack(spacing: 10) {
                        Image(systemName: "shippingbox.fill")
                            .font(.pro(13, .regular))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Richiedi spedizione")
                                .font(.pro(12.5, .medium))
                                .foregroundStyle(Palette.text)
                            Text("Aggiunge requiredShippingContactFields al codice")
                                .font(.pro(9, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                }
                .tint(Palette.accent)

                if let couponPercent {
                    HStack(spacing: 7) {
                        Image(systemName: "tag.fill")
                            .font(.pro(11, .semibold))
                            .foregroundStyle(Palette.accentBright)
                        Text("Sconto simulato: \(couponPercent)%")
                            .font(.pro(11, .medium))
                            .foregroundStyle(Palette.textSecondary)
                        Spacer()
                        Button("Rimuovi") {
                            self.couponPercent = nil
                        }
                        .font(.pro(10, .semibold))
                        .foregroundStyle(Palette.negative)
                    }
                }
            }
            .padding(.vertical, 10)
        }
    }

    private func labeledField<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.pro(9, .semibold))
                .foregroundStyle(Palette.textTertiary)
            content()
                .font(.pro(13, .medium))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Anteprima

    private var previewCard: some View {
        SettingsCard(title: "Anteprima") {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Checkout")
                            .font(.pro(9, .semibold))
                            .foregroundStyle(Palette.textTertiary)
                        Text(merchant.isEmpty ? "ABT Vault" : merchant)
                            .font(.pro(15, .semibold))
                            .foregroundStyle(Palette.text)
                    }
                    Spacer()
                    Text(amountText)
                        .font(.proMono(16, .bold))
                        .foregroundStyle(Palette.text)
                }

                HStack(spacing: 8) {
                    Image(systemName: "creditcard.fill")
                        .font(.pro(13, .regular))
                        .foregroundStyle(Palette.textSecondary)
                    Text("ABT Card · •••• 2718")
                        .font(.pro(10.5, .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Text("DEMO")
                        .font(.pro(8, .black))
                        .tracking(0.8)
                        .foregroundStyle(Palette.accentBright)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Palette.accent.opacity(0.14), in: Capsule())
                }

                Button {
                    append("Pannello simulato aperto · \(amountText)")
                    showingMockSheet = true
                    Haptics.tap()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                            .font(.pro(12, .semibold))
                        Text(buttonType.buttonLabel)
                            .font(.pro(15, .semibold))
                        Text("DEMO")
                            .font(.pro(8, .black))
                            .tracking(0.8)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background((payStyle == .black ? Color.white : Color.black).opacity(0.16), in: Capsule())
                    }
                    .foregroundStyle(payStyle == .black ? Color.white : Color.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(payStyle == .black ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(payStyle == .black ? Color.white.opacity(0.18) : Color.black.opacity(0.16), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Text("Pulsante e pannello simulati · nessun addebito")
                    .font(.pro(9, .regular))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.vertical, 10)
        }
    }

    // MARK: Codice

    private var codeCard: some View {
        SettingsCard(title: "Codice generato") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("HTML + JavaScript · mock")
                        .font(.pro(9, .semibold))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                    Button {
                        UIPasteboard.general.string = generatedCode
                        Haptics.success()
                    } label: {
                        Label("Copia", systemImage: "doc.on.doc")
                            .font(.pro(10, .semibold))
                            .foregroundStyle(Palette.accentBright)
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: true) {
                    Text(generatedCode)
                        .font(.system(size: 10, weight: .regular, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                        .textSelection(.enabled)
                        .padding(12)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.bg.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
            }
            .padding(.vertical, 10)
        }
    }

    // MARK: Transcript

    private var transcriptCard: some View {
        SettingsCard(title: "Transcript") {
            VStack(alignment: .leading, spacing: 8) {
                if transcript.isEmpty {
                    Text("Nessuna operazione. Genera una configurazione o apri il pannello simulato.")
                        .font(.pro(10.5, .regular))
                        .foregroundStyle(Palette.textTertiary)
                } else {
                    ForEach(transcript, id: \.self) { line in
                        Text(line)
                            .font(.system(size: 10, weight: .regular, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.vertical, 10)
        }
    }

    // MARK: Parsing

    private func applyRequest() {
        let text = request.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            feedback = "Scrivi una richiesta, ad esempio «Paga 24,90 EUR con un pulsante nero»."
            feedbackIsError = true
            return
        }

        let source = text as NSString
        let fullRange = NSRange(location: 0, length: source.length)
        let pattern = #"([0-9]+(?:[.,][0-9]{1,2})?)\s*(eur|usd|gbp|chf)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, options: [], range: fullRange),
              let amountRange = Range(match.range(at: 1), in: text) else {
            feedback = "Non trovo un importo. Prova con «24,90 EUR»."
            feedbackIsError = true
            return
        }

        let rawAmount = String(text[amountRange]).replacingOccurrences(of: ",", with: ".")
        guard let parsedAmount = Double(rawAmount), parsedAmount > 0 else {
            feedback = "L'importo non è valido."
            feedbackIsError = true
            return
        }
        amount = parsedAmount

        if match.range(at: 2).location != NSNotFound,
           let currencyRange = Range(match.range(at: 2), in: text) {
            currency = String(text[currencyRange]).uppercased()
        } else if currency.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            currency = "EUR"
        }

        let lower = text.lowercased()
        if lower.contains("abbon") || lower.contains("subscribe") {
            buttonType = .subscribe
        } else if lower.contains("dona") || lower.contains("donate") {
            buttonType = .donate
        } else if lower.contains("checkout") || lower.contains("carrello") {
            buttonType = .checkout
        } else {
            buttonType = .buy
        }

        payStyle = (lower.contains("bianco") || lower.contains("white")) ? .white : .black
        shipping = lower.contains("spedizion") || lower.contains("shipping") || lower.contains("indirizzo")

        if let couponRegex = try? NSRegularExpression(pattern: #"([0-9]{1,2})\s*%"#),
           let couponMatch = couponRegex.firstMatch(in: text, options: [], range: fullRange),
           let couponRange = Range(couponMatch.range(at: 1), in: text) {
            couponPercent = min(90, max(0, Int(text[couponRange]) ?? 0))
        } else {
            couponPercent = nil
        }

        feedback = "Configurazione aggiornata: \(amountText) · \(buttonType.label) · \(payStyle.label)"
        feedbackIsError = false
        append("Richiesta interpretata: \(text)")
        append("Config: \(amountText) · \(buttonType.rawValue) · \(payStyle.rawValue)\(shipping ? " · spedizione" : "")")
        Haptics.success()
    }

    private func append(_ line: String) {
        let stamp = Date().formatted(date: .omitted, time: .shortened)
        transcript.insert("\(stamp) · \(line)", at: 0)
        if transcript.count > 24 {
            transcript.removeLast()
        }
    }

    // MARK: Valori generati

    private var amountText: String {
        Fmt.currency(amount, code: currency.isEmpty ? "EUR" : currency.uppercased())
    }

    private var amountCode: String {
        String(format: "%.2f", amount)
    }

    private var generatedCode: String {
        let code = currency.isEmpty ? "EUR" : currency.uppercased()
        let safeMerchant = merchant
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let shippingLine = shipping
            ? ",\n  requiredShippingContactFields: [\"postalAddress\"]"
            : ""
        let couponLine = couponPercent.map { "\n// Sconto richiesto: \($0)%" } ?? ""

        return """
        // Apple Pay Lab · DEMO LOCALE
        // Nessuna sessione Apple Pay reale e nessun addebito.
        \(couponLine)
        <apple-pay-button
          buttonstyle="\(payStyle.rawValue)"
          type="\(buttonType.rawValue)"
          locale="it-IT">
        </apple-pay-button>

        const request = {
          countryCode: "IT",
          currencyCode: "\(code)",
          merchantCapabilities: ["supports3DS"],
          supportedNetworks: ["visa", "masterCard", "amex"],
          total: { label: "\(safeMerchant)", amount: "\(amountCode)" }\(shippingLine)
        };

        const session = new ApplePaySession(3, request);
        session.onvalidatemerchant = (event) => {
          // In produzione: il server o il PSP crea la merchant session.
          console.log("Merchant validation:", event.validationURL);
        };
        session.onpaymentauthorized = (event) => {
          // In produzione: invia event.payment al PSP.
          session.completePayment(ApplePaySession.STATUS_SUCCESS);
        };
        session.begin();
        """
    }
}

// MARK: - Tipi demo

enum DemoButtonType: String, CaseIterable, Identifiable {
    case buy
    case checkout
    case subscribe
    case donate

    var id: String { rawValue }

    var label: String {
        switch self {
        case .buy: return "Buy"
        case .checkout: return "Checkout"
        case .subscribe: return "Subscribe"
        case .donate: return "Donate"
        }
    }

    var buttonLabel: String {
        switch self {
        case .buy: return "Paga"
        case .checkout: return "Checkout"
        case .subscribe: return "Abbonati"
        case .donate: return "Dona"
        }
    }
}

enum DemoButtonStyle: String, CaseIterable, Identifiable {
    case black
    case white

    var id: String { rawValue }

    var label: String {
        switch self {
        case .black: return "Nero"
        case .white: return "Bianco"
        }
    }
}

// MARK: - Safari ufficiale

private struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Palette.accentBright)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

// MARK: - Pannello simulato

private struct ApplePayMockSheet: View {
    let amount: String
    let merchant: String
    let buttonLabel: String
    let onComplete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var stage: Stage = .review
    @State private var authorizationTask: Task<Void, Never>?
    @State private var completed = false

    private enum Stage: Equatable {
        case review, processing, done
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Pay")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("SIMULAZIONE · NESSUN ADDEBITO")
                        .font(.system(size: 7.5, weight: .black))
                        .tracking(0.8)
                        .foregroundStyle(.white.opacity(0.45))
                }
                Spacer()
                Button {
                    authorizationTask?.cancel()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0x5B6CB8), Color(hex: 0x29315F)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(height: 92)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text("ABT CARD")
                                    .font(.system(size: 10, weight: .black))
                                    .tracking(1.2)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("DEMO")
                                    .font(.system(size: 7, weight: .black))
                                    .tracking(0.8)
                                    .foregroundStyle(.white.opacity(0.7))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Color.white.opacity(0.14), in: Capsule())
                            }
                            Spacer()
                            Text("•••• 2718")
                                .font(.system(size: 15, weight: .medium, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .padding(14)
                    }

                    VStack(spacing: 5) {
                        Text(merchant)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                        Text(amount)
                            .font(.system(size: 34, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }

                    switch stage {
                    case .review:
                        VStack(spacing: 12) {
                            sideButton
                            Text("Doppio clic per pagare")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Il gesto qui è simulato: nessun tasto laterale viene letto.")
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundStyle(.white.opacity(0.42))
                                .multilineTextAlignment(.center)
                            Button {
                                authorize()
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: "faceid")
                                    Text("Simula autorizzazione")
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.white, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    case .processing:
                        VStack(spacing: 10) {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(1.1)
                            Text("Autorizzazione simulata…")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .padding(.vertical, 24)
                    case .done:
                        VStack(spacing: 10) {
                            PaymentCheckmark(trim: 1)
                                .frame(width: 62, height: 62)
                            Text("Fatto")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Pagamento demo completato · nessun addebito")
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundStyle(.white.opacity(0.45))
                                .multilineTextAlignment(.center)
                            Button("Chiudi") {
                                dismiss()
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.white, in: Capsule())
                            .buttonStyle(.plain)
                            .padding(.top, 6)
                        }
                        .padding(.vertical, 10)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
        .onDisappear {
            authorizationTask?.cancel()
        }
    }

    private var sideButton: some View {
        VStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color.white.opacity(0.82))
                .frame(width: 5, height: 46)
            Text("tasto laterale · simulato")
                .font(.system(size: 8.5, weight: .regular))
                .foregroundStyle(.white.opacity(0.32))
        }
    }

    private func authorize() {
        stage = .processing
        authorizationTask?.cancel()
        authorizationTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled, stage == .processing else { return }
            stage = .done
            if !completed {
                completed = true
                onComplete()
            }
            Haptics.success()
        }
    }
}
