import Foundation

// MARK: - Credenziali del server
// Token del dispositivo, token classifica e chiave owner vivono solo nel Portachiavi.
// Servono per il backend gratuito (Cloudflare Worker): nessun segreto finisce su disco in chiaro.

enum AccountSyncService {
    private static let accountKey = "account.device.token"
    private static let rankingKey = "server.ranking.token"
    private static let ownerKeyAccount = "server.owner.key"
    private static var cachedOwnerKey: String?
    private static var ownerCacheLoaded = false

    /// Token del dispositivo, usato per salvare e aggiornare il backup dell'account.
    static var accountToken: String { token(for: accountKey) }

    /// Token opaco della classifica globale: il server vede solo l'hash.
    static var rankingToken: String { token(for: rankingKey) }

    /// Chiave owner per pubblicare annunci (impostata dall'utente, mai inclusa nell'app).
    /// La cache evita una lettura del Portachiavi per ogni card o profilo.
    static var ownerKey: String? {
        if !ownerCacheLoaded {
            ownerCacheLoaded = true
            if let value = Keychain.readSecret(for: ownerKeyAccount), !value.isEmpty {
                cachedOwnerKey = value
            }
        }
        return cachedOwnerKey
    }

    static func saveOwnerKey(_ value: String) {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            clearOwnerKey()
            return
        }
        Keychain.saveSecret(clean, for: ownerKeyAccount)
        cachedOwnerKey = clean
        ownerCacheLoaded = true
    }

    /// Rimuove l'accesso owner da questo dispositivo senza toccare gli altri dati.
    static func clearOwnerKey() {
        Keychain.deletePassword(for: ownerKeyAccount)
        cachedOwnerKey = nil
        ownerCacheLoaded = true
    }

    static func saveAccountToken(_ value: String) {
        guard value.count >= 32 else { return }
        Keychain.saveSecret(value, for: accountKey)
    }

    /// Dimentica tutte le credenziali del server su questo dispositivo.
    static func forgetToken() {
        Keychain.deletePassword(for: accountKey)
        Keychain.deletePassword(for: rankingKey)
        Keychain.deletePassword(for: ownerKeyAccount)
        cachedOwnerKey = nil
        ownerCacheLoaded = true
    }

    private static func token(for account: String) -> String {
        if let saved = Keychain.readSecret(for: account), saved.count >= 32 { return saved }
        let value = randomToken()
        Keychain.saveSecret(value, for: account)
        return value
    }

    private static func randomToken() -> String {
        var text = ""
        for _ in 0..<4 {
            text += UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        }
        return text
    }
}
