#if DEBUG
import SwiftUI
import Foundation

/// Rotte usate dalla CI per aprire le schermate principali sul simulatore.
/// Sono compilate solo in Debug: la build Release non contiene questo codice.
enum SmokeRoute: String, CaseIterable {
    case onboarding
    case home
    case lab
    case ai
    case mcp
    case settings

    static var selected: SmokeRoute? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-abt-smoke-route") else { return nil }
        let valueIndex = arguments.index(after: flag)
        guard valueIndex < arguments.endIndex else { return nil }
        return SmokeRoute(rawValue: arguments[valueIndex])
    }
}

struct SmokeRouteView: View {
    let route: SmokeRoute

    var body: some View {
        content
            .onAppear { SmokeHarness.markReady(route) }
    }

    @ViewBuilder
    private var content: some View {
        switch route {
        case .onboarding:
            OnboardingView()
        case .home:
            MainTabView()
        case .lab:
            LabHubView()
        case .ai:
            NavigationStack { AIStudioView() }
        case .mcp:
            NavigationStack { MCPConnectorView() }
        case .settings:
            SettingsView()
        }
    }
}

enum SmokeHarness {
    /// Scrive un marcatore leggibile dal container dell'app: la CI lo usa per
    /// distinguere una schermata realmente presentata da un crash silenzioso.
    static func markReady(_ route: SmokeRoute) {
        let line = "ABT_SMOKE_READY \(route.rawValue)"
        print(line)
        UserDefaults.standard.set(true, forKey: "abt.smoke.\(route.rawValue)")
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? line.write(to: documents.appendingPathComponent("smoke.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
