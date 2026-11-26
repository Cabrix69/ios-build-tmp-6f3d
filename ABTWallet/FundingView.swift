import SwiftUI

struct FundingView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showCard = false
    @State private var showBank = false

    var body: some View {
        SheetShell(title: "Aggiungi fondi", subtitle: "Nessun pagamento reale") {
            ScrollView {
                VStack(spacing: 12) {
                    InlineBanner(
                        kind: .info,
                        message: "ABT Wallet non custodisce denaro e non può ricevere pagamenti. Questa sezione mostra solo come apparirebbe un flusso di ricarica: nessun importo viene accreditato e il totale del portafoglio resta invariato."
                    )
                    .padding(.horizontal, 20)

                    Button {
                        showCard = true
                    } label: {
                        methodRow(
                            icon: "creditcard.fill",
                            title: "Carta di credito o debito",
                            subtitle: "Modulo di anteprima, non collegato a nessun circuito"
                        )
                    }
                    .buttonStyle(ABTPressableStyle())
                    .padding(.horizontal, 20)

                    Button {
                        showBank = true
                    } label: {
                        methodRow(
                            icon: "building.columns.fill",
                            title: "Bonifico bancario",
                            subtitle: "Nessun IBAN reale è associato a questo profilo"
                        )
                    }
                    .buttonStyle(ABTPressableStyle())
                    .padding(.horizontal, 20)

                    Text("Per aggiungere una crypto al portafoglio usa \u{201C}Nuova posizione\u{201D}: registri quantità e prezzo di acquisto e l'app calcola il valore reale con i prezzi di mercato.")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                        .padding(.top, 8)
                }
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showCard) {
            CardMockView()
        }
        .alert("Bonifico non disponibile", isPresented: $showBank) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("ABT Wallet non ha un conto e non accetta bonifici. La funzione è solo descrittiva.")
        }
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

// MARK: - Card mock

struct CardMockView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var number = ""
    @State private var holder = ""
    @State private var expiry = ""
    @State private var cvv = ""
    @State private var message: String?

    private var digits: String {
        return number.filter { $0.isNumber }
    }

    private var maskedNumber: String {
        if digits.isEmpty { return "•••• •••• •••• ••••" }
        var groups: [String] = []
        var remaining = digits
        while remaining.count > 0 && groups.count < 4 {
            let chunk = String(remaining.prefix(4))
            groups.append(chunk)
            remaining = String(remaining.dropFirst(4))
        }
        while groups.count < 4 { groups.append("••••") }
        return groups.joined(separator: " ")
    }

    var body: some View {
        SheetShell(title: "Carta di credito", subtitle: "Anteprima interfaccia") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InlineBanner(
                        kind: .info,
                        message: "Modulo dimostrativo: non inserire i dati di una carta reale. I campi non vengono inviati né salvati, non c'è alcun addebito e il saldo non cambia."
                    )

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

                    if let message = message {
                        InlineBanner(kind: .info, message: message)
                    }

                    Button("Paga") {
                        message = "Nessun addebito eseguito: il modulo è solo un'anteprima e non è collegato ad alcun sistema di pagamento."
                        number = ""
                        holder = ""
                        expiry = ""
                        cvv = ""
                        Haptics.warning()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Text("Questo pulsante non contatta nessun server, non salva la carta e non modifica il portafoglio.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: "wave.3.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text("ABT")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            Text(maskedNumber)
                .font(.system(size: 19, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("INTESTATARIO")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(holder.isEmpty ? "NOME COGNOME" : holder)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("SCADENZA")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(expiry.isEmpty ? "MM/AA" : expiry)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(18)
        .frame(height: 190)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x1B5CFF), Color(hex: 0x0B2E7A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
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
                .padding(.vertical, 13)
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
        let month = digits.prefix(2)
        let year = digits.suffix(digits.count - 2)
        return "\(month)/\(year)"
    }
}
