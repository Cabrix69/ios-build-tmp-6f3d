import Foundation
import CoreNFC

// MARK: - NFC

/// Richiesta di pagamento letta da un tag NFC.
struct NFCRequest {
    var merchant: String?
    var amount: Double?
    var raw: String
}

enum NFCReadError: Error {
    case unavailable
    case empty
    case cancelled
    case failed

    /// Messaggio da mostrare all'utente; nil quando non serve dire nulla (annullato).
    var message: String? {
        switch self {
        case .unavailable:
            return L10n.t("NFC non disponibile: serve una build firmata con l'abilitazione «Tag Reading».",
                          "NFC unavailable: the app must be signed with the Tag Reading capability.")
        case .empty:
            return L10n.t("Il tag non contiene una richiesta leggibile.",
                          "The tag has no readable request.")
        case .cancelled:
            return nil
        case .failed:
            return L10n.t("Lettura NFC non riuscita.", "NFC reading failed.")
        }
    }
}

/// Lettore NFC reale basato su Core NFC.
///
/// Funziona solo se l'app è firmata con l'entitlement
/// `com.apple.developer.nfc.readersession.formats` (capability
/// "Near Field Communication Tag Reading"). Su simulatore, iPad e su una
/// build non firmata `isAvailable` è false e l'interfaccia lo spiega.
final class NFCReader: NSObject, ObservableObject {
    static var isAvailable: Bool { NFCNDEFReaderSession.readingAvailable }

    @Published private(set) var scanning = false

    private var session: NFCNDEFReaderSession?
    private var completion: ((Result<NFCRequest, NFCReadError>) -> Void)?

    /// Avvia una lettura singola. Il completamento arriva sempre sul main thread.
    func read(completion: @escaping (Result<NFCRequest, NFCReadError>) -> Void) {
        guard !scanning else { return }
        guard Self.isAvailable else {
            completion(.failure(.unavailable))
            return
        }
        self.completion = completion
        scanning = true
        let session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
        session.alertMessage = L10n.t("Avvicina il tag NFC all'iPhone", "Hold the NFC tag near the iPhone")
        self.session = session
        session.begin()
    }

    private func finish(_ result: Result<NFCRequest, NFCReadError>) {
        let completion = self.completion
        self.completion = nil
        session = nil
        scanning = false
        completion?(result)
    }

    /// Interpreta il payload: `abt://pay?merchant=Bar&amount=12,50` oppure testo semplice.
    private static func request(from message: NFCNDEFMessage) -> NFCRequest? {
        for record in message.records {
            if case let (text?, _) = record.wellKnownTypeTextPayload(), !text.isEmpty {
                return request(from: text)
            }
            if let url = record.wellKnownTypeURIPayload() {
                return request(from: url.absoluteString)
            }
            if let payload = String(data: record.payload, encoding: .utf8), !payload.isEmpty {
                return request(from: payload)
            }
        }
        return nil
    }

    private static func request(from text: String) -> NFCRequest {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var merchant: String?
        var amount: Double?

        if let items = URLComponents(string: trimmed)?.queryItems {
            for item in items {
                switch item.name.lowercased() {
                case "merchant", "to", "name":
                    merchant = item.value
                case "amount", "sum", "value":
                    amount = item.value.flatMap {
                        Double($0.replacingOccurrences(of: ",", with: "."))
                    }
                default:
                    break
                }
            }
        }

        // Testo semplice: è il nome dell'esercente.
        if merchant == nil && amount == nil && !trimmed.contains("://") && !trimmed.contains("=") {
            merchant = trimmed
        }
        return NFCRequest(merchant: merchant, amount: amount, raw: trimmed)
    }
}

extension NFCReader: NFCNDEFReaderSessionDelegate {
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        let request = messages.compactMap { Self.request(from: $0) }.first
        DispatchQueue.main.async {
            guard self.completion != nil else { return }
            if let request {
                self.finish(.success(request))
            } else {
                self.finish(.failure(.empty))
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        let cancelled = (error as? NFCReaderError)?.code == .readerSessionInvalidationErrorUserCanceled
        DispatchQueue.main.async {
            guard self.completion != nil else { return }
            self.finish(.failure(cancelled ? .cancelled : .failed))
        }
    }
}
