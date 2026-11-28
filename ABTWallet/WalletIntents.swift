import AppIntents
import Foundation

// MARK: - Shortcuts e Siri

struct WalletValueIntent: AppIntent {
    static var title: LocalizedStringResource = "Valore del portafoglio"
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<String> {
        let value = await MainActor.run { AppStore.shared.displayedTotal }
        return .result(value: value, dialog: "Il portafoglio vale \(value).")
    }
}

struct LastPaymentIntent: AppIntent {
    static var title: LocalizedStringResource = "Ultimo pagamento"
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = await MainActor.run { () -> String in
            guard let payment = AppStore.shared.payments.first else {
                return "Non ci sono ancora pagamenti registrati."
            }
            let amount = Fmt.currency(payment.amount, code: payment.currency, decimals: 2)
            if let merchant = payment.merchant, !merchant.isEmpty {
                return "Ultimo pagamento: \(amount) a \(merchant)."
            }
            return "Ultimo pagamento: \(amount) con \(payment.symbol)."
        }
        return .result(dialog: "\(text)")
    }
}

struct OpenPaymentIntent: AppIntent {
    static var title: LocalizedStringResource = "Apri pagamento"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            NotificationCenter.default.post(name: .abtQuickAction, object: "pay")
        }
        return .result()
    }
}

struct OpenConverterIntent: AppIntent {
    static var title: LocalizedStringResource = "Apri convertitore"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            NotificationCenter.default.post(name: .abtQuickAction, object: "convert")
        }
        return .result()
    }
}

struct ABTAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: WalletValueIntent(),
            phrases: ["Quanto vale il mio portafoglio in \(.applicationName)"],
            shortTitle: "Valore",
            systemImageName: "chart.pie.fill"
        )
        AppShortcut(
            intent: LastPaymentIntent(),
            phrases: ["Ultimo pagamento in \(.applicationName)", "Quanto ho pagato con \(.applicationName)"],
            shortTitle: "Ultimo pagamento",
            systemImageName: "creditcard.fill"
        )
        AppShortcut(
            intent: OpenPaymentIntent(),
            phrases: ["Paga con \(.applicationName)", "Apri il pagamento in \(.applicationName)"],
            shortTitle: "Paga",
            systemImageName: "wave.3.right.circle.fill"
        )
        AppShortcut(
            intent: OpenConverterIntent(),
            phrases: ["Apri il convertitore in \(.applicationName)"],
            shortTitle: "Converti",
            systemImageName: "arrow.left.arrow.right"
        )
        AppShortcut(
            intent: ABTBalanceIntent(),
            phrases: ["Dimmi il saldo in \(.applicationName)"],
            shortTitle: "Saldo",
            systemImageName: "wallet.pass"
        )
        AppShortcut(
            intent: ABTPaymentIntent(),
            phrases: ["Registra una spesa in \(.applicationName)"],
            shortTitle: "Registra spesa",
            systemImageName: "creditcard"
        )
    }
}
