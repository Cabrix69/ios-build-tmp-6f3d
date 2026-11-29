import SwiftUI

struct AlertsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var preset: Coin?

    @State private var selected: Coin?
    @State private var targetText = ""
    @State private var above = true
    @State private var error: String?
    @State private var movePercentText = "5"

    private var targetUSD: Double {
        let value = Double(targetText.replacingOccurrences(of: ",", with: ".")) ?? 0
        return store.toUSD(value)
    }

    var body: some View {
        SheetShell(title: "Avvisi di prezzo", subtitle: "Controllo ogni secondo e in background") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    addCard
                    listSection
                    moveAlertCard
                    moveAlertList
                    Text("Gli avvisi vengono controllati ogni 60 secondi con l'app aperta e circa ogni 15 minuti in background, quando iOS concede il refresh.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .onAppear {
            if selected == nil {
                selected = preset ?? store.coins.first
            }
        }
    }

    private var addCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nuovo avviso")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)

            Menu {
                ForEach(store.coins.prefix(40)) { coin in
                    Button {
                        selected = coin
                    } label: {
                        Text("\(coin.symbolUpper) · \(coin.name)")
                    }
                }
            } label: {
                HStack {
                    CoinBadge(symbol: selected?.symbol ?? "?", imageURL: selected?.image ?? "", size: 28)
                    Text(selected?.symbolUpper ?? "Scegli coin")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            HStack(spacing: 8) {
                Text(Fmt.symbol(for: Fmt.code))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                TextField("", text: $targetText, prompt: Text("prezzo soglia").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.decimalPad)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.text)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            if let coin = selected, coin.currentPrice > 0 {
                HStack(spacing: 8) {
                    ForEach([-0.10, -0.05, 0.05, 0.10], id: \.self) { delta in
                        Button {
                            targetText = String(format: "%.2f", coin.currentPrice * store.displayRate * (1 + delta))
                            above = delta > 0
                            Haptics.tap()
                        } label: {
                            Text((delta > 0 ? "+" : "") + "\(Int(delta * 100))%")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Palette.cardAlt, in: Capsule())
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }
            }

            Picker("Direzione", selection: $above) {
                Text("Sopra").tag(true)
                Text("Sotto").tag(false)
            }
            .pickerStyle(.segmented)

            if let error = error {
                InlineBanner(kind: .error, message: error)
            }

            Button("Aggiungi avviso") {
                save()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(selected == nil || targetUSD <= 0)
            .opacity(selected != nil && targetUSD > 0 ? 1 : 0.45)
        }
        .padding(14)
        .abtCard()
    }

    private var listSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeader(title: "Attivi")
                Spacer()
                Button("Prova notifica") {
                    NotificationService.shared.requestPermission()
                    NotificationService.shared.notify(
                        title: "Notifica di prova",
                        body: "Gli avvisi di ABT Wallet funzionano su questo dispositivo."
                    )
                    Haptics.success()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
            }
            if store.priceAlerts.isEmpty {
                Text("Nessun avviso impostato.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(store.priceAlerts) { alert in
                    HStack(spacing: 10) {
                        Image(systemName: alert.above ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(alert.above ? Palette.positive : Palette.negative)
                            .frame(width: 30, height: 30)
                            .background(Palette.cardAlt, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(alert.symbol + (alert.above ? " sopra " : " sotto ") + Fmt.price(alert.targetUSD))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(alert.enabled ? "Attivo" : "Scattato")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { alert.enabled },
                            set: { _ in store.toggleAlert(alert.id) }
                        ))
                        .labelsHidden()
                        .tint(Palette.accent)
                        Button {
                            store.removeAlert(alert.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.negative)
                        }
                    }
                    .padding(10)
                    .abtCard(radius: 14)
                }
            }
        }
    }

    private var moveAlertCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Avviso di movimento")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)
            Text("Notifica quando un asset si muove di una percentuale in 24 ore.")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)

            Menu {
                ForEach(store.coins.prefix(40)) { coin in
                    Button {
                        selected = coin
                    } label: {
                        Text("\(coin.symbolUpper) · \(coin.name)")
                    }
                }
            } label: {
                HStack {
                    CoinBadge(symbol: selected?.symbol ?? "?", imageURL: selected?.image ?? "", size: 28)
                    Text(selected?.symbolUpper ?? "Scegli coin")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            HStack(spacing: 8) {
                TextField("", text: $movePercentText, prompt: Text("5").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.decimalPad)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text("% in 24h")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button("Aggiungi avviso di movimento") {
                saveMove()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(selected == nil || movePercent <= 0)
            .opacity(selected != nil && movePercent > 0 ? 1 : 0.45)
        }
        .padding(14)
        .abtCard()
    }

    private var movePercent: Double {
        return Double(movePercentText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var moveAlertList: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Movimenti attivi")
            if store.moveAlerts.isEmpty {
                Text("Nessun avviso di movimento.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
            } else {
                ForEach(store.moveAlerts) { alert in
                    HStack(spacing: 10) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 30, height: 30)
                            .background(Palette.cardAlt, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(alert.symbol + " · " + String(format: "%.1f%%", alert.percent) + " in 24h")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text(alert.enabled ? "Attivo" : "Scattato")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Button {
                            store.removeMoveAlert(alert.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.negative)
                        }
                    }
                    .padding(10)
                    .abtCard(radius: 14)
                }
            }
        }
    }

    private func saveMove() {
        guard let coin = selected, movePercent > 0 else { return }
        store.addMoveAlert(coin: coin, percent: movePercent)
        Haptics.success()
    }

    private func save() {
        guard let coin = selected else { return }
        guard targetUSD > 0 else {
            error = "Inserisci un prezzo soglia maggiore di zero."
            return
        }
        store.addAlert(coin: coin, targetUSD: targetUSD, above: above)
        error = nil
        targetText = ""
        Haptics.success()
    }
}
