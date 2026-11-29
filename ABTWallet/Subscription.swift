import SwiftUI

// MARK: - Piani

enum ABTPlan: String, CaseIterable, Identifiable {
    case free
    case pro
    case max

    var id: String { rawValue }

    var rank: Int {
        switch self {
        case .free: return 0
        case .pro: return 1
        case .max: return 2
        }
    }

    var title: String {
        switch self {
        case .free: return "Free"
        case .pro: return "Pro"
        case .max: return "Max"
        }
    }

    var price: String {
        switch self {
        case .free: return "0 €"
        case .pro: return "2,99 € / mese"
        case .max: return "5,99 € / mese"
        }
    }

    var tagline: String {
        switch self {
        case .free: return "Il portafoglio essenziale"
        case .pro: return "Tutti gli strumenti da banca"
        case .max: return "Tutto, incluso l'ecosistema Apple"
        }
    }

    var features: [String] {
        switch self {
        case .free:
            return [
                "Portafoglio, carte e pagamenti",
                "\(LabCatalog.freeCount) funzioni ABT Lab",
                "Cache e spazio",
                "Dati solo su questo iPhone"
            ]
        case .pro:
            return [
                "Tutte le \(LabCatalog.total) funzioni ABT Lab",
                "ABT Pro: terminale, BIN, OCR ricevute",
                "Report PDF, analytics e strumenti identità",
                "Tutto il piano Free"
            ]
        case .max:
            return [
                "Tutto il piano Pro",
                "Ecosistema Apple: calendario, contatti, voce, mappe",
                "Stampa AirPrint, email, Messaggi e File",
                "Tutte le funzioni future incluse"
            ]
        }
    }

    var labSectionCount: Int {
        switch self {
        case .free: return LabCatalog.freeGroups.count
        case .pro, .max: return LabCatalog.groups.count
        }
    }

    var color: Color {
        switch self {
        case .free: return Palette.textSecondary
        case .pro: return Palette.accentBright
        case .max: return Color(hex: 0xFFB020)
        }
    }

    var icon: String {
        switch self {
        case .free: return "wallet.pass"
        case .pro: return "creditcard.and.123"
        case .max: return "crown.fill"
        }
    }
}

// MARK: - Stato abbonamento

@MainActor
final class SubscriptionStore: ObservableObject {
    static let shared = SubscriptionStore()

    @Published private(set) var plan: ABTPlan
    @Published private(set) var ownerUnlocked: Bool

    private let planKey = "abt.subscription.plan"
    private let ownerKey = "abt.subscription.owner"

    private init() {
        let saved = UserDefaults.standard.string(forKey: planKey) ?? ""
        let owned = UserDefaults.standard.bool(forKey: ownerKey)
        ownerUnlocked = owned
        plan = owned ? .max : (ABTPlan(rawValue: saved) ?? .free)
    }

    /// Piano effettivo: l'owner ha sempre Max.
    var effective: ABTPlan {
        return ownerUnlocked ? .max : plan
    }

    /// Sblocca Max in automatico quando il profilo usa l'email dell'owner.
    func syncOwner(_ profile: Profile) {
        if profile.isOwner {
            guard !ownerUnlocked || plan != .max else { return }
            ownerUnlocked = true
            plan = .max
            UserDefaults.standard.set(true, forKey: ownerKey)
            UserDefaults.standard.set(ABTPlan.max.rawValue, forKey: planKey)
        } else if ownerUnlocked {
            ownerUnlocked = false
            plan = .free
            UserDefaults.standard.set(false, forKey: ownerKey)
            UserDefaults.standard.set(ABTPlan.free.rawValue, forKey: planKey)
        }
    }

    /// Attivazione locale del piano (nessun addebito: l'IPA non firmata non può usare StoreKit).
    func activate(_ newPlan: ABTPlan) {
        guard !ownerUnlocked || newPlan == .max else { return }
        guard plan != newPlan else { return }
        plan = newPlan
        UserDefaults.standard.set(newPlan.rawValue, forKey: planKey)
    }

    func canUse(_ required: ABTPlan) -> Bool {
        return effective.rank >= required.rank
    }
}

// MARK: - Badge piano

struct PlanBadge: View {
    let plan: ABTPlan
    var compact = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: plan.icon)
                .font(.system(size: compact ? 8 : 9, weight: .bold))
            Text(plan.title.uppercased())
                .font(.proMono(compact ? 7.5 : 8.5, .bold))
                .tracking(0.7)
        }
        .foregroundStyle(plan == .max ? Color.black.opacity(0.82) : plan.color)
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, compact ? 3 : 4)
        .background(plan.color.opacity(plan == .max ? 0.95 : 0.14), in: Capsule())
        .overlay(Capsule().stroke(plan.color.opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Schermata piani

struct PlansView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subs = SubscriptionStore.shared
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    ForEach(ABTPlan.allCases) { plan in
                        planCard(plan)
                    }
                    disclaimer
                }
                .padding(16)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle("Abbonamento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .font(.pro(12, .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Il tuo piano")
                        .font(.proMono(8, .bold))
                        .tracking(0.8)
                        .foregroundStyle(Palette.textTertiary)
                    Text(subs.effective.title)
                        .font(.pro(24, .bold))
                        .foregroundStyle(Palette.text)
                }
                Spacer()
                PlanBadge(plan: subs.effective)
            }
            Text(subs.ownerUnlocked
                 ? "Account owner riconosciuto: Max attivo in automatico su questo iPhone."
                 : "Scegli il piano che ti serve. Free resta gratuito per sempre.")
                .font(.pro(10.5))
                .foregroundStyle(subs.ownerUnlocked ? Color(hex: 0xFFB020) : Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    private func planCard(_ plan: ABTPlan) -> some View {
        let active = subs.effective == plan
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(plan.color.opacity(0.16))
                        .frame(width: 38, height: 38)
                    Image(systemName: plan.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(plan.color)
                }
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(plan.title)
                            .font(.pro(17, .bold))
                            .foregroundStyle(Palette.text)
                        if active {
                            PlanBadge(plan: plan, compact: true)
                        }
                    }
                    Text(plan.tagline)
                        .font(.pro(9.5))
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer()
                Text(plan.price)
                    .font(.pro(12, .semibold))
                    .foregroundStyle(plan.color)
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(plan.features, id: \.self) { feature in
                    HStack(spacing: 7) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(plan.color)
                        Text(feature)
                            .font(.pro(10))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Button {
                subs.activate(plan)
                Haptics.success()
                message = plan == .free
                    ? "Piano Free attivo."
                    : "Piano \(plan.title) attivo su questo iPhone."
            } label: {
                Text(active ? "Piano attivo" : (plan == .free ? "Torna a Free" : "Attiva \(plan.title)"))
                    .font(.pro(11.5, .semibold))
                    .foregroundStyle(active ? Palette.textTertiary : (plan == .max ? Color.black.opacity(0.85) : .white))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        active ? Palette.cardAlt.opacity(0.7) : plan.color,
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
            .disabled(active || (subs.ownerUnlocked && plan != .max))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(active ? plan.color.opacity(0.55) : Palette.stroke, lineWidth: active ? 1.5 : 1)
        )
    }

    private var disclaimer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Come funziona")
                .font(.pro(11, .semibold))
                .foregroundStyle(Palette.text)
            Text("Questa build è distribuita fuori dall'App Store: l'attivazione è locale e non effettua addebiti reali. Con la versione pubblicata su App Store gli stessi piani verranno acquistati tramite StoreKit.")
                .font(.pro(9.5))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            if let message {
                Text(message)
                    .font(.pro(9.5, .semibold))
                    .foregroundStyle(Palette.positive)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }
}

// MARK: - Blocco funzione

struct PlanLockView: View {
    let required: ABTPlan
    let title: String
    let message: String
    var action: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(required.color)
                .frame(width: 58, height: 58)
                .background(required.color.opacity(0.14), in: Circle())
            Text(title)
                .font(.pro(17, .bold))
                .foregroundStyle(Palette.text)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.pro(10.5))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: action) {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                    Text("Scopri i piani")
                }
                .font(.pro(11.5, .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(required.color, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .abtCard()
    }
}
