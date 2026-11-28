import SwiftUI
import UIKit

@main
struct ABTWalletApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = AppStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Palette.accentBright)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var backgroundedAt: Date?
    @State private var shield = false
    @State private var showScreenshotNotice = false
    @State private var screenCaptured = UIScreen.main.isCaptured

    var body: some View {
        ZStack {
            Group {
                if !store.hasProfile {
                    OnboardingView()
                } else if !store.isUnlocked {
                    LockView()
                } else {
                    MainTabView()
                }
            }

            if shield || screenCaptured {
                PrivacyShieldView()
                    .transition(.opacity)
                    .zIndex(2)
            }
        }
        .preferredColorScheme(ThemeConfig.isLight ? .light : .dark)
        .onAppear {
            SubscriptionStore.shared.syncOwner(store.profile)
        }
        .onChange(of: store.profile.email) { _, _ in
            SubscriptionStore.shared.syncOwner(store.profile)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                backgroundedAt = Date()
                shield = true
                if store.lockDelay == 0 {
                    store.lock()
                }
            case .active:
                shield = false
                if let date = backgroundedAt,
                   Date().timeIntervalSince(date) >= Double(store.lockDelay) {
                    store.lock()
                }
                backgroundedAt = nil
            default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.userDidTakeScreenshotNotification)) { _ in
            if store.screenshotNotice {
                showScreenshotNotice = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIScreen.capturedDidChangeNotification)) { _ in
            screenCaptured = UIScreen.main.isCaptured
        }
        .alert("Screenshot rilevato", isPresented: $showScreenshotNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Lo screenshot può contenere saldi e dati sensibili: controlla cosa è visibile prima di condividerlo.")
        }
    }
}

struct PrivacyShieldView: View {
    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            VStack(spacing: 12) {
                ABTLogoMark(size: 56)
                Text("ABT Wallet")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text("Contenuto protetto")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
    }
}
