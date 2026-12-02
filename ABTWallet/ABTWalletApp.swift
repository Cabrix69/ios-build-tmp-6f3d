import SwiftUI
import UIKit

@main
struct ABTWalletApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = AppStore.shared

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if let route = SmokeRoute.selected {
                    SmokeRouteView(route: route)
                } else {
                    RootView()
                }
                #else
                RootView()
                #endif
            }
            .environmentObject(store)
            .tint(Palette.accentBright)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var profileStyle = ProfileStyleStore.shared
    @ObservedObject private var deposit = TradeDepositPresenter.shared

    @State private var backgroundedAt: Date?
    @State private var shield = false
    @State private var screenCaptured = UIScreen.main.isCaptured

    var body: some View {
        ZStack {
            // L'app resta montata anche da bloccata: al ritorno dal multitasking
            // si ritrova la stessa pagina, la stessa scheda e lo stesso stack.
            Group {
                if !store.hasProfile {
                    OnboardingView()
                } else {
                    MainTabView()
                }
            }

            if store.hasProfile && !store.isUnlocked {
                LockView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.opacity)
                    .zIndex(1)
            }

            if shield || screenCaptured {
                PrivacyShieldView()
                    .transition(.opacity)
                    .zIndex(3)
            }
        }
        .preferredColorScheme(ThemeConfig.isLight ? .light : .dark)
        .sheet(isPresented: $deposit.isPresented) {
            TradeDepositSheet()
                .environmentObject(store)
        }
        .onAppear {
            SubscriptionStore.shared.syncOwner(store.profile)
            Task {
                await ServerStatusStore.shared.refresh()
                await store.refreshAnnouncements()
                await store.refreshGlobalRanking()
            }
        }
        .onChange(of: store.profile.email) { _, _ in
            SubscriptionStore.shared.syncOwner(store.profile)
        }
        .onChange(of: profileStyle.style) { _, _ in
            ServerAccountBackup.shared.scheduleSave(store: store)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                backgroundedAt = Date()
                shield = true
                ServerAccountBackup.shared.scheduleSave(store: store)
                if store.lockDelay == 0 {
                    store.lock()
                }
            case .active:
                shield = false
                ServerAccountBackup.shared.scheduleSave(store: store)
                if let date = backgroundedAt,
                   Date().timeIntervalSince(date) >= Double(store.lockDelay) {
                    store.lock()
                }
                backgroundedAt = nil
            default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIScreen.capturedDidChangeNotification)) { _ in
            screenCaptured = UIScreen.main.isCaptured
        }
    }
}

struct PrivacyShieldView: View {
    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            VStack(spacing: 12) {
                ABTLogoMark(size: 56)
                Text("ABT Vault")
                    .font(.pro(17, .semibold))
                    .foregroundStyle(Palette.text)
                Text("Contenuto protetto")
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
    }
}
