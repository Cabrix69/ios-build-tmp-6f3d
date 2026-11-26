import SwiftUI
import UIKit

/// Pagamento contactless in stile Apple Pay: prima si sceglie l'importo,
/// poi la carta sale, i cerchi si propagano e il pulsante si attiva con la biometria.
struct ContactlessPayView: View {
    @Environment(\.dismiss) private var dismiss
    let card: AssetCard

    private enum Phase {
        case ready, authenticating, authorized, failed
    }

    private enum Stage {
        case amount, pay
    }

    @State private var phase: Phase = .ready
    @State private var stage: Stage = .amount
    @State private var amountInput = ""
    @State private var enteredAmount: Double?
    @State private var errorMessage: String?
    @State private var appeared = false
    @State private var pulsing = false
    @FocusState private var amountFocused: Bool

    private var biometryAvailable: Bool { Biometrics.available }

    private var parsedAmount: Double {
        return Double(amountInput.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var amountText: String {
        guard let enteredAmount else { return "" }
        return Fmt.currency(enteredAmount, code: Fmt.code, decimals: 2)
    }

    private var availableText: String {
        return Fmt.fiat(card.fiatValue)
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
        default: return "Attiva e paga"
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

                Spacer(minLength: 8)

                cardStage

                if stage == .amount {
                    amountEntry
                } else {
                    amountBlock

                    Spacer(minLength: 12)

                    actionArea
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.78)) { appeared = true }
            pulsing = true
            amountFocused = true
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
                    .frame(width: 210 + CGFloat(index) * 54, height: 210 + CGFloat(index) * 54)
                    .scaleEffect(pulsing ? 1.14 : 0.86)
                    .opacity(pulsing ? 0 : 0.5)
                    .animation(
                        .easeOut(duration: 2.4)
                            .repeatForever(autoreverses: false)
                            .delay(Double(index) * 0.6),
                        value: pulsing
                    )
            }

            AssetCardFace(card: card)
                .frame(height: 210)
                .rotation3DEffect(
                    .degrees(appeared ? 0 : -26),
                    axis: (x: 1, y: 0, z: 0),
                    perspective: 0.55
                )
                .offset(y: appeared ? 0 : 150)
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)
                .shadow(color: Color.black.opacity(0.55), radius: 26, y: 18)

            if phase == .authorized {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(Palette.positive)
                    .shadow(color: Palette.positive.opacity(0.45), radius: 20)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .frame(height: 286)
    }

    private var amountEntry: some View {
        VStack(spacing: 12) {
            Text("QUANTO VUOI PAGARE?")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(.white.opacity(0.55))

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Fmt.symbol(for: Fmt.code))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                TextField("", text: $amountInput, prompt: Text("0,00").foregroundStyle(.white.opacity(0.3)))
                    .keyboardType(.decimalPad)
                    .focused($amountFocused)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .monospacedDigit()
                    .frame(maxWidth: 210)
            }

            Text("\(card.symbol) · Disponibile \(availableText)")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.negative)
                    .multilineTextAlignment(.center)
            }

            Button {
                confirmAmount()
            } label: {
                Text("Continua")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Capsule().fill(Color(hex: 0x0A84FF)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                    .shadow(color: Color(hex: 0x0A84FF).opacity(0.35), radius: 18, y: 8)
            }
            .buttonStyle(ABTPressableStyle())
            .disabled(parsedAmount <= 0)
            .opacity(parsedAmount > 0 ? 1 : 0.45)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private var amountBlock: some View {
        VStack(spacing: 6) {
            Text(amountText)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .minimumScaleFactor(0.55)
                .lineLimit(1)

            Text("\(card.symbol) · Pagamento contactless")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))

            Text(errorMessage ?? statusLine)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(errorMessage == nil ? .white.opacity(0.55) : Palette.negative)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            Button {
                editAmount()
            } label: {
                Text("Modifica importo")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x0A84FF))
            }
            .buttonStyle(ABTPressableStyle())
            .padding(.top, 2)
        }
        .padding(.top, 6)
    }

    private var actionArea: some View {
        VStack(spacing: 14) {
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
                .background(Capsule().fill(buttonColor))
                .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                .shadow(color: buttonColor.opacity(0.35), radius: 18, y: 8)
            }
            .buttonStyle(ABTPressableStyle())
            .disabled(phase == .authenticating || phase == .authorized || !biometryAvailable)
            .opacity(biometryAvailable ? 1 : 0.5)
        }
    }

    private func confirmAmount() {
        let value = parsedAmount
        guard value > 0 else {
            errorMessage = "Inserisci un importo maggiore di zero."
            Haptics.warning()
            return
        }
        Haptics.tap()
        errorMessage = nil
        amountFocused = false
        withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
            enteredAmount = value
            stage = .pay
            amountInput = ""
        }
    }

    private func editAmount() {
        Haptics.tap()
        withAnimation(.easeInOut(duration: 0.2)) {
            stage = .amount
            enteredAmount = nil
            phase = .ready
            errorMessage = nil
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
                Haptics.success()
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { phase = .authorized }
            } else {
                Haptics.warning()
                withAnimation(.easeInOut(duration: 0.2)) { phase = .failed }
                errorMessage = "\(Biometrics.label) non riconosciuto: il pagamento resta disattivato."
            }
        }
    }
}
