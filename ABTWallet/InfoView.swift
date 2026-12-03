import SwiftUI

struct InfoView: View {
    enum Page {
        case education, privacy, credits, whatsNew

        var title: String {
            switch self {
            case .education: return "Guida"
            case .privacy: return "Privacy"
            case .credits: return "Crediti"
            case .whatsNew: return "Novità"
            }
        }

        var subtitle: String {
            switch self {
            case .education: return "Tasse, sicurezza e glossario"
            case .privacy: return "Quali dati escono dal dispositivo"
            case .credits: return "Fonti, tecnologie e diritti"
            case .whatsNew: return "Cosa è cambiato in questa versione"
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
                    case .whatsNew: whatsNewContent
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
                text: "Le cripto vanno dichiarate nel quadro RW del modello Redditi. Le plusvalenze sopra la soglia annua sono tassate al 26%: conserva date, importi e documenti di ogni operazione. ABT Vault produce un CSV utile come promemoria, ma non è un documento fiscale: verifica con un commercialista."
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

    private var whatsNewContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            article(
                title: "Profilo",
                text: "Cornici, sfondi, stili del nome, titoli e il nuovo alone avatar sono ora divisi in categorie: scegli la sezione in alto e vedi subito tutte le varianti, con l'etichetta NUOVO sulle novità."
            )
            article(
                title: "Mercati",
                text: "I filtri si aprono solo quando servono, con il numero di filtri attivi sempre visibile. Le borse risultano chiuse anche nei giorni di festa."
            )
            article(
                title: "Privacy e dati",
                text: "Il backup cloud è disattivato per impostazione predefinita e la pagina Privacy spiega cosa viene copiato quando lo attivi. Il contesto del wallet non viene inviato all'AI senza il tuo consenso."
            )
            article(
                title: "Lingue e formato",
                text: "Le lingue completamente tradotte sono italiano, inglese, spagnolo, francese e tedesco. Importi e percentuali seguono i separatori della lingua scelta, e i testi si adattano alla dimensione del testo di iOS."
            )
            article(
                title: "Più leggera",
                text: "Le scritture CJK, araba e devanagari usano i font di sistema: l'app scarica circa 50 MB in meno."
            )
        }
    }

    private var privacyContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            article(
                title: "Dati e backup",
                text: "Profilo, posizioni, liquidità, indirizzi, avvisi e impostazioni restano nella memoria dell'app. Il codice a 6 cifre è un hash SHA-256 con salt nel Portachiavi iOS. Il backup cloud è disattivato per impostazione predefinita: se lo attivi da Impostazioni → Server, profilo e portafoglio vengono copiati sul server dell'app per il ripristino su un altro dispositivo. Puoi disattivarlo o cancellare il backup in qualsiasi momento."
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
                text: "“Elimina account” cancella profilo, portafoglio e carte da questo iPhone e, se hai attivato il backup cloud, anche la copia sul server: non è reversibile. “Disconnetti” elimina i dati solo da questo iPhone; se il backup cloud è attivo, la copia resta sul server e puoi rientrare con “Ho già un account”."
            )
        }
    }

    private var creditsContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            article(
                title: "ABT Vault",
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
                text: "© 2026 ABT Vault. Tutti i diritti riservati. “ABT Vault” e il logo sono marchi del progetto. Le librerie di terze parti appartengono ai rispettivi titolari."
            )
            Text(versionText)
                .font(.pro(10, .regular))
                .foregroundStyle(Palette.textTertiary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 4)
        }
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "ABT Vault \(short) (\(build))"
    }

    private func article(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.pro(14, .semibold))
                .foregroundStyle(Palette.text)
            Text(text)
                .font(.pro(12, .regular))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .abtCard()
    }
}
