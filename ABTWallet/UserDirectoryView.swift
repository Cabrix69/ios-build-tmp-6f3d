import SwiftUI

// MARK: - Tag OWNER

struct OwnerTagBadge: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .heavy))
            .tracking(0.8)
            .foregroundStyle(Color(hex: 0xFF3B30))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                Color(hex: 0xFF3B30).opacity(0.12),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(Color(hex: 0xFF3B30), lineWidth: 1.2)
            )
    }
}

// MARK: - Utenti

struct DirectoryAccount: Identifiable, Hashable {
    let username: String
    let email: String
    let ownerTag: String?
    let isYou: Bool

    var id: String { email.isEmpty ? username : email }

    var initials: String {
        guard let first = username.first else { return "?" }
        return String(first).uppercased()
    }

    var subtitle: String {
        if email.isEmpty { return isYou ? "Tu" : "ABT Wallet" }
        return isYou ? "Tu · " + email : email
    }
}

struct UserDirectoryView: View {
    @EnvironmentObject private var store: AppStore

    @State private var query = ""

    private static let community: [DirectoryAccount] = [
        DirectoryAccount(username: "Giulia Romano", email: "giulia.romano@icloud.com", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Marco Bellini", email: "marco.bellini@gmail.com", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Sara Conti", email: "sara.conti@icloud.com", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Davide Ferri", email: "davide.ferri@outlook.com", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Elena Greco", email: "elena.greco@gmail.com", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Lorenzo Riva", email: "lorenzo.riva@icloud.com", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Chiara Moretti", email: "chiara.moretti@libero.it", ownerTag: nil, isYou: false),
        DirectoryAccount(username: "Andrea Vitale", email: "andrea.vitale@gmail.com", ownerTag: nil, isYou: false)
    ]

    private var accounts: [DirectoryAccount] {
        var list: [DirectoryAccount] = []
        if !store.profile.username.isEmpty {
            list.append(
                DirectoryAccount(
                    username: store.profile.username,
                    email: store.profile.email,
                    ownerTag: store.displayOwnerTag,
                    isYou: true
                )
            )
        }
        let myEmail = store.profile.email.lowercased()
        list.append(contentsOf: Self.community.filter { $0.email.lowercased() != myEmail })
        return list
    }

    private var results: [DirectoryAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return accounts }
        return accounts.filter {
            $0.username.lowercased().contains(needle)
                || $0.email.lowercased().contains(needle)
        }
    }

    var body: some View {
        SheetShell(title: "Utenti", subtitle: "Cerca per nome o email") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SearchField(text: $query, placeholder: "Cerca un utente")

                    if results.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "person.crop.circle.badge.questionmark")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                            Text("Nessun utente per “\(query)”")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 44)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, account in
                                row(account)
                                if index < results.count - 1 {
                                    Rectangle().fill(Palette.stroke).frame(height: 1)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .abtCard()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }

    private func row(_ account: DirectoryAccount) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(account.isYou ? Palette.accentDim : Palette.cardAlt)
                    .frame(width: 38, height: 38)
                Text(account.initials)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(account.isYou ? Palette.accentBright : Palette.textSecondary)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(account.username)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                    if let tag = account.ownerTag {
                        OwnerTagBadge(text: tag)
                    }
                }
                Text(account.subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            if account.isYou {
                Text("TU")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(Palette.accentBright)
            }
        }
        .padding(.vertical, 10)
    }
}
