import SwiftUI
import UIKit
import AudioToolbox

// MARK: - Badge verificato

struct VerifiedBadge: View {
    var body: some View {
        Image(systemName: "checkmark.seal.fill")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(Palette.accentBright)
            .accessibilityLabel("Profilo verificato")
    }
}

// MARK: - Hub social

struct SocialToolsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var tool: Tool?

    private enum Tool: String, Identifiable {
        case followed, compare, profile, notes

        var id: String { rawValue }

        var title: String {
            switch self {
            case .followed: return "Utenti seguiti"
            case .compare: return "Confronta portafogli"
            case .profile: return "Profilo pubblico"
            case .notes: return "Note sui profili"
            }
        }

        var icon: String {
            switch self {
            case .followed: return "person.2.fill"
            case .compare: return "arrow.left.arrow.right.square"
            case .profile: return "person.crop.rectangle"
            case .notes: return "text.bubble.fill"
            }
        }

        var subtitle: String {
            switch self {
            case .followed: return "La tua rete"
            case .compare: return "Differenze e valori"
            case .profile: return "Condivisibile come immagine"
            case .notes: return "Promemoria privati"
            }
        }
    }

    var body: some View {
        SheetShell(title: "Social", subtitle: "Persone e profilo") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SettingsCard(title: "Persone") {
                        row(.followed)
                        divider
                        row(.compare)
                        divider
                        row(.notes)
                    }
                    SettingsCard(title: "Il tuo profilo") {
                        row(.profile)
                    }
                    InlineBanner(kind: .info, message: "La directory utenti è locale all'app: follow e note restano su questo dispositivo.")
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(item: $tool) { item in
            Group {
                switch item {
                case .followed: FollowedAccountsView()
                case .compare: CompareWalletsView()
                case .profile: PublicProfileView()
                case .notes: ProfileNotesView()
                }
            }
            .environmentObject(store)
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private func row(_ item: Tool) -> some View {
        SettingsRow(icon: item.icon, title: item.title, trailing: nil) {
            tool = item
        }
        .overlay(alignment: .bottomLeading) {
            Text(item.subtitle)
                .font(.system(size: 9))
                .foregroundStyle(Palette.textTertiary)
                .offset(x: 36, y: -7)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Utenti seguiti

struct FollowedAccountsView: View {
    @EnvironmentObject private var store: AppStore

    private var followed: [DirectoryAccount] {
        return UserDirectoryView.community.filter { store.isFollowing($0.email) }
    }

    var body: some View {
        SheetShell(title: "Seguiti", subtitle: "\(followed.count) profili") {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if followed.isEmpty {
                        EmptyStateView(
                            icon: "person.badge.plus",
                            title: "Nessun profilo seguito",
                            message: "Apri Utenti e tocca la stella accanto a un profilo per seguirlo."
                        )
                    } else {
                        ForEach(followed) { account in
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(Palette.cardAlt).frame(width: 36, height: 36)
                                    Text(account.initials)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(Palette.textSecondary)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 5) {
                                        Text(account.username)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        if account.isVerified {
                                            VerifiedBadge()
                                        }
                                    }
                                    Text("\(Fmt.fiat(account.portfolioUSD)) · \(account.email)")
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Button("Smetti") {
                                    store.toggleFollow(account.email)
                                    Haptics.tap()
                                }
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Confronto portafogli

struct CompareWalletsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var leftEmail = "me"
    @State private var rightEmail = ""

    private var accounts: [DirectoryAccount] {
        var list: [DirectoryAccount] = [
            DirectoryAccount(
                username: store.profile.username.isEmpty ? "Tu" : store.profile.username,
                email: "me",
                ownerTag: store.displayOwnerTag,
                isYou: true,
                portfolioUSD: store.totalValue,
                tagColor: store.ownerTagColorHex
            )
        ]
        list.append(contentsOf: UserDirectoryView.community)
        return list
    }

    private func account(_ key: String) -> DirectoryAccount? {
        return accounts.first(where: { $0.email == key })
    }

    private var left: DirectoryAccount { account(leftEmail) ?? accounts[0] }
    private var right: DirectoryAccount { account(rightEmail) ?? accounts.first(where: { $0.email != leftEmail }) ?? accounts[0] }

    private var difference: Double { left.portfolioUSD - right.portfolioUSD }

    var body: some View {
        SheetShell(title: "Confronto", subtitle: "Due portafogli a confronto") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        menu(leftEmail) { leftEmail = $0 }
                        Text("vs")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.textTertiary)
                        menu(rightEmail) { rightEmail = $0 }
                    }

                    HStack(spacing: 8) {
                        MetricCell(title: left.username, value: Fmt.fiat(left.portfolioUSD))
                        MetricCell(title: right.username, value: Fmt.fiat(right.portfolioUSD))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Differenza")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        Text((difference >= 0 ? "+" : "") + Fmt.fiat(difference))
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(difference >= 0 ? Palette.positive : Palette.negative)
                            .monospacedDigit()
                        if right.portfolioUSD > 0 {
                            Text("Variazione relativa: " + Fmt.percent(difference / right.portfolioUSD * 100))
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .abtCard()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Dettagli")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        row("Tag", left.ownerTag ?? "—", right.ownerTag ?? "—")
                        row("Verificato", left.isVerified ? "Sì" : "No", right.isVerified ? "Sì" : "No")
                        row("Nota", store.note(for: left.email).isEmpty ? "—" : store.note(for: left.email), store.note(for: right.email).isEmpty ? "—" : store.note(for: right.email))
                    }
                    .padding(14)
                    .abtCard()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }

    private func row(_ title: String, _ a: String, _ b: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
                .frame(width: 64, alignment: .leading)
            Text(a)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
            Text(b)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
        }
    }

    private func menu(_ selection: String, _ onSelect: @escaping (String) -> Void) -> some View {
        Menu {
            ForEach(accounts) { item in
                Button(item.username) { onSelect(item.email) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(account(selection)?.username ?? "Scegli")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(Palette.cardAlt, in: Capsule())
        }
    }
}

// MARK: - Profilo pubblico

struct PublicProfileCard: View {
    let name: String
    let email: String
    let tag: String?
    let tagColor: UInt32
    let value: String
    let rank: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ABTLogoMark(size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ABT Wallet")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Profilo pubblico")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                if let tag {
                    Text(tag)
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(0.8)
                        .foregroundStyle(Color(hex: tagColor))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color(hex: tagColor).opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(Color(hex: tagColor), lineWidth: 1.2))
                }
            }

            Text(name)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white)

            if !email.isEmpty {
                Text(email)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Divider().overlay(Color.white.opacity(0.16))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAFOGLIO")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.55))
                    Text(value)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("CLASSIFICA")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.55))
                    Text(rank)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(20)
        .frame(width: 340, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x0A1226), Color(hex: 0x0A84FF).opacity(0.85)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct PublicProfileView: View {
    @EnvironmentObject private var store: AppStore

    @State private var shareImage: UIImage?
    @State private var showShare = false

    private var text: String {
        var lines = ["\(store.profile.username) · ABT Wallet"]
        if let tag = store.displayOwnerTag { lines.append("Tag: \(tag)") }
        if !store.profile.email.isEmpty { lines.append(store.profile.email) }
        lines.append("Portafoglio: " + store.displayedTotal)
        return lines.joined(separator: "\n")
    }

    var body: some View {
        SheetShell(title: "Profilo pubblico", subtitle: "Pronto da condividere") {
            ScrollView {
                VStack(spacing: 14) {
                    PublicProfileCard(
                        name: store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username,
                        email: store.profile.email,
                        tag: store.displayOwnerTag,
                        tagColor: store.ownerTagColorHex,
                        value: store.displayedTotal,
                        rank: "—"
                    )

                    Button {
                        render()
                    } label: {
                        Label("Condividi come immagine", systemImage: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Palette.accent, in: Capsule())
                    }

                    ShareLink(item: text) {
                        Label("Condividi testo", systemImage: "link")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .abtGlass(Capsule(), interactive: true)
                    }

                    Text("L'importo può essere nascosto con l'occhio privacy: l'immagine rispetta l'impostazione.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showShare) {
            if let image = shareImage {
                ShareSheet(items: [image]).ignoresSafeArea()
            }
        }
    }

    private func render() {
        let card = PublicProfileCard(
            name: store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username,
            email: store.profile.email,
            tag: store.displayOwnerTag,
            tagColor: store.ownerTagColorHex,
            value: store.displayedTotal,
            rank: "—"
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        shareImage = renderer.uiImage
        showShare = shareImage != nil
    }
}

// MARK: - Note sui profili

struct ProfileNotesView: View {
    @EnvironmentObject private var store: AppStore

    @State private var email = ""
    @State private var draft = ""

    private var accounts: [DirectoryAccount] {
        return UserDirectoryView.community
    }

    var body: some View {
        SheetShell(title: "Note profili", subtitle: "Promemoria privati") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Menu {
                        ForEach(accounts) { account in
                            Button(account.username) {
                                email = account.email
                                draft = store.note(for: account.email)
                            }
                        }
                    } label: {
                        HStack {
                            Text(email.isEmpty ? "Scegli un profilo" : (accounts.first(where: { $0.email == email })?.username ?? email))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    TextField("", text: $draft, prompt: Text("Scrivi una nota (max 140 caratteri)").foregroundStyle(Palette.textTertiary), axis: .vertical)
                        .lineLimit(3...6)
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.text)
                        .padding(12)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button("Salva nota") {
                        guard !email.isEmpty else { return }
                        store.setProfileNote(draft, for: email)
                        Haptics.success()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(email.isEmpty)

                    if !store.profileNotes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Note salvate")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            ForEach(store.profileNotes.keys.sorted(), id: \.self) { key in
                                HStack(alignment: .top, spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(accounts.first(where: { $0.email == key })?.username ?? key)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Text(store.profileNotes[key] ?? "")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Palette.textSecondary)
                                    }
                                    Spacer()
                                    Button {
                                        store.setProfileNote("", for: key)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Palette.negative)
                                    }
                                }
                                .padding(10)
                                .abtCard(radius: 12)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Tour interattivo

struct OnboardingTourView: View {
    var onFinish: () -> Void

    @State private var step = 0

    private struct Step {
        let icon: String
        let title: String
        let text: String
    }

    private let steps: [Step] = [
        Step(icon: "hand.wave.fill", title: "Benvenuto in ABT Wallet", text: "Un portafoglio per seguire acquisti, liquidità, carte e pagamenti contactless in un unico posto."),
        Step(icon: "chart.pie.fill", title: "La tua Home", text: "Il valore totale, il P&L e gli acquisti sono sempre in cima. Aggiungi una posizione con quantità e prezzo di acquisto."),
        Step(icon: "creditcard.fill", title: "Carte e ABT Pay", text: "Ogni asset diventa una carta. In Carte puoi bloccarla, cambiarne colore e pagare contactless con importo, esercente e ricevuta."),
        Step(icon: "arrow.left.arrow.right", title: "Converti e vendi", text: "Conversioni reali con fee configurabile, storico e regole automatiche. Vendi tutto o solo una percentuale."),
        Step(icon: "gearshape.fill", title: "Sicurezza", text: "Codice a 6 cifre, Face ID, PIN dei pagamenti, blocco automatico e backup cifrato. Il resto lo trovi in Impostazioni e Strumenti.")
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: steps[step].icon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 64, height: 64)
                    .background(Palette.accentDim, in: Circle())

                Text(steps[step].title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .multilineTextAlignment(.center)

                Text(steps[step].text)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    ForEach(steps.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == step ? Palette.accent : Palette.textTertiary.opacity(0.4))
                            .frame(width: index == step ? 18 : 6, height: 6)
                    }
                }
                .padding(.top, 4)

                Button {
                    if step < steps.count - 1 {
                        withAnimation(.easeInOut(duration: 0.2)) { step += 1 }
                    } else {
                        onFinish()
                    }
                    Haptics.tap()
                } label: {
                    Text(step < steps.count - 1 ? "Avanti" : "Inizia")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Palette.accent, in: Capsule())
                }
                .buttonStyle(ABTPressableStyle())

                Button("Salta") {
                    onFinish()
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textTertiary)
            }
            .padding(22)
            .frame(maxWidth: 340)
            .abtGlass(RoundedRectangle(cornerRadius: 26, style: .continuous), interactive: true)
            .padding(.horizontal, 24)
        }
    }
}

// MARK: - Suoni UI

enum UISound: Int, CaseIterable, Identifiable {
    case off = 0, tick, pop, chime

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .off: return "Nessun suono"
        case .tick: return "Tocco"
        case .pop: return "Pop"
        case .chime: return "Conferma"
        }
    }

    var detail: String {
        switch self {
        case .off: return "Solo feedback aptico"
        case .tick: return "Tono breve sui comandi"
        case .pop: return "Tono pieno sui comandi"
        case .chime: return "Tono di conferma"
        }
    }

    static var current: UISound {
        get {
            let raw = UserDefaults.standard.object(forKey: "abt.uiSound") as? Int ?? 1
            return UISound(rawValue: raw) ?? .tick
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "abt.uiSound")
        }
    }

    static func play() {
        switch current {
        case .off: return
        case .tick: AudioServicesPlaySystemSound(1104)
        case .pop: AudioServicesPlaySystemSound(1105)
        case .chime: AudioServicesPlaySystemSound(1103)
        }
    }
}

struct UISoundSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection = UISound.current

    var body: some View {
        SheetShell(title: "Suoni UI", subtitle: "Feedback dei comandi") {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(UISound.allCases) { sound in
                        Button {
                            selection = sound
                            UISound.current = sound
                            UISound.play()
                            Haptics.tap()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: selection == sound ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(selection == sound ? Palette.accentBright : Palette.textTertiary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(sound.label)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(Palette.text)
                                    Text(sound.detail)
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }

                    Button("Chiudi") { dismiss() }
                        .buttonStyle(ABTSecondaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Azioni rapide

extension Notification.Name {
    static let abtQuickAction = Notification.Name("abt.quickAction")
    static let abtShowTour = Notification.Name("abt.showTour")
}
