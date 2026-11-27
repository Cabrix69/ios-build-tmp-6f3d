import SwiftUI

struct InfoView: View {
    enum Page {
        case education, privacy, credits

        var title: String {
            switch self {
            case .education: return "Guida"
            case .privacy: return "Privacy"
            case .credits: return "Crediti"
            }
        }

        var subtitle: String {
            switch self {
            case .education: return "Tasse, sicurezza e glossario"
            case .privacy: return "Quali dati escono dal dispositivo"
            case .credits: return "Fonti, tecnologie e diritti"
            }
        }
    }

    let page: Page

    var body: some View {
        SheetShell(title: page.title, subtitle: page.subtitle) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch page {
                    case .education: educationContent
                    case .privacy: privacyContent
                    case .credits: creditsContent
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
    }

    private var educationContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            article(
                title: "Tasse in Italia",
                text: "Le cripto vanno dichiarate nel quadro RW del modello Redditi. Le plusvalenze sopra la soglia annua sono tassate al 26%: conserva date, importi e documenti di ogni operazione. ABT Wallet produce un CSV utile come promemoria, ma non è un documento fiscale: verifica con un commercialista."
            )
            article(
                title: "Sicurezza",
                text: "Nessuna app legittima chiede la seed phrase: la seed serve solo a te per ripristinare un wallet. Diffida di link e messaggi che promettono rendimenti garantiti, controlla sempre l'indirizzo prima di inviare e usa l'autenticazione a due fattori sugli exchange."
            )
            article(
                title: "Glossario",
                text: "Blockchain: registro distribuito delle transazioni. Gas: costo di esecuzione sulla rete. Stablecoin: token ancorato a una valuta fiat. APY: rendimento annuo percentuale. Drawdown: calo massimo da un picco. Cost basis: costo totale di acquisto usato per calcolare le plusvalenze."
            )
            article(
                title: "Buone abitudini",
                text: "Registra subito ogni acquisto con data e importo reale, tieni una copia dei movimenti, separa liquidità e investimenti e controlla periodicamente la concentrazione del portafoglio."
            )
        }
    }

    private var privacyContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            article(
                title: "Dati salvati solo sul dispositivo",
                text: "Profilo, posizioni, liquidità, indirizzi, avvisi e impostazioni restano nella memoria dell'app. Il codice a 6 cifre è un hash SHA-256 con salt nel Portachiavi iOS. Non esiste un account cloud e nulla viene sincronizzato."
            )
            article(
                title: "Richieste di rete",
                text: "Prezzi e dati di mercato: CoinGecko. Prezzi spot ogni secondo: Binance. Cambi valuta: Coinbase e open.er-api. Saldi degli indirizzi: Blockstream (Bitcoin), Blockscout (Ethereum), RPC pubblico Solana. A questi servizi vengono inviati solo gli identificativi necessari (coin o indirizzo pubblico), mai il profilo o il codice."
            )
            article(
                title: "Notifiche e permessi",
                text: "Le notifiche degli avvisi sono locali e richiedono il permesso di iOS. Non vengono inviate a server esterni. Puoi revocare il permesso dalle Impostazioni di sistema."
            )
            article(
                title: "Cancellazione",
                text: "“Elimina account” cancella profilo, portafoglio, carte e backup sul server: non è reversibile. “Disconnetti” elimina i dati solo da questo iPhone e lascia il backup sul server, da cui puoi rientrare con “Ho già un account”."
            )
        }
    }

    private var creditsContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            article(
                title: "ABT Wallet",
                text: "Portafoglio crittografico per monitorare asset, liquidità e pagamenti."
            )
            article(
                title: "Fonti dati",
                text: "CoinGecko per mercati e grafici, Binance per i prezzi spot, Coinbase e open.er-api per i cambi, Blockstream per Bitcoin, Blockscout per Ethereum, RPC pubblico Solana per Solana."
            )
            article(
                title: "Tecnologie",
                text: "SwiftUI, Swift Charts, LocalAuthentication, Keychain, UserNotifications. Interfaccia e codice sviluppati per questo progetto."
            )
            article(
                title: "Crediti riservati",
                text: "© 2026 ABT Wallet. Tutti i diritti riservati. “ABT Wallet” e il logo sono marchi del progetto. Le librerie di terze parti appartengono ai rispettivi titolari."
            )
            Text(versionText)
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 4)
        }
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "ABT Wallet \(short) (\(build))"
    }

    private func article(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.text)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .abtCard()
    }
}
