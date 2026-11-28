import CoreSpotlight
import Foundation
import UniformTypeIdentifiers

/// Rende i pagamenti cercabili da Spotlight e dalla ricerca di sistema.
@MainActor
enum SpotlightService {

    static func index(_ payment: PaymentRecord) {
        let attributes = CSSearchableItemAttributeSet(contentType: .text)
        attributes.title = "\(payment.symbol) · \(Fmt.currency(payment.amount, code: payment.currency, decimals: 3))"
        attributes.contentDescription = description(for: payment)
        attributes.keywords = ["pagamento", "ABT Wallet", payment.symbol, payment.category ?? ""]
        attributes.contentCreationDate = payment.date
        let item = CSSearchableItem(
            uniqueIdentifier: "abt.payment.\(payment.id.uuidString)",
            domainIdentifier: "abt.payments",
            attributeSet: attributes
        )
        CSSearchableIndex.default().indexSearchableItems([item])
    }

    static func reindex(_ payments: [PaymentRecord]) {
        guard !payments.isEmpty else { return }
        let items = payments.prefix(100).map { payment -> CSSearchableItem in
            let attributes = CSSearchableItemAttributeSet(contentType: .text)
            attributes.title = "\(payment.symbol) · \(Fmt.currency(payment.amount, code: payment.currency, decimals: 3))"
            attributes.contentDescription = description(for: payment)
            attributes.keywords = ["pagamento", "ABT Wallet", payment.symbol, payment.category ?? ""]
            attributes.contentCreationDate = payment.date
            return CSSearchableItem(
                uniqueIdentifier: "abt.payment.\(payment.id.uuidString)",
                domainIdentifier: "abt.payments",
                attributeSet: attributes
            )
        }
        CSSearchableIndex.default().indexSearchableItems(items)
    }

    static func removeAll() {
        CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: ["abt.payments"])
    }

    private static func description(for payment: PaymentRecord) -> String {
        var parts: [String] = []
        if let merchant = payment.merchant, !merchant.isEmpty { parts.append(merchant) }
        if let category = payment.category, !category.isEmpty { parts.append(category) }
        parts.append("•••• \(payment.last4)")
        return parts.joined(separator: " · ")
    }
}
