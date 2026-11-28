import Foundation

// MARK: - Account locale (nessun server)
// Token del dispositivo memorizzato nel Portachiavi, usato solo per operazioni locali.
// Non vi è alcun contatto con server remoti.

enum AccountSyncService {
    /// Token dispositivo salvato nel Portachiavi (local only).
    private static let tokenAccount = "account.device.token"

    /// Restituisce il token salvato o ne genera uno nuovo.
    private static var savedToken: String? {
        guard let value = Keychain.readSecret(for: tokenAccount), value.count >= 32 else { return nil }
        return value
    }

    /// Genera e salva un nuovo token locale.
    private static func deviceToken() -> String {
        if let saved = savedToken { return saved }
        let token = randomToken()
        Keychain.saveSecret(token, for: tokenAccount)
        return token
    }

    /// Rende il token "dimenticato" (lo cancella dal Portachiavi).
    static func forgetToken() {
        Keychain.deletePassword(for: tokenAccount)
    }

    /// Token casuale di 32+ caratteri.
    private static func randomToken() -> String {
        var text = ""
        for _ in 0..<4 {
            text += UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        }
        return text
    }
}