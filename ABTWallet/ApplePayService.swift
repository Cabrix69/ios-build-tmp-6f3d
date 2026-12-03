import SwiftUI
import PassKit

// MARK: - Configurazione Apple Pay

/// Apple Pay reale usa il pannello di sistema: è l'unico modo pubblico per
/// ottenere il doppio clic del tasto laterale. Il Merchant ID deve essere
/// registrato in Apple Developer e l'app deve essere firmata con l'entitlement
/// `com.apple.developer.in-app-payments` che lo contiene.
enum ABTApplePayConfig {
    static var merchantID: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "ABTApplePayMerchantID") as? String ?? ""
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static var isConfigured: Bool { !merchantID.isEmpty }

    static let countryCode = "IT"
    static let supportedNetworks: [PKPaymentNetwork] = [.visa, .masterCard, .amex, .maestro]
    static let capabilities: PKMerchantCapability = [.capability3DS, .capabilityCredit, .capabilityDebit]

    /// Verifica se il dispositivo ha Apple Pay e almeno una carta compatibile.
    static var canPresent: Bool {
        guard isConfigured else { return false }
        return PKPaymentAuthorizationController.canMakePayments(
            usingNetworks: supportedNetworks,
            capabilities: capabilities
        )
    }
}

// MARK: - Coordinatore del pannello Apple Pay

/// Presenta `PKPaymentAuthorizationController`, il pannello Apple Pay vero.
/// È il sistema a chiedere il doppio clic del tasto laterale e Face ID; l'app
/// riceve solo l'esito dell'autorizzazione.
final class ABTApplePayCoordinator: NSObject, ObservableObject, PKPaymentAuthorizationControllerDelegate {
    @Published private(set) var isPresenting = false
    @Published private(set) var lastError: String?

    private var controller: PKPaymentAuthorizationController?
    private var onAuthorized: (() -> Bool)?
    private var onFinish: (() -> Void)?
    private var didFinish = false

    func start(amount: Double,
               currency: String,
               label: String,
               onAuthorized: @escaping () -> Bool,
               onFinish: @escaping () -> Void) {
        self.onAuthorized = onAuthorized
        self.onFinish = onFinish
        lastError = nil
        didFinish = false

        guard ABTApplePayConfig.isConfigured else {
            fail("Apple Pay non configurato: manca il Merchant ID. Aggiungilo in Apple Developer e nella build firmata.")
            return
        }
        guard ABTApplePayConfig.canPresent else {
            fail("Apple Pay non è disponibile su questo iPhone o non ci sono carte compatibili nel Wallet.")
            return
        }

        let request = PKPaymentRequest()
        request.merchantIdentifier = ABTApplePayConfig.merchantID
        request.countryCode = ABTApplePayConfig.countryCode
        request.currencyCode = currency.uppercased()
        request.supportedNetworks = ABTApplePayConfig.supportedNetworks
        request.merchantCapabilities = ABTApplePayConfig.capabilities
        request.requiredBillingContactFields = []
        request.requiredShippingContactFields = []
        request.paymentSummaryItems = [
            PKPaymentSummaryItem(
                label: label,
                amount: NSDecimalNumber(value: amount),
                type: .final
            )
        ]

        let controller = PKPaymentAuthorizationController(paymentRequest: request)
        controller.delegate = self
        self.controller = controller
        isPresenting = true
        controller.present { [weak self] presented in
            guard let self, !presented else { return }
            DispatchQueue.main.async {
                self.fail("Il pannello Apple Pay non si è aperto. Controlla Merchant ID, entitlement e firma dell'app.")
            }
        }
    }

    // MARK: PKPaymentAuthorizationControllerDelegate

    func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController,
                                        didAuthorizePayment payment: PKPayment,
                                        handler completion: @escaping (PKPaymentAuthorizationResult) -> Void) {
        let authorized = onAuthorized?() ?? false
        completion(PKPaymentAuthorizationResult(status: authorized ? .success : .failure, errors: nil))
    }

    func paymentAuthorizationControllerDidFinish(_ controller: PKPaymentAuthorizationController) {
        guard !didFinish else { return }
        didFinish = true
        isPresenting = false
        controller.dismiss(completion: nil)
        self.controller = nil

        let callback = onFinish
        onFinish = nil
        onAuthorized = nil
        callback?()
    }

    private func fail(_ message: String) {
        guard !didFinish else { return }
        didFinish = true
        lastError = message
        isPresenting = false
        controller = nil

        let callback = onFinish
        onFinish = nil
        onAuthorized = nil
        callback?()
    }
}