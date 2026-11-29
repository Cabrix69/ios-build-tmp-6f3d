import SwiftUI

// MARK: - Hub del laboratorio

struct LabHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subs = SubscriptionStore.shared
    @State private var showPlans = false

    private var proUnlocked: Bool { subs.canUse(.pro) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    ForEach(Array(LabCatalog.groups.enumerated()), id: \.element.id) { pair in
                        if pair.element.tier == .free || proUnlocked {
                            section(for: pair.element, number: pair.offset + 1)
                        }
                    }
                    if !proUnlocked {
                        PlanLockView(
                            required: .pro,
                            title: "Altre \(LabCatalog.proCount) funzioni con Pro",
                            message: "Il piano Free include \(LabCatalog.freeCount) funzioni in \(LabCatalog.freeGroups.count) gruppi. Con Pro o Max sblocchi tutte le \(LabCatalog.total) funzioni di ABT Lab."
                        ) {
                            showPlans = true
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 34)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle("ABT Lab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(width: 30, height: 30)
                            .abtGlass(Circle(), interactive: true)
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
        .tint(Palette.accentBright)
        .sheet(isPresented: $showPlans) {
            PlansView()
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Palette.accentGradient)
                        .frame(width: 48, height: 48)
                    Image(systemName: "flask.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("ABT Lab")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.text)
                    Text("Funzioni sperimentali, offline o sul tuo server")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                LabTag(text: "\(LabCatalog.total) FUNZIONI", color: Palette.accentBright)
                LabTag(text: "\(LabCatalog.freeCount) FREE", color: Palette.positive)
                LabTag(text: "\(LabCatalog.proCount) PRO", color: Color(hex: 0xFFB020))
            }
            LabNote(text: "Le funzioni classiche restano offline. Assistente AI e MCP parlano solo con i server che configuri tu.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    private func section(for group: LabCatalogGroup, number: Int) -> some View {
        let items = LabCatalog.functions(in: group.id)
        return LabGroup(title: "\(number) · \(group.title) · \(items.count)") {
            ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                LabLink(icon: pair.element.icon, title: pair.element.title, subtitle: pair.element.subtitle) {
                    LabFunctionHost(function: pair.element)
                }
                if pair.offset < items.count - 1 { LabDivider() }
            }
        }
    }
}
