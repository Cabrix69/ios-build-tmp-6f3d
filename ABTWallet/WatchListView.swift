import SwiftUI
import UIKit

struct WatchListView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showAdd = false
    @State private var pendingDelete: WatchAddress?
    @State private var qrWatch: WatchAddress?

    var body: some View {
        SheetShell(title: "Indirizzi collegati", subtitle: "Sola lettura sui dati pubblici") {
            ScrollView {
                VStack(spacing: 10) {
                    if store.watchAddresses.isEmpty {
                        EmptyStateView(
                            icon: "link",
                            title: "Nessun indirizzo",
                            message: "Collega un indirizzo Bitcoin, Ethereum o Solana: l'app legge saldo e token direttamente dalla rete, senza chiavi private.",
                            actionTitle: "Aggiungi indirizzo",
                            action: { showAdd = true }
                        )
                    } else {
                        ForEach(store.watchAddresses) { watch in
                            addressRow(watch)
                        }

                        if store.isRefreshingWatch {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small).tint(Palette.accentBright)
                                Text("Aggiornamento…")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .padding(.vertical, 6)
                        }

                        if let error = store.watchError {
                            InlineBanner(kind: .error, message: error, actionTitle: "Riprova") {
                                Task { await store.refreshWatch() }
                            }
                        }

                        holdingsSection

                        Button("Aggiungi indirizzo") { showAdd = true }
                            .buttonStyle(ABTSecondaryButtonStyle())
                            .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showAdd) {
            AddWatchView().environmentObject(store)
        }
        .sheet(item: $qrWatch) { watch in
            AddressQRView(watch: watch).environmentObject(store)
        }
        .confirmationDialog(
            "Rimuovere questo indirizzo?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { value in if !value { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Rimuovi", role: .destructive) {
                if let watch = pendingDelete {
                    store.removeWatchAddress(watch.id)
                    Haptics.warning()
                }
                pendingDelete = nil
            }
            Button("Annulla", role: .cancel) { pendingDelete = nil }
        }
    }

    private func addressRow(_ watch: WatchAddress) -> some View {
        HStack(spacing: 12) {
            Image(systemName: chainIcon(watch.chain))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
                .frame(width: 38, height: 38)
                .background(Palette.accentDim, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(watch.label.isEmpty ? watch.chain.label : watch.label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(Fmt.shortAddress(watch.address, keep: 8))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Palette.textTertiary)
            }
            Spacer()
            Button {
                qrWatch = watch
                Haptics.tap()
            } label: {
                Image(systemName: "qrcode")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                UIPasteboard.general.string = watch.address
                Haptics.tap()
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                pendingDelete = watch
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.negative)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(12)
        .abtCard(radius: 16)
    }

    private var holdingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SALDI LETTI")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(Palette.textTertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10)

            if store.watchHoldings.isEmpty {
                Text("Nessun saldo trovato negli indirizzi collegati.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(store.watchRows()) { holding in
                    HStack(spacing: 12) {
                        CoinBadge(symbol: holding.symbol, imageURL: "", size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(holding.symbol)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(Fmt.amount(holding.amount) + " · " + holding.sourceChain.label)
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(holding.value.map { Fmt.fiat($0) } ?? "prezzo n/d")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            if let price = holding.price {
                                Text(Fmt.price(price))
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                    }
                    .padding(12)
                    .abtCard(radius: 16)
                }
            }
        }
    }

    private func chainIcon(_ chain: Chain) -> String {
        switch chain {
        case .bitcoin: return "bitcoinsign.circle.fill"
        case .ethereum: return "diamond.fill"
        case .polygon: return "hexagon.fill"
        case .arbitrum: return "arrow.triangle.branch"
        case .base: return "circle.hexagongrid.fill"
        case .optimism: return "circle.dotted"
        case .solana: return "sun.max.fill"
        }
    }
}

// MARK: - Add watch address

struct AddWatchView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var chain: Chain = .bitcoin
    @State private var address = ""
    @State private var label = ""
    @State private var error: String?
    @State private var isSaving = false

    var body: some View {
        SheetShell(title: "Nuovo indirizzo", subtitle: "Verrà letto in sola lettura") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Rete", selection: $chain) {
                        ForEach(Chain.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    .pickerStyle(.menu)

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Indirizzo pubblico")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("", text: $address, prompt: Text(chain.placeholder).foregroundStyle(Palette.textTertiary))
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(Palette.text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                        Text("Incolla l'indirizzo da un explorer. Su Ethereum puoi usare anche un nome ENS (es. vitalik.eth). Nessuna chiave privata viene richiesta.")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Etichetta (opzionale)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("", text: $label, prompt: Text("es. Wallet principale").foregroundStyle(Palette.textTertiary))
                            .font(.system(size: 14))
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }

                    if let error = error {
                        InlineBanner(kind: .error, message: error)
                    }

                    Button {
                        save()
                    } label: {
                        HStack(spacing: 8) {
                            if isSaving { ProgressView().controlSize(.small).tint(.white) }
                            Text(isSaving ? "Lettura saldo…" : "Collega indirizzo")
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(isSaving || address.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(isSaving || address.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)

                    Text("Il saldo è letto da Blockstream (Bitcoin), Blockscout (Ethereum), RPC pubblici per Polygon, Arbitrum, Base, Optimism e Solana.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .onChange(of: chain) { _, _ in
            error = nil
        }
    }

    private func save() {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        error = nil
        isSaving = true
        Task {
            var target = trimmed
            if chain == .ethereum && target.lowercased().hasSuffix(".eth") {
                if let resolved = await ChainService.shared.resolveENS(target) {
                    target = resolved
                } else {
                    isSaving = false
                    error = "Nome ENS non risolto. Controlla il nome o incolla l'indirizzo 0x."
                    Haptics.warning()
                    return
                }
            }
            guard isValid(target, for: chain) else {
                isSaving = false
                error = "Controlla l'indirizzo: non sembra valido per \(chain.label)."
                Haptics.warning()
                return
            }
            if store.watchAddresses.contains(where: { $0.chain == chain && $0.address.lowercased() == target.lowercased() }) {
                isSaving = false
                error = "Questo indirizzo è già collegato."
                Haptics.warning()
                return
            }
            await store.addAndRefreshWatch(chain: chain, address: target, label: label.trimmingCharacters(in: .whitespacesAndNewlines))
            isSaving = false
            if let message = store.watchError {
                error = message
            } else {
                Haptics.success()
                dismiss()
            }
        }
    }

    private func isValid(_ value: String, for chain: Chain) -> Bool {
        switch chain {
        case .bitcoin:
            let lower = value.lowercased()
            return (lower.hasPrefix("bc1") || lower.hasPrefix("1") || lower.hasPrefix("3")) && value.count >= 26
        case .ethereum, .polygon, .arbitrum, .base, .optimism:
            return value.lowercased().hasPrefix("0x") && value.count == 42
        case .solana:
            return value.count >= 32 && value.count <= 44
        }
    }
}
