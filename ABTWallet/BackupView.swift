import SwiftUI
import CryptoKit
import Security
import UniformTypeIdentifiers

// MARK: - Payload

struct BackupPayload: Codable {
    var version: Int = 1
    var profile: Profile
    var ownerTag: String
    var ownerTagColorHex: UInt32
    var positions: [Position]
    var cashEntries: [CashEntry]
    var watchAddresses: [WatchAddress]
    var watchHoldings: [WatchedHolding]
    var favoriteIDs: [String]
    var priceAlerts: [PriceAlert]
    var moveAlerts: [MoveAlert]
    var realizedGains: [RealizedGain]
    var payments: [PaymentRecord]
    var conversions: [ConversionRecord]
    var allocationTargets: [String: Double]
    var cardOrder: [String]
    var goalUSD: Double
    var conversionFeePercent: Double
    var costMethod: CostMethod
    var currency: String
    var accentHex: UInt32
    var pureBlack: Bool
    var themeMode: Int
    var hideBalances: Bool
    var language: String
    var screenshotNotice: Bool
    var savedCardLast4: String
    var savedCardHolder: String
    var savedCardExpiry: String
    var profileStyle: ProfileStyle? = nil
}

enum BackupError: LocalizedError {
    case invalidFile
    case wrongPassword
    case corrupted

    var errorDescription: String? {
        switch self {
        case .invalidFile: return "Il file non è un backup di ABT Vault."
        case .wrongPassword: return "Password errata o backup danneggiato."
        case .corrupted: return "Backup illeggibile."
        }
    }
}

enum BackupService {
    private static let magic = Data("ABTB1".utf8)

    @MainActor
    static func makePayload(store: AppStore) -> BackupPayload {
        return BackupPayload(
            profile: store.profile,
            ownerTag: store.ownerTag,
            ownerTagColorHex: store.ownerTagColorHex,
            positions: store.positions,
            cashEntries: store.cashEntries,
            watchAddresses: store.watchAddresses,
            watchHoldings: store.watchHoldings,
            favoriteIDs: store.favoriteIDs,
            priceAlerts: store.priceAlerts,
            moveAlerts: store.moveAlerts,
            realizedGains: store.realizedGains,
            payments: store.payments,
            conversions: store.conversions,
            allocationTargets: store.allocationTargets,
            cardOrder: store.cardOrder,
            goalUSD: store.goalUSD,
            conversionFeePercent: store.conversionFeePercent,
            costMethod: store.costMethod,
            currency: store.currency,
            accentHex: store.accentHex,
            pureBlack: store.pureBlack,
            themeMode: store.themeMode,
            hideBalances: store.hideBalances,
            language: store.language,
            screenshotNotice: store.screenshotNotice,
            savedCardLast4: store.savedCardLast4,
            savedCardHolder: store.savedCardHolder,
            savedCardExpiry: store.savedCardExpiry,
            profileStyle: ProfileStyleStore.shared.style
        )
    }

    @MainActor
    static func applyPayload(_ payload: BackupPayload, to store: AppStore) {
        apply(payload, to: store)
    }

    @MainActor
    static func makeData(store: AppStore, password: String) throws -> Data {
        let payload = makePayload(store: store)
        let json = try JSONEncoder().encode(payload)
        var salt = Data(count: 16)
        salt.withUnsafeMutableBytes { buffer in
            if let base = buffer.baseAddress {
                _ = SecRandomCopyBytes(kSecRandomDefault, 16, base)
            }
        }
        let key = SymmetricKey(data: SHA256.hash(data: salt + Data(password.utf8)))
        let sealed = try AES.GCM.seal(json, using: key)
        guard let combined = sealed.combined else { throw BackupError.corrupted }
        return magic + salt + combined
    }

    @MainActor
    static func makeFile(store: AppStore, password: String) throws -> URL {
        let data = try makeData(store: store, password: password)
        let stamp = DateFormatter()
        stamp.dateFormat = "yyyy-MM-dd"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ABTWallet-backup-\(stamp.string(from: Date())).abtb")
        try data.write(to: url, options: .atomic)
        return url
    }

    @MainActor
    static func restore(from url: URL, password: String, store: AppStore) throws {
        let secured = url.startAccessingSecurityScopedResource()
        defer { if secured { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), data.count > magic.count + 16 else {
            throw BackupError.invalidFile
        }
        guard data.prefix(magic.count) == magic else { throw BackupError.invalidFile }
        let body = data.dropFirst(magic.count)
        let salt = body.prefix(16)
        let combined = body.dropFirst(16)
        let key = SymmetricKey(data: SHA256.hash(data: Data(salt) + Data(password.utf8)))
        do {
            let box = try AES.GCM.SealedBox(combined: Data(combined))
            let json = try AES.GCM.open(box, using: key)
            let payload = try JSONDecoder().decode(BackupPayload.self, from: json)
            apply(payload, to: store)
        } catch {
            throw BackupError.wrongPassword
        }
    }

    @MainActor
    private static func apply(_ payload: BackupPayload, to store: AppStore) {
        store.profile = payload.profile
        store.ownerTag = payload.ownerTag
        store.ownerTagColorHex = payload.ownerTagColorHex
        store.positions = payload.positions
        store.cashEntries = payload.cashEntries
        store.watchAddresses = payload.watchAddresses
        store.watchHoldings = payload.watchHoldings
        store.favoriteIDs = payload.favoriteIDs
        store.priceAlerts = payload.priceAlerts
        store.moveAlerts = payload.moveAlerts
        store.realizedGains = payload.realizedGains
        store.payments = payload.payments
        store.conversions = payload.conversions
        store.allocationTargets = payload.allocationTargets
        store.cardOrder = payload.cardOrder
        store.goalUSD = payload.goalUSD
        store.conversionFeePercent = payload.conversionFeePercent
        store.costMethod = payload.costMethod
        store.accentHex = payload.accentHex
        store.pureBlack = payload.pureBlack
        store.themeMode = payload.themeMode
        store.hideBalances = payload.hideBalances
        Fmt.maskBalances = payload.hideBalances
        store.language = payload.language
        L10n.apply(payload.language)
        store.screenshotNotice = payload.screenshotNotice
        store.savedCardLast4 = payload.savedCardLast4
        store.savedCardHolder = payload.savedCardHolder
        store.savedCardExpiry = payload.savedCardExpiry
        if let profileStyle = payload.profileStyle {
            ProfileStyleStore.shared.apply(profileStyle)
        }
        ThemeConfig.apply(accentHex: payload.accentHex, pureBlack: payload.pureBlack, mode: payload.themeMode)
        store.persist()
    }
}

// MARK: - UI

struct BackupView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private enum Mode: String, CaseIterable, Identifiable {
        case export = "Esporta"
        case restore = "Ripristina"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .export
    @State private var password = ""
    @State private var confirm = ""
    @State private var fileURL: URL?
    @State private var showShare = false
    @State private var showImporter = false
    @State private var message: String?
    @State private var isError = false

    private var canProceed: Bool {
        password.count >= 6 && (mode == .restore || password == confirm)
    }

    var body: some View {
        SheetShell(title: "Backup cifrato", subtitle: "Solo sul tuo dispositivo") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Modalità", selection: $mode) {
                        ForEach(Mode.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text(mode == .export
                         ? "Crea un file cifrato con AES-256 che contiene profilo, posizioni, liquidità, pagamenti, conversioni e impostazioni. Serve la password per riaprirlo."
                         : "Scegli un file di backup e inserisci la password con cui è stato creato.")
                        .font(.pro(12, .regular))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    secureField("Password", $password)
                    if mode == .export {
                        secureField("Conferma password", $confirm)
                    }

                    if let message {
                        InlineBanner(kind: isError ? .error : .success, message: message)
                    }

                    if mode == .export {
                        Button("Crea backup") {
                            exportBackup()
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                        .disabled(!canProceed)
                        .opacity(canProceed ? 1 : 0.45)
                    } else {
                        Button("Scegli file di backup") {
                            showImporter = true
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                        .disabled(password.count < 6)
                        .opacity(password.count >= 6 ? 1 : 0.45)
                    }

                    Text("La password non viene salvata e non può essere recuperata: senza di essa il backup resta illeggibile.")
                        .font(.pro(10, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = fileURL {
                ShareSheet(items: [url]).ignoresSafeArea()
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                restoreBackup(url)
            case .failure(let error):
                isError = true
                message = error.localizedDescription
            }
        }
    }

    private func secureField(_ title: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.pro(12, .medium))
                .foregroundStyle(Palette.textSecondary)
            SecureField("", text: text, prompt: Text("almeno 6 caratteri").foregroundStyle(Palette.textTertiary))
                .font(.pro(15, .regular))
                .foregroundStyle(Palette.text)
                .textContentType(.newPassword)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
        }
    }

    private func exportBackup() {
        do {
            fileURL = try BackupService.makeFile(store: store, password: password)
            isError = false
            message = "Backup creato."
            showShare = fileURL != nil
            Haptics.success()
        } catch {
            isError = true
            message = error.localizedDescription
        }
    }

    private func restoreBackup(_ url: URL) {
        do {
            try BackupService.restore(from: url, password: password, store: store)
            isError = false
            message = "Backup ripristinato."
            Haptics.success()
        } catch {
            isError = true
            message = error.localizedDescription
            Haptics.warning()
        }
    }
}
