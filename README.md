# ABT Wallet

Portafoglio iOS con pagamenti simulati, mercati, AI e un laboratorio di funzioni locali.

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

## Dati

Profilo, pagamenti e stato delle funzioni restano sul dispositivo. AI e MCP usano solo
i server configurati dall'utente; nessuna chiave è inclusa nel repository.
