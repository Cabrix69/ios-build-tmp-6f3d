import SwiftUI
import UIKit

struct FundingView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private enum Step {
        case methods, card, cash
    }

    @State private var step: Step = .methods
    @State private var showBankInfo = false

    private var title: String {
        switch step {
        case .methods: return "Aggiungi fondi"
        case .card: return "Carta di credito"
        case .cash: return "Aggiungi soldi"
        }
    }

    private var subtitle: String {
        switch step {
        case .methods: return "Scegli come vuoi procedere"
        case .card: return "Dati della carta"
        case .cash: return "Liquidità che vuoi tenere sotto controllo"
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
                }
            }
        }
        .onAppear {
            if !store.hasSavedCard {
                step = .card
            }
        }
        .alert("Bonifico non disponibile", isPresented: $showBankInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Il bonifico bancario non è disponibile in questa versione.")
        }
    }

    private var savedCardStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "wave.3.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Text("ABT")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                Text(store.savedCardMasked)
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("INTESTATARIO")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(store.activeCardHolder.isEmpty ? "—" : store.activeCardHolder)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("SCADENZA")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(store.activeCardExpiry.isEmpty ? "—" : store.activeCardExpiry)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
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
            .font(.system(size: 12, weight: .medium))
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
                    subtitle: store.hasSavedCard ? "Carta •••• \(store.activeCardLast4) collegata" : "Numero, intestatario, scadenza e CVV"
                )
            }
            .buttonStyle(ABTPressableStyle())

            Button {
                showBankInfo = true
            } label: {
                methodRow(
                    icon: "building.columns.fill",
                    title: "Bonifico bancario",
                    subtitle: "Nessun IBAN associato al profilo"
                )
            }
            .buttonStyle(ABTPressableStyle())

            Text("Dopo la conferma della carta si apre il pannello per aggiungere la liquidità.")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
                .padding(.horizontal, 6)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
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
            .font(.system(size: 13))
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
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
                .frame(width: 40, height: 40)
                .background(Palette.accentDim, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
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
    @State private var cvv = ""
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

    private var canSubmit: Bool {
        return digits.count >= 12 && !holder.trimmingCharacters(in: .whitespaces).isEmpty && expiry.count >= 4 && cvv.count >= 3
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            previewCard

            field(title: "Numero carta", placeholder: "0000 0000 0000 0000", text: $number) {
                number = formatNumber(number)
            }
            .keyboardType(.numberPad)

            HStack(spacing: 10) {
                field(title: "Scadenza", placeholder: "MM/AA", text: $expiry) {
                    expiry = formatExpiry(expiry)
                }
                .keyboardType(.numberPad)
                field(title: "CVV", placeholder: "123", text: $cvv) {
                    cvv = String(cvv.filter { $0.isNumber }.prefix(4))
                }
                .keyboardType(.numberPad)
            }

            field(title: "Intestatario", placeholder: "Nome Cognome", text: $holder) {
                holder = holder.uppercased()
            }

            Toggle(isOn: $remember) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Memorizza dati")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text(remember ? "Al prossimo inserimento trovi la carta già pronta." : "La carta non viene salvata: sparirà alla chiusura dell'app.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            .tint(Palette.accent)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .abtCard(radius: 14)

            Button("Collega carta") {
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
        .alert("Carta collegata", isPresented: $showConnected) {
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
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                if let network = CardNetwork.detect(digits) {
                    Text(network.badge)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(0.4)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.18), in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                } else {
                    Text("ABT")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            Text(maskedNumber)
                .font(.system(size: 18, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("INTESTATARIO")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(holder.isEmpty ? "NOME COGNOME" : holder)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("SCADENZA")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(expiry.isEmpty ? "MM/AA" : expiry)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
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
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            TextField("", text: text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                .font(.system(size: 15, weight: .medium, design: .monospaced))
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
        let digits = value.filter { $0.isNumber }.prefix(16)
        var result = ""
        for (index, character) in digits.enumerated() {
            if index > 0 && index % 4 == 0 { result.append(" ") }
            result.append(character)
        }
        return result
    }

    private func formatExpiry(_ value: String) -> String {
        let digits = value.filter { $0.isNumber }.prefix(4)
        guard digits.count > 2 else { return String(digits) }
        return String(digits.prefix(2)) + "/" + String(digits.dropFirst(2))
    }
}
