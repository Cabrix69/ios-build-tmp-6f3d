import SwiftUI

// MARK: - Hub ABT Pro

struct ProHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subs = SubscriptionStore.shared
    @State private var showPlans = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    if subs.canUse(.pro) {
                        metrics
                        paymentsSection
                        identitySection
                        securitySection
                        toolsSection
                        appleSection
                        intelligenceSection
                        reportingSection
                        designSection
                        proFooter
                    } else {
                        PlanLockView(
                            required: .pro,
                            title: "ABT Pro richiede il piano Pro",
                            message: "Terminale, BIN, OCR ricevute, report PDF e analytics sono inclusi nei piani Pro e Max. Il piano Free resta per il portafoglio e i pagamenti base."
                        ) {
                            showPlans = true
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 34)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle("ABT Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .font(.pro(12, .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
            }
        }
        .sheet(isPresented: $showPlans) {
            PlansView()
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            Image(ProArt.hero(1))
                .resizable()
                .scaledToFill()
                .frame(height: 178)
                .clipped()
            LinearGradient(
                colors: [.black.opacity(0.05), .black.opacity(0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(alignment: .leading, spacing: 6) {
                Text("ABT PRO")
                    .font(.proMono(10, .bold))
                    .tracking(2.4)
                    .foregroundStyle(.white.opacity(0.8))
                Text("Strumenti da banca,\nsul tuo iPhone")
                    .font(.pro(24, .bold))
                    .foregroundStyle(.white)
                    .lineSpacing(-2)
                Text("BIN, ricevute, report e circuiti · 100% offline")
                    .font(.pro(11, .medium))
                    .foregroundStyle(.white.opacity(0.72))
            }
            .padding(16)
        }
        .frame(height: 178)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var metrics: some View {
        HStack(spacing: 10) {
            ProMetric(label: "Patrimonio", value: store.hideBalances ? "••••" : Fmt.fiat(store.totalValue), tint: Palette.text)
            ProMetric(label: "Liquidità", value: store.hideBalances ? "••••" : Fmt.fiat(store.cashBalance), tint: Palette.positive)
            ProMetric(label: "Pagamenti", value: "\(store.payments.count)", tint: Palette.accentBright)
        }
    }

    private var paymentsSection: some View {
        ProSection(title: "Pagamenti", subtitle: "Circuiti, autorizzazioni e ricevute") {
            NavigationLink { ProCheckoutView() } label: {
                ProToolRow(icon: "creditcard.and.123", title: "Terminale Pro",
                           subtitle: "Autorizzazione in 4 fasi sul circuito scelto",
                           badge: "LIVE", tint: Color(hex: 0x2D6BFF))
            }
            divider
            NavigationLink { ProReceiptView() } label: {
                ProToolRow(icon: "doc.text.viewfinder", title: "Scansiona ricevuta",
                           subtitle: "OCR on-device, importo e esercente automatici",
                           badge: "OCR", tint: Palette.positive)
            }
            divider
            NavigationLink { ProVisionView() } label: {
                ProToolRow(icon: "camera.macro", title: "Riconoscimento visivo",
                           subtitle: "Core ML propone la categoria dalla foto",
                           badge: "AI", tint: Color(hex: 0x8B5CF6))
            }
            divider
            NavigationLink { ProBINView() } label: {
                ProToolRow(icon: "shield.lefthalf.filled", title: "BIN Intelligence",
                           subtitle: "Banca, paese e tipo da 6 cifre",
                           badge: "26 MB", tint: Color(hex: 0xF2542D))
            }
        }
    }

    private var identitySection: some View {
        ProSection(title: "Bonifici", subtitle: "SEPA, IBAN e sportelli") {
            NavigationLink { ProIBANView() } label: {
                ProToolRow(icon: "checkmark.shield.fill", title: "IBAN & BIC",
                           subtitle: "Checksum mod-97, paese e banca emittente",
                           badge: "SEPA", tint: Color(hex: 0x1E9E6A))
            }
            divider
            NavigationLink { ProBatchPayoutView() } label: {
                ProToolRow(icon: "list.bullet.rectangle", title: "Pagamenti in blocco",
                           subtitle: "Più bonifici validati ed eseguiti insieme",
                           badge: "CSV", tint: Color(hex: 0x2D6BFF))
            }
            divider
            NavigationLink { ProATMView() } label: {
                ProToolRow(icon: "mappin.and.ellipse", title: "Sportelli & ATM",
                           subtitle: "Database città mondiale offline",
                           badge: "OFF", tint: Color(hex: 0xE0A030))
            }
        }
    }

    private var securitySection: some View {
        ProSection(title: "Sicurezza", subtitle: "Codici, documenti, rimborsi") {
            NavigationLink { ProTOTPView() } label: {
                ProToolRow(icon: "lock.shield.fill", title: "Autenticatore TOTP",
                           subtitle: "Codici a 6 cifre generati on-device",
                           badge: "2FA", tint: Color(hex: 0x8B5CF6))
            }
            divider
            NavigationLink { ProDocVaultView() } label: {
                ProToolRow(icon: "folder.fill.badge.plus", title: "Archivio documenti",
                           subtitle: "Scansione e ricerca nel testo con Vision",
                           badge: "OCR", tint: Palette.positive)
            }
            divider
            NavigationLink { ProRefundView() } label: {
                ProToolRow(icon: "arrow.uturn.backward.circle.fill", title: "Rimborsi",
                           subtitle: "Storni con ripristino del saldo",
                           badge: "\(store.payments.count)", tint: Color(hex: 0xF2542D))
            }
        }
    }

    private var toolsSection: some View {
        ProSection(title: "Strumenti", subtitle: "Codici e link") {
            NavigationLink { ProMCCView() } label: {
                ProToolRow(icon: "number.square.fill", title: "Catalogo MCC",
                           subtitle: "Categorie esercente delle reti di pagamento",
                           badge: "MCC", tint: Color(hex: 0x2FA4D8))
            }
            divider
            NavigationLink { ProBINBatchView() } label: {
                ProToolRow(icon: "square.stack.3d.up.fill", title: "BIN in blocco",
                           subtitle: "Verifica più carte in una sola analisi",
                           badge: "MAX 20", tint: Color(hex: 0xF2542D))
            }
            divider
            NavigationLink { ProPayLinkView() } label: {
                ProToolRow(icon: "qrcode", title: "Link di pagamento",
                           subtitle: "QR con importo e causale",
                           badge: "QR", tint: Color(hex: 0x1E9E6A))
            }
            divider
            NavigationLink { ProPostalView() } label: {
                ProToolRow(icon: "envelope.fill", title: "CAP del mondo",
                           subtitle: "Un milione di codici postali offline",
                           badge: "WORLD", tint: Color(hex: 0x2FA4D8))
            }
            divider
            NavigationLink { ProScriptsView() } label: {
                ProToolRow(icon: "textformat", title: "Lingue e scritture",
                           subtitle: "Giapponese, cinese, coreano, arabo, hindi",
                           badge: "FONT", tint: Color(hex: 0xE0A030))
            }
            divider
            NavigationLink { ProSecurityScoreView() } label: {
                ProToolRow(icon: "shield.checkered", title: "Punteggio sicurezza",
                           subtitle: "Controlla la configurazione dell'app",
                           badge: "AUDIT", tint: Color(hex: 0x8B5CF6))
            }
        }
    }

    private var appleSection: some View {
        ProSection(title: "Ecosistema Apple", subtitle: subs.canUse(.max) ? "Integrazioni native" : "Incluso nel piano Max") {
            if subs.canUse(.max) {
                NavigationLink { AppleEcosystemView() } label: {
                    ProToolRow(icon: "calendar", title: "Calendario e Promemoria",
                               subtitle: "Eventi e scadenze con avvisi",
                               badge: "NATIVO", tint: Color(hex: 0x2D6BFF))
                }
                divider
                NavigationLink { AppleEcosystemView() } label: {
                    ProToolRow(icon: "mic.fill", title: "Voce, dettatura e Siri",
                               subtitle: "Dettatura on-device e lettura saldo",
                               badge: "AUDIO", tint: Color(hex: 0x1E9E6A))
                }
                divider
                NavigationLink { AppleEcosystemView() } label: {
                    ProToolRow(icon: "map.fill", title: "Mappe, Messaggi, Email, Stampa",
                               subtitle: "Condivisione e AirPrint del report",
                               badge: "SHARE", tint: Color(hex: 0xF2542D))
                }
            } else {
                Button {
                    showPlans = true
                } label: {
                    ProToolRow(icon: "crown.fill", title: "Sblocca l'Ecosistema Apple",
                               subtitle: "Calendario, contatti, voce, mappe, stampa",
                               badge: "MAX", tint: Color(hex: 0xFFB020))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var intelligenceSection: some View {
        ProSection(title: "Cambi", subtitle: "Valute reali con bandiere") {
            NavigationLink { ProFXView() } label: {
                ProToolRow(icon: "arrow.left.arrow.right", title: "Cambio valuta Pro",
                           subtitle: "Tassi aggiornati e conversione della liquidità",
                           badge: Fmt.code.uppercased(), tint: Color(hex: 0x1E9E6A))
            }
        }
    }

    private var reportingSection: some View {
        ProSection(title: "Report", subtitle: "Grafici e documenti") {
            NavigationLink { ProAnalyticsView() } label: {
                ProToolRow(icon: "chart.xyaxis.line", title: "Analytics Pro",
                           subtitle: "Andamento, allocazione e spese per categoria",
                           badge: "CHART", tint: Color(hex: 0x8B5CF6))
            }
            divider
            NavigationLink { ProStatementView() } label: {
                ProToolRow(icon: "doc.richtext", title: "Estratto conto PDF",
                           subtitle: "Documento impaginato, pronto da condividere",
                           badge: "PDF", tint: Color(hex: 0xE0A030))
            }
        }
    }

    private var designSection: some View {
        ProSection(title: "Design", subtitle: "20 opere in alta risoluzione") {
            NavigationLink { ProArtView() } label: {
                ProToolRow(icon: "photo.on.rectangle.angled", title: "Studio grafico",
                           subtitle: "Sfondi e carta Pro con opere incluse",
                           badge: "20", tint: Color(hex: 0xEC4899))
            }
        }
    }

    private var proFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Fonti e licenze")
                .font(.pro(11, .semibold))
                .foregroundStyle(Palette.text)
            Text("BIN: bin-list-data (CC-BY-4.0) · Icone crypto: cryptocurrency-icons (MIT) · Font: IBM Plex e JetBrains Mono (OFL) · Bandiere: flagcdn.")
                .font(.pro(9.5))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }

    private var divider: some View {
        Rectangle()
            .fill(Palette.stroke.opacity(0.5))
            .frame(height: 0.6)
            .padding(.leading, 44)
    }
}

struct ProSection<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.pro(13, .semibold))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text(subtitle)
                    .font(.pro(9.5))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 2)
            VStack(spacing: 0) { content() }
                .padding(.vertical, 4)
                .abtCard()
        }
    }
}

struct ProToolRow: View {
    let icon: String
    let title: String
    let subtitle: String
    var badge: String? = nil
    var tint: Color = Palette.accent

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(tint.opacity(0.16))
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.pro(13, .semibold))
                    .foregroundStyle(Palette.text)
                Text(subtitle)
                    .font(.pro(10))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            if let badge {
                Text(badge)
                    .font(.proMono(8, .bold))
                    .tracking(0.4)
                    .foregroundStyle(tint)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(tint.opacity(0.14), in: Capsule())
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

struct ProMetric: View {
    let label: String
    let value: String
    var tint: Color = Palette.text

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(.proMono(8, .bold))
                .tracking(0.6)
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.proMono(13, .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .abtCard()
    }
}

struct ProHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.pro(20, .bold))
                .foregroundStyle(Palette.text)
            Text(subtitle)
                .font(.pro(11))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
