#if DEBUG
import SwiftUI
import Foundation

/// Rotte usate dalla CI per aprire le schermate principali sul simulatore.
/// Sono compilate solo in Debug: la build Release non contiene questo codice.
enum SmokeRoute: String, CaseIterable {
    case onboarding
    case home
    case cardPreview = "card-preview"
    case applePayLab = "apple-pay-lab"
    case lab
    case ai
    case mcp
    case settings
    case profileCard = "profile-card"
    case server
    case trade
    case tradeChart = "trade-chart"
    case tradeTicket = "trade-ticket"
    case tradeDeposit = "trade-deposit"
    case tradeDepositRoot = "trade-deposit-root"
    case profileStudio = "profile-studio"
    case labFunction = "lab-function"
    case labMatrix = "lab-matrix"
    case labSelfTest = "lab-self-test"

    static var selected: SmokeRoute? {
        guard let value = SmokeHarness.argument("-abt-smoke-route") else { return nil }
        return SmokeRoute(rawValue: value)
    }
}

struct SmokeRouteView: View {
    let route: SmokeRoute

    var body: some View {
        content
            .onAppear { SmokeHarness.markReady(label) }
    }

    private var cardPreviewScreen: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    Text("Carta · 18 pt")
                        .font(.proMono(10, .bold))
                        .tracking(0.8)
                        .foregroundStyle(Palette.textTertiary)
                    AssetCardFace(card: Self.sampleCard, cornerRadius: 18)
                        .frame(width: 292, height: 184)
                        .shadow(color: .black.opacity(0.5), radius: 20, y: 12)

                    Text("Carta · 26 pt")
                        .font(.proMono(10, .bold))
                        .tracking(0.8)
                        .foregroundStyle(Palette.textTertiary)
                        .padding(.top, 8)
                    AssetCardFace(card: Self.sampleCard)
                        .frame(height: 226)
                        .padding(.horizontal, 18)
                }
                .padding(20)
            }
        }
    }

    private static let sampleCard = AssetCard(
        id: UUID(),
        symbol: "ONDO",
        name: "Ondo",
        amount: 2_800_000,
        fiatValue: 668646.39,
        priceUSD: 0.2388,
        username: "CabriX",
        address: "0x897a...aa8f64",
        chainLabel: "Asset pass",
        imageURL: "",
        number: "0000 0000 0000 2718",
        ownerTag: nil,
        ownerTagColor: 0xFF3B30,
        nickname: "",
        colorOverride: 0x5B6CB8,
        isFrozen: false,
        network: nil,
        design: nil
    )

    private var label: String {
        if route == .labFunction {
            guard let id = SmokeHarness.labFunctionID, LabCatalog.function(id) != nil else {
                return "lab-function-missing " + (SmokeHarness.labFunctionID ?? "missing")
            }
            return "lab-function " + id
        }
        if route == .labMatrix { return "lab-matrix " + SmokeHarness.matrixPhase }
        return route.rawValue
    }

    @ViewBuilder
    private var content: some View {
        switch route {
        case .onboarding:
            OnboardingView()
        case .home:
            MainTabView()
        case .cardPreview:
            cardPreviewScreen
        case .applePayLab:
            ApplePayLabView()
        case .lab:
            LabHubView()
        case .ai:
            NavigationStack { AIStudioView() }
        case .mcp:
            NavigationStack { MCPConnectorView() }
        case .settings:
            SettingsView()
        case .profileCard:
            SettingsView()
                .onAppear {
                    // Prova visiva: cornice, sfondo, nome e titolo devono
                    // vedersi nella card del profilo, non solo nello Studio.
                    ProfileStyleStore.shared.apply(ProfileStyle(
                        frame: AvatarFrame.spin.rawValue,
                        backdrop: ProfileBackdrop.auroraLive.rawValue,
                        nameStyle: NameStyle.shimmer.rawValue,
                        title: ProfileTitle.custom.rawValue,
                        customTitle: "ABT",
                        customIcon: "crown.fill"
                    ))
                }
        case .server:
            NavigationStack {
                ServerStatusView()
            }
            .environmentObject(AppStore.shared)
        case .trade:
            NavigationStack { TradingDeskView() }
                .background(Palette.screenGradient.ignoresSafeArea())
        case .tradeChart:
            NavigationStack {
                TradingChartView(instrument: TradeUniverse.instrument("AAPL") ?? TradeUniverse.all[0])
            }
        case .tradeTicket:
            NavigationStack {
                TradeInstrumentView(instrument: TradeUniverse.instrument("ES") ?? TradeUniverse.all[0])
            }
        case .tradeDeposit:
            NavigationStack {
                TradeDepositSheet()
            }
            .environmentObject(AppStore.shared)
        case .tradeDepositRoot:
            MainTabView()
                .onAppear {
                    // Verifica il percorso reale: pulsante → presenter → sheet
                    // agganciata a MainTabView, come in produzione.
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 600_000_000)
                        TradeDepositPresenter.shared.isPresented = true
                    }
                }
        case .profileStudio:
            NavigationStack {
                ProfileStudioView()
            }
            .environmentObject(AppStore.shared)
        case .labFunction:
            if let id = SmokeHarness.labFunctionID, let function = LabCatalog.function(id) {
                NavigationStack {
                    LabFunctionHost(function: function)
                }
                .environmentObject(AppStore.shared)
            } else {
                NavigationStack {
                    LabScreen(title: "Funzione mancante", subtitle: "ID non presente nel catalogo.") {
                        InlineBanner(kind: .error, message: SmokeHarness.labFunctionID ?? "Nessun ID passato.")
                    }
                }
            }
        case .labMatrix:
            LabMatrixView(phase: SmokeHarness.matrixPhase)
        case .labSelfTest:
            LabSelfTestView()
        }
    }
}

enum SmokeHarness {
    static func argument(_ name: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: name) else { return nil }
        let valueIndex = arguments.index(after: flag)
        guard valueIndex < arguments.endIndex else { return nil }
        return arguments[valueIndex]
    }

    static var labFunctionID: String? {
        argument("-abt-lab-id")
    }

    static var requiredVisits: [String] {
        guard let raw = argument("-abt-selftest-visits") else { return [] }
        return raw.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    static var matrixPhase: String {
        argument("-abt-matrix-phase") ?? "seed"
    }

    /// Scrive un marcatore leggibile dal container dell'app: la CI lo usa per
    /// distinguere una schermata realmente presentata da un crash silenzioso.
    static func markReady(_ label: String) {
        let line = "ABT_SMOKE_READY \(label)"
        print(line)
        UserDefaults.standard.set(true, forKey: "abt.smoke.\(label)")
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? line.write(to: documents.appendingPathComponent("smoke.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
