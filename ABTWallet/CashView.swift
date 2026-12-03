import SwiftUI
import UIKit

enum CashMode {
    case add, remove
}

// MARK: - Cash form

struct CashForm: View {
    @EnvironmentObject private var store: AppStore

    var mode: CashMode = .add
    var onSaved: () -> Void = {}

    @State private var amountText = ""
    @State private var note = ""

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var availableDisplay: Double {
        return store.cashBalance * store.displayRate
    }

    private var name: String {
        return mode == .add ? L10n.t("Aggiungi") : L10n.t("Rimuovi")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.t("Importo") + " (\(Fmt.code.uppercased()))")
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(Fmt.symbol(for: Fmt.code))
                        .font(.pro(28, .bold))
                        .foregroundStyle(Palette.textSecondary)
                    TextField("0.00", text: $amountText)
                        .keyboardType(.decimalPad)
                        .font(.pro(34, .bold))
                        .foregroundStyle(Palette.text)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            }

            HStack(spacing: 8) {
                ForEach([50, 100, 250, 500], id: \.self) { value in
                    Button {
                        amountText = String(value)
                    } label: {
                        Text(Fmt.symbol(for: Fmt.code) + "\(value)")
                            .font(.pro(12, .semibold))
                            .foregroundStyle(Palette.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(Palette.cardAlt, in: Capsule())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.t("Nota (opzionale)", "Note (optional)"))
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                TextField("", text: $note, prompt: Text(L10n.t("es. contanti sul conto", "e.g. cash on account")).foregroundStyle(Palette.textTertiary))
                    .font(.pro(14, .regular))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            }

            if mode == .remove && amount > availableDisplay {
                InlineBanner(kind: .error, message: L10n.t("Non puoi rimuovere più di", "You can't remove more than") + " \(Fmt.fiat(store.cashBalance)).")
            }

            Button(mode == .add ? L10n.t("Aggiungi al saldo", "Add to balance") : L10n.t("Rimuovi dal saldo", "Remove from balance")) {
                let rate = store.displayRate > 0 ? store.displayRate : 1
                let delta = (mode == .add ? amount : -amount) / rate
                store.addCash(delta, note: note.trimmingCharacters(in: .whitespacesAndNewlines))
                Haptics.success()
                onSaved()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(amount <= 0 || (mode == .remove && amount > availableDisplay))
            .opacity(amount > 0 && !(mode == .remove && amount > availableDisplay) ? 1 : 0.45)

            Text(L10n.t("Saldo attuale", "Current balance") + ": " + Fmt.fiat(store.cashBalance))
                .font(.pro(11, .regular))
                .foregroundStyle(Palette.textTertiary)
                .frame(maxWidth: .infinity)
        }
    }
}

struct AddCashView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var mode: CashMode = .add

    @State private var addingCard = false

    var body: some View {
        SheetShell(
            title: mode == .add ? L10n.t("Aggiungi contanti", "Add cash") : L10n.t("Rimuovi contanti", "Remove cash"),
            subtitle: needsCard || addingCard ? L10n.t("Carta di credito o debito", "Credit or debit card") : L10n.t("Saldo dichiarato da te", "Balance you declare")
        ) {
            ScrollView {
                if needsCard || addingCard {
                    CardConnectForm(onConnected: { addingCard = false }, onClose: { dismiss() })
                        .environmentObject(store)
                } else {
                    if mode == .add {
                        selectedCardRow
                    }
                    CashForm(mode: mode) {
                        dismiss()
                    }
                    .environmentObject(store)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private var selectedCardRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "creditcard.fill")
                .font(.pro(16, .semibold))
                .foregroundStyle(Palette.accentBright)
                .frame(width: 36, height: 36)
                .background(Palette.accentDim, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("Carta selezionata", "Selected card"))
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.text)
                Text(store.savedCardMasked)
                    .font(.proMono(11, .medium))
                    .foregroundStyle(Palette.textTertiary)
            }
            Spacer()
            Button {
                addingCard = true
                Haptics.tap()
            } label: {
                Text(L10n.t("Cambia o aggiungi", "Change or add"))
                    .font(.pro(11, .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(14)
        .abtCard(radius: 14)
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }

    private var needsCard: Bool {
        return mode == .add && !store.hasSavedCard
    }
}

// MARK: - Cash tab

struct CashTab: View {
    @EnvironmentObject private var store: AppStore

    @State private var showAdd = false
    @State private var showRemove = false
    @State private var showWatch = false
    @State private var query = ""

    private var visibleEntries: [CashEntry] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return store.cashEntries }
        return store.cashEntries.filter { $0.note.lowercased().contains(needle) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                actions
                historySection
                watchSection
            }
            .padding(.bottom, 26)
        }
        .refreshable {
            await store.refreshWatch()
        }
        .sheet(isPresented: $showAdd) {
            AddCashView(mode: .add).environmentObject(store)
        }
        .sheet(isPresented: $showRemove) {
            AddCashView(mode: .remove).environmentObject(store)
        }
        .sheet(isPresented: $showWatch) {
            WatchListView().environmentObject(store)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.t("Disponibilità"))
                .font(.pro(12, .medium))
                .foregroundStyle(Palette.textTertiary)
            Text(store.hideBalances ? "••••••" : Fmt.fiat(store.cashTotal))
                .font(.pro(40, .bold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            HStack(spacing: 6) {
                Text(L10n.t("Contanti") + " " + (store.hideBalances ? "••••" : Fmt.fiat(store.cashBalance)))
                Text("·")
                Text(L10n.t("Indirizzi") + " " + (store.watchValue.map { store.hideBalances ? "••••" : Fmt.fiat($0) } ?? "—"))
            }
            .font(.pro(11, .regular))
            .foregroundStyle(Palette.textTertiary)
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                showAdd = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                    Text(L10n.t("Aggiungi contanti"))
                }
            }
            .buttonStyle(ABTPrimaryButtonStyle())

            Button {
                showRemove = true
            } label: {
                Text(L10n.t("Rimuovi"))
            }
            .buttonStyle(ABTSecondaryButtonStyle())
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Movimenti")
                .padding(.horizontal, 18)
                .padding(.top, 24)
                .padding(.bottom, 6)

            if store.cashEntries.count > 2 {
                SearchField(text: $query, placeholder: L10n.t("Cerca nei movimenti", "Search movements"))
                    .padding(.horizontal, 18)
                    .padding(.bottom, 4)
            }

            if store.cashEntries.isEmpty {
                Text(L10n.t("Nessun movimento di liquidità registrato.", "No cash movement recorded."))
                    .font(.pro(12, .regular))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            } else if visibleEntries.isEmpty {
                Text("Nessun movimento per “\(query)”.")
                    .font(.pro(12, .regular))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            } else {
                ForEach(visibleEntries) { entry in
                    HStack(spacing: 12) {
                        Image(systemName: entry.amount >= 0 ? "arrow.down.left" : "arrow.up.right")
                            .font(.pro(12, .bold))
                            .foregroundStyle(Palette.text)
                            .frame(width: 34, height: 34)
                            .background(Palette.cardAlt, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.note.isEmpty ? (entry.amount >= 0 ? "Contanti aggiunti" : "Contanti rimossi") : entry.note)
                                .font(.pro(13, .medium))
                                .foregroundStyle(Palette.text)
                                .lineLimit(1)
                            Text(Fmt.dateGroup(entry.date) + " · " + Fmt.time(entry.date))
                                .font(.pro(10, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Text((entry.amount >= 0 ? "+" : "-") + Fmt.fiat(abs(entry.amount)))
                            .font(.pro(13, .semibold))
                            .foregroundStyle(entry.amount >= 0 ? Palette.positive : Palette.text)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                    .contextMenu {
                        Button(role: .destructive) {
                            store.removeCashEntry(entry.id)
                        } label: {
                            Label("Elimina movimento", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var watchSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Indirizzi collegati", action: { showWatch = true })
                .padding(.horizontal, 18)
                .padding(.top, 26)

            if store.watchAddresses.isEmpty {
                Button {
                    showWatch = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "link.badge.plus")
                            .font(.pro(16, .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 38, height: 38)
                            .background(Palette.accentDim, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Collega un indirizzo")
                                .font(.pro(14, .semibold))
                                .foregroundStyle(Palette.text)
                            Text("Bitcoin, Ethereum o Solana in sola lettura")
                                .font(.pro(11, .regular))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.pro(11, .bold))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .padding(14)
                    .abtCard(radius: 18)
                }
                .buttonStyle(ABTPressableStyle())
                .padding(.horizontal, 18)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.watchAddresses) { watch in
                        HStack(spacing: 12) {
                            Image(systemName: icon(for: watch.chain))
                                .font(.pro(16, .semibold))
                                .foregroundStyle(Palette.accentBright)
                                .frame(width: 36, height: 36)
                                .background(Palette.accentDim, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(watch.label.isEmpty ? watch.chain.label : watch.label)
                                    .font(.pro(13, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(Fmt.shortAddress(watch.address, keep: 6))
                                    .font(.proMono(10, .regular))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            if let value = watchValue(for: watch) {
                                Text(store.hideBalances ? "••••" : Fmt.fiat(value))
                                    .font(.pro(13, .semibold))
                                    .foregroundStyle(Palette.text)
                            } else {
                                Text("—")
                                    .font(.pro(13, .regular))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .padding(12)
                        .abtCard(radius: 16)
                    }
                }
                .padding(.horizontal, 18)
            }

            if store.isRefreshingWatch {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(Palette.accentBright)
                    Text("Lettura degli indirizzi…")
                        .font(.pro(11, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
            } else if let error = store.watchError {
                Text(error)
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.horizontal, 20)
            }
        }
    }

    private func watchValue(for watch: WatchAddress) -> Double? {
        var total = 0.0
        var known = false
        for holding in store.watchHoldings where holding.sourceChain == watch.chain {
            if let value = holding.value {
                total += value
                known = true
            }
        }
        return known ? total : nil
    }

    private func icon(for chain: Chain) -> String {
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
