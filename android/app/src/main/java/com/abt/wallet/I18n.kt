package com.abt.wallet

import java.util.Locale

/// Localizzazione: la chiave è la stringa italiana, con fallback inglese e poi italiano.
object I18n {
    val languages: List<Pair<String, String>> = listOf(
        "system" to "Sistema",
        "it" to "Italiano",
        "en" to "English",
        "es" to "Español",
        "fr" to "Français",
        "de" to "Deutsch",
        "pt" to "Português",
        "nl" to "Nederlands",
        "sv" to "Svenska",
        "no" to "Norsk",
        "da" to "Dansk",
        "fi" to "Suomi",
        "is" to "Íslenska",
        "pl" to "Polski",
        "cs" to "Čeština",
        "sk" to "Slovenčina",
        "hu" to "Magyar",
        "ro" to "Română",
        "bg" to "Български",
        "el" to "Ελληνικά",
        "tr" to "Türkçe",
        "ru" to "Русский",
        "uk" to "Українська",
        "sr" to "Српски",
        "hr" to "Hrvatski",
        "sl" to "Slovenščina",
        "lt" to "Lietuvių",
        "lv" to "Latviešu",
        "et" to "Eesti",
        "ca" to "Català",
        "ar" to "العربية",
        "he" to "עברית",
        "fa" to "فارسی",
        "hi" to "हिन्दी",
        "bn" to "বাংলা",
        "ta" to "தமிழ்",
        "th" to "ไทย",
        "vi" to "Tiếng Việt",
        "id" to "Bahasa Indonesia",
        "ms" to "Bahasa Melayu",
        "ja" to "日本語",
        "ko" to "한국어",
        "zh" to "中文"
    )

    private val supported = languages.map { it.first }.filter { it != "system" }.toSet()

    var code: String = "it"
        private set

    fun apply(setting: String) {
        val value = normalize(setting)
        code = when {
            value == "system" -> detect()
            supported.contains(value) -> value
            else -> detect()
        }
    }

    fun normalize(raw: String): String {
        val lower = raw.trim().lowercase(Locale.ROOT)
        if (lower.isEmpty() || lower == "system") return "system"
        if (supported.contains(lower)) return lower
        val base = lower.substringBefore('-')
        return when (base) {
            "nb", "nn" -> "no"
            "iw" -> "he"
            "in" -> "id"
            "cmn", "zh-hans", "zh-hant" -> "zh"
            else -> if (supported.contains(base)) base else lower
        }
    }

    fun label(setting: String): String {
        val value = normalize(setting)
        return languages.firstOrNull { it.first == value }?.second ?: "Sistema"
    }

    private fun detect(): String {
        val language = Locale.getDefault().language.lowercase(Locale.ROOT)
        val normalized = normalize(language)
        return if (supported.contains(normalized)) normalized else "en"
    }

    fun t(key: String): String {
        if (code == "it") return key
        return table[key]?.get(code) ?: table[key]?.get("en") ?: key
    }

    private fun b(en: String, es: String, fr: String, de: String): Map<String, String> =
        mapOf("en" to en, "es" to es, "fr" to fr, "de" to de)

    private fun x(
        pt: String, nl: String, ru: String, tr: String, pl: String,
        ja: String, zh: String, ar: String
    ): Map<String, String> = mapOf(
        "pt" to pt, "nl" to nl, "ru" to ru, "tr" to tr,
        "pl" to pl, "ja" to ja, "zh" to zh, "ar" to ar
    )

    private val table: Map<String, Map<String, String>> = mapOf(
        "Home" to b("Home", "Inicio", "Accueil", "Start") + x("Início", "Start", "Главная", "Ana sayfa", "Start", "ホーム", "首页", "الرئيسية"),
        "Carte" to b("Cards", "Tarjetas", "Cartes", "Karten") + x("Cartões", "Kaarten", "Карты", "Kartlar", "Karty", "カード", "卡片", "البطاقات"),
        "Pagamenti" to b("Payments", "Pagos", "Paiements", "Zahlungen") + x("Pagamentos", "Betalingen", "Платежи", "Ödemeler", "Płatności", "支払い", "支付", "المدفوعات"),
        "Lab" to b("Lab", "Lab", "Lab", "Lab") + x("Lab", "Lab", "Лаб", "Lab", "Lab", "ラボ", "实验室", "المختبر"),
        "Altro" to b("More", "Más", "Plus", "Mehr") + x("Mais", "Meer", "Ещё", "Daha", "Więcej", "その他", "更多", "المزيد"),
        "Impostazioni" to b("Settings", "Ajustes", "Réglages", "Einstellungen") + x("Definições", "Instellingen", "Настройки", "Ayarlar", "Ustawienia", "設定", "设置", "الإعدادات"),
        "Liquidità" to b("Cash", "Liquidez", "Liquidités", "Guthaben") + x("Dinheiro", "Contant", "Наличные", "Nakit", "Gotówka", "現金", "现金", "نقد"),
        "Portafoglio" to b("Wallet", "Cartera", "Portefeuille", "Portfolio"),
        "Totale" to b("Total", "Total", "Total", "Gesamt") + x("Total", "Totaal", "Итого", "Toplam", "Razem", "合計", "合计", "الإجمالي"),
        "Importo" to b("Amount", "Importe", "Montant", "Betrag") + x("Valor", "Bedrag", "Сумма", "Tutar", "Kwota", "金額", "金额", "المبلغ"),
        "Esercente" to b("Merchant", "Comercio", "Commerçant", "Händler") + x("Comerciante", "Handelaar", "Продавец", "İşletme", "Sprzedawca", "加盟店", "商户", "التاجر"),
        "Categoria esercente" to b("Merchant category", "Categoría del comercio", "Catégorie du commerçant", "Händlerkategorie") + x("Categoria do comerciante", "Categorie handelaar", "Категория продавца", "İşletme kategorisi", "Kategoria sprzedawcy", "加盟店カテゴリ", "商户类别", "فئة التاجر"),
        "Nome esercente" to b("Merchant name", "Nombre del comercio", "Nom du commerçant", "Händlername") + x("Nome do comerciante", "Naam handelaar", "Название продавца", "İşletme adı", "Nazwa sprzedawcy", "加盟店名", "商户名称", "اسم التاجر"),
        "Tap to Pay" to b("Tap to Pay", "Tap to Pay", "Tap to Pay", "Tap to Pay"),
        "Avvicina e paga" to b("Tap and pay", "Acerca y paga", "Approchez et payez", "Nähern und zahlen"),
        "Nuovo pagamento" to b("New payment", "Nuevo pago", "Nouveau paiement", "Neue Zahlung"),
        "Anteprima ricevuta" to b("Receipt preview", "Vista previa del recibo", "Aperçu du reçu", "Belegvorschau"),
        "Condividi" to b("Share", "Compartir", "Partager", "Teilen") + x("Compartilhar", "Delen", "Поделиться", "Paylaş", "Udostępnij", "共有", "分享", "مشاركة"),
        "Copia testo" to b("Copy text", "Copiar texto", "Copier le texte", "Text kopieren"),
        "Esporta PDF" to b("Export PDF", "Exportar PDF", "Exporter en PDF", "PDF exportieren") + x("Exportar PDF", "PDF exporteren", "Экспорт PDF", "PDF dışa aktar", "Eksportuj PDF", "PDFを書き出す", "导出 PDF", "تصدير PDF"),
        "Stampa" to b("Print", "Imprimir", "Imprimer", "Drucken"),
        "Ricevuta" to b("Receipt", "Recibo", "Reçu", "Beleg") + x("Recibo", "Bon", "Чек", "Fiş", "Paragon", "領収書", "收据", "إيصال"),
        "Numero ricevuta" to b("Receipt no.", "N.º de recibo", "N° de reçu", "Belegnummer"),
        "Data" to b("Date", "Fecha", "Date", "Datum") + x("Data", "Datum", "Дата", "Tarih", "Data", "日付", "日期", "التاريخ"),
        "Ora" to b("Time", "Hora", "Heure", "Uhrzeit"),
        "Articolo" to b("Item", "Artículo", "Article", "Artikel"),
        "Quantità" to b("Qty", "Cantidad", "Qté", "Menge"),
        "Prezzo" to b("Price", "Precio", "Prix", "Preis"),
        "Subtotale" to b("Subtotal", "Subtotal", "Sous-total", "Zwischensumme") + x("Subtotal", "Subtotaal", "Промежуточный итог", "Ara toplam", "Suma częściowa", "小計", "小计", "المجموع الفرعي"),
        "Sconto" to b("Discount", "Descuento", "Remise", "Rabatt") + x("Desconto", "Korting", "Скидка", "İndirim", "Rabat", "割引", "折扣", "خصم"),
        "Servizio" to b("Service", "Servicio", "Service", "Service"),
        "Imponibile" to b("Net amount", "Base imponible", "Montant HT", "Nettobetrag"),
        "IVA" to b("VAT", "IVA", "TVA", "MwSt.") + x("IVA", "Btw", "НДС", "KDV", "VAT", "消費税", "增值税", "ضريبة القيمة المضافة"),
        "Mancia" to b("Tip", "Propina", "Pourboire", "Trinkgeld") + x("Gorjeta", "Fooi", "Чаевые", "Bahşiş", "Napiwek", "チップ", "小费", "إكرامية"),
        "Pagato con" to b("Paid with", "Pagado con", "Payé avec", "Bezahlt mit"),
        "Metodo" to b("Method", "Método", "Méthode", "Methode"),
        "Carta" to b("Card", "Tarjeta", "Carte", "Karte") + x("Cartão", "Kaart", "Карта", "Kart", "Karta", "カード", "卡片", "البطاقة"),
        "Titolare" to b("Holder", "Titular", "Titulaire", "Inhaber"),
        "Rete" to b("Network", "Red", "Réseau", "Netzwerk"),
        "Autorizzazione" to b("Authorization", "Autorización", "Autorisation", "Autorisierung"),
        "Stato" to b("Status", "Estado", "Statut", "Status"),
        "ID transazione" to b("Transaction ID", "ID de transacción", "ID de transaction", "Transaktions-ID"),
        "Documento non fiscale" to b("Not a tax document", "Documento no fiscal", "Document non fiscal", "Kein Steuerbeleg"),
        "Grazie" to b("Thank you", "Gracias", "Merci", "Danke") + x("Obrigado", "Bedankt", "Спасибо", "Teşekkürler", "Dziękujemy", "ありがとう", "谢谢", "شكراً"),
        "Rimborsa" to b("Refund", "Reembolsar", "Rembourser", "Erstatten"),
        "Rimborsato" to b("Refunded", "Reembolsado", "Remboursé", "Erstattet"),
        "Completato" to b("Completed", "Completado", "Terminé", "Abgeschlossen"),
        "Lingua" to b("Language", "Idioma", "Langue", "Sprache") + x("Idioma", "Taal", "Язык", "Dil", "Język", "言語", "语言", "اللغة"),
        "Valuta" to b("Currency", "Moneda", "Devise", "Währung"),
        "Nascondi saldi" to b("Hide balances", "Ocultar saldos", "Masquer les soldes", "Salden ausblenden"),
        "Sicurezza" to b("Security", "Seguridad", "Sécurité", "Sicherheit"),
        "Blocca app" to b("Lock app", "Bloquear app", "Verrouiller l'app", "App sperren"),
        "Abbonamento" to b("Subscription", "Suscripción", "Abonnement", "Abo"),
        "Piano" to b("Plan", "Plan", "Formule", "Tarif"),
        "Cerca" to b("Search", "Buscar", "Rechercher", "Suchen") + x("Pesquisar", "Zoeken", "Поиск", "Ara", "Szukaj", "検索", "搜索", "بحث"),
        "Aggiungi" to b("Add", "Añadir", "Ajouter", "Hinzufügen"),
        "Salva" to b("Save", "Guardar", "Enregistrer", "Speichern"),
        "Annulla" to b("Cancel", "Cancelar", "Annuler", "Abbrechen"),
        "Elimina" to b("Delete", "Eliminar", "Supprimer", "Löschen"),
        "Categorie" to b("Categories", "Categorías", "Catégories", "Kategorien"),
        "Spese" to b("Spending", "Gastos", "Dépenses", "Ausgaben"),
        "Grafici" to b("Charts", "Gráficos", "Graphiques", "Diagramme"),
        "Backup" to b("Backup", "Copia de seguridad", "Sauvegarde", "Backup"),
        "Esporta CSV" to b("Export CSV", "Exportar CSV", "Exporter CSV", "CSV exportieren"),
        "Informazioni" to b("About", "Información", "À propos", "Info"),
        "Versione" to b("Version", "Versión", "Version", "Version"),
        "Paga" to b("Pay", "Pagar", "Payer", "Zahlen"),
        "Ristorante" to b("Restaurant", "Restaurante", "Restaurant", "Restaurant") + x("Restaurante", "Restaurant", "Ресторан", "Restoran", "Restauracja", "レストラン", "餐厅", "مطعم"),
        "Bar e caffè" to b("Café & bar", "Cafetería y bar", "Café et bar", "Café & Bar") + x("Café e bar", "Café en bar", "Кафе и бар", "Kafe ve bar", "Kawiarnia i bar", "カフェ・バー", "咖啡馆和酒吧", "مقهى وبار"),
        "Hotel" to b("Hotel", "Hotel", "Hôtel", "Hotel") + x("Hotel", "Hotel", "Отель", "Otel", "Hotel", "ホテル", "酒店", "فندق"),
        "Supermercato" to b("Supermarket", "Supermercado", "Supermarché", "Supermarkt") + x("Supermercado", "Supermarkt", "Супермаркет", "Süpermarket", "Supermarket", "スーパー", "超市", "سوبرماركت"),
        "Farmacia" to b("Pharmacy", "Farmacia", "Pharmacie", "Apotheke") + x("Farmácia", "Apotheek", "Аптека", "Eczane", "Apteka", "薬局", "药店", "صيدلية"),
        "Trasporti" to b("Transport", "Transporte", "Transports", "Verkehr") + x("Transportes", "Vervoer", "Транспорт", "Ulaşım", "Transport", "交通", "交通", "النقل"),
        "Taxi" to b("Taxi", "Taxi", "Taxi", "Taxi") + x("Táxi", "Taxi", "Такси", "Taksi", "Taxi", "タクシー", "出租车", "سيارة أجرة"),
        "Carburante" to b("Fuel", "Combustible", "Carburant", "Tankstelle") + x("Combustível", "Brandstof", "Топливо", "Yakıt", "Paliwo", "燃料", "燃油", "وقود"),
        "Negozio" to b("Shop", "Tienda", "Boutique", "Geschäft") + x("Loja", "Winkel", "Магазин", "Mağaza", "Sklep", "ショップ", "商店", "متجر"),
        "Elettronica" to b("Electronics", "Electrónica", "Électronique", "Elektronik"),
        "Abbigliamento" to b("Clothing", "Ropa", "Vêtements", "Kleidung"),
        "Intrattenimento" to b("Entertainment", "Ocio", "Divertissement", "Unterhaltung"),
        "Salute" to b("Health", "Salud", "Santé", "Gesundheit"),
        "Bellezza" to b("Beauty", "Belleza", "Beauté", "Schönheit"),
        "Servizi" to b("Services", "Servicios", "Services", "Dienstleistungen"),
        "Viaggi" to b("Travel", "Viajes", "Voyages", "Reisen"),
        "Parcheggio" to b("Parking", "Aparcamiento", "Parking", "Parken"),
        "Istruzione" to b("Education", "Educación", "Éducation", "Bildung"),
        "Acquisti" to b("Purchases", "Compras", "Achats", "Käufe"),
        "Viaggi e trasporti" to b("Travel & transport", "Viajes y transporte", "Voyages et transports", "Reisen & Verkehr"),
        "Svago" to b("Leisure", "Ocio", "Loisirs", "Freizeit"),
        "Bollette" to b("Bills", "Facturas", "Factures", "Rechnungen")
    )
}
