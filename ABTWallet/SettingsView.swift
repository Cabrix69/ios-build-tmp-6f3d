import SwiftUI
import PhotosUI
import UIKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var profileStyle = ProfileStyleStore.shared

    @State private var showEditProfile = false
    @State private var showChangePassword = false
    @State private var showWatch = false
    @State private var showDeleteAccount = false
    @State private var showDisconnect = false
    @State private var accountActionError: String?
    @State private var showCurrency = false
    @State private var showAlerts = false
    @State private var showEducation = false
    @State private var showPrivacy = false
    @State private var showCredits = false
    @State private var showUsers = false
    @State private var showPayments = false
    @State private var showBackup = false
    @State private var showSecurityCenter = false
    @State private var showAllocation = false
    @State private var showShare = false
    @State private var exportURL: URL?
    @State private var backgroundItem: PhotosPickerItem?
    @State private var showImporter = false
    @State private var importMessage: String?
    @State private var biometricMessage: String?
    @State private var showPaymentPin = false
    @State private var showPortfolioTools = false
    @State private var showTradingTools = false
    @State private var showSocialTools = false
    @State private var showDataManagement = false
    @State private var showClearPortfolio = false
    @State private var showSounds = false
    @State private var showNotifications = false
    @State private var showLab = false
    @State private var showPro = false
    @State private var showCache = false
    @State private var showPlans = false
    @ObservedObject private var subs = SubscriptionStore.shared
    @State private var showOwnerNews = false
    @State private var showGlobalRanking = false
    @State private var showServer = false
    @State private var showMCP = false
    @ObservedObject private var serverStatus = ServerStatusStore.shared
    @State private var showLanguage = false
    @AppStorage("abt.globalRanking.enabled") private var globalRankingEnabled = false

    private let accentPresets: [(String, UInt32)] = [
        ("Lavanda", 0xAB9FF2),
        ("Lime", 0xC6FF5E),
        ("Menta", 0x3DDC97),
        ("Corallo", 0xFF8A7A),
        ("Oro", 0xFFD166),
        ("Ghiaccio", 0x8FD8FF),
        ("Magenta", 0xFF7AD9),
        ("Grafite", 0x9C9CA8)
    ]

    var body: some View {
        SheetShell(title: "Impostazioni", subtitle: "ABT Vault") {
            ScrollView {
                VStack(spacing: 14) {
                    profileCard
                    subscriptionCard
                    Text("© 2026 ABT Vault · Crediti riservati")
                        .font(.pro(9, .regular))
                        .foregroundStyle(Palette.textTertiary)
                        .frame(maxWidth: .infinity)
                    securityCard
                    ownerCard
                    appearanceCard
                    preferencesCard
                    labCard
                    proCard
                    cacheCard
                    dataCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileView().environmentObject(store)
        }
        .sheet(isPresented: $showChangePassword) {
            ChangePasswordView().environmentObject(store)
        }
        .sheet(isPresented: $showOwnerNews) {
            OwnerAnnouncementsView().environmentObject(store)
        }
        .sheet(isPresented: $showGlobalRanking) {
            GlobalRankingSettingsView().environmentObject(store)
        }
        .sheet(isPresented: $showServer) {
            ServerStatusView().environmentObject(store)
        }
        .sheet(isPresented: $showMCP) {
            NavigationStack { MCPConnectorView() }
        }
        .sheet(isPresented: $showLanguage) {
            LanguagePickerView().environmentObject(store)
        }
        .sheet(isPresented: $showWatch) {
            WatchListView().environmentObject(store)
        }
        .sheet(isPresented: $showCurrency) {
            CurrencyPickerView().environmentObject(store)
        }
        .sheet(isPresented: $showAlerts) {
            AlertsView().environmentObject(store)
        }
        .sheet(isPresented: $showEducation) {
            InfoView(page: .education)
        }
        .sheet(isPresented: $showPrivacy) {
            InfoView(page: .privacy)
        }
        .sheet(isPresented: $showCredits) {
            InfoView(page: .credits)
        }
        .sheet(isPresented: $showUsers) {
            UserDirectoryView().environmentObject(store)
        }
        .sheet(isPresented: $showPayments) {
            PaymentsView().environmentObject(store)
        }
        .sheet(isPresented: $showSecurityCenter) {
            SecurityCenterView().environmentObject(store)
        }
        .sheet(isPresented: $showBackup) {
            BackupView().environmentObject(store)
        }
        .sheet(isPresented: $showAllocation) {
            AllocationView().environmentObject(store)
        }
        .sheet(isPresented: $showPaymentPin) {
            PaymentPinSettingsView().environmentObject(store)
        }
        .sheet(isPresented: $showPortfolioTools) {
            PortfolioToolsView().environmentObject(store)
        }
        .sheet(isPresented: $showTradingTools) {
            TradingToolsView().environmentObject(store)
        }
        .sheet(isPresented: $showSocialTools) {
            SocialToolsView().environmentObject(store)
        }
        .sheet(isPresented: $showDataManagement) {
            DataManagementView().environmentObject(store)
        }
        .sheet(isPresented: $showClearPortfolio) {
            ClearPortfolioView().environmentObject(store)
        }
        .sheet(isPresented: $showSounds) {
            UISoundSettingsView()
        }
        .sheet(isPresented: $showNotifications) {
            NotificationStatusView().environmentObject(store)
        }
        .sheet(isPresented: $showLab) {
            LabHubView().environmentObject(store)
        }
        .sheet(isPresented: $showPro) {
            ProHubView().environmentObject(store)
        }
        .sheet(isPresented: $showCache) {
            CacheSettingsView()
        }
        .sheet(isPresented: $showPlans) {
            PlansView()
        }
        .sheet(isPresented: $showShare) {
            if let url = exportURL {
                ShareSheet(items: [url]).ignoresSafeArea()
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
            switch result {
            case .success(let url):
                importCSV(url)
            case .failure(let error):
                importMessage = error.localizedDescription
            }
        }
        .alert("Import CSV", isPresented: Binding(
            get: { importMessage != nil },
            set: { value in if !value { importMessage = nil } }
        )) {
            Button("OK", role: .cancel) { importMessage = nil }
        } message: {
            Text(importMessage ?? "")
        }
        .onChange(of: backgroundItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    store.setBackgroundImage(image)
                }
            }
        }
        .alert("Eliminare l'account?", isPresented: $showDeleteAccount) {
            Button("Elimina account", role: .destructive) {
                deleteAccount()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Vengono cancellati profilo, portafoglio, carte e dati locali. L'operazione non si può annullare.")
        }
        .alert("Disconnetti questo iPhone?", isPresented: $showDisconnect) {
            Button("Disconnetti", role: .destructive) {
                disconnect()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("I dati vengono eliminati da questo iPhone.")
        }
        .alert("Operazione non riuscita", isPresented: Binding(
            get: { accountActionError != nil },
            set: { value in if !value { accountActionError = nil } }
        )) {
            Button("OK", role: .cancel) { accountActionError = nil }
        } message: {
            Text(accountActionError ?? "")
        }
        .alert("Biometria", isPresented: Binding(
            get: { biometricMessage != nil },
            set: { value in if !value { biometricMessage = nil } }
        )) {
            Button("OK", role: .cancel) { biometricMessage = nil }
        } message: {
            Text(biometricMessage ?? "")
        }
    }

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                CosmeticAvatar(image: store.avatar, initials: store.initials, size: 52, frame: profileStyle.frame)
                VStack(alignment: .leading, spacing: 3) {
                    StyledName(
                        text: store.profile.username.isEmpty ? "ABT Vault" : store.profile.username,
                        style: profileStyle.nameStyle,
                        size: 17
                    )
                    .lineLimit(1)
                    HStack(spacing: 5) {
                        if profileStyle.title != .none {
                            ProfileTitleBadge(
                                title: profileStyle.title,
                                size: 7,
                                customText: profileStyle.customTitle
                            )
                        }
                        if let tag = store.displayOwnerTag {
                            OwnerTagBadge(text: tag, color: Color(hex: store.ownerTagColorHex))
                        }
                    }
                    if !store.profile.email.isEmpty {
                        Text(store.profile.email)
                            .font(.pro(11, .regular))
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                    }
                    Text(L10n.t("Profilo creato il", "Profile created on") + " " + Fmt.mediumDate(store.profile.createdAt))
                        .font(.pro(11, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer(minLength: 0)
            }
            Button {
                showEditProfile = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "pencil")
                    Text("Modifica profilo")
                }
                .font(.pro(13, .semibold))
                .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(16)
        .profileBackdropCard(profileStyle.backdrop)
    }

    private var securityCard: some View {
        SettingsCard(title: "Sicurezza") {
            SettingsRow(icon: "checkmark.shield.fill", title: "Centro sicurezza", trailing: "Apri") {
                showSecurityCenter = true
            }
            divider
            SettingsRow(
                icon: Biometrics.icon,
                title: Biometrics.label,
                trailing: store.faceIDEnabled ? "Attivo" : "Disattivo"
            ) {
                toggleBiometrics()
            }
            divider
            SettingsRow(icon: "lock.rotation", title: "Cambia codice") {
                showChangePassword = true
            }
            divider
            // Rimosso: recupero password via email (server)
            divider
            SettingsRow(icon: "lock.square", title: "PIN pagamenti", trailing: store.hasPaymentPIN ? "Attivo" : "No") {
                showPaymentPin = true
            }
            divider
            SettingsRow(icon: "lock.badge.clock", title: "Blocco automatico", trailing: lockLabel) {
                store.setLockDelay(store.lockDelay == 0 ? 30 : (store.lockDelay == 30 ? 60 : (store.lockDelay == 60 ? 300 : 0)))
            }
            divider
            SettingsRow(icon: "eye.slash.fill", title: "Nascondi saldi", trailing: store.hideBalances ? "Sì" : "No") {
                store.toggleHidden()
            }
            divider
            Toggle(isOn: Binding(
                get: { store.screenshotNotice },
                set: { store.setScreenshotNotice($0) }
            )) {
                HStack(spacing: 12) {
                    Image(systemName: "camera.viewfinder")
                        .font(.pro(15, .regular))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                    Text("Avviso screenshot")
                        .font(.pro(14, .medium))
                        .foregroundStyle(Palette.text)
                }
            }
            .tint(Palette.accent)
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private var ownerCard: some View {
        if store.profile.isOwner {
            SettingsCard(title: "Owner") {
                SettingsRow(icon: "megaphone.fill", title: "Messaggio agli utenti", trailing: "News") {
                    showOwnerNews = true
                }
            }
        }
    }

    private var appearanceCard: some View {
        let hasBackground = store.backgroundImage != nil
        return SettingsCard(title: "Aspetto") {
            HStack(spacing: 12) {
                Image(systemName: "paintpalette.fill")
                    .font(.pro(15, .regular))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 24)
                ColorPicker("Colore di accento e bordi", selection: Binding(
                    get: { store.accentColorValue },
                    set: { store.setAccentColor($0) }
                ), supportsOpacity: false)
                .font(.pro(14, .medium))
                .foregroundStyle(Palette.text)
            }
            .padding(.vertical, 10)

            HStack(spacing: 10) {
                ForEach(Array(accentPresets.enumerated()), id: \.offset) { _, preset in
                    Button {
                        store.setAccentColor(Color(hex: preset.1))
                        Haptics.tap()
                    } label: {
                        Circle()
                            .fill(Color(hex: preset.1))
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle().strokeBorder(
                                    Color.white.opacity(store.accentHex == preset.1 ? 0.95 : 0.18),
                                    lineWidth: store.accentHex == preset.1 ? 2 : 1
                                )
                            )
                            .overlay {
                                if store.accentHex == preset.1 {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundStyle(Color(hex: 0x1B1B1F))
                                }
                            }
                    }
                    .buttonStyle(ABTPressableStyle())
                    .accessibilityLabel(preset.0)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 10)

            divider
            VStack(alignment: .leading, spacing: 8) {
                Text("Tema")
                    .font(.pro(12, .medium))
                    .foregroundStyle(Palette.textSecondary)
                Picker("Tema", selection: Binding(
                    get: { store.themeMode },
                    set: { store.setThemeMode($0) }
                )) {
                    Text("Scuro").tag(0)
                    Text("Nero").tag(1)
                    Text("Chiaro").tag(2)
                }
                .pickerStyle(.segmented)
            }
            .padding(.vertical, 10)
            divider
            PhotosPicker(selection: $backgroundItem, matching: .images) {
                HStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.pro(15, .regular))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Sfondo personalizzato")
                            .font(.pro(14, .medium))
                            .foregroundStyle(Palette.text)
                        Text(hasBackground ? "Immagine attiva" : "Nessuna immagine")
                            .font(.pro(10, .regular))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.pro(11, .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.vertical, 10)
            }
            if hasBackground {
                divider
                Button {
                    store.setBackgroundImage(nil)
                    backgroundItem = nil
                } label: {
                    Text("Rimuovi sfondo")
                        .font(.pro(13, .semibold))
                        .foregroundStyle(Palette.negative)
                }
                .padding(.vertical, 10)
            }
        }
    }

    private var subscriptionCard: some View {
        SettingsCard(title: "Abbonamento") {
            SettingsRow(
                icon: subs.effective.icon,
                title: "Piano \(subs.effective.title)",
                trailing: subs.ownerUnlocked ? "OWNER" : "Gestisci",
                subtitle: subs.ownerUnlocked ? "Owner: Max sbloccato in automatico" : subs.effective.tagline
            ) {
                showPlans = true
            }
        }
    }

    private var mcpSubtitle: String {
        let raw = UserDefaults.standard.string(forKey: "abt.mcp.url") ?? ""
        guard !raw.isEmpty else { return "Collega i tuoi server e i loro tool" }
        return URL(string: raw)?.host ?? "Server configurato"
    }

    private var labCard: some View {
        SettingsCard(title: "ABT Lab") {
            SettingsRow(icon: "flask.fill", title: "Apri ABT Lab", subtitle: "\(LabCatalog.total) funzioni sperimentali, offline") {
                showLab = true
            }
            divider
            SettingsRow(icon: "point.3.connected.trianglepath.dotted", title: "Connettori MCP", subtitle: mcpSubtitle) {
                showMCP = true
            }
        }
    }

    private var cacheCard: some View {
        SettingsCard(title: "Cache e spazio") {
            SettingsRow(icon: "internaldrive.fill", title: "Gestisci cache e spazio", subtitle: "Memoria temporanea rigenerabile") {
                showCache = true
            }
        }
    }

    private var proCard: some View {
        SettingsCard(title: "ABT Pro") {
            SettingsRow(icon: "creditcard.and.123", title: "Apri ABT Pro", subtitle: "Terminale, BIN, ricevute, report e analytics") {
                showPro = true
            }
        }
    }

    private var preferencesCard: some View {
        SettingsCard(title: "Preferenze") {
            SettingsRow(
                icon: "dollarsign.circle.fill",
                title: "Valuta",
                trailing: Fmt.code.uppercased()
            ) {
                showCurrency = true
            }
            divider
            SettingsRow(icon: "function", title: "Metodo costi", trailing: store.costMethod.label) {
                let all = CostMethod.allCases
                if let index = all.firstIndex(of: store.costMethod) {
                    store.setCostMethod(all[(index + 1) % all.count])
                }
            }
            divider
            SettingsRow(icon: "globe", title: "Lingua", trailing: languageLabel) {
                showLanguage = true
            }
            divider
            SettingsRow(icon: "percent", title: "Costo conversione", trailing: String(format: "%.2f%%", store.conversionFeePercent)) {
                let steps: [Double] = [0, 0.25, 0.5, 1, 1.5]
                let index = steps.firstIndex(of: store.conversionFeePercent) ?? 0
                store.setConversionFee(steps[(index + 1) % steps.count])
            }
            divider
            HStack(spacing: 12) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.pro(15, .regular))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Cambi")
                        .font(.pro(14, .medium))
                        .foregroundStyle(Palette.text)
                    Text(ratePreview)
                        .font(.pro(10, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Text(Fmt.refreshLabel(store.fxUpdated))
                    .font(.pro(11, .regular))
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(.vertical, 12)
            divider
            HStack(spacing: 12) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.pro(15, .regular))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 24)
                Text("Aggiornamento prezzi")
                    .font(.pro(14, .medium))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text("60 s")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(.vertical, 12)
            divider
            Toggle(isOn: Binding(
                get: { store.dailySummary },
                set: { store.setDailySummary($0)
            }) ) {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge")
                        .font(.pro(15, .regular))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Riepilogo giornaliero")
                            .font(.pro(14, .medium))
                            .foregroundStyle(Palette.text)
                        Text("Notifica locale alle 21:00")
                            .font(.pro(10, .regular))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
            }
            .tint(Palette.accent)
            .padding(.vertical, 8)
            divider
            Toggle(isOn: Binding(
                get: { Haptics.enabled },
                set: { Haptics.enabled = $0 }
            )) {
                HStack(spacing: 12) {
                    Image(systemName: "hand.tap")
                        .font(.pro(15, .regular))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                    Text("Feedback aptico")
                        .font(.pro(14, .medium))
                        .foregroundStyle(Palette.text)
                }
            }
            .tint(Palette.accent)
            .padding(.vertical, 8)
            divider
            SettingsRow(icon: "speaker.wave.2.fill", title: "Suoni UI", trailing: UISound.current.label) {
                showSounds = true
            }
            divider
            Toggle(isOn: Binding(
                get: { store.newsNotificationsEnabled },
                set: { store.setNewsNotifications($0)
            }) ) {
                HStack(spacing: 12) {
                    Image(systemName: "newspaper")
                        .font(.pro(15, .regular))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Notifiche news")
                            .font(.pro(14, .medium))
                            .foregroundStyle(Palette.text)
                        Text("Nuovi articoli dalle fonti RSS")
                            .font(.pro(10, .regular))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
            }
            .tint(Palette.accent)
            .padding(.vertical, 8)
        }
    }

    private var dataCard: some View {
        SettingsCard(title: "Dati") {
            SettingsRow(icon: "wrench.and.screwdriver.fill", title: "Strumenti portafoglio") {
                showPortfolioTools = true
            }
            divider
            SettingsRow(icon: "chart.line.uptrend.xyaxis", title: "Trading e mercati") {
                showTradingTools = true
            }
            divider
            SettingsRow(icon: "person.3.fill", title: "Social") {
                showSocialTools = true
            }
            divider
            SettingsRow(icon: "trash.fill", title: "Svuota portafoglio", trailing: "\(store.positions.count) asset") {
                showClearPortfolio = true
                Haptics.warning()
            }
            divider
            SettingsRow(icon: "trash.slash", title: "Gestisci dati") {
                showDataManagement = true
            }
            divider
            SettingsRow(icon: "person.2.fill", title: "Cerca utenti") {
                showUsers = true
            }
            divider
            SettingsRow(icon: "globe.europe.africa.fill", title: "Classifica globale", trailing: globalRankingEnabled ? "Attiva" : "No") {
                showGlobalRanking = true
            }
            divider
            SettingsRow(icon: "server.rack", title: "Server e sincronizzazione", trailing: serverStatus.summary,
                        subtitle: "Cloud gratuito: annunci, classifica, backup") {
                showServer = true
            }
            divider
            SettingsRow(icon: "wave.3.right", title: "Pagamenti", trailing: "\(store.payments.count)") {
                showPayments = true
            }
            divider
            SettingsRow(icon: "chart.pie", title: "Allocazione target") {
                showAllocation = true
            }
            divider
            SettingsRow(icon: "lock.doc", title: "Backup cifrato") {
                showBackup = true
            }
            divider
            SettingsRow(icon: "link", title: "Indirizzi collegati", trailing: "\(store.watchAddresses.count)") {
                showWatch = true
            }
            divider
            SettingsRow(icon: "bell", title: "Avvisi di prezzo", trailing: "\(store.priceAlerts.count)") {
                showAlerts = true
            }
            divider
            SettingsRow(icon: "bell.and.waves.left.and.right.fill", title: "Stato notifiche", trailing: "\(store.priceAlerts.filter { $0.enabled }.count)") {
                showNotifications = true
            }
            divider
            SettingsRow(icon: "chart.pie", title: "Posizioni", trailing: "\(store.positions.count)") {
                dismiss()
            }
            divider
            SettingsRow(icon: "square.and.arrow.up", title: "Esporta CSV") {
                exportCSV()
            }
            divider
            SettingsRow(icon: "doc.richtext", title: "Esporta report PDF") {
                exportPDF()
            }
            divider
            SettingsRow(icon: "square.and.arrow.down", title: "Importa CSV") {
                showImporter = true
            }
        }
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ABTLogoMark(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ABT Vault")
                        .font(.pro(14, .semibold))
                        .foregroundStyle(Palette.text)
                }
                Spacer()
            }
            Text("Portafoglio crittografico. Prezzi e grafici: CoinGecko. Saldi degli indirizzi: Blockstream, Blockscout e RPC pubblico Solana.")
                .font(.pro(11, .regular))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Divider().overlay(Palette.stroke)
            Button {
                showEducation = true
            } label: {
                Text("Guida, tasse e glossario")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                showPrivacy = true
            } label: {
                Text("Privacy")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                NotificationCenter.default.post(name: .abtShowTour, object: nil)
                dismiss()
            } label: {
                Text("Rivedi il tour")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
            Divider().overlay(Palette.stroke)
            Button {
                showDeleteAccount = true
                Haptics.warning()
            } label: {
                Text("Elimina account")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.negative)
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                showDisconnect = true
                Haptics.tap()
            } label: {
                Text("Disconnetti")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.negative)
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                showCredits = true
            } label: {
                Text("Crediti riservati · © 2026 ABT Vault")
                    .font(.pro(12, .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(16)
        .abtCard()
    }

    // MARK: Account

    /// Elimina account e dati locali, incluso il backup sul server.
    private func deleteAccount() {
        Task {
            await ServerAccountBackup.delete(store: store)
            AccountSyncService.forgetToken()
            store.resetAll()
            dismiss()
            Haptics.success()
        }
    }

    /// Scollega questo dispositivo: il backup sul server resta disponibile.
    private func disconnect() {
        AccountSyncService.forgetToken()
        store.resetAll()
        dismiss()
        Haptics.success()
    }

    private var languageLabel: String {
        L10n.label(for: store.language)
    }

    private var ratePreview: String {
        if Fmt.code.lowercased() == "usd" {
            return "1 USD = 1 USD"
        }
        let rate = CurrencyService.shared.rate(for: Fmt.code)
        return "1 USD = " + Fmt.currency(rate, code: Fmt.code, decimals: rate >= 100 ? 2 : 4)
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private var lockLabel: String {
        switch store.lockDelay {
        case 0: return "Immediato"
        case 30: return "30 s"
        case 60: return "1 min"
        default: return "\(store.lockDelay / 60) min"
        }
    }

    private func exportCSV() {
        exportURL = ExportService.csvFile(store: store)
        showShare = exportURL != nil
    }

    private func exportPDF() {
        exportURL = ExportService.pdfFile(store: store)
        showShare = exportURL != nil
    }

    private func importCSV(_ url: URL) {
        let secured = url.startAccessingSecurityScopedResource()
        defer { if secured { url.stopAccessingSecurityScopedResource() } }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            importMessage = "File non leggibile."
            return
        }
        let iso = ISO8601DateFormatter()
        var importedPositions = 0
        var importedCash = 0
        var skipped = 0

        // Prima passata: aggrega le righe "posizione" dello stesso simbolo,
        // perché il CSV può contenere più card per asset con valori diversi.
        // Invece di creare una card per riga, le sommiamo in un'unica posizione.
        struct AggregatedPosition {
            var symbol: String
            var amount: Double
            var costBasis: Double
            var note: String
            var date: Date
        }
        var aggregated: [String: AggregatedPosition] = [:]
        var cashRows: [(Double, String)] = []

        for (index, line) in text.split(separator: "\n").enumerated() {
            if index == 0 { continue }
            let fields = parseCSVLine(String(line))
            guard fields.count >= 5 else {
                skipped += 1
                continue
            }
            let type = fields[0].trimmingCharacters(in: .whitespaces).lowercased()
            let date = iso.date(from: fields[1].trimmingCharacters(in: .whitespaces)) ?? Date()
            let symbol = fields[2].trimmingCharacters(in: .whitespaces).uppercased()
            let amount = Double(fields[3].trimmingCharacters(in: .whitespaces)) ?? 0
            let cost = Double(fields[4].trimmingCharacters(in: .whitespaces)) ?? 0
            let note = fields.count > 5 ? fields[5] : ""

            if type == "contanti" {
                if amount != 0 {
                    cashRows.append((amount, note.isEmpty ? "Import CSV" : note))
                } else {
                    skipped += 1
                }
            } else if type == "posizione" {
                guard amount > 0 else {
                    skipped += 1
                    continue
                }
                var entry = aggregated[symbol] ?? AggregatedPosition(
                    symbol: symbol,
                    amount: 0,
                    costBasis: 0,
                    note: note.isEmpty ? "Import CSV" : note,
                    date: date
                )
                // Somma gli importi; il costo è la somma dei costi dichiarati.
                entry.amount += amount
                entry.costBasis += cost
                aggregated[symbol] = entry
            } else {
                skipped += 1
            }
        }

        // Seconda passata: crea una posizione reale per ogni symbol aggregato.
        for (symbol, entry) in aggregated {
            guard let coin = store.coins.first(where: { $0.symbolUpper == symbol }) else {
                skipped += 1
                continue
            }
            store.addPosition(
                coin: coin,
                amount: entry.amount,
                costBasis: entry.costBasis,
                date: entry.date,
                note: entry.note
            )
            importedPositions += 1
        }

        for (amount, note) in cashRows {
            store.addCash(amount, note: note)
            importedCash += 1
        }

        importMessage = "Importate \(importedPositions) posizioni (aggregate) e \(importedCash) voci di liquidità. Righe saltate: \(skipped)."
        Haptics.success()
    }

    private func parseCSVLine(_ line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        var inQuotes = false
        for character in line {
            if character == "\"" {
                inQuotes.toggle()
                continue
            }
            if character == "," && !inQuotes {
                fields.append(current)
                current = ""
                continue
            }
            current.append(character)
        }
        fields.append(current)
        return fields
    }

    private func toggleBiometrics() {
        if !Biometrics.available {
            biometricMessage = "Questo dispositivo non ha \(Biometrics.label) configurato. Puoi comunque usare il codice a 6 cifre."
            return
        }
        if store.faceIDEnabled {
            store.setFaceIDEnabled(false)
            return
        }
        Task {
            let success = await Biometrics.authenticate(reason: "Attiva \(Biometrics.label) per ABT Vault")
            if success {
                store.setFaceIDEnabled(true)
                Haptics.success()
            } else {
                biometricMessage = "Autenticazione non riuscita: \(Biometrics.label) non è stato attivato."
            }
        }
    }
}

// MARK: - Edit profile

struct EditProfileView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var profileStyle = ProfileStyleStore.shared
    @State private var showStudio = false

    @State private var username = ""
    @State private var email = ""
    @State private var tag = ""
    @State private var tagColor: UInt32 = 0xFF3B30
    @State private var pickerItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var error: String?

    private var tagColors: [UInt32] {
        return [0xFF3B30, 0xFFB300, 0x0A84FF, 0x30D158, 0xBF5AF2]
    }

    var body: some View {
        let avatarImage = image ?? store.avatar
        let initials = store.initials
        let avatarFrame = profileStyle.frame
        return SheetShell(title: "Modifica profilo", subtitle: "Nome, email e tag") {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            CosmeticAvatar(image: avatarImage, initials: initials, size: 96, frame: avatarFrame)
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: "camera.fill")
                                        .font(.pro(11, .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 28, height: 28)
                                        .background(Palette.accent, in: Circle())
                                        .overlay(Circle().stroke(Palette.bg, lineWidth: 2))
                                }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Nome utente")
                            .font(.pro(12, .medium))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("", text: $username)
                            .font(.pro(15, .medium))
                            .foregroundStyle(Palette.text)
                            .textInputAutocapitalization(.words)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Email")
                            .font(.pro(12, .medium))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("", text: $email, prompt: Text("La tua email").foregroundStyle(Palette.textTertiary))
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.pro(15, .medium))
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }

                    if store.profile.isOwner {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 6) {
                                Text("Tag del profilo")
                                    .font(.pro(12, .medium))
                                    .foregroundStyle(Palette.textSecondary)
                                OwnerTagBadge(text: tag.isEmpty ? "OWNER" : tag)
                            }
                            TextField("", text: $tag, prompt: Text("OWNER").foregroundStyle(Palette.textTertiary))
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .font(.pro(15, .semibold))
                                .foregroundStyle(Palette.text)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 13)
                                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color(hex: 0xFF3B30), lineWidth: 1))
                            HStack(spacing: 8) {
                                ForEach(tagColors, id: \.self) { hex in
                                    Button {
                                        store.setOwnerTagColor(hex)
                                        tagColor = hex
                                        Haptics.tap()
                                    } label: {
                                        Circle()
                                            .fill(Color(hex: hex))
                                            .frame(width: 24, height: 24)
                                            .overlay(
                                                Circle().stroke(Color.white.opacity(tagColor == hex ? 0.9 : 0.2), lineWidth: tagColor == hex ? 2 : 1)
                                            )
                                    }
                                    .buttonStyle(ABTPressableStyle())
                                }
                            }
                            Text("Il tag è visibile a tutti gli utenti del tuo profilo.")
                                .font(.pro(10, .regular))
                                .foregroundStyle(Palette.textTertiary)
                            Toggle(isOn: Binding(
                                get: { store.showsOwnerTag },
                                set: { value in
                                    store.setOwnerTagVisible(value)
                                    Haptics.tap()
                                }
                            )) {
                                Text("Mostra il tag sul profilo")
                                    .font(.pro(12, .medium))
                                    .foregroundStyle(Palette.text)
                            }
                            .tint(Palette.accent)
                        }
                    }

                    Button {
                        showStudio = true
                        Haptics.tap()
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: "paintbrush.pointed.fill")
                                .font(.pro(12, .semibold))
                                .foregroundStyle(Palette.accentBright)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("Studio del profilo", "Profile studio"))
                                    .font(.pro(12.5, .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(L10n.t("Cornici, sfondi, nome e titoli da sbloccare", "Frames, backdrops, name and titles to unlock"))
                                    .font(.pro(9.5, .regular))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.pro(10, .bold))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .padding(12)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }
                    .buttonStyle(ABTPressableStyle())

                    if let error = error {
                        InlineBanner(kind: .error, message: error)
                    }

                    Button("Salva") {
                        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard name.count >= 2 else {
                            error = "Il nome deve avere almeno 2 caratteri."
                            return
                        }
                        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        if !cleanEmail.isEmpty && !cleanEmail.contains("@") {
                            error = "Inserisci un indirizzo email valido."
                            return
                        }
                        store.updateUsername(name)
                        store.updateEmail(cleanEmail)
                        if !tag.isEmpty {
                            store.setOwnerTagColor(tagColor)
                            store.updateOwnerTag(tag)
                        }
                        if let image = image {
                            store.saveAvatar(image)
                        }
                        Haptics.success()
                        dismiss()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showStudio) {
            NavigationStack {
                ProfileStudioView()
                    .environmentObject(store)
            }
        }
        .onAppear {
            username = store.profile.username
            email = store.profile.email
            tag = store.ownerTag
            tagColor = store.ownerTagColorHex
        }
        .onChange(of: pickerItem) { _, item in
            guard let item = item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let loaded = UIImage(data: data) {
                    image = loaded
                }
            }
        }
    }
}

// MARK: - Change password

struct ChangePasswordView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var current = ""
    @State private var newPassword = ""
    @State private var confirm = ""
    @State private var error: String?

    var body: some View {
        SheetShell(title: "Cambia codice", subtitle: "Serve il codice attuale") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    secureField("Codice attuale", $current)
                    secureField("Nuovo codice a 6 cifre", $newPassword)
                    secureField("Conferma nuovo codice", $confirm)

                    if let error = error {
                        InlineBanner(kind: .error, message: error)
                    }

                    Button("Aggiorna codice") {
                        guard newPassword.count == 6, newPassword.allSatisfy({ $0.isNumber }) else {
                            error = "Il nuovo codice deve avere esattamente 6 cifre."
                            return
                        }
                        guard newPassword == confirm else {
                            error = "I codici non coincidono."
                            return
                        }
                        if store.changePassword(current: current, new: newPassword) {
                            Haptics.success()
                            dismiss()
                        } else {
                            error = "Codice attuale errato."
                            Haptics.warning()
                        }
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Text("Il codice è salvato come hash SHA-256 con salt nel Portachiavi di iOS e non lascia il dispositivo.")
                        .font(.pro(10, .regular))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }

    private func secureField(_ title: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.pro(12, .medium))
                .foregroundStyle(Palette.textSecondary)
            SecureField("", text: text, prompt: Text("••••••").foregroundStyle(Palette.textTertiary))
                .keyboardType(.numberPad)
                .font(.proMono(20, .bold))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                .onChange(of: text.wrappedValue) { _, value in
                    let filtered = String(value.filter { $0.isNumber }.prefix(6))
                    if filtered != value { text.wrappedValue = filtered }
                }
        }
    }
}