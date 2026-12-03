import SwiftUI

// MARK: - Hub del laboratorio

struct LabHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subs = SubscriptionStore.shared
    @State private var showPlans = false
    @State private var query = ""
    @State private var pinned: [String] = UserDefaults.standard.stringArray(forKey: "abt.lab.pins") ?? []
    @State private var recents: [String] = UserDefaults.standard.stringArray(forKey: "abt.lab.recents") ?? []

    private var proUnlocked: Bool { subs.canUse(.pro) }

    private var allowedGroups: [LabCatalogGroup] {
        LabCatalog.groups.filter { $0.tier == .free || proUnlocked }
    }

    private var allFunctions: [LabCatalogFunction] {
        allowedGroups.flatMap { LabCatalog.functions(in: $0.id) }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var matches: [LabCatalogFunction] {
        guard !trimmedQuery.isEmpty else { return [] }
        return allFunctions.filter { item in
            let group = LabCatalog.groups.first(where: { $0.id == item.groupID })?.title ?? ""
            return item.title.lowercased().contains(trimmedQuery)
                || item.subtitle.lowercased().contains(trimmedQuery)
                || group.lowercased().contains(trimmedQuery)
        }
    }

    private var pinnedFunctions: [LabCatalogFunction] {
        pinned.compactMap { id in allFunctions.first(where: { $0.id == id }) }
    }

    private var recentFunctions: [LabCatalogFunction] {
        recents.compactMap { id in allFunctions.first(where: { $0.id == id }) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero

                    SearchField(text: $query, placeholder: "Cerca tra \(LabCatalog.total) funzioni")
                        .padding(.top, 2)

                    if !trimmedQuery.isEmpty {
                        searchResults
                    } else {
                        if !pinnedFunctions.isEmpty {
                            LabGroup(title: "Fissate") {
                                ForEach(Array(pinnedFunctions.enumerated()), id: \.element.id) { pair in
                                    row(pair.element)
                                    if pair.offset < pinnedFunctions.count - 1 { LabDivider() }
                                }
                            }
                        }

                        if !recentFunctions.isEmpty {
                            LabGroup(title: "Recenti") {
                                ForEach(Array(recentFunctions.enumerated()), id: \.element.id) { pair in
                                    row(pair.element)
                                    if pair.offset < recentFunctions.count - 1 { LabDivider() }
                                }
                            }
                        }

                        ForEach(Array(LabCatalog.groups.enumerated()), id: \.element.id) { pair in
                            if pair.element.tier == .free || proUnlocked {
                                section(for: pair.element, number: pair.offset + 1)
                            }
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
                            .font(.pro(12, .bold))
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
                        .font(.pro(21, .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Strumenti extra, offline o sul tuo server")
                        .font(.pro(15, .bold))
                        .foregroundStyle(Palette.text)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                LabTag(text: "\(LabCatalog.total) FUNZIONI", color: Palette.accentBright)
                LabTag(text: "\(LabCatalog.freeCount) FREE", color: Palette.positive)
                LabTag(text: "\(LabCatalog.proCount) PRO", color: Color(hex: 0xFFB020))
            }
            LabNote(text: "Cerca, fissa le funzioni che usi di più e riprendi le ultime aperte. Le funzioni classiche restano offline.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    @ViewBuilder
    private var searchResults: some View {
        if matches.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.pro(26, .semibold))
                    .foregroundStyle(Palette.textTertiary)
                Text("Nessuna funzione per “\(query)”")
                    .font(.pro(13, .semibold))
                    .foregroundStyle(Palette.textSecondary)
                Text("Prova con “budget”, “carta”, “fisco” o il nome di uno strumento.")
                    .font(.pro(10, .regular))
                    .foregroundStyle(Palette.textTertiary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .abtCard()
        } else {
            ForEach(allowedGroups) { group in
                let items = matches.filter { $0.groupID == group.id }
                if !items.isEmpty {
                    LabGroup(title: "\(group.title) · \(items.count)") {
                        ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                            row(pair.element)
                            if pair.offset < items.count - 1 { LabDivider() }
                        }
                    }
                }
            }
        }
    }

    private func section(for group: LabCatalogGroup, number: Int) -> some View {
        let items = LabCatalog.functions(in: group.id)
        return LabGroup(title: "\(number) · \(group.title) · \(items.count)") {
            ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                row(pair.element)
                if pair.offset < items.count - 1 { LabDivider() }
            }
        }
    }

    private func row(_ item: LabCatalogFunction) -> some View {
        LabLink(icon: item.icon, title: item.title, subtitle: item.subtitle) {
            LabFunctionHost(function: item)
        }
        .simultaneousGesture(TapGesture().onEnded { remember(item) })
        .contextMenu {
            Button {
                togglePin(item)
            } label: {
                Label(
                    pinned.contains(item.id) ? "Rimuovi dai fissati" : "Fissa in alto",
                    systemImage: pinned.contains(item.id) ? "pin.slash" : "pin"
                )
            }
            Button {
                remember(item)
            } label: {
                Label("Segna come recente", systemImage: "clock.arrow.circlepath")
            }
        }
    }

    private func remember(_ item: LabCatalogFunction) {
        var list = recents.filter { $0 != item.id }
        list.insert(item.id, at: 0)
        recents = Array(list.prefix(6))
        UserDefaults.standard.set(recents, forKey: "abt.lab.recents")
    }

    private func togglePin(_ item: LabCatalogFunction) {
        if let index = pinned.firstIndex(of: item.id) {
            pinned.remove(at: index)
        } else {
            pinned.insert(item.id, at: 0)
        }
        pinned = Array(pinned.prefix(8))
        UserDefaults.standard.set(pinned, forKey: "abt.lab.pins")
        Haptics.tap()
    }
}
