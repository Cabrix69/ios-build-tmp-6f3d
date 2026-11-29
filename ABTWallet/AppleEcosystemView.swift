import SwiftUI
import UIKit
import MapKit
import CoreImage.CIFilterBuiltins
import UniformTypeIdentifiers

// MARK: - Ecosistema Apple

struct AppleEcosystemView: View {
    @EnvironmentObject private var store: AppStore

    @State private var reminderDate = Date().addingTimeInterval(86_400)
    @State private var contactName = ""
    @State private var contactPhone = ""
    @State private var contactNote = ""
    @State private var showContactPicker = false
    @State private var showMail = false
    @State private var showMessage = false
    @State private var showExporter = false
    @State private var pdfURL: URL?
    @State private var document = ABTExportDocument(text: "")
    @State private var message: String?
    @StateObject private var dictation = DictationController()

    @State private var camera: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 45.2, longitude: 9.6),
            span: MKCoordinateSpan(latitudeDelta: 11, longitudeDelta: 11)
        )
    )

    var body: some View {
        LabScreen(title: "Ecosistema Apple", subtitle: "Integrazioni native che funzionano davvero: calendario, promemoria, contatti, voce, mappe, messaggi, stampa, foto, File, Spotlight e Shortcuts.") {
            if let message {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(Palette.accentBright)
                    Text(message)
                        .font(.pro(10.5))
                        .foregroundStyle(Palette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .abtCard()
            }

            calendarSection
            contactsSection
            voiceSection
            mapsSection
            sharingSection
            systemSection
        }
        .sheet(isPresented: $showContactPicker) {
            ContactPickerView { name, phone in
                contactName = name
                contactPhone = phone
                showContactPicker = false
                message = "Contatto selezionato: \(name)."
            }
        }
        .sheet(isPresented: $showMail) {
            MailComposeView(
                subject: "Estratto conto ABT Wallet",
                body: shareText,
                attachment: pdfURL.flatMap { try? Data(contentsOf: $0) },
                filename: pdfURL?.lastPathComponent ?? "ABT-Estratto.pdf"
            )
        }
        .sheet(isPresented: $showMessage) {
            MessageComposeView(body: shareText)
        }
        .fileExporter(
            isPresented: $showExporter,
            document: document,
            contentType: .commaSeparatedText,
            defaultFilename: "ABT-Portafoglio"
        ) { result in
            switch result {
            case .success: message = "Portafoglio esportato su File."
            case .failure: message = "Esportazione annullata o non riuscita."
            }
        }
    }

    // MARK: Calendario

    private var calendarSection: some View {
        LabBox(title: "Calendario e Promemoria", icon: "calendar") {
            DatePicker("Data", selection: $reminderDate, displayedComponents: [.date, .hourAndMinute])
                .font(.pro(11))
                .tint(Palette.accentBright)
            HStack(spacing: 8) {
                LabButton(title: "Evento", icon: "calendar.badge.plus", tint: Color(hex: 0x2D6BFF)) {
                    let title = "Pagamento ABT · \(Fmt.currency(store.cashBalance, code: "USD")) disponibili"
                    Task {
                        message = await AppleCalendarService.addEvent(
                            title: title,
                            notes: "Creato da ABT Wallet. Saldo: \(store.displayedTotal).",
                            date: reminderDate
                        )
                    }
                }
                LabButton(title: "Promemoria", icon: "bell.badge.fill", tint: Palette.positive) {
                    Task {
                        message = await AppleCalendarService.addReminder(
                            title: "Controlla il portafoglio ABT",
                            notes: "Saldo: \(store.displayedTotal).",
                            date: reminderDate
                        )
                    }
                }
            }
            Text("L'evento include un avviso 15 minuti prima; il promemoria ha una scadenza con allarme.")
                .font(.pro(9))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Contatti

    private var contactsSection: some View {
        LabBox(title: "Contatti", icon: "person.crop.circle.badge.plus") {
            LabField(title: "Nome", text: $contactName, placeholder: "Mario Rossi")
            LabField(title: "Telefono", text: $contactPhone, placeholder: "+39 333 1234567", keyboard: .phonePad)
            LabField(title: "Nota", text: $contactNote, placeholder: "Beneficiario bonifico")
            HStack(spacing: 8) {
                LabButton(title: "Scegli", icon: "person.crop.circle", tint: Palette.textSecondary) {
                    showContactPicker = true
                }
                LabButton(title: "Salva", icon: "square.and.arrow.down", enabled: !contactName.isEmpty) {
                    let name = contactName
                    let phone = contactPhone
                    let note = contactNote
                    Task {
                        message = await AppleContactsService.save(name: name, phone: phone, note: note)
                    }
                }
            }
            Text("La scelta usa il selettore di sistema: l'app legge solo il contatto che tocchi. Il salvataggio richiede il permesso Rubrica.")
                .font(.pro(9))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Voce

    private var voiceSection: some View {
        LabBox(title: "Voce e dettatura", icon: "waveform") {
            HStack(spacing: 8) {
                LabButton(title: dictation.listening ? "Ferma dettatura" : "Dettatura on-device", icon: "mic.fill", tint: dictation.listening ? Palette.negative : Palette.accent) {
                    dictation.toggle()
                }
                LabButton(title: "Leggi saldo", icon: "speaker.wave.2.fill", tint: Palette.positive) {
                    AppleVoice.speak("Saldo disponibile: \(store.hideBalances ? "nascosto" : Fmt.fiat(store.totalValue)).")
                    message = "Sintesi vocale avviata."
                }
            }
            if !dictation.text.isEmpty {
                Text(dictation.text)
                    .font(.pro(12))
                    .foregroundStyle(Palette.text)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.cardAlt.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            if let error = dictation.error {
                Text(error)
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.negative)
            }
            Text("Il riconoscimento usa il motore on-device quando disponibile; nessun audio viene inviato a servizi esterni.")
                .font(.pro(9))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Mappe

    private var mapsSection: some View {
        LabBox(title: "Mappe", icon: "map.fill") {
            Map(position: $camera) {
                ForEach(ApplePlace.featured) { place in
                    Marker(place.name, coordinate: place.coordinate)
                }
            }
            .mapStyle(.standard(elevation: .flat))
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ApplePlace.featured) { place in
                        Button {
                            AppleMapsService.open(place)
                        } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(place.name)
                                    .font(.pro(10.5, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(place.subtitle)
                                    .font(.pro(8.5))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Palette.cardAlt.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("Tocca un luogo per aprirlo in Apple Maps con le indicazioni a piedi.")
                .font(.pro(9))
                .foregroundStyle(Palette.textTertiary)
        }
    }

    // MARK: Condivisione

    private var sharingSection: some View {
        LabBox(title: "Messaggi, email, stampa, foto e File", icon: "square.and.arrow.up") {
            HStack(spacing: 8) {
                LabButton(title: "Email", icon: "envelope.fill", enabled: AppleSystemShare.canMail()) {
                    preparePDF()
                    if pdfURL == nil {
                        message = "Impossibile generare il PDF."
                    } else {
                        showMail = true
                    }
                }
                LabButton(title: "Messaggi", icon: "message.fill", tint: Palette.positive, enabled: AppleSystemShare.canMessage()) {
                    showMessage = true
                }
            }
            HStack(spacing: 8) {
                LabButton(title: "Stampa", icon: "printer.fill", tint: Palette.textSecondary) {
                    preparePDF()
                    guard let pdfURL else {
                        message = "Genera prima il PDF."
                        return
                    }
                    message = AppleSystemShare.printPDF(pdfURL) ? "Stampa avviata." : "AirPrint non disponibile."
                }
                LabButton(title: "Salva QR", icon: "photo.badge.arrow.down", tint: Color(hex: 0xE0A030)) {
                    if let image = makeQR() {
                        AppleSystemShare.saveToPhotos(image)
                        message = "QR salvato in Foto."
                    }
                }
            }
            LabButton(title: "Esporta CSV su File", icon: "folder.badge.plus", tint: Color(hex: 0x2FA4D8)) {
                document = ABTExportDocument(text: csv)
                showExporter = true
            }
            Text("Email e Messaggi aprono i compositori di sistema con l'estratto conto in PDF allegato; Stampa usa AirPrint. Se non è configurato un account, il pulsante resta disattivato.")
                .font(.pro(9))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Sistema

    private var systemSection: some View {
        LabBox(title: "Sistema", icon: "apple.logo") {
            LabButton(title: "Reindicizza Spotlight", icon: "magnifyingglass", tint: Palette.accentBright) {
                SpotlightService.reindex(store.payments)
                message = "Pagamenti reindicizzati in Spotlight."
            }
            LabButton(title: "Attiva Handoff", icon: "arrow.triangle.2.circlepath.circle.fill", tint: Palette.textSecondary) {
                AppleHandoff.activate()
                message = "Attività Handoff attiva per questa schermata."
            }
            HStack(spacing: 8) {
                LabButton(title: "Shortcuts", icon: "square.stack.3d.up.fill", tint: Color(hex: 0x8B5CF6)) {
                    if let url = URL(string: "shortcuts://") {
                        UIApplication.shared.open(url)
                    }
                }
                LabButton(title: "Impostazioni app", icon: "gearshape.fill", tint: Palette.textSecondary) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            Text("Le azioni «Saldo ABT» e «Registra spesa» sono esposte a Shortcuts e a Siri. Spotlight indicizza gli ultimi 100 pagamenti.")
                .font(.pro(9))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Helper

    private var shareText: String {
        return "Estratto conto ABT Wallet\nSaldo: \(store.displayedTotal)\nPosizioni: \(store.positions.count)\nPagamenti: \(store.payments.count)"
    }

    private var csv: String {
        var lines = ["symbol,amount,costBasis,lastPrice,date,note"]
        let formatter = ISO8601DateFormatter()
        for position in store.positions {
            let note = position.note.replacingOccurrences(of: "\"", with: "'")
            lines.append("\(position.symbol),\(position.amount),\(position.costBasis),\(position.lastPrice),\(formatter.string(from: position.date)),\"\(note)\"")
        }
        return lines.joined(separator: "\n")
    }

    private func preparePDF() {
        if pdfURL == nil {
            pdfURL = ProPDF.statement(store: store)
        }
    }

    private func makeQR() -> UIImage? {
        let text = "abt://profile?name=\(store.profile.username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)) else { return nil }
        let context = CIContext()
        guard let cgImage = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
