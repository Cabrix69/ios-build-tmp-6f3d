import SwiftUI
import UIKit
import EventKit
import Contacts
import ContactsUI
import Speech
import AVFoundation
import MapKit
import MessageUI
import UniformTypeIdentifiers
import AppIntents

// MARK: - Calendario e Promemoria

enum AppleCalendarService {
    static let store = EKEventStore()

    static func addEvent(title: String, notes: String, date: Date) async -> String {
        do {
            let granted = try await store.requestFullAccessToEvents()
            guard granted else { return "Accesso al calendario negato. Attivalo in Impostazioni → ABT Wallet." }
            guard let calendar = store.defaultCalendarForNewEvents else {
                return "Nessun calendario scrivibile disponibile."
            }
            let event = EKEvent(eventStore: store)
            event.title = title
            event.notes = notes
            event.startDate = date
            event.endDate = date.addingTimeInterval(30 * 60)
            event.calendar = calendar
            event.addAlarm(EKAlarm(relativeOffset: -15 * 60))
            try store.save(event, span: .thisEvent)
            return "Evento creato nel calendario."
        } catch {
            return "Errore calendario: \(error.localizedDescription)"
        }
    }

    static func addReminder(title: String, notes: String, date: Date) async -> String {
        do {
            let granted = try await store.requestFullAccessToReminders()
            guard granted else { return "Accesso ai promemoria negato. Attivalo in Impostazioni → ABT Wallet." }
            guard let calendar = store.defaultCalendarForNewReminders() else {
                return "Nessun elenco promemoria disponibile."
            }
            let reminder = EKReminder(eventStore: store)
            reminder.title = title
            reminder.notes = notes
            reminder.calendar = calendar
            reminder.dueDateComponents = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: date
            )
            reminder.addAlarm(EKAlarm(absoluteDate: date))
            try store.save(reminder, commit: true)
            return "Promemoria creato."
        } catch {
            return "Errore promemoria: \(error.localizedDescription)"
        }
    }
}

// MARK: - Contatti

enum AppleContactsService {
    static func save(name: String, phone: String, note: String) async -> String {
        let store = CNContactStore()
        let granted = await withCheckedContinuation { continuation in
            store.requestAccess(for: .contacts) { result, _ in
                continuation.resume(returning: result)
            }
        }
        guard granted else { return "Accesso ai contatti negato." }

        let contact = CNMutableContact()
        let parts = name.split(separator: " ", maxSplits: 1).map(String.init)
        contact.givenName = parts.first ?? name
        if parts.count > 1 { contact.familyName = parts[1] }
        if !phone.isEmpty {
            contact.phoneNumbers = [
                CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: phone))
            ]
        }

        let request = CNSaveRequest()
        request.add(contact, toContainerWithIdentifier: nil)
        do {
            try store.execute(request)
            return "Contatto salvato in Rubrica."
        } catch {
            return "Errore contatti: \(error.localizedDescription)"
        }
    }
}

struct ContactPickerView: UIViewControllerRepresentable {
    var onPick: (String, String) -> Void

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let controller = CNContactPickerViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: CNContactPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, CNContactPickerViewControllerDelegate {
        let onPick: (String, String) -> Void

        init(onPick: @escaping (String, String) -> Void) {
            self.onPick = onPick
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            let name = CNContactFormatter.string(from: contact, style: .fullName) ?? "Contatto"
            let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
            onPick(name, phone)
        }
    }
}

// MARK: - Voce e dettatura

enum AppleVoice {
    private static let synthesizer = AVSpeechSynthesizer()

    static func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "it-IT")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
    }
}

@MainActor
final class DictationController: ObservableObject {
    @Published var text = ""
    @Published var listening = false
    @Published var error: String?

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "it-IT"))

    func toggle() {
        if listening { stop() } else { requestAccess() }
    }

    private func requestAccess() {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else {
                    self.error = "Riconoscimento vocale non autorizzato."
                    return
                }
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard granted else {
                            self.error = "Microfono non autorizzato."
                            return
                        }
                        self.begin()
                    }
                }
            }
        }
    }

    private func begin() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            request = SFSpeechAudioBufferRecognitionRequest()
            guard let request else { return }
            request.shouldReportPartialResults = true
            if recognizer?.supportsOnDeviceRecognition == true {
                request.requiresOnDeviceRecognition = true
            }

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }
            engine.prepare()
            try engine.start()

            task = recognizer?.recognitionTask(with: request) { result, error in
                DispatchQueue.main.async {
                    if let result {
                        self.text = result.bestTranscription.formattedString
                        if result.isFinal { self.stop() }
                    }
                    if error != nil { self.stop() }
                }
            }
            listening = true
            error = nil
        } catch {
            self.error = "Dettatura non disponibile: \(error.localizedDescription)"
            listening = false
        }
    }

    func stop() {
        engine.stop()
        if engine.inputNode.numberOfInputs > 0 {
            engine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        listening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

// MARK: - Mappe

struct ApplePlace: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let lat: Double
    let lon: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    static let featured: [ApplePlace] = [
        ApplePlace(name: "Milano", subtitle: "Piazza Duomo", lat: 45.4642, lon: 9.1900),
        ApplePlace(name: "Roma", subtitle: "Piazza Venezia", lat: 41.8955, lon: 12.4823),
        ApplePlace(name: "Torino", subtitle: "Piazza Castello", lat: 45.0703, lon: 7.6869),
        ApplePlace(name: "Napoli", subtitle: "Piazza Municipio", lat: 40.8400, lon: 14.2520),
        ApplePlace(name: "Londra", subtitle: "Bank of England", lat: 51.5142, lon: -0.0886),
        ApplePlace(name: "New York", subtitle: "Wall Street", lat: 40.7069, lon: -74.0113)
    ]
}

enum AppleMapsService {
    static func open(_ place: ApplePlace) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate))
        item.name = "\(place.name) · \(place.subtitle)"
        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
        ])
    }
}

// MARK: - Messaggi, email, stampa, foto

struct MailComposeView: UIViewControllerRepresentable {
    let subject: String
    let body: String
    let attachment: Data?
    let filename: String

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setSubject(subject)
        controller.setMessageBody(body, isHTML: false)
        if let attachment {
            controller.addAttachmentData(attachment, mimeType: "application/pdf", fileName: filename)
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            controller.dismiss(animated: true)
        }
    }
}

struct MessageComposeView: UIViewControllerRepresentable {
    let body: String

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.messageComposeDelegate = context.coordinator
        controller.body = body
        return controller
    }

    func updateUIViewController(_ uiViewController: MFMessageComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            controller.dismiss(animated: true)
        }
    }
}

enum AppleSystemShare {
    static func canMail() -> Bool { MFMailComposeViewController.canSendMail() }
    static func canMessage() -> Bool { MFMessageComposeViewController.canSendText() }

    static func printPDF(_ url: URL) -> Bool {
        guard UIPrintInteractionController.isPrintingAvailable,
              let data = try? Data(contentsOf: url) else { return false }
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = "ABT Wallet · Estratto conto"
        info.outputType = .general
        controller.printInfo = info
        controller.printingItem = data
        controller.present(animated: true, completionHandler: nil)
        return true
    }

    static func saveToPhotos(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
    }
}

// MARK: - Esportazione su File

struct ABTExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .plainText, .json] }

    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            text = String(decoding: data, as: UTF8.self)
        } else {
            text = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        return FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

// MARK: - Azioni Shortcuts

struct ABTBalanceIntent: AppIntent {
    static var title: LocalizedStringResource = "Saldo ABT"
    static var description = IntentDescription("Legge il saldo del portafoglio ABT Wallet.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = AppStore.shared
        return .result(dialog: "Saldo disponibile: \(store.displayedTotal)")
    }
}

struct ABTPaymentIntent: AppIntent {
    static var title: LocalizedStringResource = "Registra pagamento ABT"
    static var description = IntentDescription("Registra una spesa nel portafoglio ABT Wallet.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Importo")
    var amount: Double

    @Parameter(title: "Esercente")
    var merchant: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = AppStore.shared
        store.recordPayment(
            symbol: "SIRI",
            image: "",
            amount: amount,
            currency: Fmt.code.uppercased(),
            last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
            merchant: merchant,
            debitUSD: store.toUSD(amount)
        )
        return .result(dialog: "Pagamento di \(Fmt.currency(amount, code: Fmt.code.uppercased())) registrato da \(merchant).")
    }
}

struct ABTShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        [
        AppShortcut(
            intent: ABTBalanceIntent(),
            phrases: ["Qual è il saldo di ABT Wallet", "Saldo ABT Wallet"],
            shortTitle: "Saldo",
            systemImageName: "wallet.pass"
        ),
        AppShortcut(
            intent: ABTPaymentIntent(),
            phrases: ["Registra una spesa con ABT Wallet"],
            shortTitle: "Registra spesa",
            systemImageName: "creditcard"
        )
        ]
    }
}

// MARK: - Handoff

enum AppleHandoff {
    static func activate() {
        let activity = NSUserActivity(activityType: "com.abt.wallet.pro")
        activity.title = "ABT Pro"
        activity.isEligibleForHandoff = true
        activity.becomeCurrent()
    }
}
