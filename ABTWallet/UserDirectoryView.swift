import SwiftUI

// MARK: - Tag OWNER

struct OwnerTagBadge: View {
    let text: String
    var color: Color = Color(hex: 0xFF3B30)

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .heavy))
            .tracking(0.8)
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                color.opacity(0.12),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(color, lineWidth: 1.2)
            )
    }
}

// MARK: - Utenti

struct DirectoryAccount: Identifiable, Hashable {
    let username: String
    let email: String
    let ownerTag: String?
    let isYou: Bool
    var portfolioUSD: Double = 0
    var tagColor: UInt32 = 0xFF3B30

    var id: String { email.isEmpty ? username : email }

    var initials: String {
        guard let first = username.first else { return "?" }
        return String(first).uppercased()
    }

    var subtitle: String {
        if email.isEmpty { return isYou ? "Tu" : "ABT Wallet" }
        return isYou ? "Tu · " + email : email
    }

    var isVerified: Bool {
        return portfolioUSD >= 20000
    }
}

struct UserDirectoryView: View {
    @EnvironmentObject private var store: AppStore

    @State private var query = ""

    static let community: [DirectoryAccount] = [
        DirectoryAccount(username: "Giulia Romano", email: "giulia.romano@icloud.com", ownerTag: nil, isYou: false, portfolioUSD: 48200),
        DirectoryAccount(username: "Marco Bellini", email: "marco.bellini@gmail.com", ownerTag: nil, isYou: false, portfolioUSD: 31750),
        DirectoryAccount(username: "Sara Conti", email: "sara.conti@icloud.com", ownerTag: nil, isYou: false, portfolioUSD: 22400),
        DirectoryAccount(username: "Davide Ferri", email: "davide.ferri@outlook.com", ownerTag: nil, isYou: false, portfolioUSD: 18900),
        DirectoryAccount(username: "Elena Greco", email: "elena.greco@gmail.com", ownerTag: nil, isYou: false, portfolioUSD: 12150),
        DirectoryAccount(username: "Lorenzo Riva", email: "lorenzo.riva@icloud.com", ownerTag: nil, isYou: false, portfolioUSD: 8600),
        DirectoryAccount(username: "Chiara Moretti", email: "chiara.moretti@libero.it", ownerTag: nil, isYou: false, portfolioUSD: 4300),
        DirectoryAccount(username: "Andrea Vitale", email: "andrea.vitale@gmail.com", ownerTag: nil, isYou: false, portfolioUSD: 2100)
    ]

    private var accounts: [DirectoryAccount] {
        var list: [DirectoryAccount] = []
        if !store.profile.username.isEmpty {
            list.append(
                DirectoryAccount(
                    username: store.profile.username,
                    email: store.profile.email,
                    ownerTag: store.displayOwnerTag,
                    isYou: true,
                    portfolioUSD: store.totalValue,
                    tagColor: store.ownerTagColorHex
                )
            )
        }
        let myEmail = store.profile.email.lowercased()
        list.append(contentsOf: Self.community.filter { $0.email.lowercased() != myEmail })
        return list
    }

    private var ranking: [DirectoryAccount] {
        return accounts.sorted { $0.portfolioUSD > $1.portfolioUSD }
    }

    private var results: [DirectoryAccount] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return ranking }
        return ranking.filter {
            $0.username.lowercased().contains(needle)
                || $0.email.lowercased().contains(needle)
        }
    }

    private func rank(of account: DirectoryAccount) -> Int? {
        return ranking.firstIndex(where: { $0.id == account.id }).map { $0 + 1 }
    }

    var body: some View {
        SheetShell(title: "Utenti", subtitle: "Classifica e ricerca") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SearchField(text: $query, placeholder: "Cerca un utente")

                    if !store.globalProfiles.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("CLASSIFICA GLOBALE")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(Palette.textTertiary)
                            VStack(spacing: 0) {
                                ForEach(Array(store.globalProfiles.prefix(10).enumerated()), id: \.element.id) { index, profile in
                                    globalRow(index + 1, profile)
                                    if index < min(10, store.globalProfiles.count) - 1 {
                                        Rectangle().fill(Palette.stroke).frame(height: 1)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                            .abtCard()
                        }
                    }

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
        .task {
            await store.refreshGlobalRanking()
        }
    }

    private func globalRow(_ rank: Int, _ profile: GlobalProfile) -> some View {
        HStack(spacing: 10) {
            Text("#\(rank)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(rank == 1 ? Palette.accentBright : Palette.textTertiary)
                .frame(width: 28, alignment: .leading)
            Text(profile.name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.text)
                .lineLimit(1)
            Spacer()
            Text(Fmt.fiat(profile.value_usd))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
                .monospacedDigit()
        }
        .padding(.vertical, 10)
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
                        OwnerTagBadge(text: tag, color: Color(hex: account.tagColor))
                    }
                    if account.isVerified {
                        VerifiedBadge()
                    }
                }
                Text(account.subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
                if !account.isYou && !store.note(for: account.email).isEmpty {
                    Text(store.note(for: account.email))
                        .font(.system(size: 9))
                        .foregroundStyle(Palette.accentBright)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 6)
            if !account.isYou {
                Button {
                    store.toggleFollow(account.email)
                    Haptics.tap()
                } label: {
                    Image(systemName: store.isFollowing(account.email) ? "star.fill" : "star")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.isFollowing(account.email) ? Palette.accentBright : Palette.textTertiary)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(ABTPressableStyle())
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.fiat(account.portfolioUSD))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                Text(rank(of: account).map { "#\($0)" } ?? "")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .padding(.vertical, 10)
    }
}
