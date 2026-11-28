import SwiftUI

// MARK: - Hub del laboratorio

struct LabHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subs = SubscriptionStore.shared
    @State private var showPlans = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    LabBatch1Section()
                    LabBatch2Section()
                    LabBatch3Section()
                    if subs.canUse(.pro) {
                        LabBatch4Section()
                        LabBatch5Section()
                        LabBatch6Section()
                        LabBatch7Section()
                        LabBatch8Section()
                        LabBatch9Section()
                        LabBatch10Section()
                    } else {
                        PlanLockView(
                            required: .pro,
                            title: "Altre 70 funzioni con Pro",
                            message: "Il piano Free include i primi 3 gruppi (30 funzioni). Con Pro o Max sblocchi tutte le 100 funzioni di ABT Lab."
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
                    Text("Funzioni sperimentali, tutte offline")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                LabTag(text: "100 FUNZIONI", color: Palette.accentBright)
                LabTag(text: "NESSUN SERVER", color: Palette.positive)
                LabTag(text: "OWNER+", color: Color(hex: 0xFFB020))
            }
            LabNote(text: "Ogni funzione salva i suoi dati solo su questo iPhone. Nessuna richiesta di rete, nessun account esterno.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }
}
