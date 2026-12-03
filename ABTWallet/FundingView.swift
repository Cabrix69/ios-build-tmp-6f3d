import SwiftUI
import UIKit

struct FundingView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private enum Step {
        case methods, card, cash, bank
    }

    @State private var step: Step = .methods
    @State private var bankIBAN = ""
    @State private var bankAmount = ""
    @State private var bankError: String?

    private var title: String {
        switch step {
        case .methods: return "Aggiungi fondi"
        case .card: return "Carta di credito"
        case .cash: return "Aggiungi soldi"
        case .bank: return "Bonifico bancario"
        }
    }

    private var subtitle: String {
        switch step {
        case .methods: return "Scegli come vuoi procedere"
        case .card: return "Dati della carta"
        case .cash: return "Liquidità che vuoi tenere sotto controllo"
        case .bank: return "IBAN e importo accreditato"
        }
    }

    var body: some View {
        SheetShell(title: title, subtitle: subtitle) {
            ScrollView {
                switch step {
                case .methods:
                    methodsStep
                case .card:
                    if store.hasSavedCard {
                        savedCardStep
                    } else {
                        CardConnectForm(
                            onConnected: {
                                withAnimation(.easeInOut(duration: 0.2)) { step = .cash }
                            },
                            onClose: { dismiss() }
                        )
                        .environmentObject(store)
                    }
                case .cash:
                    cashStep
                case .bank:
                    bankStep
                }
            }
        }
    }

    private var savedCardStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "wave.3.right")
                        .font(.pro(15, .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Text("ABT")
                        .font(.pro(14, .heavy))
                        .foregroundStyle(.white)
                }
                Text(store.savedCardMasked)
                    .font(.proMono(18, .semibold))
                    .foregroundStyle(.white)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("INTESTATARIO")
                            .font(.pro(8, .bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(store.activeCardHolder.isEmpty ? "—" : store.activeCardHolder)
                            .font(.pro(11, .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("SCADENZA")
                            .font(.pro(8, .bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(store.activeCardExpiry.isEmpty ? "—" : store.activeCardExpiry)
                            .font(.proMono(11, .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(16)
            .frame(height: 176)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [Color(hex: 0x1B5CFF), Color(hex: 0x0B2E7A)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )

            Button("Continua") {
                withAnimation(.easeInOut(duration: 0.2)) { step = .cash }
            }
            .buttonStyle(ABTPrimaryButtonStyle())

            Button("Usa un'altra carta") {
                store.removeSavedCard()
                Haptics.tap()
            }
            .font(.pro(12, .medium))
            .foregroundStyle(Palette.textTertiary)
            .frame(maxWidth: .infinity)
        }
    }

    private var methodsStep: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { step = .card }
            } label: {
                methodRow(
                    icon: "creditcard.fill",
                    title: "Carta di credito o debito",
                    subtitle: store.hasSavedCard ? "Carta •••• \(store.activeCardLast4) collegata" : "Numero, intestatario e scadenza"
                )
            }
            .buttonStyle(ABTPressableStyle())

            Button {
                withAnimation(.easeInOut(duration: 0.2)) { step = .bank }
            } label: {
                methodRow(
                    icon: "building.columns.fill",
                    title: "Bonifico bancario",
                    subtitle: "Registra un bonifico ricevuto sul conto"
                )
            }
            .buttonStyle(ABTPressableStyle())

            Text("Dopo la conferma della carta si apre il pannello per aggiungere la liquidità.")
                .font(.pro(11, .regular))
                .foregroundStyle(Palette.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
                .padding(.horizontal, 6)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
    }

    private var bankStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            InlineBanner(
                kind: .info,
                message: "Inserisci l'IBAN e l'importo del bonifico ricevuto. La liquidità viene registrata nella valuta dell'app."
            )

            VStack(alignment: .leading, spacing: 7) {
                Text("IBAN")
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                TextField("", text: $bankIBAN, prompt: Text("IT60 X054 2811 1010 0000 0123 456").foregroundStyle(Palette.textTertiary))
                    .font(.proMono(14, .medium))
                    .foregroundStyle(Palette.text)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("Importo accreditato")
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                TextField("", text: $bankAmount, prompt: Text("0,00").foregroundStyle(Palette.textTertiary))
                    .keyboardType(.decimalPad)
                    .font(.proMono(18, .semibold))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
            }

            if let bankError {
                InlineBanner(kind: .error, message: bankError)
            }

            Button("Registra bonifico") {
                registerBankTransfer()
            }
            .buttonStyle(ABTPrimaryButtonStyle())

            Button("Annulla") {
                withAnimation(.easeInOut(duration: 0.2)) { step = .methods }
            }
            .font(.pro(13, .regular))
            .foregroundStyle(Palette.textTertiary)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
    }

    private func registerBankTransfer() {
        let iban = bankIBAN.filter { !$0.isWhitespace }.uppercased()
        guard iban.count >= 15, iban.count <= 34 else {
            bankError = "IBAN non valido."
            Haptics.warning()
            return
        }
        let amount = Double(bankAmount.replacingOccurrences(of: ",", with: ".")) ?? 0
        guard amount > 0 else {
            bankError = "Inserisci un importo maggiore di zero."
            Haptics.warning()
            return
        }
        bankError = nil
        store.addCash(store.toUSD(amount), note: "Bonifico · " + String(iban.suffix(4)))
        Haptics.success()
        dismiss()
    }

    private var cashStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            InlineBanner(
                kind: .success,
                message: "Carta collegata. Ora aggiungi la liquidità che vuoi tenere sotto controllo."
            )
            CashForm(mode: .add) {
                dismiss()
            }
            .environmentObject(store)

            Button("Salta per ora") {
                dismiss()
            }
            .font(.pro(13, .regular))
            .foregroundStyle(Palette.textTertiary)
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
    }

    private func methodRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.pro(17, .semibold))
                .foregroundStyle(Palette.accentBright)
                .frame(width: 40, height: 40)
                .background(Palette.accentDim, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.pro(14, .semibold))
                    .foregroundStyle(Palette.text)
                Text(subtitle)
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textTertiary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.pro(11, .bold))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(14)
        .abtCard(radius: 18)
    }
}

// MARK: - Card form

struct CardConnectForm: View {
    @EnvironmentObject private var store: AppStore

    var onConnected: () -> Void
    var onClose: () -> Void = {}

    @State private var number = ""
    @State private var holder = ""
    @State private var expiry = ""
    @State private var remember = true
    @State private var showConnected = false

    private var digits: String {
        return number.filter { $0.isNumber }
    }

    private var maskedNumber: String {
        if digits.isEmpty { return "•••• •••• •••• ••••" }
        var groups: [String] = []
        var remaining = digits
        while !remaining.isEmpty && groups.count < 4 {
            groups.append(String(remaining.prefix(4)))
            remaining = String(remaining.dropFirst(4))
        }
        while groups.count < 4 { groups.append("••••") }
        return groups.joined(separator: " ")
    }

    private var validNumber: Bool {
        guard (12...19).contains(digits.count) else { return false }
        var sum = 0
        for (index, char) in digits.reversed().enumerated() {
            guard let value = char.wholeNumberValue else { return false }
            if index % 2 == 1 {
                let doubled = value * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += value
            }
        }
        return sum % 10 == 0
    }

    private var validExpiry: Bool {
        let parts = expiry.split(separator: "/")
        guard parts.count == 2,
              let month = Int(parts[0]), (1...12).contains(month),
              let year = Int(parts[1]) else { return false }
        let components = Calendar.current.dateComponents([.year, .month], from: Date())
        guard let currentYear = components.year, let currentMonth = components.month else { return false }
        return (2000 + year) * 12 + month >= currentYear * 12 + currentMonth
    }

    private var canSubmit: Bool {
        return validNumber && validExpiry && !holder.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            previewCard

            field(title: L10n.t("Numero carta", "Card number"), placeholder: "0000 0000 0000 0000", text: $number) {
                number = formatNumber(number)
            }
            .keyboardType(.numberPad)

            field(title: L10n.t("Scadenza", "Expiry"), placeholder: "MM/AA", text: $expiry) {
                expiry = formatExpiry(expiry)
            }
            .keyboardType(.numberPad)

            field(title: L10n.t("Intestatario", "Cardholder"), placeholder: "Nome Cognome", text: $holder) {
                holder = holder.uppercased()
            }

            if !number.isEmpty && !validNumber {
                InlineBanner(kind: .error, message: L10n.t("Numero carta non valido.", "Invalid card number."))
            } else if !expiry.isEmpty && !validExpiry {
                InlineBanner(kind: .error, message: L10n.t("Scadenza non valida o già passata.", "Invalid or past expiry date."))
            }

            Toggle(isOn: $remember) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("Memorizza dati", "Remember details"))
                        .font(.pro(13, .semibold))
                        .foregroundStyle(Palette.text)
                    Text(remember ? L10n.t("Al prossimo inserimento trovi la carta già pronta.", "Next time the card will be ready.") : L10n.t("La carta non viene salvata: sparirà alla chiusura dell'app.", "The card is not saved: it disappears when the app closes."))
                        .font(.pro(10, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .tint(Palette.accent)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .abtCard(radius: 14)

            Button(L10n.t("Registra carta", "Register card")) {
                store.saveCard(number: number, holder: holder, expiry: expiry, remember: remember)
                showConnected = true
                Haptics.success()
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .disabled(!canSubmit)
            .opacity(canSubmit ? 1 : 0.45)

        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
        .alert(L10n.t("Carta registrata", "Card registered"), isPresented: $showConnected) {
            Button("Aggiungi soldi") {
                onConnected()
            }
            Button("Chiudi", role: .cancel) {
                onClose()
            }
        } message: {
            Text("Ora puoi registrare la liquidità che vuoi tenere sotto controllo.")
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "wave.3.right")
                    .font(.pro(15, .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                if let network = CardNetwork.detect(digits) {
                    Text(network.badge)
                        .font(.pro(11, .heavy))
                        .tracking(0.4)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.18), in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                } else {
                    Text("ABT")
                        .font(.pro(14, .heavy))
                        .foregroundStyle(.white)
                }
            }
            Text(maskedNumber)
                .font(.proMono(18, .semibold))
                .foregroundStyle(.white)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("INTESTATARIO")
                        .font(.pro(8, .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(holder.isEmpty ? "NOME COGNOME" : holder)
                        .font(.pro(11, .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("SCADENZA")
                        .font(.pro(8, .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(expiry.isEmpty ? "MM/AA" : expiry)
                        .font(.proMono(11, .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(16)
        .frame(height: 176)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x1B5CFF), Color(hex: 0x0B2E7A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func field(
        title: String,
        placeholder: String,
        text: Binding<String>,
        onEdit: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.pro(12, .medium))
                .foregroundStyle(Palette.textSecondary)
            TextField("", text: text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                .font(.proMono(15, .medium))
                .foregroundStyle(Palette.text)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                .onChange(of: text.wrappedValue) { _, _ in
                    onEdit()
                }
        }
    }

    private func formatNumber(_ value: String) -> String {
        let digits = Array(value.filter { $0.isNumber }.prefix(19))
        guard !digits.isEmpty else { return "" }
        // Amex usa 4-6-5; gli altri circuiti gruppi da 4 fino a 19 cifre.
        let prefix = String(digits.prefix(2))
        let groups = (prefix == "34" || prefix == "37") ? [4, 6, 5] : [4, 4, 4, 4, 3]
        var result = ""
        var index = 0
        for size in groups {
            guard index < digits.count else { break }
            let end = min(index + size, digits.count)
            if !result.isEmpty { result.append(" ") }
            result.append(contentsOf: digits[index..<end])
            index = end
        }
        return result
    }

    private func formatExpiry(_ value: String) -> String {
        let digits = value.filter { $0.isNumber }.prefix(4)
        guard digits.count > 2 else { return String(digits) }
        return String(digits.prefix(2)) + "/" + String(digits.dropFirst(2))
    }
}
