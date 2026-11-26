import SwiftUI

@main
struct ABTWalletApp: App {
    @StateObject private var store = WalletStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Palette.accentBright)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if !store.hasWallet {
                OnboardingView()
            } else if !store.isUnlocked && !store.settings.pin.isEmpty {
                LockView()
            } else {
                MainTabView()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background && !store.settings.pin.isEmpty {
                store.isUnlocked = false
            }
        }
    }
}
