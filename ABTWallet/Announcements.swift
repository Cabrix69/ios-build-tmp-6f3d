import Foundation
import SwiftUI
import UIKit
import PhotosUI

// MARK: - Model
// Annuncio pubblicato sul server gratuito e copiato in cache su questo dispositivo.
struct Announcement: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let body: String
    let image_url: String?
    let created_at: String?
    let expires_at: String?

    var date: Date? {
        guard let created_at else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let value = formatter.date(from: created_at) { return value }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: created_at)
    }

    var isExpired: Bool {
        guard let expires_at else { return false }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        guard let expiry = formatter.date(from: expires_at) else { return false }
        return Date() > expiry
    }
}

// MARK: - Store (server + cache locale)

extension AppStore {
    private var announcementsCacheKey: String { "abt.localAnnouncements" }

    /// Scarica i messaggi dal server; se il server non risponde usa la cache locale.
    func refreshAnnouncements() async {
        if ServerConfig.isEnabled {
            do {
                let items = try await ABTServerClient.shared.announcements()
                saveLocalAnnouncements(items.filter { !$0.isExpired })
                return
            } catch {
                // Offline o server non configurato: si continua con la cache.
            }
        }
        guard let data = UserDefaults.standard.data(forKey: announcementsCacheKey),
              let saved = try? JSONDecoder().decode([Announcement].self, from: data) else { return }
        announcements = saved.filter { !$0.isExpired }
    }

    /// Pubblica un annuncio sul server (richiede la chiave owner).
    @discardableResult
    func publishAnnouncement(title: String, body: String, expiresAt: String?, ownerKey: String) async throws -> Announcement {
        let item = try await ABTServerClient.shared.publishAnnouncement(
            title: title,
            body: body,
            expiresAt: expiresAt,
            ownerKey: ownerKey
        )
        var items = announcements.filter { $0.id != item.id }
        items.insert(item, at: 0)
        saveLocalAnnouncements(items)
        return item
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

    func saveLocalAnnouncements(_ items: [Announcement]) {
        announcements = items
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: announcementsCacheKey)
        }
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
                    Rectangle()
                        .fill(Palette.cardAlt)
                        .frame(height: 130)
                        .frame(maxWidth: .infinity)
                        .overlay(
                            Image(systemName: "newspaper.fill")
                                .font(.pro(38, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        )

                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 6) {
                            Image(systemName: "megaphone.fill")
                                .font(.pro(10, .bold))
                            Text("DAL TEAM")
                                .font(.pro(10, .bold))
                                .tracking(1.1)
                            Spacer()
                            if let date = latest.date {
                                Text(Fmt.dateGroup(date))
                                    .font(.pro(10, .medium))
                            }
                        }
                        .foregroundStyle(Palette.accentBright)

                        Text(latest.title)
                            .font(.pro(17, .bold))
                            .foregroundStyle(Palette.text)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        Text(latest.body)
                            .font(.pro(12, .regular))
                            .foregroundStyle(Palette.textSecondary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(3)

                        HStack(spacing: 6) {
                            Text("Leggi")
                                .font(.pro(12, .semibold))
                            Image(systemName: "chevron.right")
                                .font(.pro(9, .bold))
                            Spacer()
                            if announcements.count > 1 {
                                Text("+\(announcements.count - 1)")
                                    .font(.pro(10, .semibold))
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
    @ObservedObject private var serverStatus = ServerStatusStore.shared

    private var announcements: [Announcement] { store.unreadAnnouncements }

    var body: some View {
        SheetShell(title: "Messaggi", subtitle: serverStatus.isOnline ? "Sincronizzati dal server" : "Salvati su questo dispositivo") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !announcements.isEmpty {
                        HStack {
                            Spacer()
                            Button("Segna tutte come lette") {
                                withAnimation(Motion.quick) { store.markAllAnnouncementsRead() }
                                Haptics.tap()
                            }
                            .font(.pro(12, .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                    }

                    if announcements.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.circle")
                                .font(.pro(24, .semibold))
                                .foregroundStyle(Palette.textTertiary)
                            Text("Nessun messaggio da leggere.")
                                .font(.pro(13, .semibold))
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
            Rectangle()
                .fill(Palette.cardAlt)
                .frame(height: 150)
                .frame(maxWidth: .infinity)
                .overlay(
                    Image(systemName: "newspaper.fill")
                        .font(.pro(38, .regular))
                        .foregroundStyle(Palette.textTertiary)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            HStack(spacing: 6) {
                Image(systemName: "megaphone.fill")
                    .font(.pro(10, .bold))
                Text("DAL TEAM")
                    .font(.pro(10, .bold))
                    .tracking(1.1)
                Spacer()
                if let date = announcement.date {
                    Text(Fmt.dateGroup(date))
                        .font(.pro(10, .medium))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .foregroundStyle(Palette.accentBright)

            Text(announcement.title)
                .font(.pro(18, .bold))
                .foregroundStyle(Palette.text)
                .fixedSize(horizontal: false, vertical: true)

            Text(announcement.body)
                .font(.pro(13, .regular))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            if let onMarkRead {
                Button {
                    onMarkRead()
                } label: {
                    Label("Segna come letta", systemImage: "checkmark.circle")
                        .font(.pro(12, .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
                .buttonStyle(ABTPressableStyle())
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Palette.stroke, lineWidth: 1)
        )
    }
}

// MARK: - Owner composer (pubblica sul server)

struct OwnerAnnouncementsView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var serverStatus = ServerStatusStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var message = ""
    @State private var feedback: String?
    @State private var isError = false
    @State private var durationDays = 7
    @State private var ownerKey = ServerConfig.ownerKey ?? ""
    @State private var isPublishing = false

    var body: some View {
        SheetShell(title: "Messaggio agli utenti", subtitle: serverStatus.isOnline ? "Pubblicato sul server" : "Server non raggiungibile") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    field(title: "Titolo") {
                        TextField("Titolo della news", text: $title)
                            .font(.pro(15, .semibold))
                            .foregroundStyle(Palette.text)
                    }

                    field(title: "Testo") {
                        TextEditor(text: $message)
                            .font(.pro(14, .regular))
                            .foregroundStyle(Palette.text)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 120)
                    }

                    field(title: "Chiave owner del server") {
                        SecureField("chiave segreta", text: $ownerKey)
                            .font(.proMono(12, .regular))
                            .foregroundStyle(Palette.text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Durata del messaggio")
                            .font(.pro(12, .medium))
                            .foregroundStyle(Palette.textSecondary)
                        HStack(spacing: 6) {
                            ForEach([(1, "24 ore"), (3, "3 giorni"), (7, "7 giorni"), (30, "30 giorni"), (0, "Sempre")], id: \.0) { option in
                                Button {
                                    durationDays = option.0
                                    Haptics.tap()
                                } label: {
                                    Text(option.1)
                                        .font(.pro(10, .semibold))
                                        .foregroundStyle(durationDays == option.0 ? Palette.bg : Palette.text)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 7)
                                        .background(durationDays == option.0 ? Palette.accentBright : Palette.cardAlt, in: Capsule())
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                        Text("Dopo la scadenza il messaggio sparisce dal server e dagli utenti.")
                            .font(.pro(10, .regular))
                            .foregroundStyle(Palette.textTertiary)
                    }

                    if let feedback {
                        InlineBanner(kind: isError ? .error : .success, message: feedback)
                    }

                    Button {
                        publishServer()
                    } label: {
                        HStack(spacing: 8) {
                            if isPublishing {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "paperplane.fill")
                            }
                            Text(isPublishing ? "Pubblicazione…" : "Pubblica sul server")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(isPublishing || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button("Salva solo su questo dispositivo") {
                        publishLocal()
                    }
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.accentBright)
                    .buttonStyle(ABTPressableStyle())
                    .disabled(isPublishing)

                    if !store.announcements.isEmpty {
                        Text("Già salvati")
                            .font(.pro(12, .semibold))
                            .foregroundStyle(Palette.textSecondary)
                            .padding(.top, 6)
                        ForEach(store.announcements) { item in
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.title)
                                        .font(.pro(13, .semibold))
                                        .foregroundStyle(Palette.text)
                                        .lineLimit(2)
                                    if let date = item.date {
                                        Text(Fmt.dateGroup(date))
                                            .font(.pro(10, .regular))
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

                    Button("Chiudi") { dismiss() }
                        .buttonStyle(ABTSecondaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .onChange(of: title) { _, value in
            if value.count > 100 { title = String(value.prefix(100)) }
        }
        .onChange(of: message) { _, value in
            if value.count > 600 { message = String(value.prefix(600)) }
        }
    }

    private func field<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.pro(12, .medium))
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

    private var expiryString: String? {
        guard durationDays > 0 else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: Date().addingTimeInterval(Double(durationDays) * 86_400))
    }

    private func publishServer() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = ownerKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanTitle.count >= 3, cleanBody.count >= 3 else {
            feedback = "Titolo e messaggio devono avere almeno 3 caratteri."
            isError = true
            return
        }
        guard !key.isEmpty else {
            feedback = "Inserisci la chiave owner: serve al server per autorizzare la pubblicazione."
            isError = true
            return
        }
        isPublishing = true
        feedback = nil
        Task {
            do {
                try await store.publishAnnouncement(
                    title: cleanTitle,
                    body: cleanBody,
                    expiresAt: expiryString,
                    ownerKey: key
                )
                AccountSyncService.saveOwnerKey(key)
                store.objectWillChange.send()
                SubscriptionStore.shared.syncOwner(store.profile)
                title = ""
                message = ""
                feedback = "News pubblicata sul server: è visibile a tutti gli utenti."
                isError = false
                Haptics.success()
            } catch {
                feedback = error.localizedDescription
                isError = true
            }
            isPublishing = false
        }
    }

    private func publishLocal() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanTitle.count >= 3, cleanBody.count >= 3 else {
            feedback = "Titolo e messaggio devono avere almeno 3 caratteri."
            isError = true
            return
        }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let expiry = expiryString

        let item = Announcement(
            id: UUID().uuidString,
            title: cleanTitle,
            body: cleanBody,
            image_url: nil,
            created_at: formatter.string(from: Date()),
            expires_at: expiry
        )

        var items = store.announcements
        items.insert(item, at: 0)
        store.saveLocalAnnouncements(items)

        title = ""
        message = ""
        feedback = "News salvata localmente."
        isError = false
        Haptics.success()
    }
}

// MARK: - Accesso owner

/// Attiva o rimuove la chiave owner dal Portachiavi. La chiave non viene
/// mostrata nei log e non viene sincronizzata: il server la verifica solo
/// quando si pubblica una news o si esegue un'azione amministrativa.
struct OwnerAccessView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var key = ServerConfig.ownerKey ?? ""
    @State private var feedback: String?
    @State private var isError = false

    var body: some View {
        SheetShell(title: "Accesso owner", subtitle: "Chiave del server") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Chiave owner")
                            .font(.pro(12, .medium))
                            .foregroundStyle(Palette.textSecondary)
                        SecureField("chiave segreta", text: $key)
                            .font(.proMono(12, .regular))
                            .foregroundStyle(Palette.text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Palette.stroke, lineWidth: 1)
                            )
                    }

                    Text("La chiave sblocca il piano Max e gli strumenti owner su questo dispositivo. Resta nel Portachiavi e il server la verifica quando pubblichi una news.")
                        .font(.pro(10.5, .regular))
                        .foregroundStyle(Palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let feedback {
                        InlineBanner(kind: isError ? .error : .success, message: feedback)
                    }

                    Button {
                        save()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "key.fill")
                            Text("Salva e attiva")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    if store.profile.isOwner {
                        Button("Rimuovi accesso owner") {
                            AccountSyncService.clearOwnerKey()
                            store.objectWillChange.send()
                            SubscriptionStore.shared.syncOwner(store.profile)
                            Haptics.warning()
                            dismiss()
                        }
                        .font(.pro(11.5, .semibold))
                        .foregroundStyle(Palette.negative)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }

    private func save() {
        let clean = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 16 else {
            feedback = "La chiave owner deve avere almeno 16 caratteri."
            isError = true
            return
        }
        AccountSyncService.saveOwnerKey(clean)
        store.objectWillChange.send()
        SubscriptionStore.shared.syncOwner(store.profile)
        feedback = "Owner attivo su questo dispositivo."
        isError = false
        Haptics.success()
    }
}

// MARK: - Image resize (mantenuto per compatibilità)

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