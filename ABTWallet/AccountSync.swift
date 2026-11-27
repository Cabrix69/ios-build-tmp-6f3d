import Foundation

// MARK: - Account sul server

/// Tiene una copia del profilo e del portafoglio sul server, così dopo una
/// reinstallazione i dati si possono ripristinare verificando l'email.
enum AccountSyncService {
    struct Failure: Error {
        let message: String
        let code: String?
    }

    struct Restored {
        let payload: Data
        let token: String
    }

    private static let tokenAccount = "account.device.token"

    private static var savedToken: String? {
        guard let value = Keychain.readSecret(for: tokenAccount), value.count >= 32 else { return nil }
        return value
    }

    /// Credenziale del dispositivo: creata al primo salvataggio, resta nel Portachiavi.
    private static func deviceToken() -> String {
        if let saved = savedToken { return saved }
        let token = randomToken()
        Keychain.saveSecret(token, for: tokenAccount)
        return token
    }

    static func remember(token: String) {
        Keychain.saveSecret(token, for: tokenAccount)
    }

    /// Scollega questo device: il token sparisce dal Portachiavi.
    static func forgetToken() {
        Keychain.deletePassword(for: tokenAccount)
    }

    /// Elimina account e backup dal server.
    /// Se viene passato un `restoreToken`, usato dopo la verifica via email, il
    /// server accetta la cancellazione anche se il token di questo dispositivo è
    /// cambiato (es. reinstallazione o nuova firma del provisioning profile).
    /// Passa `nil` per usare il token del Portachiavi corrente.
    static func deleteAccount(email: String, restoreToken: String? = nil) async throws {
        var body: [String: Any] = ["email": email]
        if let rt = restoreToken {
            body["restoreToken"] = rt
        } else {
            body["token"] = deviceToken()
        }
        let data = try JSONSerialization.data(withJSONObject: body)
        let answer = try await post(path: "/api/account", body: data, method: "DELETE")
        guard answer.ok else {
            throw Failure(message: answer.message, code: answer.code)
        }
    }

    private static func randomToken() -> String {
        var text = ""
        for _ in 0..<2 {
            text += UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        }
        return text
    }

    static func save(email: String, snapshot: Data) async throws {
        guard let object = try? JSONSerialization.jsonObject(with: snapshot) else {
            throw Failure(message: "Impossibile preparare i dati per il server.", code: nil)
        }
        let body: [String: Any] = ["email": email, "token": deviceToken(), "payload": object]
        let data = try JSONSerialization.data(withJSONObject: body)
        let answer = try await post(path: "/api/account/save", body: data)
        if !answer.ok {
            throw Failure(message: answer.message, code: answer.code)
        }
    }

    static func restore(email: String, restoreToken: String) async throws -> Restored {
        let body = try JSONSerialization.data(withJSONObject: ["email": email, "restoreToken": restoreToken])
        let answer = try await post(path: "/api/account/restore", body: body)
        guard answer.ok,
              let payload = answer.payload,
              let data = try? JSONSerialization.data(withJSONObject: payload),
              let token = answer.token else {
            throw Failure(message: answer.message, code: answer.code)
        }
        return Restored(payload: data, token: token)
    }

    // MARK: Rete

    private struct Answer {
        let ok: Bool
        let message: String
        let code: String?
        let token: String?
        let payload: Any?
    }

    private static func post(path: String, body: Data, method: String = "POST") async throws -> Answer {
        guard let url = URL(string: path, relativeTo: AnnouncementService.baseURL)?.absoluteURL else {
            throw Failure(message: "Indirizzo del server non valido.", code: nil)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let message = (json?["error"] as? String) ?? "Operazione non riuscita. Riprova."
        return Answer(
            ok: status == 200 && ((json?["ok"] as? Bool) ?? true),
            message: message,
            code: json?["code"] as? String,
            token: json?["token"] as? String,
            payload: json?["payload"]
        )
    }
}
