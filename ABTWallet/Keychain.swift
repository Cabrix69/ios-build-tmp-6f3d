import Foundation
import Security
import CryptoKit
import LocalAuthentication

// MARK: - Keychain

enum Keychain {
    private static let service = "com.abt.wallet.auth"

    private static func query(for account: String) -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    static func hasPassword(for account: String) -> Bool {
        var request = query(for: account)
        request[kSecReturnData as String] = false
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        return SecItemCopyMatching(request as CFDictionary, nil) == errSecSuccess
    }

    static func savePassword(_ password: String, for account: String) {
        var salt = Data(count: 16)
        _ = salt.withUnsafeMutableBytes { bytes in
            SecRandomCopyBytes(kSecRandomDefault, 16, bytes.baseAddress!)
        }
        var material = salt
        material.append(Data(password.utf8))
        let digest = SHA256.hash(data: material)
        var payload = salt
        payload.append(Data(digest))

        SecItemDelete(query(for: account) as CFDictionary)
        var attributes = query(for: account)
        attributes[kSecValueData as String] = payload
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func verify(_ password: String, for account: String) -> Bool {
        var request = query(for: account)
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, data.count == 48 else { return false }
        let salt = data.prefix(16)
        let expected = data.suffix(32)
        var material = Data(salt)
        material.append(Data(password.utf8))
        let digest = Data(SHA256.hash(data: material))
        return digest == Data(expected)
    }

    static func deletePassword(for account: String) {
        SecItemDelete(query(for: account) as CFDictionary)
    }

    // Segreto riutilizzabile (es. chiave owner del server annunci), non un hash.
    static func saveSecret(_ secret: String, for account: String, accessibleAfterFirstUnlock: Bool = false) {
        SecItemDelete(query(for: account) as CFDictionary)
        var attributes = query(for: account)
        attributes[kSecValueData as String] = Data(secret.utf8)
        attributes[kSecAttrAccessible as String] = accessibleAfterFirstUnlock
            ? kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            : kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func readSecret(for account: String) -> String? {
        var request = query(for: account)
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Biometrics

enum Biometrics {
    static var available: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    static var label: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "Biometria"
        }
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Biometria"
        }
    }

    static var icon: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "faceid"
        }
        return context.biometryType == .touchID ? "touchid" : "faceid"
    }

    static func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
        } catch {
            return false
        }
    }

    /// Biometria con fallback al codice del dispositivo (Face ID oppure codice).
    static func authenticateOrPasscode(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            return false
        }
    }

    /// True se il dispositivo può autorizzare con biometria o codice.
    static var canAuthenticateOrPasscode: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
    }
}
