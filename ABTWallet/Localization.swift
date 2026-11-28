import Foundation
import SwiftUI

/// Localizzazione leggera ma completa delle parti condivise dell'interfaccia.
/// La chiave è la stringa italiana: se una traduzione manca resta l'italiano.
enum L10n {
    /// Lingue selezionabili. Le traduzioni complete sono per italiano, inglese,
    /// spagnolo, francese e tedesco; per le altre lingue l'interfaccia usa la
    /// traduzione disponibile, poi l'inglese e infine l'italiano.
    static let supported = [
        "it", "en", "es", "fr", "de", "pt", "nl", "sv", "no", "da", "fi", "is",
        "pl", "cs", "sk", "hu", "ro", "bg", "el", "tr", "ru", "uk", "sr", "hr",
        "sl", "lt", "lv", "et", "ca", "ar", "he", "fa", "hi", "bn", "ta", "th",
        "vi", "id", "ms", "ja", "ko", "zh"
    ]

    static var code: String = detected()

    static func apply(_ setting: String) {
        let value = normalize(setting)
        if value == "system" {
            code = detected()
        } else if isSupported(value) {
            code = value
        } else {
            code = detected()
        }
    }

    /// Accetta anche codici regionali ("pt-BR", "zh-Hans") riducendoli alla lingua base.
    static func normalize(_ setting: String) -> String {
        let lower = setting.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower.isEmpty || lower == "system" { return "system" }
        if supported.contains(lower) { return lower }
        let base = String(lower.split(separator: "-").first ?? "")
        switch base {
        case "nb", "nn": return "no"
        case "iw": return "he"
        case "in": return "id"
        case "cmn", "zh-hans", "zh-hant": return "zh"
        default: break
        }
        return supported.contains(base) ? base : lower
    }

    static func isSupported(_ value: String) -> Bool {
        return supported.contains(value)
    }

    static func label(for setting: String) -> String {
        let value = normalize(setting)
        return names.first(where: { $0.code == value })?.label ?? "Sistema"
    }

    private static func detected() -> String {
        let language = Locale.current.language.languageCode?.identifier ?? "en"
        let normalized = normalize(language)
        return isSupported(normalized) ? normalized : "en"
    }

    static func t(_ italian: String) -> String {
        guard code != "it" else { return italian }
        if let value = table[italian]?[code] { return value }
        if let base = code.split(separator: "-").first.map(String.init), let value = table[italian]?[base] { return value }
        return table[italian]?["en"] ?? italian
    }

    /// Compatibilità con le chiamate esistenti IT/EN.
    static func t(_ italian: String, _ english: String) -> String {
        guard code != "it" else { return italian }
        if let value = table[italian]?[code] { return value }
        if let base = code.split(separator: "-").first.map(String.init), let value = table[italian]?[base] { return value }
        return table[italian]?["en"] ?? english
    }

    static let names: [(code: String, label: String)] = [
        ("system", "Sistema"),
        ("it", "Italiano"),
        ("en", "English"),
        ("es", "Español"),
        ("fr", "Français"),
        ("de", "Deutsch"),
        ("pt", "Português"),
        ("nl", "Nederlands"),
        ("sv", "Svenska"),
        ("no", "Norsk"),
        ("da", "Dansk"),
        ("fi", "Suomi"),
        ("is", "Íslenska"),
        ("pl", "Polski"),
        ("cs", "Čeština"),
        ("sk", "Slovenčina"),
        ("hu", "Magyar"),
        ("ro", "Română"),
        ("bg", "Български"),
        ("el", "Ελληνικά"),
        ("tr", "Türkçe"),
        ("ru", "Русский"),
        ("uk", "Українська"),
        ("sr", "Српски"),
        ("hr", "Hrvatski"),
        ("sl", "Slovenščina"),
        ("lt", "Lietuvių"),
        ("lv", "Latviešu"),
        ("et", "Eesti"),
        ("ca", "Català"),
        ("ar", "العربية"),
        ("he", "עברית"),
        ("fa", "فارسی"),
        ("hi", "हिन्दी"),
        ("bn", "বাংলা"),
        ("ta", "தமிழ்"),
        ("th", "ไทย"),
        ("vi", "Tiếng Việt"),
        ("id", "Bahasa Indonesia"),
        ("ms", "Bahasa Melayu"),
        ("ja", "日本語"),
        ("ko", "한국어"),
        ("zh", "中文")
    ]

    private static let table: [String: [String: String]] = base.merging(L10nExtra.table) { current, extra in
        current.merging(extra) { _, newest in newest }
    }

    private static let base: [String: [String: String]] = [
        // Navigazione e barra superiore
        "Home": ["en": "Home", "es": "Inicio", "fr": "Accueil", "de": "Start"],
        "Liquidità": ["en": "Cash", "es": "Liquidez", "fr": "Liquidités", "de": "Guthaben"],
        "Carte": ["en": "Cards", "es": "Tarjetas", "fr": "Cartes", "de": "Karten"],
        "News": ["en": "News", "es": "Noticias", "fr": "Actualités", "de": "News"],
        "News live": ["en": "Live news", "es": "Noticias en vivo", "fr": "Actus en direct", "de": "Live-News"],
        "Acquisti": ["en": "Purchases", "es": "Compras", "fr": "Achats", "de": "Käufe"],
        "Carte e pass": ["en": "Cards & passes", "es": "Tarjetas y pases", "fr": "Cartes et pass", "de": "Karten & Pässe"],
        "Strumenti portafoglio": ["en": "Portfolio tools", "es": "Herramientas del portafolio", "fr": "Outils du portefeuille", "de": "Portfolio-Werkzeuge"],
        "Blocca app": ["en": "Lock app", "es": "Bloquear app", "fr": "Verrouiller l'app", "de": "App sperren"],
        "Aggiornato ora": ["en": "Updated now", "es": "Actualizado ahora", "fr": "Mis à jour", "de": "Gerade aktualisiert"],

        // Home
        "Fondi": ["en": "Funds", "es": "Fondos", "fr": "Fonds", "de": "Einzahlen"],
        "Posizione": ["en": "Position", "es": "Posición", "fr": "Position", "de": "Position"],
        "Mercati": ["en": "Markets", "es": "Mercados", "fr": "Marchés", "de": "Märkte"],
        "Converti": ["en": "Convert", "es": "Convertir", "fr": "Convertir", "de": "Umtauschen"],
        "Nessun acquisto registrato": ["en": "No purchases yet", "es": "Sin compras registradas", "fr": "Aucun achat enregistré", "de": "Keine Käufe erfasst"],
        "Liquidità disponibile": ["en": "Available cash", "es": "Liquidez disponible", "fr": "Liquidités disponibles", "de": "Verfügbares Guthaben"],
        "Preferiti": ["en": "Favorites", "es": "Favoritos", "fr": "Favoris", "de": "Favoriten"],
        "I tuoi acquisti": ["en": "Your purchases", "es": "Tus compras", "fr": "Vos achats", "de": "Deine Käufe"],
        "PANORAMICA MERCATO": ["en": "MARKET OVERVIEW", "es": "PANORAMA DE MERCADO", "fr": "APERÇU DU MARCHÉ", "de": "MARKTÜBERBLICK"],
        "Sentiment": ["en": "Sentiment", "es": "Sentimiento", "fr": "Sentiment", "de": "Stimmung"],
        "Cap. globale": ["en": "Global cap", "es": "Cap. global", "fr": "Capitalisation", "de": "Marktkap."],
        "Dominanza": ["en": "Dominance", "es": "Dominancia", "fr": "Dominance", "de": "Dominanz"],
        "Migliore 24h": ["en": "Top 24h", "es": "Mejor 24 h", "fr": "Meilleur 24 h", "de": "Top 24 h"],

        // Contanti
        "Aggiungi contanti": ["en": "Add cash", "es": "Añadir efectivo", "fr": "Ajouter des liquidités", "de": "Bargeld hinzufügen"],
        "Rimuovi contanti": ["en": "Remove cash", "es": "Retirar efectivo", "fr": "Retirer des liquidités", "de": "Bargeld entfernen"],
        "Saldo dichiarato da te": ["en": "Balance you declared", "es": "Saldo declarado por ti", "fr": "Solde déclaré par vous", "de": "Selbst angegebenes Guthaben"],
        "Prima collega una carta": ["en": "Connect a card first", "es": "Conecta una tarjeta primero", "fr": "Connectez d'abord une carte", "de": "Zuerst eine Karte verbinden"],
        "Nota (opzionale)": ["en": "Note (optional)", "es": "Nota (opcional)", "fr": "Note (facultatif)", "de": "Notiz (optional)"],
        "Aggiungi al saldo": ["en": "Add to balance", "es": "Añadir al saldo", "fr": "Ajouter au solde", "de": "Zum Guthaben hinzufügen"],
        "Rimuovi dal saldo": ["en": "Remove from balance", "es": "Retirar del saldo", "fr": "Retirer du solde", "de": "Vom Guthaben abziehen"],
        "Saldo attuale": ["en": "Current balance", "es": "Saldo actual", "fr": "Solde actuel", "de": "Aktuelles Guthaben"],

        // Carte
        "Cerca valuta o asset": ["en": "Search currency or asset", "es": "Buscar moneda o activo", "fr": "Rechercher une devise ou un actif", "de": "Währung oder Asset suchen"],
        "Nessuna carta": ["en": "No cards", "es": "Ninguna tarjeta", "fr": "Aucune carte", "de": "Keine Karten"],
        "Gestisci carta": ["en": "Manage card", "es": "Gestionar tarjeta", "fr": "Gérer la carte", "de": "Karte verwalten"],
        "Blocca carta": ["en": "Lock card", "es": "Bloquear tarjeta", "fr": "Verrouiller la carte", "de": "Karte sperren"],
        "Sblocca carta": ["en": "Unlock card", "es": "Desbloquear tarjeta", "fr": "Déverrouiller la carte", "de": "Karte entsperren"],
        "Ordina": ["en": "Sort", "es": "Ordenar", "fr": "Trier", "de": "Sortieren"],
        "Azzera": ["en": "Reset", "es": "Restablecer", "fr": "Réinitialiser", "de": "Zurücksetzen"],
        "Tutte le carte": ["en": "All cards", "es": "Todas las tarjetas", "fr": "Toutes les cartes", "de": "Alle Karten"],
        "Prime 5": ["en": "First 5", "es": "Primeras 5", "fr": "5 premières", "de": "Erste 5"],
        "Prime 10": ["en": "First 10", "es": "Primeras 10", "fr": "10 premières", "de": "Erste 10"],
        "Prime 20": ["en": "First 20", "es": "Primeras 20", "fr": "20 premières", "de": "Erste 20"],
        "Mostra": ["en": "Show", "es": "Mostrar", "fr": "Afficher", "de": "Anzeigen"],

        // Pagamenti (stringhe già localizzate)
        "Attiva e paga": ["en": "Activate and pay", "es": "Activar y pagar", "fr": "Activer et payer", "de": "Aktivieren und zahlen"],
        "Carta": ["en": "Card", "es": "Tarjeta", "fr": "Carte", "de": "Karte"],
        "Categoria": ["en": "Category", "es": "Categoría", "fr": "Catégorie", "de": "Kategorie"],
        "Cerca un asset": ["en": "Search an asset", "es": "Buscar un activo", "fr": "Rechercher un actif", "de": "Asset suchen"],
        "Condividi": ["en": "Share", "es": "Compartir", "fr": "Partager", "de": "Teilen"],
        "Continua": ["en": "Continue", "es": "Continuar", "fr": "Continuer", "de": "Weiter"],
        "DOPO IL PAGAMENTO": ["en": "AFTER PAYMENT", "es": "DESPUÉS DEL PAGO", "fr": "APRÈS LE PAIEMENT", "de": "NACH DER ZAHLUNG"],
        "Data": ["en": "Date", "es": "Fecha", "fr": "Date", "de": "Datum"],
        "Disponibile": ["en": "Available", "es": "Disponible", "fr": "Disponible", "de": "Verfügbar"],
        "Dividi su due carte": ["en": "Split across two cards", "es": "Dividir en dos tarjetas", "fr": "Répartir sur deux cartes", "de": "Auf zwei Karten aufteilen"],
        "Esercente (opzionale)": ["en": "Merchant (optional)", "es": "Comercio (opcional)", "fr": "Commerçant (facultatif)", "de": "Händler (optional)"],
        "Esercente": ["en": "Merchant", "es": "Comercio", "fr": "Commerçant", "de": "Händler"],
        "Fatto": ["en": "Done", "es": "Hecho", "fr": "Terminé", "de": "Fertig"],
        "Importo": ["en": "Amount", "es": "Importe", "fr": "Montant", "de": "Betrag"],
        "Modifica importo": ["en": "Edit amount", "es": "Cambiar importe", "fr": "Modifier le montant", "de": "Betrag ändern"],
        "Paga contactless": ["en": "Pay contactless", "es": "Pagar sin contacto", "fr": "Payer sans contact", "de": "Kontaktlos zahlen"],
        "Pagamento completato": ["en": "Payment complete", "es": "Pago completado", "fr": "Paiement effectué", "de": "Zahlung abgeschlossen"],
        "Pagamento contactless": ["en": "Contactless payment", "es": "Pago sin contacto", "fr": "Paiement sans contact", "de": "Kontaktlose Zahlung"],
        "Pass": ["en": "Pass", "es": "Pase", "fr": "Pass", "de": "Pass"],
        "QUANTO VUOI PAGARE?": ["en": "HOW MUCH DO YOU WANT TO PAY?", "es": "¿CUÁNTO QUIERES PAGAR?", "fr": "COMBIEN VOULEZ-VOUS PAYER ?", "de": "WIE VIEL MÖCHTEST DU ZAHLEN?"],
        "Ricevuta di pagamento": ["en": "Payment receipt", "es": "Recibo de pago", "fr": "Reçu de paiement", "de": "Zahlungsbeleg"],
        "Seconda carta": ["en": "Second card", "es": "Segunda tarjeta", "fr": "Deuxième carte", "de": "Zweite Karte"],
        "Titolare": ["en": "Holder", "es": "Titular", "fr": "Titulaire", "de": "Inhaber"],
        "Importo superiore al disponibile della carta.": ["en": "Amount exceeds the card balance.", "es": "El importe supera el saldo de la tarjeta.", "fr": "Le montant dépasse le solde de la carte.", "de": "Der Betrag übersteigt das Kartenguthaben."],
        "Inserisci un importo maggiore di zero.": ["en": "Enter an amount greater than zero.", "es": "Introduce un importe mayor que cero.", "fr": "Saisissez un montant supérieur à zéro.", "de": "Gib einen Betrag größer als null ein."],
        "La seconda carta non copre la sua parte.": ["en": "The second card can't cover its share.", "es": "La segunda tarjeta no cubre su parte.", "fr": "La deuxième carte ne couvre pas sa part.", "de": "Die zweite Karte deckt ihren Anteil nicht."],

        // Impostazioni
        "Impostazioni": ["en": "Settings", "es": "Ajustes", "fr": "Réglages", "de": "Einstellungen"],
        "Sicurezza": ["en": "Security", "es": "Seguridad", "fr": "Sécurité", "de": "Sicherheit"],
        "Aspetto": ["en": "Appearance", "es": "Apariencia", "fr": "Apparence", "de": "Darstellung"],
        "Preferenze": ["en": "Preferences", "es": "Preferencias", "fr": "Préférences", "de": "Präferenzen"],
        "Dati": ["en": "Data", "es": "Datos", "fr": "Données", "de": "Daten"],
        "Info": ["en": "Info", "es": "Información", "fr": "Infos", "de": "Info"],
        "Cambia codice": ["en": "Change code", "es": "Cambiar código", "fr": "Changer le code", "de": "Code ändern"],
        "PIN pagamenti": ["en": "Payment PIN", "es": "PIN de pagos", "fr": "PIN de paiement", "de": "Zahlungs-PIN"],
        "Blocco automatico": ["en": "Auto-lock", "es": "Bloqueo automático", "fr": "Verrouillage auto", "de": "Automatische Sperre"],
        "Nascondi saldi": ["en": "Hide balances", "es": "Ocultar saldos", "fr": "Masquer les soldes", "de": "Salden ausblenden"],
        "Avviso screenshot": ["en": "Screenshot alert", "es": "Aviso de captura", "fr": "Alerte capture d'écran", "de": "Screenshot-Hinweis"],
        "Lingua": ["en": "Language", "es": "Idioma", "fr": "Langue", "de": "Sprache"],
        "Interfaccia dell'app": ["en": "App interface", "es": "Interfaz de la app", "fr": "Interface de l'app", "de": "App-Oberfläche"],
        "Valuta": ["en": "Currency", "es": "Moneda", "fr": "Devise", "de": "Währung"],
        "Metodo costi": ["en": "Cost method", "es": "Método de coste", "fr": "Méthode de coût", "de": "Kostenmethode"],
        "Costo conversione": ["en": "Conversion fee", "es": "Comisión de conversión", "fr": "Frais de conversion", "de": "Umtauschgebühr"],
        "Tema": ["en": "Theme", "es": "Tema", "fr": "Thème", "de": "Design"],
        "Notifiche news": ["en": "News notifications", "es": "Notificaciones de noticias", "fr": "Notifications d'actualités", "de": "News-Benachrichtigungen"],
        "Cerca utenti": ["en": "Find users", "es": "Buscar usuarios", "fr": "Rechercher des utilisateurs", "de": "Nutzer suchen"],
        "Classifica globale": ["en": "Global ranking", "es": "Clasificación global", "fr": "Classement mondial", "de": "Globale Rangliste"],
        "Pagamenti": ["en": "Payments", "es": "Pagos", "fr": "Paiements", "de": "Zahlungen"],
        "Allocazione target": ["en": "Target allocation", "es": "Asignación objetivo", "fr": "Allocation cible", "de": "Zielallokation"],
        "Backup cifrato": ["en": "Encrypted backup", "es": "Copia de seguridad cifrada", "fr": "Sauvegarde chiffrée", "de": "Verschlüsseltes Backup"],
        "Indirizzi collegati": ["en": "Linked addresses", "es": "Direcciones vinculadas", "fr": "Adresses liées", "de": "Verknüpfte Adressen"],
        "Avvisi di prezzo": ["en": "Price alerts", "es": "Alertas de precio", "fr": "Alertes de prix", "de": "Preisalarme"],
        "Stato notifiche": ["en": "Notification status", "es": "Estado de notificaciones", "fr": "État des notifications", "de": "Benachrichtigungsstatus"],
        "Posizioni": ["en": "Positions", "es": "Posiciones", "fr": "Positions", "de": "Positionen"],
        "Esporta CSV": ["en": "Export CSV", "es": "Exportar CSV", "fr": "Exporter CSV", "de": "CSV exportieren"],
        "Esporta report PDF": ["en": "Export PDF report", "es": "Exportar informe PDF", "fr": "Exporter le rapport PDF", "de": "PDF-Bericht exportieren"],
        "Importa CSV": ["en": "Import CSV", "es": "Importar CSV", "fr": "Importer CSV", "de": "CSV importieren"],
        "Azzera tutti i dati": ["en": "Erase all data", "es": "Borrar todos los datos", "fr": "Effacer toutes les données", "de": "Alle Daten löschen"],
        "Strumenti": ["en": "Tools", "es": "Herramientas", "fr": "Outils", "de": "Werkzeuge"],
        "Trading e mercati": ["en": "Trading & markets", "es": "Trading y mercados", "fr": "Trading et marchés", "de": "Trading & Märkte"],
        "Ordini, regole e analisi": ["en": "Orders, rules and analysis", "es": "Órdenes, reglas y análisis", "fr": "Ordres, règles et analyses", "de": "Orders, Regeln und Analysen"],
        "Social": ["en": "Social", "es": "Social", "fr": "Social", "de": "Sozial"],
        "Persone e profilo": ["en": "People and profile", "es": "Personas y perfil", "fr": "Personnes et profil", "de": "Personen und Profil"],
        "Owner": ["en": "Owner", "es": "Propietario", "fr": "Propriétaire", "de": "Owner"],
        "Messaggio agli utenti": ["en": "Message to users", "es": "Mensaje a los usuarios", "fr": "Message aux utilisateurs", "de": "Nachricht an Nutzer"],
        "Sistema": ["en": "System", "es": "Sistema", "fr": "Système", "de": "System"],

        // Blocco e onboarding
        "Sblocca": ["en": "Unlock", "es": "Desbloquear", "fr": "Déverrouiller", "de": "Entsperren"],
        "Non ho il codice": ["en": "I don't have the code", "es": "No tengo el código", "fr": "Je n'ai pas le code", "de": "Ich habe den Code nicht"],
        "Salva codice e continua": ["en": "Save code and continue", "es": "Guardar código y continuar", "fr": "Enregistrer le code et continuer", "de": "Code speichern und fortfahren"],
        "Codice a 6 cifre": ["en": "6-digit code", "es": "Código de 6 cifras", "fr": "Code à 6 chiffres", "de": "6-stelliger Code"],
        "Disponibilità": ["en": "Availability", "es": "Disponibilidad", "fr": "Disponibilité", "de": "Verfügbarkeit"],
        "Contanti": ["en": "Cash", "es": "Efectivo", "fr": "Espèces", "de": "Bargeld"],
        "Indirizzi": ["en": "Addresses", "es": "Direcciones", "fr": "Adresses", "de": "Adressen"],
        "Movimenti": ["en": "Transactions", "es": "Movimientos", "fr": "Opérations", "de": "Bewegungen"],
        "Cerca nei movimenti": ["en": "Search transactions", "es": "Buscar en movimientos", "fr": "Rechercher dans les opérations", "de": "Bewegungen durchsuchen"],
        "Rimuovi": ["en": "Remove", "es": "Retirar", "fr": "Retirer", "de": "Entfernen"],
        "Aggiungi": ["en": "Add", "es": "Añadir", "fr": "Ajouter", "de": "Hinzufügen"],
        "CARTE": ["en": "CARDS", "es": "TARJETAS", "fr": "CARTES", "de": "KARTEN"],
        "TOTALE": ["en": "TOTAL", "es": "TOTAL", "fr": "TOTAL", "de": "GESAMT"],
        "Pass portafoglio": ["en": "Wallet pass", "es": "Pase del portafoglio", "fr": "Pass du portefeuille", "de": "Wallet-Pass"],
        "Porta in cima": ["en": "Bring to top", "es": "Traer al frente", "fr": "Mettre en haut", "de": "Nach oben"],
        "Cerca una crypto": ["en": "Search a crypto", "es": "Buscar una cripto", "fr": "Rechercher une crypto", "de": "Krypto suchen"],
        "asset · trascina per riordinare": ["en": "assets · drag to reorder", "es": "activos · arrastra para ordenar", "fr": "actifs · glissez pour réordonner", "de": "Assets · zum Sortieren ziehen"],
        "asset · tocca per espandere": ["en": "asset · tap to expand", "es": "activo · toca para expandir", "fr": "actif · touchez pour développer", "de": "Asset · zum Erweitern tippen"],
        "Tutte": ["en": "All", "es": "Todas", "fr": "Toutes", "de": "Alle"],
        "Attivo": ["en": "Active", "es": "Activo", "fr": "Actif", "de": "Aktiv"],
        "Disattivo": ["en": "Off", "es": "Desactivado", "fr": "Désactivé", "de": "Inaktiv"],
        "Sì": ["en": "Yes", "es": "Sí", "fr": "Oui", "de": "Ja"],
        "No": ["en": "No", "es": "No", "fr": "Non", "de": "Nein"],
        "Immediato": ["en": "Immediate", "es": "Inmediato", "fr": "Immédiat", "de": "Sofort"],
        "Ordine manuale": ["en": "Manual order", "es": "Orden manual", "fr": "Ordre manuel", "de": "Manuelle Reihenfolge"],
        "Quantità: dalla più piccola": ["en": "Quantity: smallest first", "es": "Cantidad: de menor a mayor", "fr": "Quantité : croissante", "de": "Menge: aufsteigend"],
        "Quantità: dalla più grande": ["en": "Quantity: largest first", "es": "Cantidad: de mayor a menor", "fr": "Quantité : décroissante", "de": "Menge: absteigend"],
        "Valore: dal più piccolo": ["en": "Value: lowest first", "es": "Valor: de menor a mayor", "fr": "Valeur : croissante", "de": "Wert: aufsteigend"],
        "Valore: dal più grande": ["en": "Value: highest first", "es": "Valor: de mayor a menor", "fr": "Valeur : décroissante", "de": "Wert: absteigend"],
        "manuale": ["en": "manual", "es": "manual", "fr": "manuel", "de": "manuell"],
        "quantità ↑": ["en": "quantity ↑", "es": "cantidad ↑", "fr": "quantité ↑", "de": "Menge ↑"],
        "quantità ↓": ["en": "quantity ↓", "es": "cantidad ↓", "fr": "quantité ↓", "de": "Menge ↓"],
        "valore ↑": ["en": "value ↑", "es": "valor ↑", "fr": "valeur ↑", "de": "Wert ↑"],
        "valore ↓": ["en": "value ↓", "es": "valor ↓", "fr": "valeur ↓", "de": "Wert ↓"],

        // Categorie esercente standard
        "Ristorante": ["en": "Restaurant", "es": "Restaurante", "fr": "Restaurant", "de": "Restaurant"],
        "Bar e caffè": ["en": "Café & bar", "es": "Cafetería y bar", "fr": "Café et bar", "de": "Café & Bar"],
        "Hotel": ["en": "Hotel", "es": "Hotel", "fr": "Hôtel", "de": "Hotel"],
        "Supermercato": ["en": "Supermarket", "es": "Supermercado", "fr": "Supermarché", "de": "Supermarkt"],
        "Farmacia": ["en": "Pharmacy", "es": "Farmacia", "fr": "Pharmacie", "de": "Apotheke"],
        "Trasporti": ["en": "Transport", "es": "Transporte", "fr": "Transports", "de": "Verkehr"],
        "Taxi": ["en": "Taxi", "es": "Taxi", "fr": "Taxi", "de": "Taxi"],
        "Carburante": ["en": "Fuel", "es": "Combustible", "fr": "Carburant", "de": "Tankstelle"],
        "Negozio": ["en": "Shop", "es": "Tienda", "fr": "Boutique", "de": "Geschäft"],
        "Elettronica": ["en": "Electronics", "es": "Electrónica", "fr": "Électronique", "de": "Elektronik"],
        "Abbigliamento": ["en": "Clothing", "es": "Ropa", "fr": "Vêtements", "de": "Kleidung"],
        "Intrattenimento": ["en": "Entertainment", "es": "Ocio", "fr": "Divertissement", "de": "Unterhaltung"],
        "Salute": ["en": "Health", "es": "Salud", "fr": "Santé", "de": "Gesundheit"],
        "Bellezza": ["en": "Beauty", "es": "Belleza", "fr": "Beauté", "de": "Schönheit"],
        "Servizi": ["en": "Services", "es": "Servicios", "fr": "Services", "de": "Dienstleistungen"],
        "Viaggi": ["en": "Travel", "es": "Viajes", "fr": "Voyages", "de": "Reisen"],
        "Parcheggio": ["en": "Parking", "es": "Aparcamiento", "fr": "Parking", "de": "Parken"],
        "Istruzione": ["en": "Education", "es": "Educación", "fr": "Éducation", "de": "Bildung"],
        "Altro": ["en": "Other", "es": "Otro", "fr": "Autre", "de": "Sonstiges"],
        "Categoria esercente": ["en": "Merchant category", "es": "Categoría del comercio", "fr": "Catégorie du commerçant", "de": "Händlerkategorie"],
        "Nome esercente": ["en": "Merchant name", "es": "Nombre del comercio", "fr": "Nom du commerçant", "de": "Händlername"],

        // Ricevute
        "Ricevuta": ["en": "Receipt", "es": "Recibo", "fr": "Reçu", "de": "Beleg"],
        "Numero ricevuta": ["en": "Receipt no.", "es": "N.º de recibo", "fr": "N° de reçu", "de": "Belegnummer"],
        "Totale": ["en": "Total", "es": "Total", "fr": "Total", "de": "Gesamt"],
        "Subtotale": ["en": "Subtotal", "es": "Subtotal", "fr": "Sous-total", "de": "Zwischensumme"],
        "Imponibile": ["en": "Net amount", "es": "Base imponible", "fr": "Montant HT", "de": "Nettobetrag"],
        "IVA": ["en": "VAT", "es": "IVA", "fr": "TVA", "de": "MwSt."],
        "Mancia": ["en": "Tip", "es": "Propina", "fr": "Pourboire", "de": "Trinkgeld"],
        "Sconto": ["en": "Discount", "es": "Descuento", "fr": "Remise", "de": "Rabatt"],
        "Servizio": ["en": "Service", "es": "Servicio", "fr": "Service", "de": "Service"],
        "Pagato con": ["en": "Paid with", "es": "Pagado con", "fr": "Payé avec", "de": "Bezahlt mit"],
        "Stato": ["en": "Status", "es": "Estado", "fr": "Statut", "de": "Status"],
        "Esporta PDF": ["en": "Export PDF", "es": "Exportar PDF", "fr": "Exporter en PDF", "de": "PDF exportieren"],
        "Articolo": ["en": "Item", "es": "Artículo", "fr": "Article", "de": "Artikel"],
        "Quantità": ["en": "Qty", "es": "Cantidad", "fr": "Qté", "de": "Menge"],
        "Prezzo": ["en": "Price", "es": "Precio", "fr": "Prix", "de": "Preis"],
        "Documento non fiscale": ["en": "Not a tax document", "es": "Documento no fiscal", "fr": "Document non fiscal", "de": "Kein Steuerbeleg"],
        "Grazie": ["en": "Thank you", "es": "Gracias", "fr": "Merci", "de": "Danke"],
        "Anteprima ricevuta": ["en": "Receipt preview", "es": "Vista previa del recibo", "fr": "Aperçu du reçu", "de": "Belegvorschau"],
        "Metodo": ["en": "Method", "es": "Método", "fr": "Méthode", "de": "Methode"],
        "Autorizzazione": ["en": "Authorization", "es": "Autorización", "fr": "Autorisation", "de": "Autorisierung"],
        "ID transazione": ["en": "Transaction ID", "es": "ID de transacción", "fr": "ID de transaction", "de": "Transaktions-ID"],
        "Rete": ["en": "Network", "es": "Red", "fr": "Réseau", "de": "Netzwerk"],
        "Ora": ["en": "Time", "es": "Hora", "fr": "Heure", "de": "Uhrzeit"],
        "Copia testo": ["en": "Copy text", "es": "Copiar texto", "fr": "Copier le texte", "de": "Text kopieren"],
        "Categoria": ["en": "Category", "es": "Categoría", "fr": "Catégorie", "de": "Kategorie"],
        "Tipo di servizio": ["en": "Service type", "es": "Tipo de servicio", "fr": "Type de service", "de": "Serviceart"],
        "Indirizzo": ["en": "Address", "es": "Dirección", "fr": "Adresse", "de": "Adresse"],
        "Telefono": ["en": "Phone", "es": "Teléfono", "fr": "Téléphone", "de": "Telefon"],
        "P. IVA": ["en": "VAT no.", "es": "NIF", "fr": "N° TVA", "de": "USt-IdNr."],
        "Nota": ["en": "Note", "es": "Nota", "fr": "Note", "de": "Notiz"],
        "Rimborsato": ["en": "Refunded", "es": "Reembolsado", "fr": "Remboursé", "de": "Erstattet"],
        "Completato": ["en": "Completed", "es": "Completado", "fr": "Terminé", "de": "Abgeschlossen"]
    ]
}

extension String {
    var l10n: String { L10n.t(self) }
}

// MARK: - Selettore lingua

struct LanguagePickerView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetShell(title: L10n.t("Lingua"), subtitle: L10n.t("Interfaccia dell'app")) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(L10n.names.enumerated()), id: \.element.code) { index, option in
                        Button {
                            store.setLanguage(option.code)
                            Haptics.tap()
                        } label: {
                            HStack(spacing: 12) {
                                Text(option.label)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Palette.text)
                                Spacer()
                                if store.language == option.code {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(Palette.accentBright)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(ABTPressableStyle())
                        if index < L10n.names.count - 1 {
                            Rectangle().fill(Palette.stroke).frame(height: 1)
                        }
                    }
                }
                .padding(.horizontal, 4)
                .abtCard()
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 26)
            }
        }
    }
}
