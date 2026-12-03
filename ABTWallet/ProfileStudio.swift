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

/// Rarita dei cosmetici: decide il colore del badge e se si anima.
enum CosmeticRarity: String {
    case common, rare, epic, legendary, mythic, owner

    var label: String {
        switch self {
        case .common: return L10n.t("Comune", "Common")
        case .rare: return L10n.t("Raro", "Rare")
        case .epic: return L10n.t("Epico", "Epic")
        case .legendary: return L10n.t("Leggendario", "Legendary")
        case .mythic: return L10n.t("Mitico", "Mythic")
        case .owner: return "OWNER"
        }
    }

    var colors: [Color] {
        switch self {
        case .common: return [Color(hex: 0xC7C7CC), Color(hex: 0x8E8E99)]
        case .rare: return [Color(hex: 0x5AC8FA), Color(hex: 0x0A84FF)]
        case .epic: return [Color(hex: 0xBF5AF2), Color(hex: 0xFF6FD8)]
        case .legendary: return [Color(hex: 0xFFE08A), Color(hex: 0xFFB300), Color(hex: 0xFF9F0A)]
        case .mythic: return [Color(hex: 0xFF3B30), Color(hex: 0xBF5AF2), Color(hex: 0x5E5CE6)]
        case .owner: return [Color(hex: 0xFFE08A), Color(hex: 0xFFB300), Color(hex: 0xFF6B00)]
        }
    }

    var animated: Bool {
        switch self {
        case .legendary, .mythic, .owner: return true
        case .common, .rare, .epic: return false
        }
    }
}

// MARK: - Cornici dell'avatar

enum AvatarFrame: String, CaseIterable, Identifiable {
    case clean, ring, neon, gold, orbit, glass, flame, pixel, crown
    case halo, aurora, chrome, sapphire, ember, matrix, royal, comic
    case pulse, spin, comet, sparkle, nebula, cyber
    case sunset, forest, ocean, ruby, amethyst, emerald, prism, ghost, shadow, vintage, lava, frost, galaxy2, rose, mint, slate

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
        case .halo: return L10n.t("Alone", "Halo")
        case .aurora: return "Aurora"
        case .chrome: return L10n.t("Cromo", "Chrome")
        case .sapphire: return L10n.t("Zaffiro", "Sapphire")
        case .ember: return L10n.t("Brace", "Ember")
        case .matrix: return "Matrix"
        case .royal: return L10n.t("Reale", "Royal")
        case .comic: return L10n.t("Fumetto", "Comic")
        case .pulse: return L10n.t("Pulsante", "Pulse")
        case .spin: return L10n.t("Rotante", "Spinning")
        case .comet: return L10n.t("Cometa", "Comet")
        case .sparkle: return L10n.t("Scintille", "Sparkle")
        case .nebula: return L10n.t("Nebulosa", "Nebula")
        case .cyber: return "Cyber"
        case .sunset: return L10n.t("Tramonto", "Sunset")
        case .forest: return L10n.t("Foresta", "Forest")
        case .ocean: return L10n.t("Oceano", "Ocean")
        case .ruby: return L10n.t("Rubino", "Ruby")
        case .amethyst: return L10n.t("Ametista", "Amethyst")
        case .emerald: return L10n.t("Smeraldo", "Emerald")
        case .prism: return "Prism"
        case .ghost: return L10n.t("Fantasma", "Ghost")
        case .shadow: return L10n.t("Ombra", "Shadow")
        case .vintage: return L10n.t("Vintage", "Vintage")
        case .lava: return "Lava"
        case .frost: return L10n.t("Gelo", "Frost")
        case .galaxy2: return L10n.t("Galassia II", "Galaxy II")
        case .rose: return L10n.t("Rosa", "Rose")
        case .mint: return L10n.t("Menta", "Mint")
        case .slate: return L10n.t("Ardesia", "Slate")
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
        case .halo: return .faceID
        case .aurora: return .goal
        case .chrome: return .backup
        case .sapphire: return .vault
        case .ember: return .trades1
        case .matrix: return .trades10
        case .royal: return .owner
        case .comic: return .friends3
        case .pulse: return .trades1
        case .spin: return .trades10
        case .comet: return .watch3
        case .sparkle: return .friends3
        case .nebula: return .vault
        case .cyber: return .trades10
        case .sunset: return .payments3
        case .forest: return .goal
        case .ocean: return .assets5
        case .ruby: return .thousand
        case .amethyst: return .conversions3
        case .emerald: return .watch3
        case .prism: return .trades1
        case .ghost: return .backup
        case .shadow: return .history7
        case .vintage: return .friends3
        case .lava: return .trades10
        case .frost: return .faceID
        case .galaxy2: return .trades10
        case .rose: return .friends3
        case .mint: return .conversions3
        case .slate: return .vault
        }
    }

    /// Solo le cornici ad alta rarita si muovono; le griglie di anteprima
    /// possono disattivarle con `animated: false`.
    var isAnimated: Bool {
        switch self {
        case .pulse, .spin, .comet, .sparkle, .nebula, .cyber: return true
        default: return false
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
    var animated: Bool = true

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
            case .halo:
                Circle()
                    .strokeBorder(Color.white.opacity(0.9), lineWidth: 2)
                Circle()
                    .strokeBorder(Palette.accentBright.opacity(0.5), lineWidth: 7)
                    .blur(radius: 6)
                    .padding(-3)
            case .aurora:
                Circle().strokeBorder(
                    AngularGradient(
                        colors: [Color(hex: 0x35D07F), Color(hex: 0x0A84FF), Color(hex: 0xBF5AF2), Color(hex: 0x35D07F)],
                        center: .center
                    ),
                    lineWidth: 3.5
                )
            case .chrome:
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color(hex: 0xFFFFFF), Color(hex: 0x8E8E99), Color(hex: 0xF2F2F7), Color(hex: 0x6E6E78), Color(hex: 0xFFFFFF)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3.5
                    )
                    .shadow(color: Color.white.opacity(0.28), radius: 3)
            case .sapphire:
                Circle().strokeBorder(
                    LinearGradient(colors: [Color(hex: 0x8FD8FF), Color(hex: 0x2C6BE0)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 3.5
                )
            case .ember:
                Circle().strokeBorder(
                    LinearGradient(
                        colors: [Color(hex: 0xFFD166), Color(hex: 0xFF6B00), Color(hex: 0x8E1600)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 3, dash: [2, 2])
                )
            case .matrix:
                Circle()
                    .strokeBorder(Color(hex: 0x35FF7A), style: StrokeStyle(lineWidth: 2, dash: [1, 3]))
                    .shadow(color: Color(hex: 0x35FF7A).opacity(0.65), radius: 4)
            case .royal:
                Circle().strokeBorder(
                    LinearGradient(
                        colors: [Color(hex: 0xFFD166), Color(hex: 0xBF5AF2), Color(hex: 0x5E5CE6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 3.5
                )
                Image(systemName: "star.fill")
                    .font(.system(size: max(7, size * 0.19), weight: .bold))
                    .foregroundStyle(Color(hex: 0xFFD166))
                    .offset(y: -size * 0.56)
            case .comic:
                Circle().strokeBorder(Color.black, lineWidth: 4)
                Circle().strokeBorder(Color.white, lineWidth: 2).padding(1.5)
            case .sunset:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xFF9F0A), Color(hex: 0xFF3B30)], startPoint: .top, endPoint: .bottom), lineWidth: 3.5)
                .shadow(color: Color(hex: 0xFF6B00).opacity(0.5), radius: 5)
            case .forest:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0x2E7D4F), Color(hex: 0x35D07F)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3)
            case .ocean:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0x0A84FF), Color(hex: 0x64D2FF)], startPoint: .top, endPoint: .bottom), lineWidth: 3.5)
            case .ruby:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xFF375F), Color(hex: 0xB00020)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3.5)
                .shadow(color: Color(hex: 0xFF375F).opacity(0.5), radius: 5)
            case .amethyst:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xBF5AF2), Color(hex: 0x5E5CE6)], startPoint: .top, endPoint: .bottom), lineWidth: 3)
            case .emerald:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0x35D07F), Color(hex: 0x2E7D4F)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3.5)
            case .prism:
                Circle().strokeBorder(AngularGradient(colors: [Color(hex: 0xFF3B30), Color(hex: 0xFF9F0A), Color(hex: 0x30D158), Color(hex: 0x0A84FF), Color(hex: 0xBF5AF2), Color(hex: 0xFF3B30)], center: .center), lineWidth: 3.5)
            case .ghost:
                Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 2)
                Circle().strokeBorder(Color.white.opacity(0.15), lineWidth: 6).blur(radius: 4)
            case .shadow:
                Circle().strokeBorder(Color.black.opacity(0.6), lineWidth: 4)
                Circle().strokeBorder(Palette.stroke, lineWidth: 1).padding(2)
            case .vintage:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xC9A66B), Color(hex: 0x8B6914)], startPoint: .top, endPoint: .bottom), lineWidth: 3.5)
                Circle().strokeBorder(Color(hex: 0xFFD166).opacity(0.4), lineWidth: 1).padding(-2)
            case .lava:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xFF6B00), Color(hex: 0xB00020)], startPoint: .top, endPoint: .bottom), lineWidth: 3.5)
                .shadow(color: Color(hex: 0xFF6B00).opacity(0.6), radius: 5)
            case .frost:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xFFFFFF), Color(hex: 0x8FD8FF)], startPoint: .top, endPoint: .bottom), lineWidth: 3)
                .shadow(color: Color(hex: 0x8FD8FF).opacity(0.5), radius: 5)
            case .galaxy2:
                Circle().strokeBorder(AngularGradient(colors: [Color(hex: 0x3A0CA3), Color(hex: 0xF72585), Color(hex: 0x4CC9F0), Color(hex: 0x3A0CA3)], center: .center), lineWidth: 3.5)
                .blur(radius: 0.5)
            case .rose:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0xFF6FD8), Color(hex: 0xFF375F)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3)
            case .mint:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0x35D07F), Color(hex: 0xC6FF5E)], startPoint: .top, endPoint: .bottom), lineWidth: 3)
            case .slate:
                Circle().strokeBorder(LinearGradient(colors: [Color(hex: 0x48484A), Color(hex: 0x8E8E99)], startPoint: .top, endPoint: .bottom), lineWidth: 3)
            case .pulse, .spin, .comet, .sparkle, .nebula, .cyber:
                AnimatedFrameRing(frame: frame, size: size, animated: animated)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// Cornici animate: anello che pulsa, gira, comete, scintille, nebulosa e
/// scanner cyber. Usano un TimelineView a 24 fps solo quando visibili.
private struct AnimatedFrameRing: View {
    let frame: AvatarFrame
    let size: CGFloat
    var animated: Bool = true

    var body: some View {
        if animated {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
                ring(time: context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            ring(time: 0)
        }
    }

    @ViewBuilder
    private func ring(time: TimeInterval) -> some View {
        let breath = (sin(time * 1.6) + 1) / 2
        switch frame {
        case .pulse:
            Circle()
                .strokeBorder(Palette.accentBright, lineWidth: 3)
                .shadow(color: Palette.accentBright.opacity(0.35 + 0.55 * breath), radius: 3 + 8 * breath)
        case .spin:
            Circle()
                .strokeBorder(
                    AngularGradient(
                        colors: [Palette.accentBright, Color(hex: 0xFF6FD8), Color(hex: 0x5E5CE6), Palette.accentBright],
                        center: .center
                    ),
                    lineWidth: 3.5
                )
                .rotationEffect(.degrees(time * 90))
        case .comet:
            ZStack {
                Circle().strokeBorder(Color.white.opacity(0.15), lineWidth: 2)
                Circle()
                    .fill(Palette.accentBright)
                    .frame(width: max(4, size * 0.12), height: max(4, size * 0.12))
                    .offset(y: -size / 2)
                    .rotationEffect(.degrees(time * 160))
                    .shadow(color: Palette.accentBright, radius: 4)
            }
        case .sparkle:
            ZStack {
                Circle().strokeBorder(Color(hex: 0xFFD166).opacity(0.4), lineWidth: 2)
                ForEach(0..<4, id: \.self) { index in
                    Image(systemName: "sparkle")
                        .font(.system(size: max(5, size * 0.13), weight: .bold))
                        .foregroundStyle(Color(hex: 0xFFD166))
                        .opacity(0.25 + 0.75 * ((sin(time * 2.4 + Double(index) * 1.4) + 1) / 2))
                        .offset(
                            x: cos(Double(index) * .pi / 2) * size * 0.5,
                            y: sin(Double(index) * .pi / 2) * size * 0.5
                        )
                }
            }
        case .nebula:
            Circle()
                .strokeBorder(
                    AngularGradient(
                        colors: [Color(hex: 0xBF5AF2), Color(hex: 0x0A84FF), Color(hex: 0xFF6FD8), Color(hex: 0xBF5AF2)],
                        center: .center
                    ),
                    lineWidth: 4
                )
                .rotationEffect(.degrees(-time * 45))
                .blur(radius: 1.5)
                .shadow(color: Color(hex: 0xBF5AF2).opacity(0.5), radius: 6)
        case .cyber:
            ZStack {
                Circle().strokeBorder(Color(hex: 0x35FF7A).opacity(0.3), lineWidth: 2)
                Circle()
                    .trim(from: 0, to: 0.25)
                    .stroke(Color(hex: 0x35FF7A), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(time * 140))
                    .shadow(color: Color(hex: 0x35FF7A).opacity(0.7), radius: 4)
            }
        default:
            EmptyView()
        }
    }
}

struct CosmeticAvatar: View {
    var image: UIImage?
    var initials: String
    var size: CGFloat
    var frame: AvatarFrame
    var glow: ProfileGlow = .none
    var animated: Bool = true

    var body: some View {
        AvatarView(image: image, initials: initials, size: size)
            .overlay { AvatarFrameRing(frame: frame, size: size, animated: animated) }
            .shadow(color: glow == .none ? .clear : glow.color.opacity(0.75), radius: glow == .none ? 0 : 14)
            .overlay(
                Circle()
                    .strokeBorder(glow == .none ? Color.clear : glow.color.opacity(0.6), lineWidth: 2)
                    .blur(radius: 3)
                    .padding(-4)
                    .opacity(glow == .none ? 0 : 1)
            )
    }
}

// MARK: - Alone dell'avatar

enum ProfileGlow: String, CaseIterable, Identifiable {
    case none, lavender, gold, neon, fire, ice, rainbow, cosmic, toxic, mint, rose, sapphire

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return L10n.t("Nessuno", "None")
        case .lavender: return L10n.t("Lavanda", "Lavender")
        case .gold: return L10n.t("Oro", "Gold")
        case .neon: return "Neon"
        case .fire: return L10n.t("Fuoco", "Fire")
        case .ice: return L10n.t("Ghiaccio", "Ice")
        case .rainbow: return "Rainbow"
        case .cosmic: return L10n.t("Cosmico", "Cosmic")
        case .toxic: return L10n.t("Tossico", "Toxic")
        case .mint: return L10n.t("Menta", "Mint")
        case .rose: return L10n.t("Rosa", "Rose")
        case .sapphire: return L10n.t("Zaffiro", "Sapphire")
        }
    }

    var color: Color {
        switch self {
        case .none: return .clear
        case .lavender: return Palette.accentBright
        case .gold: return Color(hex: 0xFFD166)
        case .neon: return Color(hex: 0x35FF7A)
        case .fire: return Color(hex: 0xFF6B00)
        case .ice: return Color(hex: 0x8FD8FF)
        case .rainbow: return Color(hex: 0xBF5AF2)
        case .cosmic: return Color(hex: 0x5E5CE6)
        case .toxic: return Color(hex: 0x35FF7A)
        case .mint: return Color(hex: 0x35D07F)
        case .rose: return Color(hex: 0xFF6FD8)
        case .sapphire: return Color(hex: 0x2C6BE0)
        }
    }

    var unlock: CosmeticUnlock {
        switch self {
        case .none: return .starter
        case .lavender: return .assets5
        case .gold: return .thousand
        case .neon: return .conversions3
        case .fire: return .trades10
        case .ice: return .faceID
        case .rainbow: return .trades10
        case .cosmic: return .vault
        case .toxic: return .trades10
        case .mint: return .conversions3
        case .rose: return .friends3
        case .sapphire: return .vault
        }
    }

    var animated: Bool {
        switch self {
        case .rainbow, .cosmic: return true
        default: return false
        }
    }
}

// MARK: - Sfondi del profilo

enum ProfileBackdrop: String, CaseIterable, Identifiable {
    case classic, midnight, aurora, sunset, forest, mist, gold, carbon
    case ocean, cherry, neon, royal, hologram, graphite, sand, galaxy, lava, chrome
    case auroraLive, lavaLive, neonLive, galaxyLive, holoLive, goldLive
    case frost, rose, mint, slate, ember2, cyberpunk, pastel, monochrome, tropical, aurora2, sunset2, deepsea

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
        case .ocean: return L10n.t("Oceano", "Ocean")
        case .cherry: return L10n.t("Ciliegia", "Cherry")
        case .neon: return "Neon"
        case .royal: return L10n.t("Reale", "Royal")
        case .hologram: return L10n.t("Ologramma", "Hologram")
        case .graphite: return L10n.t("Grafite", "Graphite")
        case .sand: return L10n.t("Sabbia", "Sand")
        case .galaxy: return L10n.t("Galassia", "Galaxy")
        case .lava: return "Lava"
        case .chrome: return L10n.t("Cromo", "Chrome")
        case .auroraLive: return L10n.t("Aurora viva", "Living aurora")
        case .lavaLive: return L10n.t("Lava viva", "Living lava")
        case .neonLive: return L10n.t("Neon vivo", "Living neon")
        case .galaxyLive: return L10n.t("Galassia viva", "Living galaxy")
        case .holoLive: return L10n.t("Ologramma vivo", "Living hologram")
        case .goldLive: return L10n.t("Oro vivo", "Living gold")
        case .frost: return L10n.t("Gelo", "Frost")
        case .rose: return L10n.t("Rosa", "Rose")
        case .mint: return L10n.t("Menta", "Mint")
        case .slate: return L10n.t("Ardesia", "Slate")
        case .ember2: return L10n.t("Brace II", "Ember II")
        case .cyberpunk: return "Cyberpunk"
        case .pastel: return L10n.t("Pastello", "Pastel")
        case .monochrome: return L10n.t("Monocromo", "Monochrome")
        case .tropical: return L10n.t("Tropicale", "Tropical")
        case .aurora2: return L10n.t("Aurora II", "Aurora II")
        case .sunset2: return L10n.t("Tramonto II", "Sunset II")
        case .deepsea: return L10n.t("Fondo marino", "Deep sea")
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
        case .ocean: return .payments3
        case .cherry: return .friends3
        case .neon: return .conversions3
        case .royal: return .thousand
        case .hologram: return .vault
        case .graphite: return .history7
        case .sand: return .goal
        case .galaxy: return .trades10
        case .lava: return .trades1
        case .chrome: return .owner
        case .auroraLive: return .conversions3
        case .lavaLive: return .trades1
        case .neonLive: return .conversions3
        case .galaxyLive: return .trades10
        case .holoLive: return .vault
        case .goldLive: return .thousand
        case .frost: return .faceID
        case .rose: return .friends3
        case .mint: return .conversions3
        case .slate: return .vault
        case .ember2: return .trades1
        case .cyberpunk: return .trades10
        case .pastel: return .goal
        case .monochrome: return .history7
        case .tropical: return .payments3
        case .aurora2: return .conversions3
        case .sunset2: return .payments3
        case .deepsea: return .vault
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
        case .ocean: return [Color(hex: 0x04203A), Color(hex: 0x0A84FF), Color(hex: 0x64D2FF)]
        case .cherry: return [Color(hex: 0x2A0413), Color(hex: 0xFF375F), Color(hex: 0xFF9F0A)]
        case .neon: return [Color(hex: 0x0A0014), Color(hex: 0xBF5AF2), Color(hex: 0x35FF7A)]
        case .royal: return [Color(hex: 0x12002E), Color(hex: 0x5E5CE6), Color(hex: 0xFFD166)]
        case .hologram: return [Color(hex: 0xFF6FD8), Color(hex: 0x8FD8FF), Color(hex: 0xC6FF5E), Color(hex: 0xFFD166)]
        case .graphite: return [Color(hex: 0x0A0A0B), Color(hex: 0x2C2C2E), Color(hex: 0x48484A)]
        case .sand: return [Color(hex: 0x2A1F10), Color(hex: 0xC9A66B), Color(hex: 0xF2E3C6)]
        case .galaxy: return [Color(hex: 0x05010F), Color(hex: 0x3A0CA3), Color(hex: 0xF72585), Color(hex: 0x4CC9F0)]
        case .lava: return [Color(hex: 0x140000), Color(hex: 0xB00020), Color(hex: 0xFF6B00)]
        case .chrome: return [Color(hex: 0x101014), Color(hex: 0xF2F2F7), Color(hex: 0x8E8E99)]
        case .auroraLive: return [Color(hex: 0x062B3A), Color(hex: 0x35D07F), Color(hex: 0x0A84FF), Color(hex: 0x35D07F)]
        case .lavaLive: return [Color(hex: 0x140000), Color(hex: 0xB00020), Color(hex: 0xFF6B00), Color(hex: 0xB00020)]
        case .neonLive: return [Color(hex: 0x0A0014), Color(hex: 0xBF5AF2), Color(hex: 0x35FF7A), Color(hex: 0xBF5AF2)]
        case .galaxyLive: return [Color(hex: 0x05010F), Color(hex: 0x3A0CA3), Color(hex: 0xF72585), Color(hex: 0x4CC9F0), Color(hex: 0x3A0CA3)]
        case .holoLive: return [Color(hex: 0xFF6FD8), Color(hex: 0x8FD8FF), Color(hex: 0xC6FF5E), Color(hex: 0xFFD166), Color(hex: 0xFF6FD8)]
        case .goldLive: return [Color(hex: 0x2A1D05), Color(hex: 0xFFB300), Color(hex: 0xFFE08A), Color(hex: 0xFFB300)]
        case .frost: return [Color(hex: 0x0A1A2A), Color(hex: 0x8FD8FF), Color(hex: 0xFFFFFF)]
        case .rose: return [Color(hex: 0x2A041A), Color(hex: 0xFF6FD8), Color(hex: 0xFFB3C7)]
        case .mint: return [Color(hex: 0x0A2A1A), Color(hex: 0x35D07F), Color(hex: 0xC6FF5E)]
        case .slate: return [Color(hex: 0x0A0A0B), Color(hex: 0x3A3A42), Color(hex: 0x6E6E78)]
        case .ember2: return [Color(hex: 0x1A0800), Color(hex: 0xFF6B00), Color(hex: 0xFFD166), Color(hex: 0xFF6B00)]
        case .cyberpunk: return [Color(hex: 0x0A0014), Color(hex: 0xBF5AF2), Color(hex: 0x35FF7A), Color(hex: 0x0A84FF)]
        case .pastel: return [Color(hex: 0xF7F5FF), Color(hex: 0xFFB3C7), Color(hex: 0x8FD8FF), Color(hex: 0xC6FF5E)]
        case .monochrome: return [Color(hex: 0x000000), Color(hex: 0x48484A), Color(hex: 0x8E8E99), Color(hex: 0xFFFFFF)]
        case .tropical: return [Color(hex: 0x003D2F), Color(hex: 0x00C896), Color(hex: 0xFFD166), Color(hex: 0xFF6B6B)]
        case .aurora2: return [Color(hex: 0x062B3A), Color(hex: 0x35D07F), Color(hex: 0x0A84FF), Color(hex: 0xBF5AF2), Color(hex: 0x35D07F)]
        case .sunset2: return [Color(hex: 0x2B0B1E), Color(hex: 0xFF5E7A), Color(hex: 0xFFB300), Color(hex: 0xFF5E7A)]
        case .deepsea: return [Color(hex: 0x000814), Color(hex: 0x001D3D), Color(hex: 0x003566), Color(hex: 0x0077B6)]
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var animated: Bool {
        switch self {
        case .auroraLive, .lavaLive, .neonLive, .galaxyLive, .holoLive, .goldLive: return true
        default: return false
        }
    }
}

// MARK: - Sfondo del profilo applicato in app

/// Rende lo sfondo scelto nello Studio davvero visibile sulle card del
/// profilo: gradiente pieno e un velo del colore della card per non perdere
/// contrasto su testi e icone.
struct ProfileBackdropFill<S: Shape>: View {
    let backdrop: ProfileBackdrop
    let shape: S
    var scrim: Double = 0.3

    var body: some View {
        if backdrop.animated {
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
                fill(time: context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            fill(time: 0)
        }
    }

    private func fill(time: TimeInterval) -> some View {
        let phase = backdrop.animated ? (sin(time * 0.35) + 1) / 2 : 0.5
        return ZStack {
            shape.fill(Palette.card)
            shape.fill(
                LinearGradient(
                    colors: backdrop.colors,
                    startPoint: UnitPoint(x: phase - 0.5, y: 0),
                    endPoint: UnitPoint(x: phase + 0.5, y: 1)
                )
            )
            .hueRotation(.degrees(backdrop.animated ? sin(time * 0.25) * 20 : 0))
            shape.fill(Palette.card.opacity(scrim))
        }
    }
}

extension View {
    func profileBackdropCard(_ backdrop: ProfileBackdrop, radius: CGFloat = 24) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return self
            .background { ProfileBackdropFill(backdrop: backdrop, shape: shape) }
            .overlay(shape.strokeBorder(Palette.stroke, lineWidth: 1))
            .shadow(
                color: Color.black.opacity(ThemeConfig.isLight ? 0.05 : 0.26),
                radius: 18,
                x: 0,
                y: 10
            )
    }
}

// MARK: - Stili del nome

enum NameStyle: String, CaseIterable, Identifiable {
    case plain, gradient, neon, gold, outline, rainbow
    case chrome, hologram, pulse, fire, ice, comic, shimmer
    case electric, toxic, candy, midnight, sunset, ocean, forest, royal2, cosmic, glitch

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: return L10n.t("Semplice", "Plain")
        case .gradient: return L10n.t("Gradiente", "Gradient")
        case .neon: return "Neon"
        case .gold: return L10n.t("Oro", "Gold")
        case .outline: return L10n.t("Contorno", "Outline")
        case .rainbow: return "Rainbow"
        case .chrome: return L10n.t("Cromo animato", "Chrome")
        case .hologram: return L10n.t("Ologramma", "Hologram")
        case .pulse: return L10n.t("Battito", "Pulse")
        case .fire: return L10n.t("Fuoco", "Fire")
        case .ice: return L10n.t("Ghiaccio", "Ice")
        case .comic: return L10n.t("Fumetto", "Comic")
        case .shimmer: return L10n.t("Scintilla", "Shimmer")
        case .electric: return L10n.t("Elettrico", "Electric")
        case .toxic: return L10n.t("Tossico", "Toxic")
        case .candy: return L10n.t("Caramella", "Candy")
        case .midnight: return L10n.t("Mezzanotte", "Midnight")
        case .sunset: return L10n.t("Tramonto", "Sunset")
        case .ocean: return L10n.t("Oceano", "Ocean")
        case .forest: return L10n.t("Foresta", "Forest")
        case .royal2: return L10n.t("Reale II", "Royal II")
        case .cosmic: return L10n.t("Cosmico", "Cosmic")
        case .glitch: return "Glitch"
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
        case .chrome: return .backup
        case .hologram: return .vault
        case .pulse: return .conversions3
        case .fire: return .trades10
        case .ice: return .faceID
        case .comic: return .friends3
        case .shimmer: return .thousand
        case .electric: return .conversions3
        case .toxic: return .trades10
        case .candy: return .friends3
        case .midnight: return .history7
        case .sunset: return .payments3
        case .ocean: return .assets5
        case .forest: return .goal
        case .royal2: return .thousand
        case .cosmic: return .vault
        case .glitch: return .trades10
        }
    }
}

struct StyledName: View {
    let text: String
    let style: NameStyle
    var size: CGFloat = 16
    var animated: Bool = true

    private var font: Font { .custom("Inter-Bold", size: size) }

    var body: some View {
        switch style {
        case .plain:
            Text(text).font(font).foregroundStyle(Palette.text)
        case .gradient:
            Text(text).font(font).foregroundStyle(Palette.accentGradient)
        case .neon:
            Text(text)
                .font(font)
                .foregroundStyle(Palette.accentBright)
                .shadow(color: Palette.accentBright.opacity(0.85), radius: 7)
        case .gold:
            Text(text)
                .font(font)
                .foregroundStyle(cosmeticGold)
                .shadow(color: Color(hex: 0xFFD166).opacity(0.5), radius: 5)
        case .outline:
            ZStack {
                ForEach(0..<4, id: \.self) { index in
                    Text(text)
                        .font(font)
                        .foregroundStyle(Palette.textTertiary)
                        .offset(x: index % 2 == 0 ? 1 : -1, y: index < 2 ? 1 : -1)
                }
                Text(text).font(font).foregroundStyle(Palette.text)
            }
        case .rainbow:
            Text(text).font(font).foregroundStyle(cosmeticRainbow)
        case .chrome:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0xFFFFFF), Color(hex: 0x8E8E99), Color(hex: 0xFFFFFF), Color(hex: 0x5E5E68), Color(hex: 0xFFFFFF)],
                speed: 0.55, glow: Color.white.opacity(0.35), animated: animated
            )
        case .hologram:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0xFF6FD8), Color(hex: 0x8FD8FF), Color(hex: 0xC6FF5E), Color(hex: 0xFFD166), Color(hex: 0xFF6FD8)],
                speed: 0.45, hueShift: true, glow: Palette.accent, animated: animated
            )
        case .pulse:
            AnimatedName(
                text: text, size: size,
                colors: [Palette.accentBright, Palette.text, Palette.accentBright],
                speed: 0.9, glow: Palette.accent, animated: animated
            )
        case .fire:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0xFFD166), Color(hex: 0xFF6B00), Color(hex: 0xFF2D55), Color(hex: 0xFFD166)],
                speed: 0.8, glow: Color(hex: 0xFF6B00), animated: animated
            )
        case .ice:
            Text(text)
                .font(font)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: 0xFFFFFF), Color(hex: 0x8FD8FF), Color(hex: 0x5AC8FA)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color(hex: 0x8FD8FF).opacity(0.55), radius: 5)
        case .comic:
            ZStack {
                Text(text).font(font).foregroundStyle(Color.black).offset(x: 2.5, y: 2.5)
                Text(text).font(font).foregroundStyle(Color(hex: 0xFFD166))
            }
        case .shimmer:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0xFFE9A8), Color(hex: 0xFFD166), Color(hex: 0xFFF6D8), Color(hex: 0xFFB300), Color(hex: 0xFFE9A8)],
                speed: 0.35, glow: Color(hex: 0xFFD166), animated: animated
            )
        case .electric:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0x00D4FF), Color(hex: 0x0066FF), Color(hex: 0x00D4FF)],
                speed: 0.7, glow: Color(hex: 0x00D4FF), animated: animated
            )
        case .toxic:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0x35FF7A), Color(hex: 0x00C853), Color(hex: 0x35FF7A)],
                speed: 0.6, glow: Color(hex: 0x35FF7A), animated: animated
            )
        case .candy:
            Text(text).font(font).foregroundStyle(LinearGradient(colors: [Color(hex: 0xFF6FD8), Color(hex: 0xFFB3C7), Color(hex: 0x8FD8FF)], startPoint: .leading, endPoint: .trailing))
        case .midnight:
            Text(text).font(font).foregroundStyle(LinearGradient(colors: [Color(hex: 0x1B1F3B), Color(hex: 0x5E5CE6)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(hex: 0x5E5CE6).opacity(0.5), radius: 6)
        case .sunset:
            Text(text).font(font).foregroundStyle(LinearGradient(colors: [Color(hex: 0xFF9F0A), Color(hex: 0xFF3B30)], startPoint: .leading, endPoint: .trailing))
        case .ocean:
            Text(text).font(font).foregroundStyle(LinearGradient(colors: [Color(hex: 0x0A84FF), Color(hex: 0x64D2FF)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(hex: 0x0A84FF).opacity(0.45), radius: 5)
        case .forest:
            Text(text).font(font).foregroundStyle(LinearGradient(colors: [Color(hex: 0x2E7D4F), Color(hex: 0x35D07F)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .royal2:
            Text(text).font(font).foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFD166), Color(hex: 0xBF5AF2), Color(hex: 0x5E5CE6)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .cosmic:
            AnimatedName(
                text: text, size: size,
                colors: [Color(hex: 0xBF5AF2), Color(hex: 0x0A84FF), Color(hex: 0xFF6FD8), Color(hex: 0xBF5AF2)],
                speed: 0.5, hueShift: true, glow: Color(hex: 0xBF5AF2), animated: animated
            )
        case .glitch:
            ZStack {
                Text(text).font(font).foregroundStyle(Color(hex: 0xFF3B30)).offset(x: 2, y: 0)
                Text(text).font(font).foregroundStyle(Color(hex: 0x35FF7A)).offset(x: -2, y: 0)
                Text(text).font(font).foregroundStyle(Palette.text)
            }
        }
    }
}

/// Nome con gradiente in movimento. Si ferma da solo quando `animated` è
/// falso, così le griglie di anteprima non consumano CPU.
private struct AnimatedName: View {
    let text: String
    let size: CGFloat
    let colors: [Color]
    let speed: Double
    var hueShift: Bool = false
    var glow: Color? = nil
    var animated: Bool = true

    var body: some View {
        if animated {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
                textView(time: context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            textView(time: 0)
        }
    }

    private func textView(time: TimeInterval) -> some View {
        let phase = (sin(time * speed) + 1) / 2
        return Text(text)
            .font(.custom("Inter-Bold", size: size))
            .foregroundStyle(
                LinearGradient(
                    colors: colors,
                    startPoint: UnitPoint(x: phase - 0.6, y: 0),
                    endPoint: UnitPoint(x: phase + 0.6, y: 1)
                )
            )
            .hueRotation(.degrees(hueShift ? sin(time * 0.4) * 45 : 0))
            .shadow(color: (glow ?? .clear).opacity(0.55), radius: 6)
    }
}

// MARK: - Titoli del profilo

enum ProfileTitle: String, CaseIterable, Identifiable {
    case none, investor, collector, thousand, multiMarket, trader, analyst, veteran
    case owner, founder, admin, ceo, moderator, staff, partner
    case whale, legend, diamond, architect, nightowl, alpha, oracle
    case og, holder, bull, satoshi, verified, custom
    case king, queen, legend2, master, pro, elite, champion, hero, pioneer, genius, guru, wizard, ninja, samurai, phoenix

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
        case .founder: return L10n.t("FONDATORE", "FOUNDER")
        case .admin: return "ADMIN"
        case .ceo: return "CEO"
        case .moderator: return L10n.t("MODERATORE", "MODERATOR")
        case .staff: return "STAFF"
        case .partner: return "PARTNER"
        case .whale: return L10n.t("BALENA", "WHALE")
        case .legend: return L10n.t("LEGGENDA", "LEGEND")
        case .diamond: return L10n.t("DIAMANTE", "DIAMOND")
        case .architect: return L10n.t("ARCHITETTO", "ARCHITECT")
        case .nightowl: return L10n.t("NOTTAMBULO", "NIGHT OWL")
        case .alpha: return "ALPHA"
        case .oracle: return L10n.t("ORACOLO", "ORACLE")
        case .og: return "OG"
        case .holder: return "HOLDER"
        case .bull: return "BULL"
        case .satoshi: return "SATOSHI"
        case .verified: return L10n.t("VERIFICATO", "VERIFIED")
        case .custom: return L10n.t("PERSONALIZZATO", "CUSTOM")
        case .king: return L10n.t("RE", "KING")
        case .queen: return L10n.t("REGINA", "QUEEN")
        case .legend2: return L10n.t("LEGGENDA II", "LEGEND II")
        case .master: return L10n.t("MAESTRO", "MASTER")
        case .pro: return "PRO"
        case .elite: return "ELITE"
        case .champion: return L10n.t("CAMPIONE", "CHAMPION")
        case .hero: return L10n.t("EROE", "HERO")
        case .pioneer: return L10n.t("PIONIERE", "PIONEER")
        case .genius: return L10n.t("GENIO", "GENIUS")
        case .guru: return "GURU"
        case .wizard: return L10n.t("MAGO", "WIZARD")
        case .ninja: return "NINJA"
        case .samurai: return "SAMURAI"
        case .phoenix: return L10n.t("FENICE", "PHOENIX")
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
        case .founder: return "building.columns.fill"
        case .admin: return "person.badge.key.fill"
        case .ceo: return "briefcase.fill"
        case .moderator: return "shield.checkered"
        case .staff: return "person.3.fill"
        case .partner: return "handshake.fill"
        case .whale: return "water.waves"
        case .legend: return "star.fill"
        case .diamond: return "diamond.fill"
        case .architect: return "ruler.fill"
        case .nightowl: return "moon.stars.fill"
        case .alpha: return "bolt.circle.fill"
        case .oracle: return "eye.fill"
        case .og: return "clock.arrow.circlepath"
        case .holder: return "archivebox.fill"
        case .bull: return "arrow.up.right.circle.fill"
        case .satoshi: return "bitcoinsign.circle.fill"
        case .verified: return "checkmark.seal.fill"
        case .custom: return "textformat"
        case .king: return "crown.fill"
        case .queen: return "crown.fill"
        case .legend2: return "star.fill"
        case .master: return "medal.fill"
        case .pro: return "bolt.fill"
        case .elite: return "diamond.fill"
        case .champion: return "trophy.fill"
        case .hero: return "shield.fill"
        case .pioneer: return "flag.fill"
        case .genius: return "brain.head.profile"
        case .guru: return "sparkles"
        case .wizard: return "wand.and.stars"
        case .ninja: return "eye.slash.fill"
        case .samurai: return "sword"
        case .phoenix: return "flame.fill"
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
        case .founder: return .owner
        case .admin: return .owner
        case .ceo: return .owner
        case .moderator: return .owner
        case .staff: return .owner
        case .partner: return .owner
        case .whale: return .thousand
        case .legend: return .trades10
        case .diamond: return .vault
        case .architect: return .backup
        case .nightowl: return .history7
        case .alpha: return .watch3
        case .oracle: return .friends3
        case .og: return .history7
        case .holder: return .assets5
        case .bull: return .trades1
        case .satoshi: return .trades10
        case .verified: return .backup
        case .custom: return .starter
        case .king: return .owner
        case .queen: return .owner
        case .legend2: return .trades10
        case .master: return .trades10
        case .pro: return .trades1
        case .elite: return .thousand
        case .champion: return .trades10
        case .hero: return .goal
        case .pioneer: return .vault
        case .genius: return .backup
        case .guru: return .friends3
        case .wizard: return .conversions3
        case .ninja: return .trades1
        case .samurai: return .trades10
        case .phoenix: return .trades10
        }
    }

    /// I role badge (owner, fondatore, admin, CEO, staff...) sono riservati
    /// all'account owner; gli altri seguono la rarita del badge.
    var rarity: CosmeticRarity {
        switch self {
        case .none, .trader, .holder, .custom: return .common
        case .investor, .collector, .thousand, .analyst, .architect, .nightowl, .bull: return .rare
        case .multiMarket, .veteran, .diamond, .alpha, .verified: return .epic
        case .whale, .legend, .oracle: return .legendary
        case .og, .satoshi: return .mythic
        case .owner, .founder, .admin, .ceo, .moderator, .staff, .partner, .king, .queen: return .owner
        case .legend2, .master, .champion, .phoenix: return .legendary
        case .pro, .elite, .hero, .genius, .guru, .wizard, .ninja, .samurai: return .epic
        case .pioneer: return .rare
        }
    }

    var isRoleBadge: Bool { unlock == .owner }
}

struct ProfileTitleBadge: View {
    let title: ProfileTitle
    var size: CGFloat = 9
    var customText: String? = nil
    var customIcon: String? = nil

    private var label: String {
        let custom = (customText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if title == .custom { return custom.isEmpty ? "CUSTOM" : custom.uppercased() }
        return title.text
    }

    private var rarity: CosmeticRarity { title.rarity }

    private var icon: String {
        if title == .custom {
            let chosen = (customIcon ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return chosen.isEmpty ? "textformat" : chosen
        }
        return title.icon
    }

    var body: some View {
        if title != .none {
            if rarity.animated {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
                    badge(time: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                badge(time: 0)
            }
        }
    }

    /// Badge colorato per rarita; leggendario, mitico e owner hanno il
    /// gradiente che scorre e un alone.
    private func badge(time: TimeInterval) -> some View {
        let colors = rarity.colors
        let phase = rarity.animated ? (sin(time * 1.1) + 1) / 2 : 0.5
        let gradient = LinearGradient(
            colors: colors,
            startPoint: UnitPoint(x: phase - 0.6, y: 0),
            endPoint: UnitPoint(x: phase + 0.6, y: 1)
        )
        return HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: size - 1, weight: .bold))
            Text(label)
                .font(.system(size: size, weight: .heavy))
                .tracking(0.8)
                .lineLimit(1)
        }
        .foregroundStyle(gradient)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background((colors.first ?? .clear).opacity(0.12), in: Capsule())
        .overlay(Capsule().stroke(gradient, lineWidth: 1))
        .shadow(color: rarity.animated ? (colors.first ?? .clear).opacity(0.45) : .clear, radius: 6)
    }
}

// MARK: - Stato salvato

struct ProfileStyle: Codable, Equatable {
    var frame = AvatarFrame.clean.rawValue
    var backdrop = ProfileBackdrop.classic.rawValue
    var nameStyle = NameStyle.plain.rawValue
    var title = ProfileTitle.none.rawValue
    /// Testo libero usato con il titolo PERSONALIZZATO. Opzionale per
    /// continuare a leggere i profili salvati con le versioni precedenti.
    var customTitle: String? = nil
    /// Icona SF Symbols scelta per il badge PERSONALIZZATO.
    var customIcon: String? = nil
    /// Alone dell'avatar (componente nuovo).
    var glow: String? = nil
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
    var glow: ProfileGlow { ProfileGlow(rawValue: style.glow ?? "") ?? .none }

    var customTitle: String { style.customTitle ?? "" }
    var customIcon: String { style.customIcon ?? "" }

    static let badgeIcons: [String] = [
        "textformat", "star.fill", "crown.fill", "bolt.fill", "flame.fill", "diamond.fill",
        "sparkles", "heart.fill", "shield.fill", "moon.stars.fill", "bitcoinsign.circle.fill",
        "chart.line.uptrend.xyaxis"
    ]

    func setCustomIcon(_ value: String) {
        style.customIcon = value
        persist()
    }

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

    func setGlow(_ value: ProfileGlow) {
        style.glow = value == .none ? nil : value.rawValue
        persist()
    }

    func setCustomTitle(_ value: String) {
        let clean = String(value.prefix(18)).trimmingCharacters(in: .whitespacesAndNewlines)
        style.customTitle = clean.isEmpty ? nil : clean
        persist()
    }

    /// Applica uno stile arrivato da un backup (file o server).
    func apply(_ saved: ProfileStyle) {
        style = saved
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
    @State private var customTitle = ""
    @State private var section: StudioSection = .frame

    private enum StudioSection: String, CaseIterable, Identifiable {
        case frame, glow, backdrop, name, title

        var id: String { rawValue }

        var title: String {
            switch self {
            case .frame: return L10n.t("Cornice", "Frame")
            case .glow: return L10n.t("Alone", "Glow")
            case .backdrop: return L10n.t("Sfondo", "Backdrop")
            case .name: return L10n.t("Nome", "Name")
            case .title: return L10n.t("Titolo", "Title")
            }
        }

        var icon: String {
            switch self {
            case .frame: return "circle.dashed"
            case .glow: return "sparkles"
            case .backdrop: return "photo.fill"
            case .name: return "textformat"
            case .title: return "rosette"
            }
        }
    }

    private var isOwner: Bool { store.profile.isOwner }
    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
    private let iconColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

    private var unlockedFrames: Int { AvatarFrame.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedBackdrops: Int { ProfileBackdrop.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedNames: Int { NameStyle.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedTitles: Int { ProfileTitle.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }
    private var unlockedGlows: Int { ProfileGlow.allCases.filter { $0.unlock.isUnlocked(store: store, trading: trading) }.count }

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
                sectionPicker
                switch section {
                case .frame: frameSection
                case .glow: glowSection
                case .backdrop: backdropSection
                case .name: nameSection
                case .title: titleSection
                }
                achievementsLink
                Text(L10n.t(
                    "I cosmetici si sbloccano con i traguardi del profilo e restano salvati sul dispositivo.",
                    "Cosmetics unlock through profile achievements and stay saved on device."
                ))
                .font(.pro(10, .regular))
                .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .background(Palette.screenGradient.ignoresSafeArea())
        .onAppear { customTitle = styleStore.customTitle }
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
                    frame: styleStore.frame,
                    glow: styleStore.glow
                )
                VStack(alignment: .leading, spacing: 5) {
                    StyledName(
                        text: store.profile.username.isEmpty ? "ABT Vault" : store.profile.username,
                        style: styleStore.nameStyle,
                        size: 20
                    )
                    ProfileTitleBadge(title: styleStore.title, size: 9, customText: styleStore.customTitle, customIcon: styleStore.customIcon)
                    if !store.profile.email.isEmpty {
                        Text(store.profile.email)
                            .font(.pro(9.5, .regular))
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                Image(systemName: "paintbrush.pointed.fill")
                    .font(.pro(8.5, .bold))
                Text(styleStore.backdrop.title)
                Text("·")
                Text(styleStore.frame.title)
                Text("·")
                Text(styleStore.nameStyle.title)
                Spacer(minLength: 0)
            }
            .font(.pro(9, .semibold))
            .foregroundStyle(.white.opacity(0.75))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ProfileBackdropFill(
                backdrop: styleStore.backdrop,
                shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
                scrim: 0
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var sectionPicker: some View {
        HStack(spacing: 7) {
            ForEach(StudioSection.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { section = item }
                    Haptics.tap()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.icon)
                            .font(.pro(10, .semibold))
                        Text(item.title)
                            .font(.pro(11, .semibold))
                        if item == .glow {
                            Text(L10n.t("NUOVO", "NEW"))
                                .font(.pro(7.5, .heavy))
                                .tracking(0.5)
                                .foregroundStyle(Color(hex: 0x0E0E12))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Palette.positive, in: Capsule())
                        }
                    }
                    .foregroundStyle(section == item ? Color(hex: 0x1B1B1F) : Palette.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(section == item ? Palette.accent : Palette.card, in: Capsule())
                    .overlay(Capsule().stroke(section == item ? Palette.accent.opacity(0) : Palette.stroke, lineWidth: 1))
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .horizontalScrollCompat()
    }

    private var frameSection: some View {
        sectionHeader(L10n.t("Cornici", "Frames"), icon: "circle.dashed", count: "\(unlockedFrames)/\(AvatarFrame.allCases.count)") {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(AvatarFrame.allCases) { item in
                    tile(title: item.title, unlocked: item.unlock.isUnlocked(store: store, trading: trading), selected: styleStore.frame == item, unlock: item.unlock) {
                        CosmeticAvatar(image: store.avatar, initials: store.initials, size: 40, frame: item, animated: false)
                    } action: {
                        select(item)
                    }
                }
            }
        }
    }

    private var glowSection: some View {
        sectionHeader(L10n.t("Alone avatar", "Avatar glow"), icon: "sparkles", count: "\(unlockedGlows)/\(ProfileGlow.allCases.count)") {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(ProfileGlow.allCases) { item in
                    tile(title: item.title, unlocked: item.unlock.isUnlocked(store: store, trading: trading), selected: styleStore.glow == item, unlock: item.unlock) {
                        ZStack {
                            Circle()
                                .fill(Palette.card)
                                .frame(width: 36, height: 36)
                            Circle()
                                .strokeBorder(item == .none ? Palette.stroke : item.color, lineWidth: 3)
                                .frame(width: 40, height: 40)
                                .shadow(color: item == .none ? .clear : item.color.opacity(0.6), radius: 6)
                        }
                        .frame(height: 40)
                    } action: {
                        selectGlow(item)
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
                        StyledName(text: "ABT", style: item, size: 16, animated: false)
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
                                .font(.pro(18, .semibold))
                                .foregroundStyle(Palette.textTertiary)
                                .frame(height: 40)
                        } else {
                            ProfileTitleBadge(title: item, size: 7.5, customText: styleStore.customTitle, customIcon: styleStore.customIcon)
                                .frame(height: 40)
                        }
                    } action: {
                        select(item)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("Titolo personalizzato", "Custom title"))
                    .font(.pro(10, .semibold))
                    .foregroundStyle(Palette.textSecondary)
                TextField(
                    "",
                    text: $customTitle,
                    prompt: Text("ES. FONDATORE DI ABT").foregroundStyle(Palette.textTertiary)
                )
                .font(.pro(12, .semibold))
                .foregroundStyle(Palette.text)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .padding(10)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                )
                .onChange(of: customTitle) { _, value in
                    styleStore.setCustomTitle(value)
                }
                Text(L10n.t("Si applica quando selezioni il titolo PERSONALIZZATO.", "Applies when the CUSTOM title is selected."))
                    .font(.pro(8.5, .regular))
                    .foregroundStyle(Palette.textTertiary)

                Text(L10n.t("Icona del badge", "Badge icon"))
                    .font(.pro(10, .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.top, 4)
                LazyVGrid(columns: iconColumns, spacing: 8) {
                    ForEach(ProfileStyleStore.badgeIcons, id: \.self) { icon in
                        Button {
                            styleStore.setCustomIcon(icon)
                            Haptics.tap()
                        } label: {
                            Image(systemName: icon)
                                .font(.pro(14, .semibold))
                                .foregroundStyle(styleStore.customIcon == icon ? Palette.accentBright : Palette.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(Palette.card, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(
                                            styleStore.customIcon == icon ? Palette.accentBright : Palette.stroke.opacity(0.55),
                                            lineWidth: styleStore.customIcon == icon ? 1.6 : 1
                                        )
                                )
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }
                Text(L10n.t("L'icona si applica al badge PERSONALIZZATO.", "The icon applies to the CUSTOM badge."))
                    .font(.pro(8.5, .regular))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.top, 2)
        }
    }

    private var achievementsLink: some View {
        NavigationLink {
            LabAchievementsView()
                .environmentObject(store)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: "trophy.fill")
                    .font(.pro(13, .semibold))
                    .foregroundStyle(Color(hex: 0xFFD166))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("Traguardi", "Achievements"))
                        .font(.pro(12, .semibold))
                        .foregroundStyle(Palette.text)
                    Text(L10n.t("Ogni traguardo sblocca nuovi stili.", "Every achievement unlocks new styles."))
                        .font(.pro(9.5, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.pro(10, .bold))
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

    private func selectGlow(_ item: ProfileGlow) {
        guard item.unlock.isUnlocked(store: store, trading: trading) else {
            hint = L10n.t("Sblocca con: ", "Unlock with: ") + item.unlock.title
            Haptics.warning()
            return
        }
        styleStore.setGlow(item)
        hint = nil
        Haptics.tap()
    }

    private func sectionHeader<Content: View>(_ title: String, icon: String, count: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.pro(10, .bold))
                    .foregroundStyle(Palette.accentBright)
                Text(title.uppercased())
                    .font(.pro(9.5, .bold))
                    .tracking(1.1)
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(count)
                    .font(.pro(9, .semibold))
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
                                .font(.pro(12, .bold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                    }
                Text(title)
                    .font(.pro(8.5, .semibold))
                    .foregroundStyle(selected ? Palette.accentBright : Palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if !unlocked {
                    Text(unlock.title)
                        .font(.pro(7, .regular))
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
