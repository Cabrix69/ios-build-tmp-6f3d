import SwiftUI
import UIKit
import CoreMotion

// MARK: - Animazioni condivise

enum Motion {
    static let smooth = Animation.spring(response: 0.3, dampingFraction: 0.9)
    static let quick = Animation.spring(response: 0.22, dampingFraction: 0.92)
    static let gentle = Animation.easeInOut(duration: 0.18)
    static let card = Animation.spring(response: 0.34, dampingFraction: 0.85)
}

// MARK: - Inclinazione con il giroscopio

/// Legge l'assetto del dispositivo e inclina la carta come una carta fisica.
final class MotionTilt: ObservableObject {
    @Published var roll: Double = 0
    @Published var pitch: Double = 0

    private let manager = CMMotionManager()
    private var running = false

    func start() {
        guard !running, manager.isDeviceMotionAvailable, !UIAccessibility.isReduceMotionEnabled else { return }
        running = true
        manager.deviceMotionUpdateInterval = 1.0 / 50.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let roll = motion.attitude.roll
            let pitch = motion.attitude.pitch
            withAnimation(.easeOut(duration: 0.18)) {
                self.roll = roll
                self.pitch = pitch
            }
        }
    }

    func stop() {
        guard running else { return }
        running = false
        manager.stopDeviceMotionUpdates()
    }
}

struct CardTiltModifier: ViewModifier {
    let intensity: Double

    @StateObject private var motion = MotionTilt()

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(
                .degrees(motion.roll * intensity),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.5
            )
            .rotation3DEffect(
                .degrees(-motion.pitch * intensity),
                axis: (x: 1, y: 0, z: 0),
                perspective: 0.5
            )
            .onAppear {
                // Solo la carta in primo piano legge il giroscopio: evita decine di
                // aggiornamenti al secondo quando l'elenco è lungo.
                if intensity > 0 { motion.start() }
            }
            .onDisappear { motion.stop() }
    }
}

extension View {
    /// Inclinazione leggera della carta basata sul giroscopio (disattivata con Riduci movimento).
    func cardTilt(_ intensity: Double = 18) -> some View {
        modifier(CardTiltModifier(intensity: intensity))
    }
}

// MARK: - Transazioni sotto la carta

/// Elenco delle ultime transazioni di una carta, nello stile di Apple Wallet.
struct CardTransactionsView: View {
    @EnvironmentObject private var store: AppStore

    let cardID: UUID
    var limit: Int = 3
    var showsHeader: Bool = true

    private var all: [PaymentRecord] {
        return store.payments.filter { $0.assetID == cardID.uuidString }
    }

    private var rows: [PaymentRecord] {
        return Array(all.prefix(limit))
    }

    var body: some View {
        Group {
            if rows.isEmpty {
                EmptyView()
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    if showsHeader {
                        HStack {
                            Text("ULTIME TRANSAZIONI")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(Palette.textTertiary)
                            Spacer()
                            Text("\(all.count) totali")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }

                    ForEach(rows) { payment in
                        row(payment)
                    }
                }
                .padding(14)
                .abtCard(radius: 18)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func row(_ payment: PaymentRecord) -> some View {
        HStack(spacing: 11) {
            ZStack {
                Circle()
                    .fill(Palette.cardAlt)
                    .frame(width: 32, height: 32)
                if let merchant = payment.merchant, let first = merchant.first {
                    Text(String(first).uppercased())
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.textSecondary)
                } else {
                    Image(systemName: PaymentCategory.icon(for: payment.category))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.merchant ?? payment.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .lineLimit(1)
                Text(Fmt.dateGroup(payment.date) + " · " + Fmt.time(payment.date) + " · " + PaymentCategory.label(for: payment.category))
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text(payment.formatted)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                if payment.refunded == true {
                    Text("Rimborsato")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Palette.positive)
                }
            }
        }
        .padding(.vertical, 5)
    }
}
