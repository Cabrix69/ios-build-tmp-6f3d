import SwiftUI

// MARK: - PIN pagamenti

struct PaymentPinPrompt: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var onSuccess: () -> Void

    @State private var pin = ""
    @State private var error: String?

    var body: some View {
        SheetShell(title: "PIN pagamenti", subtitle: "Autorizzazione separata dal codice dell'app") {
            VStack(alignment: .leading, spacing: 14) {
                SecureField("", text: $pin, prompt: Text("PIN a 4-6 cifre").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.numberPad)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.text)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))

                if let error {
                    InlineBanner(kind: .error, message: error)
                }

                Button("Autorizza pagamento") {
                    guard store.verifyPaymentPIN(pin) else {
                        error = "PIN errato: il pagamento non è stato autorizzato."
                        pin = ""
                        Haptics.warning()
                        return
                    }
                    Haptics.success()
                    dismiss()
                    onSuccess()
                }
                .buttonStyle(ABTPrimaryButtonStyle())
                .disabled(pin.count < 4)

                Text("Il PIN è salvato nel Portachiavi come hash con salt e vale solo per i pagamenti.")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
        }
    }
}

struct PaymentPinSettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var current = ""
    @State private var pin = ""
    @State private var confirm = ""
    @State private var message: String?
    @State private var error: String?

    private var active: Bool { store.hasPaymentPIN }

    var body: some View {
        SheetShell(title: "PIN pagamenti", subtitle: active ? "PIN attivo" : "Nessun PIN impostato") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InlineBanner(
                        kind: .info,
                        message: active
                            ? "Ogni pagamento contactless chiede questo PIN oltre a \(Biometrics.label)."
                            : "Imposta un PIN di 4-6 cifre per separare i pagamenti dallo sblocco dell'app."
                    )

                    if active {
                        field("PIN attuale", $current, secure: true)
                    }
                    field("Nuovo PIN", $pin, secure: true)
                    field("Conferma PIN", $confirm, secure: true)

                    if let error {
                        InlineBanner(kind: .error, message: error)
                    }
                    if let message {
                        InlineBanner(kind: .success, message: message)
                    }

                    Button(active ? "Aggiorna PIN" : "Attiva PIN") {
                        save()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(pin.count < 4)

                    if active {
                        Button("Rimuovi PIN") {
                            guard store.verifyPaymentPIN(current) else {
                                error = "PIN attuale errato."
                                return
                            }
                            store.removePaymentPIN()
                            current = ""
                            pin = ""
                            confirm = ""
                            error = nil
                            message = "PIN rimosso: i pagamenti chiedono solo \(Biometrics.label)."
                            Haptics.tap()
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.negative)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }

    private func field(_ title: String, _ text: Binding<String>, secure: Bool) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            SecureField("", text: text, prompt: Text("••••").foregroundStyle(Palette.textTertiary))
                .keyboardType(.numberPad)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
        }
    }

    private func save() {
        error = nil
        message = nil
        guard pin.count >= 4, pin.count <= 6, pin.allSatisfy({ $0.isNumber }) else {
            error = "Il PIN deve avere da 4 a 6 cifre."
            return
        }
        guard pin == confirm else {
            error = "I PIN non coincidono."
            return
        }
        if active, !store.verifyPaymentPIN(current) {
            error = "PIN attuale errato."
            return
        }
        store.setPaymentPIN(pin)
        current = ""
        pin = ""
        confirm = ""
        message = "PIN salvato."
        Haptics.success()
    }
}

// MARK: - Pagamenti ricorrenti

struct RecurringPaymentsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var merchant = ""
    @State private var amountText = ""
    @State private var dayText = "1"
    @State private var category: PaymentCategory = .bills
    @State private var error: String?

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var day: Int {
        return min(max(Int(dayText) ?? 1, 1), 28)
    }

    var body: some View {
        SheetShell(title: "Pagamenti ricorrenti", subtitle: "Promemoria mensili con addebito manuale") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Nuovo pagamento")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)

                        TextField("", text: $merchant, prompt: Text("Esercente o descrizione").foregroundStyle(Palette.textTertiary))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        HStack(spacing: 8) {
                            Text(Fmt.symbol(for: Fmt.code))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                            TextField("", text: $amountText, prompt: Text("importo").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.text)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        HStack {
                            Text("Giorno del mese")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            TextField("", text: $dayText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .frame(width: 50)
                        }

                        Picker("Categoria", selection: $category) {
                            ForEach(PaymentCategory.allCases) { item in
                                Text(item.label).tag(item)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Palette.accentBright)

                        if let error {
                            InlineBanner(kind: .error, message: error)
                        }

                        Button("Programma pagamento") {
                            guard !merchant.trimmingCharacters(in: .whitespaces).isEmpty, amount > 0 else {
                                error = "Inserisci esercente e importo."
                                return
                            }
                            store.addRecurringPayment(
                                RecurringPayment(
                                    merchant: merchant.trimmingCharacters(in: .whitespaces),
                                    amount: amount,
                                    currency: Fmt.code.uppercased(),
                                    last4: store.activeCardLast4,
                                    dayOfMonth: day,
                                    category: category.rawValue
                                )
                            )
                            merchant = ""
                            amountText = ""
                            error = nil
                            Haptics.success()
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                    }
                    .padding(14)
                    .abtCard()

                    if store.recurringPayments.isEmpty {
                        EmptyStateView(
                            icon: "calendar.badge.clock",
                            title: "Nessun pagamento programmato",
                            message: "Bollette e abbonamenti possono essere registrati qui e addebitati con un tap."
                        )
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(store.recurringPayments.enumerated()), id: \.element.id) { index, item in
                                HStack(spacing: 12) {
                                    Image(systemName: PaymentCategory.icon(for: item.category))
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Palette.accentBright)
                                        .frame(width: 34, height: 34)
                                        .background(Palette.cardAlt, in: Circle())
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.merchant)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Text("Giorno \(item.dayOfMonth) · prossimo " + Fmt.dateGroup(item.nextRun))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                    Spacer(minLength: 4)
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text(Fmt.currency(item.amount, code: item.currency, decimals: 2))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Button("Addebita") {
                                            store.runRecurringPayment(item.id)
                                            Haptics.success()
                                        }
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(item.enabled ? Palette.accentBright : Palette.textTertiary)
                                        .disabled(!item.enabled)
                                    }
                                }
                                .padding(.vertical, 10)
                                .contextMenu {
                                    Button {
                                        store.toggleRecurringPayment(item.id)
                                    } label: {
                                        Label(item.enabled ? "Sospendi" : "Riattiva", systemImage: "pause.circle")
                                    }
                                    Button(role: .destructive) {
                                        store.removeRecurringPayment(item.id)
                                    } label: {
                                        Label("Elimina", systemImage: "trash")
                                    }
                                }
                                if index < store.recurringPayments.count - 1 {
                                    Rectangle().fill(Palette.stroke).frame(height: 1)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .abtCard()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Cancellazione selettiva dei dati

struct DataManagementView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var pending: PendingAction?

    private struct PendingAction: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let action: () -> Void
    }

    var body: some View {
        SheetShell(title: "Gestisci dati", subtitle: "Elimina solo ciò che scegli") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InlineBanner(kind: .info, message: "Ogni voce cancella soltanto il gruppo indicato. Il profilo e le posizioni restano intatti.")

                    SettingsCard(title: "Pagamenti e conversioni") {
                        deleteRow("Storico pagamenti", "\(store.payments.count) voci", icon: "wave.3.right") {
                            store.clearPayments()
                        }
                        divider
                        deleteRow("Conversioni", "\(store.conversions.count) voci", icon: "arrow.left.arrow.right") {
                            store.conversions = []
                            store.persist()
                        }
                        divider
                        deleteRow("Pagamenti ricorrenti", "\(store.recurringPayments.count) voci", icon: "calendar.badge.clock") {
                            store.recurringPayments = []
                            store.persist()
                        }
                        divider
                        deleteRow("Salvadanaio arrotondamenti", Fmt.fiat(store.roundUpJarUSD), icon: "banknote") {
                            store.roundUpJarUSD = 0
                            store.persist()
                        }
                    }

                    SettingsCard(title: "Portafoglio") {
                        deleteRow("Liquidità", "\(store.cashEntries.count) movimenti", icon: "banknote.fill") {
                            store.cashEntries = []
                            store.persist()
                        }
                        divider
                        deleteRow("Posizioni chiuse", "\(store.archivedPositions.count) voci", icon: "archivebox") {
                            store.archivedPositions = []
                            store.persist()
                        }
                        divider
                        deleteRow("Staking", "\(store.stakingPositions.count) posizioni", icon: "leaf.fill") {
                            store.stakingPositions = []
                            store.persist()
                        }
                        divider
                        deleteRow("Tag delle posizioni", "\(store.positionTags.count) asset", icon: "tag.fill") {
                            store.positionTags = [:]
                            store.persist()
                        }
                    }

                    SettingsCard(title: "Mercati e social") {
                        deleteRow("Avvisi di prezzo", "\(store.priceAlerts.count) attivi", icon: "bell") {
                            store.priceAlerts = []
                            store.persist()
                        }
                        divider
                        deleteRow("Avvisi avanzati", "\(store.advancedAlerts.count) attivi", icon: "bell.badge") {
                            store.advancedAlerts = []
                            store.persist()
                        }
                        divider
                        deleteRow("News salvate", "\(store.savedNewsIDs.count) articoli", icon: "bookmark") {
                            store.savedNewsIDs = []
                            store.persist()
                        }
                        divider
                        deleteRow("Utenti seguiti e note", "\(store.followedEmails.count) profili", icon: "person.2") {
                            store.followedEmails = []
                            store.profileNotes = [:]
                            store.persist()
                        }
                    }

                    SettingsCard(title: "Impostazioni delle carte") {
                        deleteRow("Soprannomi e colori", "\(store.cardNicknames.count + store.cardColors.count) modifiche", icon: "creditcard") {
                            store.cardNicknames = [:]
                            store.cardColors = [:]
                            store.cardOrder = []
                            store.persist()
                        }
                        divider
                        deleteRow("Limiti e blocchi", "\(store.cardLimits.count + store.frozenCardIDs.count) regole", icon: "lock.fill") {
                            store.cardLimits = [:]
                            store.frozenCardIDs = []
                            store.persist()
                        }
                    }

                    Button("Chiudi") { dismiss() }
                        .buttonStyle(ABTSecondaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .alert(
            pending?.title ?? "",
            isPresented: Binding(
                get: { pending != nil },
                set: { value in if !value { pending = nil } }
            )
        ) {
            Button("Elimina", role: .destructive) {
                pending?.action()
                Haptics.warning()
                pending = nil
            }
            Button("Annulla", role: .cancel) { pending = nil }
        } message: {
            Text(pending?.message ?? "")
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private func deleteRow(_ title: String, _ detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button {
            pending = PendingAction(
                title: "Eliminare \(title.lowercased())?",
                message: "L'operazione riguarda solo questo dato e non è reversibile.",
                action: action
            )
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(Palette.negative)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.text)
                    Text(detail)
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.vertical, 11)
        }
        .buttonStyle(ABTPressableStyle())
    }
}
