import Foundation
import SwiftUI
import UIKit
import PhotosUI

// MARK: - Model

struct Announcement: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let body: String
    let image_url: String?
    let created_at: String?
    let expires_at: String?

    var imageURL: URL? {
        guard let image_url, !image_url.isEmpty else { return nil }
        if image_url.hasPrefix("http") { return URL(string: image_url) }
        return URL(string: image_url, relativeTo: AnnouncementService.baseURL)?.absoluteURL
    }

    var date: Date? {
        guard let created_at else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: created_at) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: created_at)
    }
}

// MARK: - Service

enum AnnouncementError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}

enum AnnouncementService {
    /// Backend pubblico degli annunci (Freebuff Sites / Cloudflare).
    static let baseURL = URL(string: "https://abt-wallet-annunci-ogku30.freebuff.site")!
    static let ownerKeyAccount = "owner.publish.key"

    private struct ListResponse: Decodable { let items: [Announcement] }
    private struct PublishResponse: Decodable { let item: Announcement }
    private struct UploadResponse: Decodable { let url: String }
    private struct ServerError: Decodable { let error: String? }

    static func fetch() async throws -> [Announcement] {
        let data = try await send(path: "/api/announcements")
        return try JSONDecoder().decode(ListResponse.self, from: data).items
    }

    static func claim(key: String) async throws {
        var request = try makeRequest(path: "/api/claim", method: "POST")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["key": key])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AnnouncementError.message("Risposta server non valida.")
        }
        if (200..<300).contains(http.statusCode) || http.statusCode == 409 { return }
        throw AnnouncementError.message(serverMessage(data) ?? "Impossibile impostare la chiave owner (\(http.statusCode)).")
    }

    static func publish(key: String, title: String, body: String, imageURL: String?, expiresAt: Date? = nil) async throws -> Announcement {
        var payload: [String: Any] = ["title": title, "body": body]
        if let imageURL { payload["imageURL"] = imageURL }
        if let expiresAt {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            payload["expiresAt"] = formatter.string(from: expiresAt)
        }
        let data = try await send(path: "/api/announcements", method: "POST", body: payload, key: key)
        return try JSONDecoder().decode(PublishResponse.self, from: data).item
    }

    static func upload(image: UIImage, key: String) async throws -> String {
        let prepared = image.scaled(maxSide: 1400)
        guard let jpeg = prepared.jpegData(compressionQuality: 0.72) else {
            throw AnnouncementError.message("Immagine non convertibile.")
        }
        let base64 = jpeg.base64EncodedString()
        if base64.count > 6_500_000 {
            throw AnnouncementError.message("Immagine troppo grande: scegline una più leggera.")
        }
        let data = try await send(
            path: "/api/upload",
            method: "POST",
            body: ["image": base64, "contentType": "image/jpeg"],
            key: key
        )
        return try JSONDecoder().decode(UploadResponse.self, from: data).url
    }

    private static func makeRequest(path: String, method: String) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw AnnouncementError.message("Indirizzo server non valido.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 25
        return request
    }

    private static func send(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        key: String? = nil
    ) async throws -> Data {
        var request = try makeRequest(path: path, method: method)
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "content-type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        if let key {
            request.setValue(key, forHTTPHeaderField: "x-owner-key")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AnnouncementError.message("Risposta server non valida.")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw AnnouncementError.message(serverMessage(data) ?? "Errore server (\(http.statusCode)).")
        }
        return data
    }

    private static func serverMessage(_ data: Data) -> String? {
        guard let decoded = try? JSONDecoder().decode(ServerError.self, from: data) else { return nil }
        return decoded.error
    }
}

// MARK: - Store

extension AppStore {
    func refreshAnnouncements() async {
        do {
            announcements = try await AnnouncementService.fetch()
        } catch {
            // Il feed è secondario: se il server non risponde si tiene l'ultima copia.
        }
    }

    var unreadAnnouncements: [Announcement] {
        announcements.filter { !readAnnouncementIDs.contains($0.id) }
    }

    func markAnnouncementRead(_ id: String) {
        guard !readAnnouncementIDs.contains(id) else { return }
        readAnnouncementIDs.append(id)
        UserDefaults.standard.set(readAnnouncementIDs, forKey: "abt.readAnnouncements")
    }

    func markAllAnnouncementsRead() {
        let ids = announcements.map(\.id)
        readAnnouncementIDs = Array(Set(readAnnouncementIDs + ids))
        UserDefaults.standard.set(readAnnouncementIDs, forKey: "abt.readAnnouncements")
    }
}

// MARK: - Home banner

struct AnnouncementBanner: View {
    @EnvironmentObject private var store: AppStore
    @State private var showInbox = false

    private var announcements: [Announcement] { store.unreadAnnouncements }

    private var latest: Announcement? { announcements.first }

    var body: some View {
        if let latest {
            Button {
                showInbox = true
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    if let url = latest.imageURL {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .scaledToFill()
                        } placeholder: {
                            Rectangle().fill(Palette.cardAlt)
                        }
                        .frame(height: 138)
                        .frame(maxWidth: .infinity)
                        .clipped()
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 6) {
                            Image(systemName: "megaphone.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("DAL TEAM")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.1)
                            Spacer()
                            if let date = latest.date {
                                Text(Fmt.dateGroup(date))
                                    .font(.system(size: 10, weight: .medium))
                            }
                        }
                        .foregroundStyle(Palette.accentBright)

                        Text(latest.title)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Palette.text)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        Text(latest.body)
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(3)

                        HStack(spacing: 6) {
                            Text("Leggi")
                                .font(.system(size: 12, weight: .semibold))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                            Spacer()
                            if announcements.count > 1 {
                                Text("+\(announcements.count - 1)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .foregroundStyle(Palette.accentBright)
                        .padding(.top, 2)
                    }
                    .padding(14)
                }
                .background(Palette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
            }
            .buttonStyle(ABTPressableStyle())
            .sheet(isPresented: $showInbox) {
                AnnouncementsInboxView().environmentObject(store)
            }
        }
    }
}

struct AnnouncementsInboxView: View {
    @EnvironmentObject private var store: AppStore

    private var announcements: [Announcement] { store.unreadAnnouncements }

    var body: some View {
        SheetShell(title: "Messaggi", subtitle: "News pubblicate dal team") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !announcements.isEmpty {
                        HStack {
                            Spacer()
                            Button("Segna tutte come lette") {
                                withAnimation(Motion.quick) { store.markAllAnnouncementsRead() }
                                Haptics.tap()
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                    }

                    if announcements.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.circle")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                            Text("Nessun messaggio da leggere.")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    }

                    ForEach(announcements) { item in
                        AnnouncementDetailCard(announcement: item) {
                            withAnimation(Motion.quick) { store.markAnnouncementRead(item.id) }
                            Haptics.tap()
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
    }
}

struct AnnouncementDetailCard: View {
    let announcement: Announcement
    var onMarkRead: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let url = announcement.imageURL {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle().fill(Palette.cardAlt)
                }
                .frame(height: 170)
                .frame(maxWidth: .infinity)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 6) {
                Image(systemName: "megaphone.fill")
                    .font(.system(size: 10, weight: .bold))
                Text("DAL TEAM")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                Spacer()
                if let date = announcement.date {
                    Text(Fmt.dateGroup(date))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .foregroundStyle(Palette.accentBright)

            Text(announcement.title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Palette.text)
                .fixedSize(horizontal: false, vertical: true)

            Text(announcement.body)
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            if let onMarkRead {
                Button {
                    onMarkRead()
                } label: {
                    Label("Segna come letta", systemImage: "checkmark.circle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
                .buttonStyle(ABTPressableStyle())
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }
}

// MARK: - Owner composer

struct OwnerAnnouncementsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var title = ""
    @State private var message = ""
    @State private var key = ""
    @State private var savedKey: String? = Keychain.readSecret(for: AnnouncementService.ownerKeyAccount)
    @State private var pickerItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var isSending = false
    @State private var feedback: String?
    @State private var isError = false
    @State private var durationDays = 7

    var body: some View {
        SheetShell(title: "Messaggio agli utenti", subtitle: "Solo owner · pubblicato su tutti i dispositivi") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    field(title: "Titolo") {
                        TextField("Titolo della news", text: $title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                    }

                    field(title: "Testo") {
                        TextEditor(text: $message)
                            .font(.system(size: 14))
                            .foregroundStyle(Palette.text)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 120)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Immagine")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        HStack(spacing: 10) {
                            PhotosPicker(selection: $pickerItem, matching: .images) {
                                HStack(spacing: 7) {
                                    Image(systemName: "photo.badge.plus")
                                    Text(image == nil ? "Scegli immagine" : "Cambia immagine")
                                }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(Palette.cardAlt, in: Capsule())
                            }
                            if let image {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 58, height: 58)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                Button {
                                    self.image = nil
                                    pickerItem = nil
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                            Spacer()
                        }
                        Text("L'immagine viene caricata sul server e mostrata nella card della news.")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Durata del messaggio")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        HStack(spacing: 6) {
                            ForEach([(1, "24 ore"), (3, "3 giorni"), (7, "7 giorni"), (30, "30 giorni"), (0, "Sempre")], id: \.0) { option in
                                Button {
                                    durationDays = option.0
                                    Haptics.tap()
                                } label: {
                                    Text(option.1)
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(durationDays == option.0 ? Palette.bg : Palette.text)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 7)
                                        .background(durationDays == option.0 ? Palette.accentBright : Palette.cardAlt, in: Capsule())
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                        Text("Dopo la scadenza il messaggio sparisce da tutti i dispositivi.")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }

                    if savedKey == nil {
                        field(title: "Chiave di pubblicazione") {
                            SecureField("Almeno 8 caratteri", text: $key)
                                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Palette.text)
                        }
                        Text("La prima pubblicazione registra questa chiave sul server: scegline una tua e conservala. Da quel momento solo chi la conosce può pubblicare.")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                            Text("Chiave owner salvata nel Portachiavi")
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.positive)
                    }

                    if let feedback {
                        InlineBanner(kind: isError ? .error : .success, message: feedback)
                    }

                    Button {
                        publish()
                    } label: {
                        HStack(spacing: 8) {
                            if isSending {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "paperplane.fill")
                            }
                            Text(isSending ? "Pubblicazione…" : "Pubblica su tutti gli utenti")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(isSending || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if !store.announcements.isEmpty {
                        Text("Già pubblicati")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                            .padding(.top, 6)
                        ForEach(store.announcements) { item in
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                        .lineLimit(2)
                                    if let date = item.date {
                                        Text(Fmt.dateGroup(date))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                }
                                Spacer()
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let uiImage = UIImage(data: data) {
                    withAnimation(Motion.gentle) {
                        image = uiImage
                    }
                }
            }
        }
    }

    private func field<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            content()
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
        }
    }

    private func publish() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveKey = (savedKey ?? key).trimmingCharacters(in: .whitespacesAndNewlines)
        guard effectiveKey.count >= 8 else {
            feedback = "La chiave di pubblicazione deve avere almeno 8 caratteri."
            isError = true
            return
        }
        isSending = true
        feedback = nil
        Task {
            do {
                if savedKey == nil {
                    try await AnnouncementService.claim(key: effectiveKey)
                    Keychain.saveSecret(effectiveKey, for: AnnouncementService.ownerKeyAccount)
                    savedKey = effectiveKey
                }
                var imageURL: String?
                if let image {
                    imageURL = try await AnnouncementService.upload(image: image, key: effectiveKey)
                }
                let expiresAt = durationDays > 0
                    ? Date().addingTimeInterval(Double(durationDays) * 86400)
                    : nil
                let published = try await AnnouncementService.publish(
                    key: effectiveKey,
                    title: cleanTitle,
                    body: cleanBody,
                    imageURL: imageURL,
                    expiresAt: expiresAt
                )
                store.announcements.insert(published, at: 0)
                title = ""
                message = ""
                self.image = nil
                pickerItem = nil
                key = ""
                feedback = "News pubblicata: è visibile a tutti gli utenti dell'app."
                isError = false
                Haptics.success()
            } catch {
                feedback = error.localizedDescription
                isError = true
                Haptics.warning()
            }
            isSending = false
        }
    }
}

// MARK: - Image resize

extension UIImage {
    func scaled(maxSide: CGFloat) -> UIImage {
        let largest = max(size.width, size.height)
        guard largest > maxSide else { return self }
        let ratio = maxSide / largest
        let target = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
