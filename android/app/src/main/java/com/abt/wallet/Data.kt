package com.abt.wallet

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID

// MARK: - Modelli

data class Coin(
    val id: String,
    val symbol: String,
    val name: String,
    val price: Double,
    val change: Double
)

data class Position(
    val id: String,
    val coinId: String,
    val symbol: String,
    val amount: Double,
    val price: Double
)

data class CashEntry(
    val id: String,
    val amount: Double,
    val note: String,
    val date: Long
)

data class Payment(
    val id: String,
    val symbol: String,
    val amount: Double,
    val currency: String,
    val last4: String,
    val date: Long,
    val merchant: String,
    val category: String,
    val refunded: Boolean = false,
    val debitUsd: Double = 0.0
)

data class ReceiptItem(
    val name: String,
    val quantity: Double = 1.0,
    val unitPrice: Double
) {
    val total: Double get() = quantity * unitPrice
}

// MARK: - Categorie esercente

enum class MerchantCategory(
    val title: String,
    val emoji: String,
    val icon: String,
    val example: String,
    val spending: String
) {
    RESTAURANT("Ristorante", "🍽️", "restaurant", "Trattoria del Borgo", "food"),
    CAFE("Bar e caffè", "☕", "cafe", "Caffè Centrale", "food"),
    HOTEL("Hotel", "🛏️", "hotel", "Hotel Aurora", "travel"),
    GROCERY("Supermercato", "🛒", "grocery", "Market 24", "shopping"),
    PHARMACY("Farmacia", "💊", "pharmacy", "Farmacia Verde", "shopping"),
    TRANSPORT("Trasporti", "🚇", "transport", "Metro City", "travel"),
    TAXI("Taxi", "🚕", "taxi", "Taxi City", "travel"),
    FUEL("Carburante", "⛽", "fuel", "Stazione Servizio", "travel"),
    RETAIL("Negozio", "🏬", "retail", "Emporio Luna", "shopping"),
    ELECTRONICS("Elettronica", "💻", "electronics", "Tech Store", "shopping"),
    FASHION("Abbigliamento", "👕", "fashion", "Boutique Sole", "shopping"),
    ENTERTAINMENT("Intrattenimento", "🎬", "entertainment", "Cinema Astra", "entertainment"),
    HEALTH("Salute", "🩺", "health", "Poliambulatorio Vita", "other"),
    BEAUTY("Bellezza", "✂️", "beauty", "Salone Chic", "other"),
    SERVICES("Servizi", "🔧", "services", "Studio Bianchi", "other"),
    TRAVEL("Viaggi", "✈️", "travel", "Agenzia Viaggi", "travel"),
    PARKING("Parcheggio", "🅿️", "parking", "Parcheggio Duomo", "travel"),
    EDUCATION("Istruzione", "🎓", "education", "Libreria Aurora", "other"),
    OTHER("Altro", "▦", "other", "ABT Store", "other");

    val label: String get() = I18n.t(title)

    companion object {
        fun detect(name: String): MerchantCategory {
            val lower = name.lowercase(Locale.ROOT)
            if (lower.isBlank()) return OTHER
            val rules = listOf(
                CAFE to listOf("caffè", "caffe", "cafe", "coffee", "espresso", "bar ", "panificio", "pasticceria", "gelateria"),
                RESTAURANT to listOf("ristorante", "restaurant", "trattoria", "osteria", "pizzeria", "pizza", "sushi", "bistro", "burger"),
                HOTEL to listOf("hotel", "albergo", "hostel", "b&b", "resort", "motel"),
                GROCERY to listOf("market", "supermercato", "supermarket", "esselunga", "coop", "conad", "lidl", "aldi", "carrefour"),
                PHARMACY to listOf("farmacia", "pharmacy", "apotheke", "pharmacie"),
                TAXI to listOf("taxi", "uber", "cab"),
                TRANSPORT to listOf("metro", "trenitalia", "train", "bus", "tram", "atac", "trasport"),
                FUEL to listOf("benzina", "carburante", "fuel", "eni", "q8", "shell", "tamoil"),
                ELECTRONICS to listOf("apple store", "elettronica", "mediaworld", "unieuro", "tech", "computer"),
                FASHION to listOf("boutique", "fashion", "abbigliamento", "zara", "h&m", "moda", "scarpe"),
                ENTERTAINMENT to listOf("cinema", "teatro", "netflix", "spotify", "museo"),
                HEALTH to listOf("ospedale", "clinica", "dentista", "medico", "analisi"),
                BEAUTY to listOf("salone", "parrucchiere", "beauty", "estetista", "spa"),
                TRAVEL to listOf("agenzia viaggi", "travel", "booking", "airbnb", "ryanair"),
                PARKING to listOf("parcheggio", "parking", "garage", "sosta"),
                EDUCATION to listOf("scuola", "università", "corso", "libreria", "library"),
                SERVICES to listOf("studio", "consulenza", "assicurazione", "banca", "poste")
            )
            for ((category, keys) in rules) {
                if (keys.any { lower.contains(it) }) return category
            }
            return RETAIL
        }
    }
}

// MARK: - Formattazione

object Fmt {
    private val rates = mapOf(
        "usd" to 1.0, "eur" to 0.92, "gbp" to 0.79, "chf" to 0.88,
        "jpy" to 151.0, "cny" to 7.2, "cad" to 1.36, "aud" to 1.52,
        "nzd" to 1.64, "sek" to 10.5, "nok" to 10.7, "dkk" to 6.9,
        "pln" to 4.0, "czk" to 23.2, "huf" to 360.0, "ron" to 4.6,
        "try" to 32.0, "rub" to 92.0, "inr" to 83.0, "brl" to 5.0,
        "mxn" to 17.0, "zar" to 18.5, "sgd" to 1.34, "hkd" to 7.8,
        "krw" to 1340.0, "ils" to 3.7, "aed" to 3.67
    )

    fun rate(code: String): Double = rates[code.lowercase(Locale.ROOT)] ?: 1.0

    fun symbol(code: String): String = when (code.lowercase(Locale.ROOT)) {
        "usd" -> "$"
        "eur" -> "€"
        "gbp" -> "£"
        "jpy", "cny" -> "¥"
        "chf" -> "CHF "
        "cad", "aud", "nzd", "sgd", "hkd", "mxn" -> "$"
        "inr" -> "₹"
        "krw" -> "₩"
        "brl" -> "R$"
        "rub" -> "₽"
        "try" -> "₺"
        "zar" -> "R"
        "sek", "nok", "dkk" -> "kr "
        "pln" -> "zł "
        else -> code.uppercase(Locale.ROOT) + " "
    }

    fun money(value: Double, code: String = Store.currency, decimals: Int = 2): String {
        val format = DecimalFormat("#,##0", DecimalFormatSymbols.getInstance(Locale.US))
        format.minimumFractionDigits = decimals
        format.maximumFractionDigits = decimals
        return symbol(code) + format.format(if (value.isFinite()) value else 0.0)
    }

    fun fiat(usd: Double): String {
        if (Store.hideBalances) return "••••"
        return money(usd * rate(Store.currency), Store.currency)
    }

    fun amount(value: Double, decimals: Int = 3): String {
        if (Store.hideBalances) return "••••"
        val format = DecimalFormat("#,##0", DecimalFormatSymbols.getInstance(Locale.US))
        val abs = kotlin.math.abs(value)
        format.maximumFractionDigits = when {
            abs >= 1000 -> 2
            abs >= 1 -> minOf(decimals, 3)
            else -> 6
        }
        format.minimumFractionDigits = 0
        return format.format(value)
    }

    fun quantity(value: Double): String {
        return if (value == value.toLong().toDouble()) value.toLong().toString()
        else String.format(Locale.US, "%.2f", value)
    }

    fun date(value: Long): String =
        SimpleDateFormat("dd/MM/yyyy", Locale.getDefault()).format(Date(value))

    fun time(value: Long): String =
        SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(value))

    fun dateTime(value: Long): String =
        SimpleDateFormat("dd/MM/yyyy · HH:mm", Locale.getDefault()).format(Date(value))

    fun longDate(value: Long): String =
        SimpleDateFormat("d MMMM yyyy, HH:mm", Locale.getDefault()).format(Date(value))
}

// MARK: - Archivio

object Store {
    private lateinit var prefs: SharedPreferences

    var language by mutableStateOf("system")
    var currency by mutableStateOf("usd")
    var hideBalances by mutableStateOf(false)
    var profileName by mutableStateOf("Luca")
    var profileEmail by mutableStateOf("lucabrelle@icloud.com")
    var plan by mutableStateOf("max")
    var pin by mutableStateOf("")
    var biometrics by mutableStateOf(true)
    var cardLocked by mutableStateOf(false)
    var cardLast4 by mutableStateOf("4242")
    var cardHolder by mutableStateOf("Luca")

    val positions = mutableStateListOf<Position>()
    val payments = mutableStateListOf<Payment>()
    val cashEntries = mutableStateListOf<CashEntry>()

    val coins = listOf(
        Coin("bitcoin", "BTC", "Bitcoin", 68420.0, 2.4),
        Coin("ethereum", "ETH", "Ethereum", 3540.0, 1.8),
        Coin("solana", "SOL", "Solana", 172.4, -1.2),
        Coin("cardano", "ADA", "Cardano", 0.62, 3.1),
        Coin("ripple", "XRP", "XRP", 0.58, -0.8),
        Coin("dogecoin", "DOGE", "Dogecoin", 0.16, 5.2),
        Coin("polkadot", "DOT", "Polkadot", 8.4, -2.1),
        Coin("chainlink", "LINK", "Chainlink", 17.8, 0.9),
        Coin("polygon", "POL", "Polygon", 0.72, -0.4),
        Coin("avalanche", "AVAX", "Avalanche", 36.2, 1.1),
        Coin("tron", "TRX", "TRON", 0.12, 0.3),
        Coin("litecoin", "LTC", "Litecoin", 84.5, -1.7)
    )

    val isOwner: Boolean
        get() = profileEmail.trim().lowercase(Locale.ROOT) == "lucabrelle@icloud.com"

    /** Piano effettivo: l'account owner ha sempre Max. */
    val effectivePlan: String
        get() = if (isOwner) "max" else plan

    var cashBalance by mutableStateOf(0.0)
        private set

    fun init(context: Context) {
        if (::prefs.isInitialized) return
        prefs = context.getSharedPreferences("abt.wallet", Context.MODE_PRIVATE)
        language = prefs.getString("language", "system") ?: "system"
        currency = prefs.getString("currency", "usd") ?: "usd"
        hideBalances = prefs.getBoolean("hideBalances", false)
        profileName = prefs.getString("profileName", "Luca") ?: "Luca"
        profileEmail = prefs.getString("profileEmail", "lucabrelle@icloud.com") ?: "lucabrelle@icloud.com"
        plan = prefs.getString("plan", "max") ?: "max"
        pin = prefs.getString("pin", "") ?: ""
        biometrics = prefs.getBoolean("biometrics", true)
        cardLocked = prefs.getBoolean("cardLocked", false)
        cardLast4 = prefs.getString("cardLast4", "4242") ?: "4242"
        cardHolder = prefs.getString("cardHolder", profileName) ?: profileName
        I18n.apply(language)
        loadPositions()
        loadPayments()
        loadCash()
        if (positions.isEmpty() && payments.isEmpty() && cashEntries.isEmpty()) seed()
        recalcCash()
    }

    fun persist() {
        if (!::prefs.isInitialized) return
        prefs.edit()
            .putString("language", language)
            .putString("currency", currency)
            .putBoolean("hideBalances", hideBalances)
            .putString("profileName", profileName)
            .putString("profileEmail", profileEmail)
            .putString("plan", plan)
            .putString("pin", pin)
            .putBoolean("biometrics", biometrics)
            .putBoolean("cardLocked", cardLocked)
            .putString("cardLast4", cardLast4)
            .putString("cardHolder", cardHolder)
            .apply()

        val pos = JSONArray()
        positions.forEach { p ->
            pos.put(JSONObject().apply {
                put("id", p.id); put("coinId", p.coinId); put("symbol", p.symbol)
                put("amount", p.amount); put("price", p.price)
            })
        }
        val pay = JSONArray()
        payments.forEach { p ->
            pay.put(JSONObject().apply {
                put("id", p.id); put("symbol", p.symbol); put("amount", p.amount)
                put("currency", p.currency); put("last4", p.last4); put("date", p.date)
                put("merchant", p.merchant); put("category", p.category)
                put("refunded", p.refunded); put("debitUsd", p.debitUsd)
            })
        }
        val cash = JSONArray()
        cashEntries.forEach { c ->
            cash.put(JSONObject().apply {
                put("id", c.id); put("amount", c.amount); put("note", c.note); put("date", c.date)
            })
        }
        prefs.edit().putString("positions", pos.toString())
            .putString("payments", pay.toString())
            .putString("cash", cash.toString())
            .apply()
    }

    private fun loadPositions() {
        positions.clear()
        val raw = prefs.getString("positions", null) ?: return
        runCatching {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val o = array.getJSONObject(i)
                positions.add(
                    Position(
                        o.optString("id", UUID.randomUUID().toString()),
                        o.optString("coinId", "bitcoin"),
                        o.optString("symbol", "BTC"),
                        o.optDouble("amount", 0.0),
                        o.optDouble("price", 0.0)
                    )
                )
            }
        }
    }

    private fun loadPayments() {
        payments.clear()
        val raw = prefs.getString("payments", null) ?: return
        runCatching {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val o = array.getJSONObject(i)
                payments.add(
                    Payment(
                        o.optString("id", UUID.randomUUID().toString()),
                        o.optString("symbol", "ABT"),
                        o.optDouble("amount", 0.0),
                        o.optString("currency", "USD"),
                        o.optString("last4", "4242"),
                        o.optLong("date", System.currentTimeMillis()),
                        o.optString("merchant", ""),
                        o.optString("category", "other"),
                        o.optBoolean("refunded", false),
                        o.optDouble("debitUsd", 0.0)
                    )
                )
            }
        }
    }

    private fun loadCash() {
        cashEntries.clear()
        val raw = prefs.getString("cash", null) ?: return
        runCatching {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val o = array.getJSONObject(i)
                cashEntries.add(
                    CashEntry(
                        o.optString("id", UUID.randomUUID().toString()),
                        o.optDouble("amount", 0.0),
                        o.optString("note", ""),
                        o.optLong("date", System.currentTimeMillis())
                    )
                )
            }
        }
    }

    private fun recalcCash() {
        cashBalance = cashEntries.sumOf { it.amount }
    }

    private fun seed() {
        positions.add(Position(UUID.randomUUID().toString(), "bitcoin", "BTC", 0.042, 61200.0))
        positions.add(Position(UUID.randomUUID().toString(), "ethereum", "ETH", 1.25, 3180.0))
        positions.add(Position(UUID.randomUUID().toString(), "solana", "SOL", 12.5, 148.0))
        cashEntries.add(CashEntry(UUID.randomUUID().toString(), 1250.0, "Saldo iniziale", System.currentTimeMillis() - 86400000L))
        val now = System.currentTimeMillis()
        payments.add(Payment(UUID.randomUUID().toString(), "BTC", 24.5, "EUR", "4242", now - 3600000L, "Caffè Centrale", "food", false, 26.6))
        payments.add(Payment(UUID.randomUUID().toString(), "ETH", 68.0, "EUR", "4242", now - 86400000L, "Market 24", "shopping", false, 73.9))
        payments.add(Payment(UUID.randomUUID().toString(), "ABT", 120.0, "EUR", "4242", now - 172800000L, "Hotel Aurora", "travel", false, 130.4))
        payments.add(Payment(UUID.randomUUID().toString(), "BTC", 12.0, "EUR", "4242", now - 259200000L, "Cinema Astra", "entertainment", false, 13.0))
        payments.add(Payment(UUID.randomUUID().toString(), "SOL", 43.0, "EUR", "4242", now - 345600000L, "Farmacia Verde", "shopping", true, 46.7))
        recalcCash()
        persist()
    }

    fun rate(code: String = currency): Double = Fmt.rate(code)

    fun toUSD(amount: Double, code: String = currency): Double = amount / rate(code)

    val portfolioValue: Double
        get() = positions.sumOf { position ->
            val live = coins.firstOrNull { it.id == position.coinId }?.price ?: position.price
            live * position.amount
        }

    val totalValue: Double get() = portfolioValue + cashBalance

    fun livePrice(position: Position): Double =
        coins.firstOrNull { it.id == position.coinId }?.price ?: position.price

    fun addPosition(coin: Coin, amount: Double) {
        val existing = positions.indexOfFirst { it.coinId == coin.id }
        if (existing >= 0) {
            val old = positions[existing]
            positions[existing] = old.copy(amount = old.amount + amount)
        } else {
            positions.add(Position(UUID.randomUUID().toString(), coin.id, coin.symbol, amount, coin.price))
        }
        persist()
    }

    fun removePosition(id: String) {
        positions.removeAll { it.id == id }
        persist()
    }

    fun addCash(amount: Double, note: String) {
        cashEntries.add(0, CashEntry(UUID.randomUUID().toString(), amount, note, System.currentTimeMillis()))
        recalcCash()
        persist()
    }

    fun removeCash(amount: Double, note: String) {
        cashEntries.add(0, CashEntry(UUID.randomUUID().toString(), -amount, note, System.currentTimeMillis()))
        recalcCash()
        persist()
    }

    fun recordPayment(
        symbol: String,
        amount: Double,
        currency: String,
        last4: String,
        merchant: String,
        category: String,
        debitUsd: Double? = null
    ): Payment {
        val cleanMerchant = merchant.trim()
        val usd = debitUsd ?: toUSD(amount, currency)
        val payment = Payment(
            id = UUID.randomUUID().toString(),
            symbol = symbol,
            amount = amount,
            currency = currency,
            last4 = last4,
            date = System.currentTimeMillis(),
            merchant = if (cleanMerchant.isEmpty()) symbol else cleanMerchant,
            category = category,
            refunded = false,
            debitUsd = usd
        )
        payments.add(0, payment)
        cashEntries.add(0, CashEntry(UUID.randomUUID().toString(), -usd, "Pagamento " + payment.merchant, payment.date))
        recalcCash()
        persist()
        return payment
    }

    fun refund(id: String) {
        val index = payments.indexOfFirst { it.id == id }
        if (index < 0) return
        val payment = payments[index]
        if (payment.refunded) return
        payments[index] = payment.copy(refunded = true)
        cashEntries.add(0, CashEntry(UUID.randomUUID().toString(), payment.debitUsd, "Rimborso " + payment.merchant, System.currentTimeMillis()))
        recalcCash()
        persist()
    }

    fun addCashEntry(amount: Double, note: String) {
        cashEntries.add(0, CashEntry(UUID.randomUUID().toString(), amount, note, System.currentTimeMillis()))
        recalcCash()
        persist()
    }

    fun wipeAll() {
        positions.clear()
        payments.clear()
        cashEntries.clear()
        cashBalance = 0.0
        persist()
    }

    fun updatePlan(value: String) {
        plan = value
        persist()
    }

    fun paymentsThisMonth(): Double = payments.filter { !it.refunded }.sumOf { it.debitUsd }

    fun spendingByCategory(): List<Pair<String, Double>> {
        val map = mutableMapOf<String, Double>()
        payments.filter { !it.refunded }.forEach { p ->
            map[p.category] = (map[p.category] ?: 0.0) + p.debitUsd
        }
        return map.toList().sortedByDescending { it.second }
    }
}

// MARK: - Ricevuta

object ReceiptCategory {
    fun label(raw: String): String = when (raw) {
        "food" -> I18n.t("Ristorante")
        "travel" -> I18n.t("Viaggi")
        "shopping" -> I18n.t("Acquisti")
        "entertainment" -> I18n.t("Intrattenimento")
        "bills" -> I18n.t("Bollette")
        else -> I18n.t("Altro")
    }
}

data class ReceiptData(
    val number: String,
    val merchant: String,
    val category: String,
    val date: Long,
    val items: List<ReceiptItem>,
    val subtotal: Double,
    val discount: Double,
    val serviceRate: Double,
    val service: Double,
    val taxRate: Double,
    val tax: Double,
    val tip: Double,
    val total: Double,
    val currency: String,
    val cardBrand: String,
    val last4: String,
    val holder: String,
    val network: String,
    val authCode: String,
    val transactionId: String,
    val status: String,
    val note: String
) {
    companion object {
        fun build(
            merchant: String,
            category: String,
            items: List<ReceiptItem> = emptyList(),
            total: Double,
            taxRate: Double = 22.0,
            currency: String = Store.currency.uppercase(Locale.ROOT),
            cardBrand: String = "ABT Pay",
            last4: String = Store.cardLast4,
            holder: String = Store.cardHolder,
            status: String = I18n.t("Completato"),
            note: String = "",
            date: Long = System.currentTimeMillis()
        ): ReceiptData {
            val itemsTotal = items.sumOf { it.total }
            val base = if (itemsTotal > 0) itemsTotal else total
            val service = 0.0
            val gross = base
            val tax = if (taxRate > 0) gross * taxRate / (100 + taxRate) else 0.0
            val seed = (merchant + "|" + total + "|" + date).hashCode().toUInt().toString(16).uppercase(Locale.ROOT).padStart(8, '0')
            val dateFmt = SimpleDateFormat("yyyyMMdd", Locale.US).format(Date(date))
            return ReceiptData(
                number = "ABT-$dateFmt-${seed.take(4)}",
                merchant = merchant,
                category = category,
                date = date,
                items = items,
                subtotal = base,
                discount = 0.0,
                serviceRate = 0.0,
                service = service,
                taxRate = taxRate,
                tax = tax,
                tip = 0.0,
                total = gross,
                currency = currency.uppercase(Locale.ROOT),
                cardBrand = cardBrand,
                last4 = last4,
                holder = holder,
                network = "ABT Mainnet",
                authCode = seed.take(6),
                transactionId = "0x" + seed + seed,
                status = status,
                note = note
            )
        }

        fun fromPayment(payment: Payment): ReceiptData = build(
            merchant = payment.merchant,
            category = ReceiptCategory.label(payment.category),
            items = listOf(ReceiptItem(payment.merchant, 1.0, payment.amount)),
            total = payment.amount,
            taxRate = 0.0,
            currency = payment.currency,
            cardBrand = payment.symbol + " · ABT Pay",
            last4 = payment.last4,
            status = if (payment.refunded) I18n.t("Rimborsato") else I18n.t("Completato"),
            date = payment.date
        )
    }

    fun money(value: Double): String = Fmt.money(value, currency)

    fun plainText(): String {
        val width = 46
        val thin = "-".repeat(width)
        val thick = "=".repeat(width)
        fun center(text: String): String {
            if (text.length >= width) return text
            val pad = (width - text.length) / 2
            return " ".repeat(pad) + text
        }
        fun columns(left: String, right: String): String {
            val available = maxOf(1, width - right.length - 1)
            val trimmed = if (left.length > available) left.take(available) else left
            return trimmed + " ".repeat(maxOf(1, width - trimmed.length - right.length)) + right
        }
        fun label(title: String, value: String): String {
            val key = title.uppercase(Locale.getDefault())
            val prefix = if (key.length < 18) key + " ".repeat(18 - key.length) else "$key "
            return prefix + value
        }
        val lines = mutableListOf<String>()
        lines += thick
        lines += center("ABT WALLET")
        lines += center(I18n.t("Ricevuta").uppercase(Locale.getDefault()))
        lines += center(I18n.t("Documento non fiscale"))
        lines += thick
        lines += label(I18n.t("Numero ricevuta"), number)
        lines += label(I18n.t("Data"), Fmt.date(date))
        lines += label(I18n.t("Ora"), Fmt.time(date))
        lines += label(I18n.t("Esercente"), merchant)
        lines += label(I18n.t("Categoria esercente"), category)
        lines += thin
        lines += columns(I18n.t("Articolo").uppercase(Locale.getDefault()), I18n.t("Totale").uppercase(Locale.getDefault()))
        lines += thin
        val rows = if (items.isEmpty()) listOf(ReceiptItem(category, 1.0, subtotal)) else items
        rows.take(24).forEach { item ->
            lines += columns(item.name, money(item.total))
            if (item.quantity != 1.0) lines += columns("  ${Fmt.quantity(item.quantity)} × ${money(item.unitPrice)}", "")
        }
        lines += thin
        lines += columns(I18n.t("Subtotale"), money(subtotal))
        if (discount > 0) lines += columns(I18n.t("Sconto"), "-" + money(discount))
        if (tax > 0) {
            lines += columns(I18n.t("Imponibile"), money(subtotal - discount + service + tip - tax))
            lines += columns(I18n.t("IVA") + " " + taxRate.toInt() + "%", money(tax))
        }
        lines += thick
        lines += columns(I18n.t("Totale").uppercase(Locale.getDefault()), money(total))
        lines += thick
        lines += I18n.t("Pagato con").uppercase(Locale.getDefault())
        lines += label(I18n.t("Metodo"), cardBrand)
        lines += label(I18n.t("Carta"), "•••• $last4")
        lines += label(I18n.t("Titolare"), holder)
        lines += label(I18n.t("Rete"), network)
        lines += label(I18n.t("Autorizzazione"), authCode)
        lines += label(I18n.t("Stato"), status)
        lines += label(I18n.t("ID transazione"), transactionId.take(24))
        if (note.isNotEmpty()) lines += label(I18n.t("Ricevuta"), note)
        lines += thin
        lines += center("ABT Wallet · Android")
        lines += center(I18n.t("Grazie"))
        lines += thick
        return lines.joinToString("\n")
    }

    fun qrPayload(): String =
        "ABT|$number|$merchant|${money(total)}|${Fmt.date(date)} ${Fmt.time(date)}|$transactionId"
}
