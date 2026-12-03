import SwiftUI
import UIKit
import AudioToolbox

/// Pagamento contactless con la stessa sequenza di Apple Pay:
/// carta, importo, doppio tocco sul tasto laterale, biometria,
/// attesa casuale di 1-3 secondi e conferma animata sotto la carta.
///
/// Nota di piattaforma: iOS non espone alle app la pressione del tasto
/// laterale. Il "doppio clic" qui è un doppio tocco sull'area dedicata
/// dell'overlay, con la stessa grafica e lo stesso ritmo.
struct ContactlessPayView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let cards: [AssetCard]
    @State private var selectedCard: AssetCard
    @State private var stage: Stage = .amount
    @State private var amountInput = ""
    @State private var errorMessage: String?
    @State private var appeared = false
    @State private var authorizedAmount: Double?
    @State private var authBusy = false
    @State private var showPIN = false
    @State private var showOptions = false
    @State private var category: PaymentCategory = .shopping
    @State private var splitEnabled = false
    @State private var splitPercent: Double = 50
    @State private var tapStep = 0
    @State private var tapGeneration = 0
    @State private var checkTrim: CGFloat = 0
    @State private var checkScale: CGFloat = 0.62
    @State private var applePayAuthorized = false
    @StateObject private var applePay = ABTApplePayCoordinator()

    private enum Stage: Equatable {
        case amount, authorize, processing, done
    }

    init(card: AssetCard, cards: [AssetCard] = []) {
        let list = cards.isEmpty ? [card] : cards
        self.cards = list
        _selectedCard = State(initialValue: card)
    }

    // MARK: - Valori

    private var parsedAmount: Double {
        Double(amountInput.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var isLiquidity: Bool {
        selectedCard.id == LiquidityCard.id
    }

    /// La carta liquidità spende la valuta scelta; le carte asset la valuta
    /// di visualizzazione dell'app.
    private var paymentCurrency: String {
        isLiquidity ? store.liquidityCode : Fmt.code.uppercased()
    }

    private var paymentRate: Double {
        let rate = CurrencyService.shared.rate(for: paymentCurrency)
        return rate > 0 ? rate : 1
    }

    private var livePosition: Position? {
        guard !isLiquidity else { return nil }
        return store.positions.first { $0.id == selectedCard.id }
    }

    private var liveValueUSD: Double {
        guard let livePosition else { return selectedCard.fiatValue }
        return store.value(of: livePosition)
    }

    private var availableValue: Double {
        isLiquidity ? store.cashBalance * paymentRate : liveValueUSD * Fmt.rate
    }

    private var cardLast4: String {
        String(selectedCard.number.filter { $0.isNumber }.suffix(4))
    }

    private var secondCard: AssetCard? {
        cards.first(where: { $0.id != selectedCard.id && $0.id != LiquidityCard.id })
    }

    private var splitActive: Bool {
        splitEnabled && secondCard != nil && !isLiquidity
    }

    private var splitSecondLast4: String {
        guard let second = secondCard else { return "" }
        return String(second.number.filter { $0.isNumber }.suffix(4))
    }

    private var firstShare: Double {
        splitActive ? parsedAmount * splitPercent / 100 : parsedAmount
    }

    private var amountText: String {
        Fmt.currency(parsedAmount, code: paymentCurrency)
    }

    private var authorizedText: String {
        Fmt.currency(authorizedAmount ?? parsedAmount, code: paymentCurrency)
    }

    private var canPay: Bool {
        parsedAmount > 0 && parsedAmount <= availableValue + 0.01
    }

    private var biometryLine: String {
        Biometrics.canAuthenticateOrPasscode
            ? "Conferma con \(Biometrics.label)"
            : "Autorizzazione non disponibile"
    }

    // MARK: - Corpo

    var body: some View {
        ZStack {
            background

            switch stage {
            case .amount:
                amountScreen
            case .authorize:
                authorizeScreen
            case .processing:
                processingScreen
            case .done:
                successScreen
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let preferred = cards.first(where: { $0.id.uuidString == store.defaultCardID }) {
                selectedCard = preferred
            }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                appeared = true
            }
        }
        .sheet(isPresented: $showOptions) {
            PaymentOptionsSheet(
                category: $category,
                splitEnabled: $splitEnabled,
                splitPercent: $splitPercent,
                secondCard: secondCard
            )
        }
        .sheet(isPresented: $showPIN, onDismiss: {
            if stage == .authorize { authBusy = false }
        }) {
            PaymentPinPrompt {
                showPIN = false
                authBusy = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    beginProcessing()
                }
            }
            .environmentObject(store)
        }
    }

    private var background: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(
                colors: [Color.white.opacity(0.09), .clear],
                center: .top,
                startRadius: 40,
                endRadius: 520
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - Importo

    private var amountScreen: some View {
        VStack(spacing: 0) {
            topBar(title: "ABT Pay", showsOptions: true)

            ScrollView {
                VStack(spacing: 18) {
                    cardThumb
                        .padding(.top, 6)

                    VStack(spacing: 2) {
                        Text("ABT Vault")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                        Text(amountInput.isEmpty ? Fmt.currency(0, code: paymentCurrency) : amountText)
                            .font(.system(size: 50, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                            .contentTransition(.numericText())
                            .animation(.snappy(duration: 0.18), value: parsedAmount)
                    }

                    if cards.count > 1 {
                        cardSelector
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color(red: 1, green: 0.35, blue: 0.35))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 26)
                    }

                    keypad
                        .padding(.top, 2)

                    Button {
                        confirmAmount()
                    } label: {
                        Text("Paga")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(canPay ? .black : .white.opacity(0.35))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(
                                Capsule().fill(canPay ? Color.white : Color.white.opacity(0.08))
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canPay || applePay.isPresenting)
                    .padding(.horizontal, 24)
                    .padding(.top, 4)

                    Text("\(selectedCard.symbol) · disponibile \(Fmt.currency(availableValue, code: paymentCurrency))")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.bottom, 18)
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var cardThumb: some View {
        AssetCardFace(card: selectedCard, cornerRadius: 18)
            .frame(width: 292, height: 184)
            .shadow(color: .black.opacity(0.55), radius: 24, y: 16)
            .rotation3DEffect(
                .degrees(appeared ? 0 : -14),
                axis: (x: 1, y: 0, z: 0),
                perspective: 0.55
            )
            .offset(y: appeared ? 0 : 40)
            .opacity(appeared ? 1 : 0)
    }

    private var cardSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(cards) { item in
                    Button {
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedCard = item
                            errorMessage = nil
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: store.isCardFrozen(item.id) ? "lock.fill" : "creditcard.fill")
                                .font(.system(size: 10, weight: .semibold))
                            Text(item.symbol)
                                .font(.system(size: 11, weight: .semibold))
                            Text("•••• " + String(item.number.filter { $0.isNumber }.suffix(4)))
                                .font(.system(size: 10, weight: .regular))
                                .foregroundStyle(item.id == selectedCard.id ? .black.opacity(0.6) : .white.opacity(0.45))
                        }
                        .foregroundStyle(item.id == selectedCard.id ? .black : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(item.id == selectedCard.id ? Color.white : Color.white.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private let keypadKeys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ",", "0", "⌫"]

    private var keypad: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(keypadKeys, id: \.self) { key in
                Button {
                    press(key)
                } label: {
                    Group {
                        if key == "⌫" {
                            Image(systemName: "delete.left")
                                .font(.system(size: 22, weight: .medium))
                        } else {
                            Text(key)
                                .font(.system(size: 26, weight: .regular))
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(width: 66, height: 58)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(key == "⌫" ? "Cancella" : key)
            }
        }
        .padding(.horizontal, 24)
    }

    private func press(_ key: String) {
        Haptics.tap()
        errorMessage = nil
        switch key {
        case "⌫":
            if !amountInput.isEmpty { amountInput.removeLast() }
        case ",":
            guard !amountInput.contains(",") else { return }
            amountInput.append(amountInput.isEmpty ? "0," : ",")
        default:
            if let comma = amountInput.firstIndex(of: ","),
               amountInput.distance(from: comma, to: amountInput.endIndex) > 2 {
                return
            }
            guard amountInput.count < 9 else { return }
            amountInput.append(key)
        }
    }

    // MARK: - Autorizzazione

    private var authorizeScreen: some View {
        VStack(spacing: 0) {
            topBar(title: "", showsOptions: false)

            Spacer(minLength: 8)

            cardThumb

            VStack(spacing: 4) {
                Text(authorizedText)
                    .font(.system(size: 38, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("a ABT Vault")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.top, 16)

            Spacer(minLength: 10)

            VStack(spacing: 14) {
                sideButton

                HStack(spacing: 7) {
                    ForEach(0..<2, id: \.self) { index in
                        Circle()
                            .fill(index < tapStep ? Color.white : Color.white.opacity(0.22))
                            .frame(width: 7, height: 7)
                    }
                }

                Text("Doppio tocco per pagare")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)

                Text(biometryLine)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.white.opacity(0.45))

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(red: 1, green: 0.35, blue: 0.35))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 26)
                }
            }
            .padding(.bottom, 40)
        }
        .contentShape(Rectangle())
        .onTapGesture { registerTap() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Doppio tocco per pagare \(authorizedText)")
        .accessibilityAddTraits(.isButton)
    }

    private var sideButton: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color.white.opacity(0.85))
                .frame(width: 5, height: 54)
            Text("tasto laterale")
                .font(.system(size: 9, weight: .regular))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(.leading, 10)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.trailing, 12)
    }

    private func registerTap() {
        guard stage == .authorize, !authBusy else { return }
        let now = Date()
        tapGeneration += 1
        let generation = tapGeneration
        if now.timeIntervalSince(lastTapAt) < 0.42 {
            lastTapAt = .distantPast
            tapStep = 2
            Haptics.selection()
            beginAuthorization()
        } else {
            lastTapAt = now
            tapStep = 1
            Haptics.tap()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 700_000_000)
                if tapGeneration == generation { tapStep = 0 }
            }
        }
    }

    @State private var lastTapAt = Date.distantPast

    private func beginAuthorization() {
        guard let amount = authorizedAmount ?? (parsedAmount > 0 ? parsedAmount : nil) else { return }
        let first = splitActive ? amount * splitPercent / 100 : amount
        if let problem = store.canCharge(cardID: selectedCard.id, amount: first, currency: paymentCurrency) {
            errorMessage = problem
            tapStep = 0
            Haptics.warning()
            return
        }
        if splitActive, let second = secondCard {
            let share = amount - first
            if let problem = store.canCharge(cardID: second.id, amount: share, currency: paymentCurrency) {
                errorMessage = problem
                tapStep = 0
                Haptics.warning()
                return
            }
        }

        authBusy = true
        errorMessage = nil
        Task { @MainActor in
            let ok = await Biometrics.authenticateOrPasscode(reason: "Paga \(authorizedText) con ABT Vault")
            guard ok else {
                authBusy = false
                tapStep = 0
                errorMessage = "\(Biometrics.label) non riconosciuto. Riprova."
                Haptics.warning()
                return
            }
            if store.hasPaymentPIN {
                showPIN = true
            } else {
                beginProcessing()
            }
        }
    }

    private func beginProcessing() {
        guard stage == .authorize, let amount = authorizedAmount else { return }
        authBusy = false
        tapStep = 0
        withAnimation(.easeInOut(duration: 0.25)) { stage = .processing }
        let delay = Double.random(in: 1.0...3.0)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled, stage == .processing else { return }
            guard performPayment(amount) else {
                stage = .authorize
                tapStep = 0
                errorMessage = store.lastPaymentError ?? "Pagamento non riuscito. Riprova."
                Haptics.warning()
                return
            }
            completePayment()
        }
    }

    // MARK: - Elaborazione e conferma

    private var processingScreen: some View {
        VStack(spacing: 0) {
            topBar(title: "", showsOptions: false)

            Spacer(minLength: 8)

            cardThumb

            Text(authorizedText)
                .font(.system(size: 34, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.top, 18)

            VStack(spacing: 10) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.15)
                Text("Elaborazione…")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.top, 22)

            Spacer(minLength: 40)
        }
        .accessibilityLabel("Elaborazione del pagamento in corso")
    }

    private var successScreen: some View {
        VStack(spacing: 0) {
            topBar(title: "", showsOptions: false)

            Spacer(minLength: 8)

            cardThumb

            VStack(spacing: 12) {
                PaymentCheckmark(trim: checkTrim)
                    .frame(width: 76, height: 76)
                    .scaleEffect(checkScale)
                    .padding(.top, 22)

                Text("Fatto")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(.white)

                Text(authorizedText)
                    .font(.system(size: 15, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.55))

                Text("\(selectedCard.symbol) · •••• \(cardLast4) · ABT Vault")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(.bottom, 30)

            Spacer(minLength: 10)

            Button("Fatto") {
                dismiss()
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.white, in: Capsule())
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Pagamento completato, \(authorizedText)")
        .onAppear {
            Haptics.paymentConfirmed()
            Sound.paymentSuccess()
            withAnimation(.easeOut(duration: 0.55)) { checkTrim = 1 }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { checkScale = 1 }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 3_600_000_000)
                if stage == .done { dismiss() }
            }
        }
    }

    private func completePayment() {
        stage = .done
        checkTrim = 0
        checkScale = 0.62
    }

    // MARK: - Pagamento

    private func confirmAmount() {
        let value = parsedAmount
        guard value > 0 else {
            errorMessage = "Inserisci un importo maggiore di zero."
            Haptics.warning()
            return
        }
        guard value <= availableValue + 0.01 else {
            errorMessage = "Importo superiore al disponibile della carta."
            Haptics.warning()
            return
        }
        let first = splitActive ? value * splitPercent / 100 : value
        if let problem = store.canCharge(cardID: selectedCard.id, amount: first, currency: paymentCurrency) {
            errorMessage = problem
            Haptics.warning()
            return
        }
        if splitActive, let second = secondCard {
            let share = value - first
            if let problem = store.canCharge(cardID: second.id, amount: share, currency: paymentCurrency) {
                errorMessage = problem
                Haptics.warning()
                return
            }
        }
        Haptics.selection()
        errorMessage = nil
        authorizedAmount = value

        // Se Apple Pay è configurato e disponibile, il doppio clic del tasto
        // laterale lo gestisce il pannello di sistema. Altrimenti si usa il
        // flusso interno, identico nella sequenza ma senza hardware reale.
        if ABTApplePayConfig.isConfigured && ABTApplePayConfig.canPresent {
            beginApplePay(value)
        } else {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                stage = .authorize
            }
        }
    }

    private func beginApplePay(_ amount: Double) {
        applePayAuthorized = false
        applePay.start(
            amount: amount,
            currency: paymentCurrency,
            label: "ABT Vault"
        ) { [self] in
            // Registra il pagamento, ma lascia che sia la chiusura del
            // pannello di sistema a mostrare la conferma: altrimenti la
            // schermata "Fatto" partirebbe dietro al pannello Apple Pay.
            let ok = performPayment(amount)
            applePayAuthorized = ok
            if !ok {
                stage = .amount
                errorMessage = store.lastPaymentError ?? "Pagamento non riuscito. Riprova."
            }
            return ok
        } onFinish: { [self] in
            let succeeded = applePayAuthorized
            applePayAuthorized = false
            guard stage != .done else { return }
            if succeeded {
                completePayment()
            } else if let message = applePay.lastError {
                stage = .authorize
                errorMessage = message
            } else {
                stage = .amount
                if errorMessage == nil { errorMessage = "Apple Pay annullato." }
            }
        }
    }

    private func performPayment(_ amount: Double) -> Bool {
        if splitActive, let second = secondCard {
            let first = amount * splitPercent / 100
            let secondShare = amount - first
            let code = Fmt.code.uppercased()
            let a = store.recordPayment(
                symbol: selectedCard.symbol,
                image: selectedCard.imageURL,
                amount: first,
                currency: code,
                last4: cardLast4,
                assetID: selectedCard.id,
                category: category.rawValue,
                notify: false
            )
            let b = store.recordPayment(
                symbol: second.symbol,
                image: second.imageURL,
                amount: secondShare,
                currency: code,
                last4: splitSecondLast4,
                assetID: second.id,
                category: category.rawValue,
                notify: false
            )
            guard a, b else { return false }
            NotificationService.shared.notifyPayment(
                amount: amount,
                currency: code,
                symbol: selectedCard.symbol,
                last4: cardLast4,
                category: category.rawValue
            )
            return true
        }

        return store.recordPayment(
            symbol: selectedCard.symbol,
            image: selectedCard.imageURL,
            amount: amount,
            currency: paymentCurrency,
            last4: cardLast4,
            assetID: isLiquidity ? nil : selectedCard.id,
            category: category.rawValue,
            debitUSD: isLiquidity ? store.usdValue(of: amount, in: paymentCurrency) : nil
        )
    }

    // MARK: - Top bar

    private func topBar(title: String, showsOptions: Bool) -> some View {
        HStack(spacing: 12) {
            Button {
                guard stage != .processing else { return }
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.10), in: Circle())
            }
            .buttonStyle(.plain)
            .opacity(stage == .processing ? 0.3 : 1)
            .accessibilityLabel("Chiudi")

            Spacer()

            if !title.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .semibold))
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(.white.opacity(0.75))
            }

            Spacer()

            if showsOptions {
                Button {
                    Haptics.tap()
                    showOptions = true
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Opzioni pagamento")
            } else {
                Color.clear.frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

// MARK: - Check Apple Pay

/// Cerchio bianco con spunta nera disegnata progressivamente.
struct PaymentCheckmark: View {
    var trim: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white)
            Circle()
                .stroke(Color.white.opacity(0.25), lineWidth: 1)
                .padding(-5)
            Path { path in
                path.move(to: CGPoint(x: 22, y: 39))
                path.addLine(to: CGPoint(x: 32, y: 50))
                path.addLine(to: CGPoint(x: 55, y: 25))
            }
            .trim(from: 0, to: trim)
            .stroke(
                Color.black,
                style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round)
            )
            .frame(width: 76, height: 76)
        }
        .frame(width: 76, height: 76)
    }
}

// MARK: - Opzioni

private struct PaymentOptionsSheet: View {
    @Binding var category: PaymentCategory
    @Binding var splitEnabled: Bool
    @Binding var splitPercent: Double
    let secondCard: AssetCard?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Categoria")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 7) {
                                ForEach(PaymentCategory.allCases) { item in
                                    Button {
                                        category = item
                                        Haptics.tap()
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: item.icon)
                                                .font(.system(size: 10, weight: .semibold))
                                            Text(item.label)
                                                .font(.system(size: 11, weight: .semibold))
                                        }
                                        .foregroundStyle(category == item ? Color.black : Palette.text)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 7)
                                        .background(category == item ? Palette.accentBright : Palette.card, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    if let secondCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: $splitEnabled) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Dividi su due carte")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text("\(secondCard.symbol) · •••• " + String(secondCard.number.filter { $0.isNumber }.suffix(4)))
                                        .font(.system(size: 10, weight: .regular))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                            }
                            .tint(Palette.accent)

                            if splitEnabled {
                                Slider(value: $splitPercent, in: 10...90, step: 5)
                                    .tint(Palette.accent)
                                Text("\(Int(splitPercent))% prima carta · \(100 - Int(splitPercent))% seconda")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .padding(14)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        Text("Per dividere il pagamento serve una seconda carta nel portafoglio.")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
                .padding(20)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle("Opzioni")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .foregroundStyle(Palette.accentBright)
                }
            }
        }
        .presentationDetents([.medium])
        .preferredColorScheme(.dark)
    }
}

// MARK: - Suono pagamento

enum Sound {
    /// Tono di conferma del sistema, lo stesso usato dai pagamenti contactless.
    static func paymentSuccess() {
        AudioServicesPlaySystemSound(1103)
    }
}
