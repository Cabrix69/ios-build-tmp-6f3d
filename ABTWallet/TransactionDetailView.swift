import SwiftUI
import UIKit
import CryptoKit

/// Dettaglio di un pagamento in stile transazione on-chain: hash, rete, fee,
/// conferme e cronologia degli stati. Tutto generato localmente e in modo stabile.
struct TransactionDetailView: View {
    let payment: PaymentRecord

    @Environment(\.dismiss) private var dismiss
    @State private var copied = false
    @State private var showReceipt = false

    private var digest: String {
        let seed = "\(payment.id.uuidString)|\(payment.amount)|\(payment.currency)|\(payment.date.timeIntervalSince1970)"
        let hash = SHA256.hash(data: Data(seed.utf8))
        return "0x" + hash.map { String(format: "%02x", $0) }.joined()
    }

    private var numericSeed: Int {
        Int(digest.dropFirst(2).prefix(8), radix: 16) ?? 0
    }

    private var confirmations: Int { 24 + numericSeed % 480 }
    private var blockNumber: Int { 21_450_000 + numericSeed % 120_000 }
    private var fee: Double { max(0.01, payment.amount * 0.0009) }
    private var networkName: String { "ABT Mainnet" }
    private var isRefunded: Bool { payment.refunded == true }

    private var statusLabel: String { isRefunded ? "Rimborsato" : "Completato" }
    private var statusColor: Color { isRefunded ? Palette.textSecondary : Palette.positive }

    private var receipt: ReceiptData {
        return ReceiptData(
            number: String(digest.dropFirst(2).prefix(12)).uppercased(),
            merchant: payment.merchant ?? L10n.t("Pagamento"),
            category: PaymentCategory.label(for: payment.category),
            date: payment.date,
            items: [ReceiptItem(name: payment.merchant ?? payment.symbol, quantity: 1, unitPrice: payment.amount)],
            total: payment.amount,
            currency: payment.currency,
            cardBrand: payment.symbol + " · ABT Pay",
            last4: payment.last4,
            network: networkName,
            authCode: String(digest.dropFirst(10).prefix(6)).uppercased(),
            status: statusLabel
        )
    }

    private var shareText: String { receipt.plainText() }

    var body: some View {
        SheetShell(title: "Dettaglio pagamento", subtitle: "Transazione \(String(digest.dropFirst(2).prefix(10)))") {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    detailsCard
                    timelineCard
                    ShareLink(item: shareText) {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Condividi ricevuta")
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())

                    Button {
                        showReceipt = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "doc.text.magnifyingglass")
                            Text(L10n.t("Anteprima ricevuta"))
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showReceipt) {
            ReceiptDocumentView(receipt: receipt)
        }
    }

    private var hero: some View {
        VStack(spacing: 10) {
            CoinBadge(symbol: payment.symbol, imageURL: payment.image, size: 58)

            Text(Fmt.currency(payment.amount, code: payment.currency, decimals: 3))
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            HStack(spacing: 6) {
                Circle().fill(statusColor).frame(width: 7, height: 7)
                Text(statusLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(statusColor)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(statusColor.opacity(0.12), in: Capsule())

            Text(PaymentCategory.label(for: payment.category))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            detailRow("Rete", networkName, icon: "point.3.connected.trianglepath.dotted")
            divider
            detailRow("Conferme", "\(confirmations)", icon: "checkmark.seal")
            divider
            detailRow("Blocco", "#\(blockNumber)", icon: "square.stack.3d.up")
            divider
            detailRow("Fee di rete", Fmt.currency(fee, code: payment.currency, decimals: 3), icon: "fuelpump")
            divider
            detailRow("Carta", "\(payment.symbol) · •••• \(payment.last4)", icon: "creditcard")
            divider
            detailRow("Data", Fmt.dateGroup(payment.date) + " · " + Fmt.time(payment.date), icon: "calendar")
            divider
            hashRow
        }
        .padding(.horizontal, 14)
        .abtCard()
    }

    private var hashRow: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: "number")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                Text("ID transazione")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Button {
                    UIPasteboard.general.string = digest
                    Haptics.tap()
                    withAnimation(.easeOut(duration: 0.2)) { copied = true }
                    Task {
                        try? await Task.sleep(nanoseconds: 1_400_000_000)
                        await MainActor.run {
                            withAnimation(.easeOut(duration: 0.2)) { copied = false }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        Text(copied ? "Copiato" : "Copia")
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(copied ? Palette.positive : Palette.accentBright)
                }
            }
            Text(digest)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .truncationMode(.middle)
        }
        .padding(.vertical, 11)
    }

    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CRONOLOGIA")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Palette.textTertiary)

            timelineRow(
                title: "Transazione creata",
                detail: Fmt.time(payment.date),
                done: true
            )
            timelineRow(
                title: "Inclusa nel blocco #\(blockNumber)",
                detail: Fmt.time(payment.date.addingTimeInterval(2)),
                done: true
            )
            timelineRow(
                title: isRefunded ? "Rimborsata sulla carta" : "Pagamento completato",
                detail: isRefunded ? Fmt.time(Date()) : Fmt.time(payment.date.addingTimeInterval(4)),
                done: true
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    private func timelineRow(title: String, detail: String, done: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(done ? Palette.positive : Palette.textTertiary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(detail)
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }
            Spacer(minLength: 0)
        }
    }

    private func detailRow(_ title: String, _ value: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
                .frame(width: 16)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 11)
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }
}
