import SwiftUI
import UIKit
import AudioToolbox

/// Pagamento contactless in stile Apple Pay: importo, carta, biometria, suono e ricevuta.
struct ContactlessPayView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let cards: [AssetCard]
    @State private var selectedCard: AssetCard
    @State private var phase: Phase = .ready
    @State private var stage: Stage = .amount
    @State private var amountInput = ""
    @State private var merchant = ""
    @State private var enteredAmount: Double?
    @State private var errorMessage: String?
    @State private var appeared = false
    @State private var pulsing = false
    @State private var receiptShown = false
    @State private var category: PaymentCategory = .shopping
    @State private var splitEnabled = false
    @State private var splitPercent: Double = 50
    @State private var showPIN = false
    @State private var nfcNotice: String?
    @StateObject private var nfc = NFCReader()
    @State private var payCurrency = ""
    @State private var amountMode: AmountMode = .value
    @State private var assetInput = ""
    @State private var walletAddressInput = ""
    @State private var coinFlying = false
    @State private var dissolve = false
    @State private var dissolveStart = Date()
    @FocusState private var amountFocused: Bool

    private enum Phase {
        case ready, authenticating, authorized, failed
    }

    /// Modo di inserimento: importo in valuta oppure quantità di asset.
    private enum AmountMode {
        case value, asset
    }

    private enum Stage {
        case amount, pay
    }

    init(card: AssetCard, cards: [AssetCard] = []) {
        let list = cards.isEmpty ? [card] : cards
        self.cards = list
        _selectedCard = State(initialValue: card)
    }

    /// Legge un tag NFC reale e ne usa la richiesta di pagamento.
    private func readPaymentTag() {
        Haptics.tap()
        nfcNotice = nil
        nfc.read { result in
            switch result {
            case .success(let request):
                if let merchant = request.merchant, !merchant.isEmpty {
                    self.merchant = merchant
                }
                if let amount = request.amount, amount > 0 {
                    self.amountInput = String(format: "%.3f", amount).replacingOccurrences(of: ".", with: ",")
                    self.enteredAmount = amount
                    self.stage = .pay
                }
                self.nfcNotice = L10n.t("Tag NFC letto", "NFC tag read")
            case .failure(let error):
                self.nfcNotice = error.message
            }
        }
    }

    private var biometryAvailable: Bool { Biometrics.available }

    private var parsedAmount: Double {
        return Double(amountInput.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var assetQuantity: Double {
        return Double(assetInput.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    /// Importo effettivo in valuta, calcolato anche quando si inserisce la quantità.
    private var enteredValue: Double {
        switch amountMode {
        case .value:
            return parsedAmount
        case .asset:
            let unitPrice = selectedCard.priceUSD * Fmt.rate
            return assetQuantity * unitPrice
        }
    }

    private var amountBinding: Binding<String> {
        amountMode == .value ? $amountInput : $assetInput
    }

    /// Indirizzo del wallet della carta: senza questo il pagamento non parte.
    private var expectedWalletAddress: String {
        let own = selectedCard.address.trimmingCharacters(in: .whitespacesAndNewlines)
        if !own.isEmpty { return own }
        return store.watchAddresses.first?.address.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var addressMatches: Bool {
        let expected = expectedWalletAddress.lowercased()
        guard !expected.isEmpty else { return true }
        let entered = walletAddressInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return entered == expected
    }

    /// La carta liquidità spende la valuta scelta al momento del pagamento.
    private var isLiquidity: Bool {
        return selectedCard.id == LiquidityCard.id
    }

    private var paymentCurrency: String {
        guard isLiquidity else { return Fmt.code.uppercased() }
        let chosen = payCurrency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return chosen.isEmpty ? store.liquidityCode : chosen
    }

    private var paymentRate: Double {
        let rate = CurrencyService.shared.rate(for: paymentCurrency)
        return rate > 0 ? rate : 1
    }

    private var availableValue: Double {
        return isLiquidity ? store.cashBalance * paymentRate : selectedCard.fiatValue * Fmt.rate
    }

    private var amountText: String {
        guard let enteredAmount else { return "" }
        return Fmt.currency(enteredAmount, code: paymentCurrency, decimals: 3)
    }

    private var availableText: String {
        return Fmt.currency(availableValue, code: paymentCurrency, decimals: 3)
    }

    private func spentUSD(_ amount: Double) -> Double {
        return isLiquidity ? store.usdValue(of: amount, in: paymentCurrency) : store.toUSD(amount)
    }

    private var cardLast4: String {
        return String(selectedCard.number.filter { $0.isNumber }.suffix(4))
    }

    private var secondCard: AssetCard? {
        return cards.first(where: { $0.id != selectedCard.id })
    }

    private var splitActive: Bool {
        return splitEnabled && secondCard != nil && !isLiquidity && secondCard?.id != LiquidityCard.id
    }

    private var splitSecondLast4: String {
        guard let second = secondCard else { return "" }
        return String(second.number.filter { $0.isNumber }.suffix(4))
    }

    private var statusLine: String {
        switch phase {
        case .ready:
            return biometryAvailable
                ? "Avvicina l'iPhone al terminale, poi conferma con \(Biometrics.label)"
                : "\(Biometrics.label) non disponibile: non puoi attivare il pagamento"
        case .authenticating:
            return "Verifica \(Biometrics.label) in corso…"
        case .authorized:
            return "Pagamento autorizzato"
        case .failed:
            return "Autorizzazione negata"
        }
    }

    private var buttonTitle: String {
        switch phase {
        case .authorized: return "Pagato"
        case .failed: return "Riprova con \(Biometrics.label)"
        default: return L10n.t("Attiva e paga", "Activate and pay")
        }
    }

    private var buttonColor: Color {
        return phase == .authorized ? Palette.positive : Color(hex: 0x0A84FF)
    }

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                topBar

                Spacer(minLength: 6)

                cardStage

                if stage == .amount {
                    amountEntry
                } else {
                    amountBlock

                    Spacer(minLength: 10)

                    actionArea
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)

            if receiptShown {
                receipt
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(4)
            }

            if dissolve {
                TechDissolveOverlay(start: dissolveStart)
                    .allowsHitTesting(false)
                    .zIndex(5)
            }

            if coinFlying {
                CoinFlyView(imageURL: selectedCard.imageURL, symbol: selectedCard.symbol)
                    .allowsHitTesting(false)
                    .zIndex(6)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.78)) { appeared = true }
            pulsing = true
            if let preferred = cards.first(where: { $0.id.uuidString == AppStore.shared.defaultCardID }) {
                selectedCard = preferred
            }
            amountFocused = true
        }
        .sheet(isPresented: $showPIN, onDismiss: {
            if phase == .authenticating { phase = .ready }
        }) {
            PaymentPinPrompt {
                finishPayment()
            }
            .environmentObject(AppStore.shared)
        }
    }

    private var background: some View {
        ZStack {
            Color(hex: 0x05070C).ignoresSafeArea()
            RadialGradient(
                colors: [Color(hex: 0x0A84FF).opacity(0.28), Color.clear],
                center: .center,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.white.opacity(0.12), in: Circle())
            }
            .buttonStyle(ABTPressableStyle())

            Spacer()

            Text("ABT Pay")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)

            Spacer()

            Image(systemName: biometryAvailable ? Biometrics.icon : "exclamationmark.triangle")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 32, height: 32)
        }
        .padding(.top, 12)
    }

    private var cardStage: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .stroke(Color(hex: 0x0A84FF).opacity(0.55), lineWidth: 2)
                    .frame(width: 200 + CGFloat(index) * 50, height: 200 + CGFloat(index) * 50)
                    .scaleEffect(pulsing ? 1.14 : 0.86)
                    .opacity(pulsing ? 0 : 0.5)
                    .animation(
                        .easeOut(duration: 2.4)
                            .repeatForever(autoreverses: false)
                            .delay(Double(index) * 0.6),
                        value: pulsing
                    )
            }

            AssetCardFace(card: selectedCard)
                .frame(height: 205)
                .cardTilt(20)
                .rotation3DEffect(
                    .degrees(appeared ? 0 : -26),
                    axis: (x: 1, y: 0, z: 0),
                    perspective: 0.55
                )
                .offset(y: appeared ? 0 : 150)
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)
                .shadow(color: Color.black.opacity(0.55), radius: 26, y: 18)

            if phase == .authorized && !receiptShown {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(Palette.positive)
                    .shadow(color: Palette.positive.opacity(0.45), radius: 20)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .frame(height: 262)
    }

    private func modeChip(_ title: String, mode: AmountMode) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.18)) { amountMode = mode }
            amountFocused = true
        } label: {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(amountMode == mode ? Color(hex: 0x05070C) : .white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(amountMode == mode ? Color.white.opacity(0.92) : Color.white.opacity(0.10)))
                .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var amountEntry: some View {
        VStack(spacing: 12) {
            if cards.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(cards) { item in
                            Button {
                                Haptics.tap()
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    selectedCard = item
                                    // La liquidità si paga solo per valore, non in quantità di asset.
                                    if item.id == LiquidityCard.id { amountMode = .value }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: item.isFrozen ? "lock.fill" : "creditcard.fill")
                                        .font(.system(size: 10, weight: .semibold))
                                    Text(item.symbol)
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .foregroundStyle(item.id == selectedCard.id ? Color(hex: 0x05070C) : .white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule().fill(item.id == selectedCard.id ? Color.white.opacity(0.92) : Color.white.opacity(0.10))
                                )
                                .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }

            if isLiquidity {
                VStack(spacing: 5) {
                    Text(L10n.t("PAGHI IN", "PAYING IN"))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(.white.opacity(0.45))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(store.liquidityCurrencies, id: \.self) { code in
                                Button {
                                    payCurrency = code
                                    Haptics.tap()
                                } label: {
                                    Text(code)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(paymentCurrency == code ? Color(hex: 0x05070C) : .white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(paymentCurrency == code ? Color.white.opacity(0.9) : Color.white.opacity(0.1)))
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                        .padding(.horizontal, 2)
                    }
                }
            }

            HStack(spacing: 8) {
                modeChip(L10n.t("Valuta", "Currency"), mode: .value)
                if !isLiquidity {
                    modeChip(L10n.t("Asset", "Asset"), mode: .asset)
                }
            }

            Text(amountMode == .value
                 ? L10n.t("QUANTO VUOI PAGARE?", "HOW MUCH DO YOU WANT TO PAY?")
                 : L10n.t("QUANTA QUANTITÀ?", "HOW MUCH QUANTITY?"))
                .font(.system(size: 10, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(.white.opacity(0.55))

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if amountMode == .value {
                    Text(Fmt.symbol(for: paymentCurrency.lowercased()))
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }
                TextField("", text: amountBinding, prompt: Text("0,000").foregroundStyle(.white.opacity(0.3)))
                    .keyboardType(.decimalPad)
                    .focused($amountFocused)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .monospacedDigit()
                    .frame(maxWidth: 220)
                if amountMode == .asset {
                    Text(selectedCard.symbol)
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }

            if amountMode == .asset {
                Text("≈ " + Fmt.currency(enteredValue, code: paymentCurrency, decimals: 3))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                    .monospacedDigit()
                Text("\(L10n.t("Disponibile", "Available")) \(Fmt.amount(selectedCard.amount, decimals: 3)) \(selectedCard.symbol)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                Text("\(selectedCard.symbol) · \(L10n.t("Disponibile", "Available")) \(availableText)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }

            if enteredValue > 0 {
                paymentPreview(amount: enteredValue)
                    .padding(.top, 2)
            }

            TextField("", text: $merchant, prompt: Text(L10n.t("Esercente (opzionale)", "Merchant (optional)")).foregroundStyle(.white.opacity(0.3)))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.08), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                .frame(maxWidth: 260)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "wallet.pass")
                    Text(L10n.t("INDIRIZZO WALLET", "WALLET ADDRESS"))
                    Spacer()
                    if !walletAddressInput.isEmpty {
                        Image(systemName: addressMatches ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(addressMatches ? Palette.positive : Palette.negative)
                    }
                }
                .font(.system(size: 9, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.5))

                TextField("", text: $walletAddressInput, prompt: Text(L10n.t("Indirizzo del wallet", "Wallet address")).foregroundStyle(.white.opacity(0.3)))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.asciiCapable)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(addressMatches ? Color.white.opacity(0.12) : Palette.negative.opacity(0.55), lineWidth: 1)
                    )

                if !expectedWalletAddress.isEmpty {
                    Text(L10n.t("Wallet della carta:", "Card wallet:") + " " + Fmt.shortAddress(expectedWalletAddress, keep: 6))
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .frame(maxWidth: 300)

            Button {
                readPaymentTag()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 10, weight: .semibold))
                    Text(nfc.scanning ? L10n.t("Lettura…", "Reading…") : L10n.t("Leggi tag NFC", "Read NFC tag"))
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.10), in: Capsule())
            }
            .buttonStyle(ABTPressableStyle())
            .disabled(nfc.scanning)

            if let nfcNotice {
                Text(nfcNotice)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 280)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(PaymentCategory.allCases) { item in
                        Button {
                            category = item
                            Haptics.tap()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 9, weight: .semibold))
                                Text(item.label)
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundStyle(category == item ? Color(hex: 0x05070C) : .white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(category == item ? Color.white.opacity(0.9) : Color.white.opacity(0.1)))
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }
                .padding(.horizontal, 2)
            }

            if cards.count > 1 && !isLiquidity && secondCard?.id != LiquidityCard.id {
                VStack(spacing: 6) {
                    Toggle(isOn: $splitEnabled) {
                        Text(L10n.t("Dividi su due carte", "Split across two cards"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .tint(Color(hex: 0x0A84FF))
                    .frame(maxWidth: 260)

                    if splitActive, let second = secondCard {
                        Slider(value: $splitPercent, in: 10...90, step: 5)
                            .tint(Color(hex: 0x0A84FF))
                            .frame(maxWidth: 260)
                        Text("\(Int(splitPercent))% \(selectedCard.symbol) · \(100 - Int(splitPercent))% \(second.symbol)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.negative)
                    .multilineTextAlignment(.center)
            }

            Button {
                confirmAmount()
            } label: {
                Text(L10n.t("Continua", "Continue"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Capsule().fill(Color(hex: 0x0A84FF)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                    .shadow(color: Color(hex: 0x0A84FF).opacity(0.35), radius: 18, y: 8)
            }
            .buttonStyle(ABTPressableStyle())
            .disabled(enteredValue <= 0 || !addressMatches)
            .opacity(enteredValue > 0 && addressMatches ? 1 : 0.45)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var amountBlock: some View {
        VStack(spacing: 6) {
            Text(amountText)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .minimumScaleFactor(0.55)
                .lineLimit(1)

                            Text(selectedCard.symbol + " · " + (merchant.isEmpty ? L10n.t("Pagamento contactless", "Contactless payment") : merchant))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))

            if let enteredAmount, enteredAmount > 0 {
                paymentPreview(amount: enteredAmount)
                    .padding(.top, 2)
            }

            Text(errorMessage ?? statusLine)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(errorMessage == nil ? .white.opacity(0.55) : Palette.negative)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            Button {
                editAmount()
            } label: {
                Text(L10n.t("Modifica importo", "Edit amount"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x0A84FF))
            }
            .buttonStyle(ABTPressableStyle())
            .padding(.top, 2)
        }
        .padding(.top, 6)
    }

    private var actionArea: some View {
        VStack(spacing: 12) {
            Button {
                startPayment()
            } label: {
                HStack(spacing: 10) {
                    switch phase {
                    case .authenticating:
                        ProgressView()
                            .tint(.white)
                    case .authorized:
                        Image(systemName: "checkmark.circle.fill")
                    default:
                        Image(systemName: biometryAvailable ? Biometrics.icon : "lock.fill")
                    }
                    Text(buttonTitle)
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .abtGlass(Capsule(), tint: buttonColor, interactive: true)
                .shadow(color: buttonColor.opacity(0.32), radius: 18, y: 8)
            }
            .buttonStyle(ABTPressableStyle())
            .disabled(phase == .authenticating || phase == .authorized || !biometryAvailable)
            .opacity(biometryAvailable ? 1 : 0.5)
        }
    }

    private var receipt: some View {
        VStack(spacing: 14) {
            Spacer()

            VStack(spacing: 14) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundStyle(Palette.positive)

                Text(L10n.t("Pagamento completato", "Payment complete"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Palette.text)

                Text(amountText)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()

                VStack(spacing: 0) {
                    receiptRow(L10n.t("Carta", "Card"), selectedCard.symbol + " · •••• " + cardLast4)
                    if !merchant.isEmpty {
                        divider
                        receiptRow(L10n.t("Esercente", "Merchant"), merchant)
                    }
                    divider
                    receiptRow(L10n.t("Categoria", "Category"), category.label)
                    if splitActive, let second = secondCard {
                        divider
                        receiptRow(L10n.t("Seconda carta", "Second card"), second.symbol + " · •••• " + splitSecondLast4)
                    }
                    divider
                    receiptRow(L10n.t("Data", "Date"), Fmt.dateGroup(Date()) + " · " + Fmt.time(Date()))
                    divider
                    receiptRow(L10n.t("Titolare", "Holder"), selectedCard.username)
                }
                .padding(.horizontal, 14)
                // Dentro il pannello in vetro: blocco translucido, niente secondo vetro.
                .abtFlatCard()

                HStack(spacing: 10) {
                    ShareLink(item: receiptText) {
                        Label(L10n.t("Condividi", "Share"), systemImage: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .abtFlat(Capsule())
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text(L10n.t("Fatto", "Done"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Palette.accent, in: Capsule())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            // Pannello statico: la glass interattiva lo farebbe rimbalzare al tocco.
            .abtGlass(RoundedRectangle(cornerRadius: 28, style: .continuous))

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
        .background(Color(hex: 0x05070C).opacity(0.72).ignoresSafeArea())
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private func receiptRow(_ title: String, _ value: String) -> some View {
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
        .padding(.vertical, 11)
    }

    private var receiptText: String {
        var lines: [String] = []
        lines.append("ABT Wallet · " + L10n.t("Ricevuta di pagamento", "Payment receipt"))
        lines.append(L10n.t("Importo", "Amount") + ": " + amountText)
        lines.append(selectedCard.symbol + " •••• " + cardLast4)
        if splitActive, let second = secondCard {
            lines.append(L10n.t("Seconda carta", "Second card") + ": " + second.symbol + " •••• " + splitSecondLast4)
        }
        lines.append(L10n.t("Categoria", "Category") + ": " + category.label)
        if !merchant.isEmpty {
            lines.append(L10n.t("Esercente", "Merchant") + ": " + merchant)
        }
        lines.append(Fmt.dateGroup(Date()) + " · " + Fmt.time(Date()))
        lines.append(L10n.t("Titolare", "Holder") + ": " + selectedCard.username)
        return lines.joined(separator: "\n")
    }

    private var previewFirstShare: Double {
        let value = enteredAmount ?? parsedAmount
        return splitActive ? value * splitPercent / 100 : value
    }

    private var previewSecondShare: Double {
        let value = enteredAmount ?? parsedAmount
        return splitActive ? value - value * splitPercent / 100 : 0
    }

    private func remainingQuantity(_ card: AssetCard, amount: Double) -> Double {
        guard card.priceUSD > 0 else { return card.amount }
        return max(0, card.amount - store.toUSD(amount) / card.priceUSD)
    }

    private func paymentPreview(amount: Double) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.down.right.circle.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text(L10n.t("DOPO IL PAGAMENTO", "AFTER PAYMENT"))
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.2)
                Spacer()
            }
            .foregroundStyle(.white.opacity(0.5))

            if isLiquidity {
                let balance = store.cashBalance * paymentRate
                previewRow(
                    title: L10n.t("Saldo", "Balance") + " " + paymentCurrency,
                    before: Fmt.currency(balance, code: paymentCurrency, decimals: 2),
                    after: Fmt.currency(max(0, balance - previewFirstShare), code: paymentCurrency, decimals: 2)
                )
                if paymentCurrency != "USD" {
                    previewRow(
                        title: L10n.t("Addebito sul saldo", "Debited from balance"),
                        before: Fmt.fiat(store.cashBalance),
                        after: Fmt.fiat(max(0, store.cashBalance - spentUSD(amount)))
                    )
                }
            } else {
                previewRow(
                    title: "Quantità " + selectedCard.symbol,
                    before: Fmt.amount(selectedCard.amount),
                    after: Fmt.amount(remainingQuantity(selectedCard, amount: previewFirstShare))
                )
            }

            if splitActive, let second = secondCard {
                previewRow(
                    title: "Quantità " + second.symbol,
                    before: Fmt.amount(second.amount),
                    after: Fmt.amount(remainingQuantity(second, amount: previewSecondShare))
                )
            }

            previewRow(
                title: "Totale",
                before: Fmt.fiat(store.portfolioValue),
                after: Fmt.fiat(max(0, store.portfolioValue - spentUSD(amount)))
            )
        }
        .padding(10)
        .frame(maxWidth: 300)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private func previewRow(title: String, before: String, after: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
            Spacer(minLength: 6)
            Text(before)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.4))
                .strikethrough(true, color: .white.opacity(0.3))
            Image(systemName: "arrow.right")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.white.opacity(0.35))
            Text(after)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .monospacedDigit()
    }

    private func confirmAmount() {
        let value = enteredValue
        guard value > 0 else {
            errorMessage = L10n.t("Inserisci un importo maggiore di zero.", "Enter an amount greater than zero.")
            Haptics.warning()
            return
        }
        guard addressMatches else {
            errorMessage = L10n.t(
                "Indirizzo wallet non valido: inserisci l'indirizzo della carta per autorizzare il pagamento.",
                "Invalid wallet address: enter the card wallet address to authorize the payment."
            )
            Haptics.warning()
            return
        }

        let firstShare = splitActive ? value * splitPercent / 100 : value
        let second = splitActive ? secondCard : nil
        let secondShare = splitActive ? value - firstShare : 0

        if firstShare > availableValue + 0.01 {
            errorMessage = L10n.t("Importo superiore al disponibile della carta.", "Amount exceeds the card balance.")
            Haptics.warning()
            return
        }
        if let second, secondShare > second.fiatValue * Fmt.rate + 0.01 {
            errorMessage = L10n.t("La seconda carta non copre la sua parte.", "The second card can't cover its share.")
            Haptics.warning()
            return
        }
        if AppStore.shared.isCardFrozen(selectedCard.id) || (second.map { AppStore.shared.isCardFrozen($0.id) } ?? false) {
            errorMessage = L10n.t("Una delle carte è bloccata: sbloccala da Gestisci carta.", "One of the cards is frozen: unlock it in Manage card.")
            Haptics.warning()
            return
        }
        let limit = AppStore.shared.cardLimit(selectedCard.id)
        if limit > 0, AppStore.shared.paidToday(for: selectedCard.id) + firstShare > limit {
            errorMessage = L10n.t("Superi il limite giornaliero della carta.", "This exceeds the card daily limit.")
            Haptics.warning()
            return
        }
        if let second {
            let secondLimit = AppStore.shared.cardLimit(second.id)
            if secondLimit > 0, AppStore.shared.paidToday(for: second.id) + secondShare > secondLimit {
                errorMessage = L10n.t("Superi il limite giornaliero della seconda carta.", "This exceeds the daily limit of the second card.")
                Haptics.warning()
                return
            }
        }
        Haptics.tap()
        errorMessage = nil
        amountFocused = false
        withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
            enteredAmount = value
            stage = .pay
            amountInput = ""
            assetInput = ""
        }
    }

    private func editAmount() {
        Haptics.tap()
        withAnimation(.easeInOut(duration: 0.2)) {
            stage = .amount
            enteredAmount = nil
            phase = .ready
            errorMessage = nil
            receiptShown = false
            dissolve = false
            coinFlying = false
        }
        amountFocused = true
    }

    private func startPayment() {
        guard phase != .authenticating, phase != .authorized, biometryAvailable else { return }
        Haptics.tap()
        errorMessage = nil
        withAnimation(.easeInOut(duration: 0.2)) { phase = .authenticating }
        Task {
            let success = await Biometrics.authenticate(reason: "Attiva e paga con ABT Wallet")
            if success {
                if AppStore.shared.hasPaymentPIN {
                    showPIN = true
                } else {
                    finishPayment()
                }
            } else {
                Haptics.warning()
                withAnimation(.easeInOut(duration: 0.2)) { phase = .failed }
                errorMessage = "\(Biometrics.label) non riconosciuto: il pagamento resta disattivato."
            }
        }
    }

    private func finishPayment() {
        Sound.paymentSuccess()
        Haptics.success()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { phase = .authorized }
        // Dissolvenza "tech" a pixel e moneta 3D sparata verso la fotocamera.
        dissolveStart = Date()
        dissolve = true
        coinFlying = true
        Task {
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.25)) {
                    coinFlying = false
                    dissolve = false
                }
            }
        }
        if let amount = enteredAmount {
            if splitActive, let second = secondCard {
                let firstShare = amount * splitPercent / 100
                let secondShare = amount - firstShare
                AppStore.shared.recordPayment(
                    symbol: selectedCard.symbol,
                    image: selectedCard.imageURL,
                    amount: firstShare,
                    currency: Fmt.code.uppercased(),
                    last4: cardLast4,
                    merchant: merchant,
                    assetID: selectedCard.id,
                    category: category.rawValue
                )
                AppStore.shared.recordPayment(
                    symbol: second.symbol,
                    image: second.imageURL,
                    amount: secondShare,
                    currency: Fmt.code.uppercased(),
                    last4: splitSecondLast4,
                    merchant: merchant,
                    assetID: second.id,
                    category: category.rawValue
                )
            } else {
                AppStore.shared.recordPayment(
                    symbol: selectedCard.symbol,
                    image: selectedCard.imageURL,
                    amount: amount,
                    currency: paymentCurrency,
                    last4: cardLast4,
                    merchant: merchant,
                    assetID: isLiquidity ? nil : selectedCard.id,
                    category: category.rawValue,
                    debitUSD: isLiquidity ? store.usdValue(of: amount, in: paymentCurrency) : nil
                )
            }
        }
        Task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { receiptShown = true }
        }
    }
}

// MARK: - Suono pagamento

enum Sound {
    /// Tono di conferma del sistema, lo stesso usato dai pagamenti contactless.
    static func paymentSuccess() {
        AudioServicesPlaySystemSound(1103)
    }
}

// MARK: - Dissolvenza a pixel (effetto tech)

/// Copre lo schermo con una griglia di pixel che scompare in ordine casuale,
/// come se l'interfaccia si dissolvesse in miliardi di pixel.
struct TechDissolveOverlay: View {
    var start: Date

    private let columns = 26
    private let rows = 48
    private let duration: Double = 1.15

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            GeometryReader { proxy in
                let progress = min(1, max(0, timeline.date.timeIntervalSince(start) / duration))
                Canvas { context, size in
                    let cellWidth = size.width / CGFloat(columns)
                    let cellHeight = size.height / CGFloat(rows)
                    for row in 0..<rows {
                        for column in 0..<columns {
                            let hash = Double((row &* 73856093) ^ (column &* 19349663) & 0xFFFF) / 65535.0
                            let threshold = hash * 0.82
                            let local = min(1, max(0, (progress - threshold) / 0.18))
                            if local >= 1 { continue }
                            let inset = 0.5 * local
                            let rect = CGRect(
                                x: CGFloat(column) * cellWidth,
                                y: CGFloat(row) * cellHeight,
                                width: max(0, cellWidth - inset),
                                height: max(0, cellHeight - inset)
                            )
                            let alpha = 1 - local
                            context.fill(
                                Path(rect),
                                with: .color(Color(hex: 0x05070C).opacity(alpha))
                            )
                            if local > 0.05 {
                                context.fill(
                                    Path(rect.insetBy(dx: rect.width * 0.35, dy: rect.height * 0.35)),
                                    with: .color(Color(hex: 0x0A84FF).opacity(alpha * 0.55))
                                )
                            }
                        }
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Moneta 3D verso la fotocamera

/// Moneta con l'immagine dell'asset che parte dal centro e viene sparata
/// verso la fotocamera del telefono ruotando in 3D.
struct CoinFlyView: View {
    let imageURL: String
    let symbol: String

    @ObservedObject private var logos = AssetLogoStore.shared
    @State private var animate = false

    private var face: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xFFD770), Color(hex: 0xC98A16), Color(hex: 0xFFE7A8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .stroke(Color.white.opacity(0.55), lineWidth: 3)
            Circle()
                .stroke(Color(hex: 0x8A5A00).opacity(0.55), lineWidth: 1)
                .padding(7)
            if let image = logos.image(for: imageURL) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(14)
                    .clipShape(Circle())
            } else {
                Text(String(symbol.prefix(4)))
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: 0x3A2500))
            }
        }
        .frame(width: 112, height: 112)
        .shadow(color: Color.black.opacity(0.5), radius: 18, y: 12)
    }

    var body: some View {
        GeometryReader { proxy in
            face
                .rotation3DEffect(
                    .degrees(animate ? 760 : -20),
                    axis: (x: 0.35, y: 1, z: 0.15),
                    perspective: 0.9
                )
                .scaleEffect(animate ? 3.2 : 0.3)
                .offset(y: animate ? -proxy.size.height * 0.32 : 60)
                .opacity(animate ? 0 : 1)
                .blur(radius: animate ? 8 : 0)
                .position(x: proxy.size.width / 2, y: proxy.size.height * 0.56)
                .onAppear {
                    withAnimation(.easeIn(duration: 1.1)) { animate = true }
                }
        }
        .ignoresSafeArea()
        .task { logos.load(imageURL) }
    }
}
