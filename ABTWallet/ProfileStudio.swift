import SwiftUI
import UIKit

// MARK: - Sblocchi dei cosmetici

enum CosmeticUnlock: String, CaseIterable, Identifiable {
    case starter
    case payments3
    case assets5
    case thousand
    case faceID
    case conversions3
    case goal
    case history7
    case vault
    case backup
    case friends3
    case trades1
    case trades10
    case watch3
    case owner

    var id: String { rawValue }

    var title: String {
        switch self {
        case .starter: return L10n.t("Disponibile per tutti", "Available to everyone")
        case .payments3: return L10n.t("3 pagamenti con la carta", "3 card payments")
        case .assets5: return L10n.t("5 asset in portafoglio", "5 assets in the portfolio")
        case .thousand: return L10n.t("1.000 di valore", "1,000 of value")
        case .faceID: return L10n.t("Biometria attiva", "Biometrics enabled")
        case .conversions3: return L10n.t("3 conversioni", "3 conversions")
        case .goal: return L10n.t("Un obiettivo di risparmio", "A savings goal")
        case .history7: return L10n.t("7 giorni di storico", "7 days of history")
        case .vault: return L10n.t("Una nota cifrata", "One encrypted note")
        case .backup: return L10n.t("Un backup del portafoglio", "One portfolio backup")
        case .friends3: return L10n.t("3 amici aggiunti", "3 friends added")
        case .trades1: return L10n.t("Una posizione aperta sul desk", "One open desk position")
        case .trades10: return L10n.t("10 operazioni eseguite", "10 executed trades")
        case .watch3: return L10n.t("3 strumenti in watchlist", "3 instruments on the watchlist")
        case .owner: return L10n.t("Account owner", "Owner account")
        }
    }

    var icon: String {
        switch self {
        case .starter: return "sparkles"
        case .payments3: return "creditcard.fill"
        case .assets5: return "square.stack.3d.up.fill"
        case .thousand: return "banknote.fill"
        case .faceID: return "faceid"
        case .conversions3: return "arrow.left.arrow.right"
        case .goal: return "target"
        case .history7: return "chart.xyaxis.line"
        case .vault: return "lock.doc.fill"
        case .backup: return "externaldrive.fill"
        case .friends3: return "person.3.fill"
        case .trades1: return "chart.line.uptrend.xyaxis"
        case .trades10: return "bolt.fill"
        case .watch3: return "star.fill"
        case .owner: return "crown.fill"
        }
    }

    @MainActor
    func isUnlocked(store: AppStore, trading: TradingStore) -> Bool {
        if store.profile.isOwner { return true }
        switch self {
        case .starter: return true
        case .payments3: return store.payments.count >= 3
        case .assets5: return store.positions.count >= 5
        case .thousand: return store.totalValue >= 1_000
        case .faceID: return store.faceIDEnabled
        case .conversions3: return store.conversions.count >= 3
        case .goal: return !store.savingsGoals.isEmpty
        case .history7: return store.history.count >= 7
        case .vault: return !Lab.list("vaultNotes").isEmpty
        case .backup: return !Lab.list("portfolioProfiles").isEmpty
        case .friends3: return Lab.list("friends").count >= 3
        case .trades1: return !trading.positions.isEmpty || !trading.fills.isEmpty
        case .trades10: return trading.fills.count >= 10
        case .watch3: return trading.watchlist.count >= 3
        case .owner: return store.profile.isOwner
        }
    }
}

// MARK: - Cornici dell'avatar

enum AvatarFrame: String, CaseIterable, Identifiable {
    case clean, ring, neon, gold, orbit, glass, flame, pixel, crown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clean: return L10n.t("Pulita", "Clean")
        case .ring: return L10n.t("Anello", "Ring")
        case .neon: return "Neon"
        case .gold: return L10n.t("Oro", "Gold")
        case .orbit: return L10n.t("Orbita", "Orbit")
        case .glass: return L10n.t("Vetro", "Glass")
        case .flame: return L10n.t("Fiamma", "Flame")
        case .pixel: return "Pixel"
        case .crown: return L10n.t("Corona", "Crown")
        }
    }

    var unlock: CosmeticUnlock {
        switch self {
        case .clean: return .starter
        case .ring: return .payments3
        case .neon: return .conversions3
        case .gold: return .thousand
        case .orbit: return .trades1
        case .glass: return .faceID
        case .flame: return .trades10
        case .pixel: return .history7
        case .crown: return .owner
        }
    }
}

private let cosmeticGold = LinearGradient(
    colors: [Color(hex: 0xFFE08A), Color(hex: 0xFFB300), Color(hex: 0xFFE08A)],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)

private let cosmeticRainbow = LinearGradient(
    colors: [Color(hex: 0xFF3B30), Color(hex: 0xFF9F0A), Color(hex: 0x30D158), Color(hex: 0x0A84FF), Color(hex: 0xBF5AF2)],
    startPoint: .leading,
    endPoint: .trailing
)

struct AvatarFrameRing: View {
    let frame: AvatarFrame
    let size: CGFloat

    var body: some View {
        ZStack {
            switch frame {
            case .clean:
                Circle().strokeBorder(Palette.stroke, lineWidth: 1.5)
            case .ring:
                Circle().strokeBorder(Palette.accentBright, lineWidth: 3)
            case .neon:
                Circle()
                    .strokeBorder(Palette.accentBright, lineWidth: 3)
                    .shadow(color: Palette.accentBright.opacity(0.8), radius: 6)
            case .gold:
                Circle()
                    .strokeBorder(cosmeticGold, lineWidth: 3.5)
                    .shadow(color: Color(hex: 0xFFD166).opacity(0.55), radius: 5)
            case .orbit:
                Circle()
                    .strokeBorder(Palette.textSecondary.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                    .padding(-4)
                Circle().strokeBorder(Palette.accentBright, lineWidth: 2)
            case .glass:
                Circle().strokeBorder(Color.white.opacity(0.85), lineWidth: 3)
                Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1).padding(-2)
            case .flame:
                Circle()
                    .strokeBorder(
                        LinearGradient(colors: [Color(hex: 0xFF9F0A), Color(hex: 0xFF3B30)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 3.5
                    )
                    .shadow(color: Color(hex: 0xFF6B00).opacity(0.6), radius: 5)
            case .pixel:
                Circle().strokeBorder(Palette.accentBright, style: StrokeStyle(lineWidth: 3, dash: [2, 4]))
            case .crown:
                Circle().strokeBorder(cosmeticGold, lineWidth: 3.5)
                Image(systemName: "crown.fill")
                    .font(.system(size: max(8, size * 0.24), weight: .bold))
                    .foregroundStyle(Color(hex: 0xFFD166))
                    .offset(y: -size * 0.56)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

struct CosmeticAvatar: View {
    var image: UIImage?
    var initials: String
    var size: CGFloat
    var frame: AvatarFrame

    var body: some View {
        AvatarView(image: image, initials: initials, size: size)
            .overlay { AvatarFrameRing(frame: frame, size: size) }
    }
}

// MARK: - Sfondi del profilo

enum ProfileBackdrop: String, CaseIterable, Identifiable {
    case classic, midnight, aurora, sunset, forest, mist, gold, carbon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return L10n.t("Classico", "Classic")
        case .midnight: return L10n.t("Mezzanotte", "Midnight")
        case .aurora: return L10n.t("Aurora", "Aurora")
        case .sunset: return L10n.t("Tramonto", "Sunset")
        case .forest: return L10n.t("Foresta", "Forest")
        case .mist: return L10n.t("Nebbia", "Mist")
        case .gold: return L10n.t("Oro", "Gold")
        case .carbon: return "Carbon"
        }
    }

    var unlock: CosmeticUnlock {
        switch self {
        case .classic: return .starter
        case .midnight: return .history7
        case .aurora: return .conversions3
        case .sunset: return .payments3
        case .forest: return .goal
        case .mist: return .friends3
        case .gold: return .thousand
        case .carbon: return .trades10
        }
    }

    var colors: [Color] {
        switch self {
        case .classic: return [Color(hex: 0x0A1226), Color(hex: 0x0A84FF)]
        case .midnight: return [Color(hex: 0x05060C), Color(hex: 0x1B1F3B)]
        case .aurora: return [Color(hex: 0x062B3A), Color(hex: 0x35D07F), Color(hex: 0x0A84FF)]
        case .sunset: return [Color(hex: 0x2B0B1E), Color(hex: 0xFF5E7A), Color(hex: 0xFFB300)]
        case .forest: return [Color(hex: 0x0B1F16), Color(hex: 0x2E7D4F)]
        case .mist: return [Color(hex: 0x1B2230), Color(hex: 0x7A8CA8)]
        case .gold: return [Color(hex: 0x2A1D05), Color(hex: 0xFFB300)]
        case .carbon: return [Color(hex: 0x0A0A0A), Color(hex: 0x3A3A3C)]
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Stili del nome

enum NameStyle: String, CaseIterable, Identifiable {
    case plain, gradient, neon, gold, outline, rainbow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: return L10n.t("Semplice", "Plain")
        case .gradient: return L10n.t("Gradiente", "Gradient")
        case .neon: return "Neon"
        case .gold: return L10n.t("Oro", "Gold")
        case .outline: return L10n.t("Contorno", "Outline")
        case .rainbow: return "Rainbow"
        }
    }

    var unlock: CosmeticUnlock {
        switch self {
        case .plain: return .starter
        case .gradient: return .assets5
        case .neon: return .trades1
        case .gold: return .thousand
        case .outline: return .backup
        case .rainbow: return .trades10
        }
    }
}

struct StyledName: View {
    let text: String
    let style: NameStyle
    var size: CGFloat = 16

    var body: some View {
        switch style {
        case .plain:
            Text(text)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.text)
        case .gradient:
            Text(text)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.accentGradient)
        case .neon:
            Text(text)
                .font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.accentBright)
                .shadow(color: Palette.accentBright.opacity(0.85), radius: 7)
        case .gold:
            Text(text)
                .font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(cosmeticGold)
                .shadow(color: Color(hex: 0xFFD166).opacity(0.5), radius: 5)
        case .outline:
            ZStack {
                ForEach(0..<4, id: \.self) { index in
                    Text(text)
                        .font(.system(size: size, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.textTertiary)
                        .offset(x: index % 2 == 0 ? 1 : -1, y: index < 2 ? 1 : -1)
                }
                Text(text)
                    .font(.system(size: size, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.text)
            }
        case .rainbow:
            Text(text)
                .font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(cosmeticRainbow)
        }
    }
}

// MARK: - Titoli del profilo

enum ProfileTitle: String, CaseIterable, Identifiable {
    case none, investor, collector, thousand, multiMarket, trader, analyst, veteran, owner

    var id: String { rawValue }

    var text: String {
        switch self {
        case .none: return L10n.t("Nessuno", "None")
        case .investor: return L10n.t("INVESTITORE", "INVESTOR")
        case .collector: return L10n.t("COLLEZIONISTA", "COLLECTOR")
        case .thousand: return L10n.t("MIGLIAIO", "THOUSAND")
        case .multiMarket: return L10n.t("MULTI-MERCATO", "MULTI-MARKET")
        case .trader: return "TRADER"
        case .analyst: return L10n.t("ANALISTA", "ANALYST")
        case .veteran: return L10n.t("VETERANO", "VETERAN")
        case .owner: return "OWNER"
        }
    }

    var icon: String {
        switch self {
        case .none: return "minus"
        case .investor: return "chart.line.uptrend.xyaxis"
        case .collector: return "square.stack.3d.up.fill"
        case .thousand: return "banknote.fill"
        case .multiMarket: return "globe.europe.africa.fill"
        case .trader: return "bolt.fill"
        case .analyst: return "function"
        case .veteran: return "shield.lefthalf.filled"
        case .owner: return "crown.fill"
        }
    }

    var unlock: CosmeticUnlock {
        switch self {
        case .none: return .starter
        case .investor: return .assets5
        case .collector: return .friends3
        case .thousand: return .thousand
        case .multiMarket: return .watch3
        case .trader: return .trades1
        case .analyst: return .vault
        case .veteran: return .trades10
        case .owner: return .owner
        }
    }
}

struct ProfileTitleBadge: View {
    let title: ProfileTitle
    var size: CGFloat = 9

    var body: some View {
        if title != .none {
            HStack(spacing: 4) {
                Image(systemName: title.icon)
                    .font(.system(size: size - 1, weight: .bold))
                Text(title.text)
                    .font(.system(size: size, weight: .heavy))
                    .tracking(0.8)
            }
            .foregroundStyle(Color(hex: 0xFFD166))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color(hex: 0xFFD166).opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(Color(hex: 0xFFD166).opacity(0.55), lineWidth: 1))
        }
    }
}

// MARK: - Stato salvato

struct ProfileStyle: Codable, Equatable {
    var frame = AvatarFrame.clean.rawValue
    var backdrop = ProfileBackdrop.classic.rawValue
    var nameStyle = NameStyle.plain.rawValue
    var title = ProfileTitle.none.rawValue
}

@MainActor
final class ProfileStyleStore: ObservableObject {
    static let shared = ProfileStyleStore()

    @Published var style: ProfileStyle

    private init() {
        style = LabCodec.load(ProfileStyle.self, key: "profileStyle") ?? ProfileStyle()
    }

    var frame: AvatarFrame { AvatarFrame(rawValue: style.frame) ?? .clean }
    var backdrop: ProfileBackdrop { ProfileBackdrop(rawValue: style.backdrop) ?? .classic }
    var nameStyle: NameStyle { NameStyle(rawValue: style.nameStyle) ?? .plain }
    var title: ProfileTitle { ProfileTitle(rawValue: style.title) ?? .none }

    func setFrame(_ value: AvatarFrame) {
        style.frame = value.rawValue
        persist()
    }

    func setBackdrop(_ value: ProfileBackdrop) {
        style.backdrop = value.rawValue
        persist()
    }

    func setNameStyle(_ value: NameStyle) {
        style.nameStyle = value.rawValue
        persist()
    }

    func setTitle(_ value: ProfileTitle) {
        style.title = value.rawValue
        persist()
    }

    private func persist() {
        LabCodec.save(style, key: "profileStyle")
    }
}

// MARK: - Studio del profilo

struct ProfileStudioView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var styleStore = ProfileStyleStore.shared
    @ObservedObject private var trading = TradingStore.shared
    @State private var hint: String?

    private var isOwner: Bool { store.profile.isOwner }
    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    private var unlockedFrames: Int { AvatarFrame.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedBackdrops: Int { ProfileBackdrop.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedNames: Int { NameStyle.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedTitles: Int { ProfileTitle.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                previewCard
                if isOwner {
                    InlineBanner(
                        kind: .success,
                        message: L10n.t("Account owner: tutti gli stili sono già sbloccati.", "Owner account: every style is already unlocked.")
                    )
                }
                if let hint {
                    InlineBanner(kind: .info, message: hint)
                }
                frameSection
                backdropSection
                nameSection
                titleSection
                achievementsLink
                Text(L10n.t(
                    "I cosmetici si sbloccano con i traguardi del profilo e restano salvati sul dispositivo.",
                    "Cosmetics unlock through profile achievements and stay saved on device."
                ))
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .navigationTitle(L10n.t("Studio del profilo", "Profile studio"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CosmeticAvatar(
                    image: store.avatar,
                    initials: store.initials,
                    size: 66,
                    frame: styleStore.frame
                )
                VStack(alignment: .leading, spacing: 5) {
                    StyledName(
                        text: store.profile.username.isEmpty ? "ABT Wallet" : store.profile.username,
                        style: styleStore.nameStyle,
                        size: 20
                    )
                    ProfileTitleBadge(title: styleStore.title, size: 9)
                    if !store.profile.email.isEmpty {
                        Text(store.profile.email)
                            .font(.system(size: 9.5))
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                Image(systemName: "paintbrush.pointed.fill")
                    .font(.system(size: 8.5, weight: .bold))
                Text(styleStore.backdrop.title)
                Text("·")
                Text(styleStore.frame.title)
                Text("·")
                Text(styleStore.nameStyle.title)
                Spacer(minLength: 0)
            }
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.white.opacity(0.75))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(styleStore.backdrop.gradient)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var frameSection: some View {
        sectionHeader(L10n.t("Cornici", "Frames"), icon: "circle.dashed", count: "\(unlockedFrames)/\(AvatarFrame.allCases.count)") {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(AvatarFrame.allCases) { item in
                    tile(title: item.title, unlocked: item.unlock.isUnlocked(store: store, trading: trading), selected: styleStore.frame == item, unlock: item.unlock) {
                        CosmeticAvatar(image: store.avatar, initials: store.initials, size: 40, frame: item)
                    } action: {
                        select(item)
                    }
                }
            }
        }
    }

    private var backdropSection: some View {
        sectionHeader(L10n.t("Sfondi", "Backdrops"), icon: "photo.fill", count: "\(unlockedBackdrops)/\(ProfileBackdrop.allCases.count)") {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(ProfileBackdrop.allCases) { item in
                    tile(title: item.title, unlocked: item.unlock.isUnlocked(store: store, trading: trading), selected: styleStore.backdrop == item, unlock: item.unlock) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(item.gradient)
                            .frame(height: 40)
                    } action: {
                        select(item)
                    }
                }
            }
        }
    }

    private var nameSection: some View {
        sectionHeader(L10n.t("Nome", "Name"), icon: "textformat", count: "\(unlockedNames)/\(NameStyle.allCases.count)") {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(NameStyle.allCases) { item in
                    tile(title: item.title, unlocked: item.unlock.isUnlocked(store: store, trading: trading), selected: styleStore.nameStyle == item, unlock: item.unlock) {
                        StyledName(text: "ABT", style: item, size: 16)
                            .frame(height: 40)
                    } action: {
                        select(item)
                    }
                }
            }
        }
    }

    private var titleSection: some View {
        sectionHeader(L10n.t("Titoli", "Titles"), icon: "rosette", count: "\(unlockedTitles)/\(ProfileTitle.allCases.count)") {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(ProfileTitle.allCases) { item in
                    tile(title: item == .none ? L10n.t("Nessuno", "None") : item.text, unlocked: item.unlock.isUnlocked(store: store, trading: trading), selected: styleStore.title == item, unlock: item.unlock) {
                        if item == .none {
                            Image(systemName: "minus.circle")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Palette.textTertiary)
                                .frame(height: 40)
                        } else {
                            ProfileTitleBadge(title: item, size: 7.5)
                                .frame(height: 40)
                        }
                    } action: {
                        select(item)
                    }
                }
            }
        }
    }

    private var achievementsLink: some View {
        NavigationLink {
            LabAchievementsView()
                .environmentObject(store)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFFD166))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("Traguardi", "Achievements"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text(L10n.t("Ogni traguardo sblocca nuovi stili.", "Every achievement unlocks new styles."))
                        .font(.system(size: 9.5))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(12)
            .abtCard(radius: 14)
        }
        .buttonStyle(ABTPressableStyle())
    }

    private func select(_ item: AvatarFrame) {
        guard item.unlock.isUnlocked(store: store, trading: trading) else {
            hint = L10n.t("Sblocca con: ", "Unlock with: ") + item.unlock.title
            Haptics.warning()
            return
        }
        styleStore.setFrame(item)
        hint = nil
        Haptics.tap()
    }

    private func select(_ item: ProfileBackdrop) {
        guard item.unlock.isUnlocked(store: store, trading: trading) else {
            hint = L10n.t("Sblocca con: ", "Unlock with: ") + item.unlock.title
            Haptics.warning()
            return
        }
        styleStore.setBackdrop(item)
        hint = nil
        Haptics.tap()
    }

    private func select(_ item: NameStyle) {
        guard item.unlock.isUnlocked(store: store, trading: trading) else {
            hint = L10n.t("Sblocca con: ", "Unlock with: ") + item.unlock.title
            Haptics.warning()
            return
        }
        styleStore.setNameStyle(item)
        hint = nil
        Haptics.tap()
    }

    private func select(_ item: ProfileTitle) {
        guard item.unlock.isUnlocked(store: store, trading: trading) else {
            hint = L10n.t("Sblocca con: ", "Unlock with: ") + item.unlock.title
            Haptics.warning()
            return
        }
        styleStore.setTitle(item)
        hint = nil
        Haptics.tap()
    }

    private func sectionHeader<Content: View>(_ title: String, icon: String, count: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.accentBright)
                Text(title.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(count)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                    .monospacedDigit()
            }
            content()
        }
    }

    private func tile<Content: View>(title: String, unlocked: Bool, selected: Bool, unlock: CosmeticUnlock, @ViewBuilder content: () -> Content, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            VStack(spacing: 6) {
                content()
                    .opacity(unlocked ? 1 : 0.35)
                    .overlay {
                        if !unlocked {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                    }
                Text(title)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(selected ? Palette.accentBright : Palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if !unlocked {
                    Text(unlock.title)
                        .font(.system(size: 7))
                        .foregroundStyle(Palette.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .padding(.horizontal, 5)
            .background(Palette.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Palette.accentBright : Palette.stroke.opacity(0.55), lineWidth: selected ? 1.6 : 1)
            )
        }
        .buttonStyle(ABTPressableStyle())
    }
}
