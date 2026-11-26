import SwiftUI
import UIKit

/// Pagamento contactless in stile Apple Pay: la carta sale, i cerchi si propagano
/// e il pulsante si attiva solo dopo il riconoscimento biometrico.
struct ContactlessPayView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let card: AssetCard

    private enum Phase {
        case ready, authenticating, authorized, failed
    }

    @State private var phase: Phase = .ready
    @State private var errorMessage: String?
    @State private var appeared = false
    @State private var pulsing = false

    private var biometryAvailable: Bool { Biometrics.available }

    private var amountText: String {
        return store.hideBalances ? "••••" : Fmt.fiat(card.fiatValue)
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

                amountBlock

                Spacer(minLength: 12)

                actionArea
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.78)) { appeared = true }
            pulsing = true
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

            Text("Anteprima di pagamento: nessun addebito reale, nessun dato inviato. Il pulsante si attiva solo dopo il riconoscimento biometrico.")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.4))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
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
