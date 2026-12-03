# ABT Vault

Portafoglio iOS con pagamenti contactless, mercati, AI e un laboratorio di funzioni locali.

## Interfaccia

Il linguaggio visivo segue le wallet professionali: fondo grafite, superfici piatte
con bordi sottili, un solo accento lavanda e la famiglia **Inter** (JetBrains Mono per
numeri e codici). La navigazione principale è una barra inferiore a cinque destinazioni:
Portafoglio, Liquidità, Mercati, Carte e News. Colore di accento, tema e sfondo restano
personalizzabili da Impostazioni → Aspetto.

## Personalizzazione

Lo **Studio del profilo** raccoglie cornici per l'avatar (anche animate: pulsante,
rotante, cometa, scintille, nebulosa, cyber), sfondi animati (aurora, lava, neon,
galassia, ologramma e oro vivi), stili del nome (cromo, ologramma, fuoco, scintilla)
e titoli con badge colorati e animati per rarità (comune, raro, epico, leggendario
e mitico); il titolo personalizzato ha testo e icona scegliibili. I badge di ruolo
(OWNER, FONDATORE, ADMIN, CEO, MODERATORE, STAFF,
PARTNER) possono essere sbloccati solo dall'account owner. Gli altri cosmetici si
sbloccano con i traguardi del profilo; l'account owner li ha tutti disponibili.
Lo stile scelto compare nella home, nella card profilo e nel profilo pubblico, e
viaggia con il backup dell'account sul server. In Impostazioni → Aspetto si
scelgono accento, tema e sfondo.

## ABT Lab

**250 funzioni** in **25 gruppi**: **100 Free** in 10 gruppi e **150 Pro** in 15 gruppi.

Il numero qui sopra, il badge nella schermata Lab, il paywall e l'onboarding leggono tutti da
`LabCatalog.json`. Le **60 funzioni nuove** sono aperte una per una dalla matrice E2E.
Per aggiornare i testi dopo una modifica al catalogo:

```bash
python3 scripts/lab_catalog.py --write
python3 scripts/lab_catalog.py --check
```

| # | Gruppo | Accesso | Funzioni |
|---|--------|---------|----------|
| 1 | Pagamenti e incassi | Free | 10 |
| 2 | Console owner | Free | 10 |
| 3 | Sicurezza e privacy | Free | 10 |
| 4 | AI e connettori | Free | 10 |
| 5 | Budget e controllo spese | Free | 10 |
| 6 | Salute finanziaria | Free | 10 |
| 7 | Portafoglio e analisi | Pro | 10 |
| 8 | Carte e design | Pro | 10 |
| 9 | Social e community | Pro | 10 |
| 10 | Automazioni e assistente | Pro | 10 |
| 11 | Strumenti finanziari | Pro | 10 |
| 12 | Dati ed esplorazione | Pro | 10 |
| 13 | Extra e rifiniture | Pro | 10 |
| 14 | Import e riconciliazione | Pro | 10 |
| 15 | Conti e valute | Pro | 10 |
| 16 | Automazioni e avvisi | Pro | 10 |
| 17 | Fisco e documenti | Pro | 10 |
| 18 | Mercati del mondo | Free | 10 |
| 19 | Valute globali | Free | 10 |
| 20 | Materie prime | Free | 10 |
| 21 | Investire con metodo | Free | 10 |
| 22 | Derivati e leva | Pro | 10 |
| 23 | Obbligazioni e tassi | Pro | 10 |
| 24 | Desk operativo | Pro | 10 |
| 25 | Analisi di mercato | Pro | 10 |

## Build

Il progetto richiede Xcode 26 e iOS 17 o successivo. La build è senza firma:

```bash
xcodebuild -project ABTWallet/ABTWallet.xcodeproj -scheme ABTWallet \
  -configuration Release -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

La CI (`build-ipa.yml`) compila l'IPA, verifica metadati e dimensione sotto 1 GB,
apre le schermate principali sul simulatore e controlla che non ci siano crash o warning.

## Server gratuito

Il backend è un Cloudflare Worker pubblicato su Freebuff Sites, con database D1 e archivio R2
sul piano gratuito: <https://abt-wallet-annunci-ogku30.freebuff.site>. Il codice è in
`server/worker.js` (manifest `server/deploy.json`).

| Funzione | Endpoint |
|----------|----------|
| Stato del servizio | `GET /api/health` |
| Annunci pubblici | `GET /api/announcements` |
| Pubblica annuncio (chiave owner) | `POST /api/announcements` |
| Classifica globale opt-in | `GET/POST /api/profiles` |
| Backup account | `POST /api/account/save` |
| Ripristino con codice email | `POST /api/recovery/request`, `POST /api/recovery/verify`, `POST /api/account/restore` |
| Immagini annunci | `POST /api/upload`, `GET /api/image/:key` |

L'app usa il server per annunci, classifica e backup del profilo, e mostra lo stato in
Impostazioni → Server e sincronizzazione. Se il server non risponde tutto continua a
funzionare con i dati locali e la sincronizzazione riparte da sola. Il backup automatico
parte all'avvio e quando l'app torna in primo piano; l'indirizzo del server è modificabile
dalla stessa schermata.

## Dati

Profilo, pagamenti e stato delle funzioni restano sul dispositivo anche senza rete. Con il
server attivo vengono condivisi solo annunci, nome/valore della classifica opt-in e backup
dell'account. AI e MCP usano solo i server configurati dall'utente; nessuna chiave è inclusa
nel repository.
