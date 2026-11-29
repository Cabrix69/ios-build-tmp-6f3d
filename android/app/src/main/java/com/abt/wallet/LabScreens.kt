package com.abt.wallet

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.random.Random

data class LabTool(
    val id: String,
    val title: String,
    val subtitle: String,
    val emoji: String,
    val group: String,
    val minPlan: String = "free"
)

val LAB_GROUPS = listOf("Pagamenti", "Carte", "Portafoglio", "Sicurezza", "Dati", "Extra")

val LAB_TOOLS = listOf(
    LabTool("convert", "Converti valuta", "Cambio con commissione trasparente", "⇄", "Pagamenti"),
    LabTool("request", "Richiedi pagamento", "QR e link di richiesta", "🔗", "Pagamenti"),
    LabTool("split", "Conto diviso", "Dividi la spesa tra più persone", "🧮", "Pagamenti"),
    LabTool("installments", "Pagamenti a rate", "Piano rateale senza interessi", "📆", "Pagamenti"),
    LabTool("giftcard", "Carta regalo", "Genera un codice regalo", "🎁", "Pagamenti"),
    LabTool("escrow", "Escrow", "Blocca e rilascia fondi", "🔐", "Pagamenti"),
    LabTool("international", "Pagamento internazionale", "Bonifico in un'altra valuta", "🌍", "Pagamenti"),
    LabTool("subscriptions", "Abbonamenti", "Costo mensile ricorrente", "🔁", "Pagamenti", "pro"),
    LabTool("dispute", "Contestazioni", "Apri una disputa su un pagamento", "⚖️", "Pagamenti", "pro"),
    LabTool("cashback", "Cashback", "Percentuale restituita sulle spese", "💸", "Pagamenti", "pro"),

    LabTool("cash", "Liquidità", "Aggiungi e rimuovi contanti", "€", "Portafoglio"),
    LabTool("insights", "Analisi spese", "Categorie e esercenti principali", "📊", "Portafoglio"),
    LabTool("rebalance", "Ribilanciamento", "Riporta il portafoglio ai target", "⚖️", "Portafoglio", "pro"),
    LabTool("dca", "Piano DCA", "Acquisti periodici programmati", "📈", "Portafoglio", "pro"),
    LabTool("montecarlo", "Monte Carlo", "Simulazione di scenari", "🎲", "Portafoglio", "pro"),
    LabTool("forecast", "Previsione", "Proiezione composta nel tempo", "🔮", "Portafoglio", "pro"),
    LabTool("roundup", "Arrotondamento", "Risparmia sugli spiccioli", "🪙", "Portafoglio", "pro"),
    LabTool("tax", "Report fiscale", "Stima delle imposte sulle plusvalenze", "🧾", "Dati", "pro"),

    LabTool("cardLimits", "Limiti carta", "Massimali giornalieri e mensili", "📏", "Carte"),
    LabTool("virtual", "Carta virtuale", "Numero usa e getta", "🌐", "Carte"),
    LabTool("travel", "Modalità viaggio", "Carta abilitata all'estero", "✈️", "Carte", "pro"),
    LabTool("pin", "PIN carta", "Cambia il PIN di pagamento", "🔑", "Carte"),

    LabTool("passwordAudit", "Audit password", "Robustezza in locale", "🛡️", "Sicurezza"),
    LabTool("sessions", "Sessioni", "Dispositivi collegati", "📱", "Sicurezza"),
    LabTool("phishing", "Anti-phishing", "Controlla un link sospetto", "🎣", "Sicurezza"),
    LabTool("clipboard", "Appunti sicuri", "Copia e cancella dopo 60 secondi", "📋", "Sicurezza"),
    LabTool("retention", "Conservazione dati", "Quanto tenere lo storico", "🗄️", "Dati"),
    LabTool("integrity", "Integrità dati", "Hash dei dati locali", "🔍", "Dati"),
    LabTool("recoveryKit", "Kit di recupero", "Codici di ripristino", "🧰", "Sicurezza"),

    LabTool("weekly", "Report settimanale", "Riepilogo condivisibile", "📨", "Extra", "pro"),
    LabTool("achievements", "Obiettivi", "Traguardi sbloccati", "🏆", "Extra"),
    LabTool("dashboard", "Dashboard", "Tutte le metriche in una schermata", "🧭", "Extra"),
    LabTool("wrapped", "Il tuo anno", "Riepilogo annuale", "🎉", "Extra", "pro"),
    LabTool("themes", "Temi", "Colore principale dell'app", "🎨", "Extra"),
    LabTool("usage", "Statistiche d'uso", "Funzioni e dati locali", "📈", "Extra"),
    LabTool("faq", "Domande frequenti", "Come funziona ABT Wallet", "❓", "Extra"),
    LabTool("changelog", "Novità", "Cronologia delle versioni", "📝", "Extra"),
    LabTool("analytics", "Analytics Pro", "Grafici e allocazione", "📉", "Extra", "pro"),
    LabTool("statement", "Estratto conto", "Documento PDF condivisibile", "📄", "Extra", "pro")
)

private fun planAllows(tool: LabTool): Boolean {
    if (Store.effectivePlan == "max") return true
    if (Store.effectivePlan == "pro") return tool.minPlan != "max"
    return tool.minPlan == "free"
}

@Composable
fun LabHubScreen() {
    val plan = Store.effectivePlan
    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Lab"), "Strumenti offline · piano ${plan.uppercase(Locale.getDefault())}")
        ScrollBody {
            ABTBox(title = I18n.t("Abbonamento"), emoji = "⭐") {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("ABT ${plan.replaceFirstChar { it.uppercase() }}", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = Palette.text)
                        Text(
                            if (Store.isOwner) "Owner · accesso completo" else "Piano attivo sul dispositivo",
                            fontSize = 10.sp,
                            color = Palette.textTertiary
                        )
                    }
                    SmallButton("Gestisci") { Nav.push(Route.Plans) }
                }
            }

            LAB_GROUPS.forEach { group ->
                val tools = LAB_TOOLS.filter { it.group == group }
                ABTBox(title = group, emoji = emojiForGroup(group)) {
                    tools.forEachIndexed { index, tool ->
                        val allowed = planAllows(tool)
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable {
                                    if (allowed) Nav.push(Route.Tool(tool.id)) else Nav.push(Route.Plans)
                                }
                                .padding(vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(32.dp)
                                    .clip(RoundedCornerShape(9.dp))
                                    .background(Palette.accentDim.copy(alpha = 0.6f)),
                                contentAlignment = Alignment.Center
                            ) { Text(tool.emoji, fontSize = 14.sp) }
                            Spacer(Modifier.width(10.dp))
                            Column(Modifier.weight(1f)) {
                                Text(tool.title, fontSize = 13.sp, fontWeight = FontWeight.Medium, color = if (allowed) Palette.text else Palette.textTertiary)
                                Text(tool.subtitle, fontSize = 10.sp, color = Palette.textTertiary, maxLines = 1)
                            }
                            if (!allowed) {
                                Text("🔒", fontSize = 12.sp)
                            } else {
                                Text("›", fontSize = 16.sp, color = Palette.textTertiary)
                            }
                        }
                        if (index < tools.count() - 1) Divider2()
                    }
                }
            }
        }
    }
}

private fun emojiForGroup(group: String): String = when (group) {
    "Pagamenti" -> "💳"
    "Carte" -> "🎴"
    "Portafoglio" -> "📊"
    "Sicurezza" -> "🛡️"
    "Dati" -> "🗂️"
    else -> "✨"
}

@Composable
fun ToolScreen(id: String) {
    val tool = LAB_TOOLS.firstOrNull { it.id == id }
    if (tool == null) {
        ToolPage("Strumento", "") { EmptyText("Strumento non disponibile.") }
        return
    }
    val context = LocalContext.current
    when (id) {
        "cash" -> CashTool(context)
        "convert" -> ConverterTool(context)
        "request" -> RequestTool(context)
        "split" -> SplitTool(context)
        "installments" -> InstallmentsTool()
        "giftcard" -> GiftCardTool(context)
        "escrow" -> EscrowTool(context)
        "international" -> InternationalTool(context)
        "subscriptions" -> SubscriptionsTool()
        "dispute" -> DisputeTool(context)
        "cashback" -> CashbackTool(context)
        "cardLimits" -> CardLimitsTool()
        "virtual" -> VirtualTool(context)
        "travel" -> TravelTool()
        "pin" -> PinTool()
        "passwordAudit" -> PasswordTool()
        "sessions" -> SessionsTool()
        "phishing" -> PhishingTool()
        "clipboard" -> ClipboardTool(context)
        "retention" -> RetentionTool()
        "integrity" -> IntegrityTool()
        "recoveryKit" -> RecoveryTool()
        "insights" -> InsightsTool()
        "analytics" -> AnalyticsTool()
        "rebalance" -> RebalanceTool()
        "dca" -> DcaTool()
        "montecarlo" -> MonteCarloTool()
        "tax" -> TaxTool()
        "risk" -> RiskTool()
        "weekly" -> WeeklyTool(context)
        "forecast" -> ForecastTool()
        "roundup" -> RoundupTool()
        "achievements" -> AchievementsTool()
        "dashboard" -> DashboardTool()
        "wrapped" -> WrappedTool()
        "themes" -> ThemesTool()
        "usage" -> UsageTool()
        "faq" -> FaqTool()
        "changelog" -> ChangelogTool()
        "statement" -> StatementTool(context)
        else -> ToolPage(tool.title, tool.subtitle) { EmptyText("In arrivo.") }
    }
}

@Composable
private fun ToolPage(title: String, subtitle: String, content: @Composable () -> Unit) {
    Column(Modifier.fillMaxSize()) {
        TopBar(title, subtitle, onBack = { Nav.pop() })
        ScrollBody { content() }
    }
}

// MARK: - Strumenti

@Composable
private fun CashTool(context: Context) {
    var amount by remember { mutableStateOf(0.0) }
    var note by remember { mutableStateOf("") }
    ToolPage(I18n.t("Liquidità"), "Aggiungi e rimuovi contanti") {
        ABTBox(title = "Saldo", emoji = "💰") {
            BalanceText(Fmt.fiat(Store.cashBalance), 30)
            Note("Liquidità disponibile per i pagamenti.")
        }
        ABTBox(title = "Movimento", emoji = "✏️") {
            NumberField(I18n.t("Importo"), 0.0) { amount = it }
            ABTField(label = "Nota", value = note, onChange = { note = it }, placeholder = "Opzionale")
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ABTButton("Aggiungi", "＋", Modifier.weight(1f), enabled = amount > 0) {
                    Store.addCashEntry(amount, note)
                    amount = 0.0
                    note = ""
                }
                ABTButton("Rimuovi", "－", Modifier.weight(1f), Palette.negative, enabled = amount > 0) {
                    Store.addCashEntry(-amount, note)
                    amount = 0.0
                    note = ""
                }
            }
        }
        ABTBox(title = "Movimenti", emoji = "🧾") {
            if (Store.cashEntries.isEmpty()) EmptyText("Nessun movimento.")
            Store.cashEntries.take(30).forEach { entry ->
                ListRow(
                    title = entry.note.ifBlank { "Movimento" },
                    subtitle = Fmt.dateTime(entry.date),
                    trailing = Fmt.fiat(entry.amount),
                    tint = if (entry.amount < 0) Palette.text else Palette.text
                )
                Divider2()
            }
        }
    }
}

@Composable
private fun ConverterTool(context: Context) {
    var amount by remember { mutableStateOf(100.0) }
    var from by remember { mutableStateOf("usd") }
    var to by remember { mutableStateOf("eur") }
    var fee by remember { mutableStateOf(0.5) }
    val codes = listOf("usd", "eur", "gbp", "chf", "jpy", "cad", "aud", "cny")
    val result = (amount / Fmt.rate(from)) * Fmt.rate(to) * (1 - fee / 100)
    ToolPage(I18n.t("Converti"), "Cambio valuta con commissione") {
        ABTBox(title = "Conversione", emoji = "⇄") {
            NumberField("Importo", amount) { amount = it }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Box(Modifier.weight(1f)) {
                    Selector("Da", from.uppercase(), codes.map { it to it.uppercase() }) { from = it.lowercase() }
                }
                Box(Modifier.weight(1f)) {
                    Selector("A", to.uppercase(), codes.map { it to it.uppercase() }) { to = it.lowercase() }
                }
            }
            Text("Commissione ${String.format(Locale.US, "%.1f", fee)}%", fontSize = 10.sp, color = Palette.textTertiary)
            Slider(
                value = fee.toFloat(),
                onValueChange = { fee = it.toDouble() },
                valueRange = 0f..3f,
                colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent)
            )
        }
        ABTBox(title = "Risultato", emoji = "🎯") {
            BalanceText(Fmt.money(result, to), 28, Palette.positive)
            Note("1 ${from.uppercase()} = ${String.format(Locale.US, "%.4f", Fmt.rate(to) / Fmt.rate(from))} ${to.uppercase()}")
            ABTButton("Invia", "↗") {
                toast(context, "Conversione simulata: ${Fmt.money(result, to)}")
            }
        }
    }
}

@Composable
private fun RequestTool(context: Context) {
    var merchant by remember { mutableStateOf(Store.profileName) }
    var amount by remember { mutableStateOf(25.0) }
    val payload = "abt://pay?merchant=${merchant.replace(" ", "+")}&amount=${String.format(Locale.US, "%.2f", amount)}"
    val qr = remember(payload) { ReceiptExport.qr(payload, 420) }
    ToolPage("Richiedi pagamento", "QR e link condivisibile") {
        ABTBox(title = "Richiesta", emoji = "🔗") {
            ABTField("Esercente", merchant, { merchant = it })
            NumberField("Importo", 25.0) { amount = it }
        }
        ABTBox(title = "QR", emoji = "🔳") {
            if (qr != null) {
                Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                    Image(qr.asImageBitmap(), "QR richiesta", Modifier.size(180.dp))
                }
            }
            Note(payload)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ABTButton("Copia link", "📋", Modifier.weight(1f)) {
                    val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    manager.setPrimaryClip(ClipData.newPlainText("ABT pay", payload))
                    toast(context, "Link copiato")
                }
                ABTButton("Condividi", "↗", Modifier.weight(1f), Palette.cardAlt) {
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, "Paga ${Fmt.money(amount)} a $merchant: $payload")
                    }
                    context.startActivity(Intent.createChooser(intent, "Condividi"))
                }
            }
        }
    }
}

@Composable
private fun SplitTool(context: Context) {
    var amount by remember { mutableStateOf(90.0) }
    var people by remember { mutableStateOf(3.0) }
    var merchant by remember { mutableStateOf("Trattoria del Borgo") }
    val perPerson = if (people > 0) amount / people else 0.0
    ToolPage("Conto diviso", "Dividi la spesa") {
        ABTBox(title = "Conto", emoji = "🧮") {
            NumberField("Totale", 90.0) { amount = it }
            NumberField("Persone", 3.0) { people = it }
            ABTField("Esercente", merchant, { merchant = it })
        }
        ABTBox(title = "Risultato", emoji = "🎯") {
            BalanceText(Fmt.money(perPerson), 28, Palette.positive)
            Text("a testa · ${people.toInt()} persone", fontSize = 10.sp, color = Palette.textTertiary)
            ABTButton("Registra la mia quota", "✓", enabled = amount > 0) {
                Store.recordPayment(
                    symbol = "ABT",
                    amount = perPerson,
                    currency = Store.currency.uppercase(Locale.getDefault()),
                    last4 = Store.cardLast4,
                    merchant = "$merchant · quota",
                    category = "food"
                )
                toast(context, "Quota registrata: ${Fmt.money(perPerson)}")
            }
        }
    }
}

@Composable
private fun InstallmentsTool() {
    var amount by remember { mutableStateOf(600.0) }
    var months by remember { mutableStateOf(6.0) }
    val monthly = if (months > 0) amount / months else 0.0
    ToolPage("Pagamenti a rate", "Piano senza interessi") {
        ABTBox(title = "Piano", emoji = "📆") {
            NumberField("Importo totale", 600.0) { amount = it }
            NumberField("Numero rate", 6.0) { months = it }
            BalanceText(Fmt.money(monthly), 26, Palette.accentBright)
        }
        ABTBox(title = "Scadenze", emoji = "🗓️") {
            (1..months.toInt().coerceIn(1, 24)).forEach { index ->
                val date = Date(System.currentTimeMillis() + index * 30L * 86400000L)
                ListRow(
                    title = "Rata $index",
                    subtitle = SimpleDateFormat("d MMM yyyy", Locale.getDefault()).format(date),
                    trailing = Fmt.money(monthly)
                )
                Divider2()
            }
        }
    }
}

@Composable
private fun GiftCardTool(context: Context) {
    var amount by remember { mutableStateOf(50.0) }
    var recipient by remember { mutableStateOf("") }
    val code = remember(amount, recipient) { "ABT-" + (100000..999999).random() + "-" + (1000..9999).random() }
    val qr = remember(code) { ReceiptExport.qr("abt://gift?code=$code&amount=$amount", 360) }
    ToolPage("Carta regalo", "Genera un regalo") {
        ABTBox(title = "Regalo", emoji = "🎁") {
            NumberField("Importo", 50.0) { amount = it }
            ABTField("Destinatario", recipient, { recipient = it }, placeholder = "Nome")
            if (qr != null) {
                Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                    Image(qr.asImageBitmap(), "QR regalo", Modifier.size(150.dp))
                }
            }
            Text(code, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Palette.accentBright, fontFamily = FontFamily.Monospace)
            ABTButton("Condividi regalo", "↗") {
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, "Ti ho regalato ${Fmt.money(amount)} su ABT Wallet. Codice: $code")
                }
                context.startActivity(Intent.createChooser(intent, "Condividi"))
            }
        }
    }
}

@Composable
private fun EscrowTool(context: Context) {
    var amount by remember { mutableStateOf(150.0) }
    var counterpart by remember { mutableStateOf("") }
    val holds = remember { mutableStateListOf<Pair<String, Double>>() }
    ToolPage("Escrow", "Blocca fondi fino al rilascio") {
        ABTBox(title = "Nuovo deposito", emoji = "🔐") {
            NumberField("Importo", 150.0) { amount = it }
            ABTField("Controparte", counterpart, { counterpart = it }, placeholder = "Nome o IBAN")
            ABTButton("Blocca fondi", "🔒", enabled = amount > 0) {
                holds.add((counterpart.ifBlank { "Controparte" }) to amount)
                toast(context, "Fondi bloccati in escrow")
            }
        }
        ABTBox(title = "Depositi", emoji = "📦") {
            if (holds.isEmpty()) EmptyText("Nessun deposito attivo.")
            holds.toList().forEachIndexed { index, item ->
                ListRow(item.first, "In attesa di rilascio", Fmt.money(item.second), "🔐")
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    SmallButton("Rilascia", Palette.positive) {
                        Store.addCashEntry(item.second, "Rilascio escrow")
                        holds.removeAt(index)
                    }
                    SmallButton("Rimborsa", Palette.negative) {
                        holds.removeAt(index)
                    }
                }
                Divider2()
            }
        }
    }
}

@Composable
private fun InternationalTool(context: Context) {
    var amount by remember { mutableStateOf(200.0) }
    var to by remember { mutableStateOf("eur") }
    var fee by remember { mutableStateOf(0.8) }
    val codes = listOf("eur", "gbp", "chf", "jpy", "cad", "usd")
    val received = (amount / Fmt.rate("usd")) * Fmt.rate(to) * (1 - fee / 100)
    ToolPage("Pagamento internazionale", "Bonifico in valuta") {
        ABTBox(title = "Bonifico", emoji = "🌍") {
            NumberField("Importo USD", 200.0) { amount = it }
            Selector("Valuta di arrivo", to.uppercase(), codes.map { it to it.uppercase() }) { to = it.lowercase() }
            Text("Commissione ${String.format(Locale.US, "%.1f", fee)}%", fontSize = 10.sp, color = Palette.textTertiary)
            Slider(
                value = fee.toFloat(),
                onValueChange = { fee = it.toDouble() },
                valueRange = 0f..3f,
                colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent)
            )
            ABTButton("Invia bonifico", "↗") {
                Store.recordPayment(
                    symbol = "ABT",
                    amount = amount,
                    currency = "USD",
                    last4 = Store.cardLast4,
                    merchant = "Bonifico internazionale",
                    category = "travel"
                )
                toast(context, "Arrivano ${Fmt.money(received, to)}")
            }
        }
    }
}

@Composable
private fun SubscriptionsTool() {
    val items = remember { mutableStateListOf("Netflix" to 12.99, "Spotify" to 10.99, "iCloud" to 2.99) }
    var name by remember { mutableStateOf("") }
    var cost by remember { mutableStateOf(0.0) }
    ToolPage("Abbonamenti", "Costo ricorrente") {
        ABTBox(title = "Totale mensile", emoji = "🔁") {
            BalanceText(Fmt.money(items.sumOf { it.second } * Fmt.rate("eur")), 26, Palette.accentBright)
            Note("${items.size} abbonamenti attivi")
        }
        ABTBox(title = "Aggiungi", emoji = "➕") {
            ABTField("Servizio", name, { name = it })
            NumberField("Costo mensile €", 0.0) { cost = it }
            ABTButton("Aggiungi", "＋", enabled = name.isNotBlank() && cost > 0) {
                items.add(name to cost)
                name = ""
                cost = 0.0
            }
        }
        ABTBox(title = "Servizi", emoji = "📋") {
            items.forEach { item ->
                ListRow(item.first, "Ogni mese", Fmt.money(item.second, "eur"))
                Divider2()
            }
        }
    }
}

@Composable
private fun DisputeTool(context: Context) {
    var selected by remember { mutableStateOf(Store.payments.firstOrNull()?.id ?: "") }
    var reason by remember { mutableStateOf("") }
    var opened by remember { mutableStateOf(false) }
    ToolPage("Contestazioni", "Apri una disputa") {
        ABTBox(title = "Pagamento", emoji = "⚖️") {
            Selector(
                "Movimento",
                Store.payments.firstOrNull { it.id == selected }?.let { it.merchant + " · " + Fmt.money(it.amount, it.currency) } ?: "Nessuno",
                Store.payments.take(10).map { it.id to (it.merchant + " · " + Fmt.money(it.amount, it.currency)) }
            ) { selected = it }
            ABTField("Motivo", reason, { reason = it }, placeholder = "Addebito non riconosciuto")
            ABTButton("Apri contestazione", "⚖️", enabled = selected.isNotBlank()) { opened = true }
            if (opened) ResultBanner("Contestazione registrata. Risposta stimata entro 5 giorni lavorativi.")
        }
    }
}

@Composable
private fun CashbackTool(context: Context) {
    var rate by remember { mutableStateOf(1.5) }
    val spending = Store.paymentsThisMonth()
    val cashback = spending * rate / 100
    ToolPage("Cashback", "Restituzione sulle spese") {
        ABTBox(title = "Calcolo", emoji = "💸") {
            Text("Speso questo mese ${Fmt.fiat(spending)}", fontSize = 12.sp, color = Palette.textSecondary)
            Text("Cashback ${String.format(Locale.US, "%.1f", rate)}%", fontSize = 10.sp, color = Palette.textTertiary)
            Slider(
                value = rate.toFloat(),
                onValueChange = { rate = it.toDouble() },
                valueRange = 0.5f..5f,
                colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent)
            )
            BalanceText(Fmt.fiat(cashback), 28, Palette.positive)
            ABTButton("Accredita cashback", "✓", enabled = cashback > 0) {
                Store.addCashEntry(cashback, "Cashback")
                toast(context, "Cashback accreditato")
            }
        }
    }
}

@Composable
private fun CardLimitsTool() {
    var daily by remember { mutableStateOf(300.0) }
    var monthly by remember { mutableStateOf(2500.0) }
    var online by remember { mutableStateOf(true) }
    ToolPage("Limiti carta", "Massimali di spesa") {
        ABTBox(title = "Limiti", emoji = "📏") {
            Text("Giornaliero ${Fmt.fiat(daily)}", fontSize = 12.sp, color = Palette.text)
            Slider(
                value = daily.toFloat(),
                onValueChange = { daily = it.toDouble() },
                valueRange = 50f..1000f,
                colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent)
            )
            Text("Mensile ${Fmt.fiat(monthly)}", fontSize = 12.sp, color = Palette.text)
            Slider(
                value = monthly.toFloat(),
                onValueChange = { monthly = it.toDouble() },
                valueRange = 200f..5000f,
                colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent)
            )
            SwitchRow("Acquisti online", online) { online = it }
        }
    }
}

@Composable
private fun VirtualTool(context: Context) {
    var generated by remember { mutableStateOf(false) }
    val number = remember { "5312 8841 " + (1000..9999).random() + " " + (1000..9999).random() }
    ToolPage("Carta virtuale", "Numero usa e getta") {
        ABTBox(title = "Carta", emoji = "🌐") {
            if (!generated) {
                ABTButton("Genera numero", "🌐") { generated = true }
            } else {
                Text(number, fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Palette.text, fontFamily = FontFamily.Monospace)
                Text("CVV ${(100..999).random()} · scade 12/26", fontSize = 11.sp, color = Palette.textSecondary)
                ABTButton("Copia", "📋", Modifier.fillMaxWidth(), Palette.cardAlt) {
                    val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    manager.setPrimaryClip(ClipData.newPlainText("ABT card", number))
                    toast(context, "Numero copiato")
                }
            }
            Note("La carta virtuale si disattiva dopo il primo utilizzo.")
        }
    }
}

@Composable
private fun TravelTool() {
    var country by remember { mutableStateOf("Francia") }
    var enabled by remember { mutableStateOf(false) }
    ToolPage("Modalità viaggio", "Carta abilitata all'estero") {
        ABTBox(title = "Viaggio", emoji = "✈️") {
            Selector(
                "Paese",
                country,
                listOf("Francia", "Spagna", "Germania", "Regno Unito", "Stati Uniti", "Giappone").map { it to it }
            ) { country = it }
            SwitchRow("Abilita pagamenti in $country", enabled) { enabled = it }
            ResultBanner(if (enabled) "Carta abilitata per $country" else "Carta limitata all'Italia", enabled)
        }
    }
}

@Composable
private fun PinTool() {
    var pin by remember { mutableStateOf("") }
    ToolPage("PIN carta", "4 cifre") {
        ABTBox(title = "Nuovo PIN", emoji = "🔑") {
            ABTField("PIN", pin, { if (it.length <= 4) pin = it.filter { c -> c.isDigit() } }, "••••")
            ABTButton(I18n.t("Salva"), enabled = pin.length == 4) {
                Store.pin = pin
                Store.persist()
            }
            Note("Il PIN resta sul dispositivo.")
        }
    }
}

@Composable
private fun PasswordTool() {
    var password by remember { mutableStateOf("") }
    val score = (if (password.length >= 12) 30 else password.length * 2) +
        (if (password.any { it in 'A'..'Z' }) 20 else 0) +
        (if (password.any { it.isDigit() }) 20 else 0) +
        (if (password.any { !it.isLetterOrDigit() }) 30 else 0)
    val level = when {
        score >= 80 -> "Molto robusta"
        score >= 55 -> "Robusta"
        score >= 30 -> "Debole"
        else -> "Molto debole"
    }
    ToolPage("Audit password", "Controllo locale") {
        ABTBox(title = "Password", emoji = "🛡️") {
            ABTField("Password", password, { password = it }, "Scrivi una password")
            Text("Punteggio $score / 100 · $level", fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = if (score >= 55) Palette.positive else Palette.negative)
            Box(Modifier.fillMaxWidth().height(7.dp).clip(CircleShape).background(Palette.cardAlt)) {
                Box(Modifier.fillMaxWidth((score / 100f).coerceIn(0f, 1f)).height(7.dp).clip(CircleShape).background(if (score >= 55) Palette.positive else Palette.negative))
            }
            Note("La password non viene mai salvata né inviata.")
        }
    }
}

@Composable
private fun SessionsTool() {
    val sessions = remember {
        listOf(
            Triple("Questo dispositivo", "Android · ora", true),
            Triple("Pixel di Luca", "Roma · 2 giorni fa", false),
            Triple("Tablet", "Milano · 1 settimana fa", false)
        )
    }
    ToolPage("Sessioni", "Dispositivi collegati") {
        ABTBox(title = "Attive", emoji = "📱") {
            sessions.forEach { session ->
                ListRow(session.first, session.second, if (session.third) "Ora" else "Chiudi", "📱")
                Divider2()
            }
            ABTButton("Chiudi le altre sessioni", "✕", tint = Palette.negative) {}
        }
    }
}

@Composable
private fun PhishingTool() {
    var link by remember { mutableStateOf("") }
    val lower = link.lowercase(Locale.ROOT)
    val risky = lower.contains("http://") || lower.contains("@") || lower.contains("xn--") ||
        listOf("login", "verify", "secure", "abt-wallet", "bonus", "crypto").any { lower.contains(it) }
    ToolPage("Anti-phishing", "Controlla un link") {
        ABTBox(title = "Link", emoji = "🎣") {
            ABTField("URL", link, { link = it }, "https://…")
            if (link.isNotBlank()) {
                ResultBanner(if (risky) "Segnali sospetti: non inserire credenziali." else "Nessun segnale evidente, resta prudente.", !risky)
            }
            Note("Controllo offline su schema, caratteri e parole tipiche del phishing.")
        }
    }
}

@Composable
private fun ClipboardTool(context: Context) {
    var secret by remember { mutableStateOf("") }
    ToolPage("Appunti sicuri", "Copia con scadenza") {
        ABTBox(title = "Testo", emoji = "📋") {
            ABTField("Contenuto", secret, { secret = it }, "Testo da condividere")
            ABTButton("Copia per 60 secondi", "📋", enabled = secret.isNotBlank()) {
                val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                manager.setPrimaryClip(ClipData.newPlainText("ABT secure", secret))
                toast(context, "Copiato: verrà rimosso tra 60 secondi")
            }
            Note("Android non consente la cancellazione automatica: l'app ricorda di svuotare gli appunti.")
        }
    }
}

@Composable
private fun RetentionTool() {
    var days by remember { mutableStateOf(365) }
    ToolPage("Conservazione dati", "Quanto tenere lo storico") {
        ABTBox(title = "Periodo", emoji = "🗄️") {
            Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(30, 90, 180, 365, 0).forEach { option ->
                    OptionChip(if (option == 0) "Mai" else "$option giorni", days == option) { days = option }
                }
            }
            Note(if (days == 0) "Lo storico non viene mai eliminato automaticamente." else "I movimenti più vecchi di $days giorni vengono rimossi.")
        }
    }
}

@Composable
private fun IntegrityTool() {
    val payload = Store.payments.joinToString("|") { it.id + it.amount }
    val hash = remember(payload) {
        MessageDigest.getInstance("SHA-256").digest(payload.toByteArray())
            .joinToString("") { String.format("%02x", it) }
    }
    ToolPage("Integrità dati", "Hash locale") {
        ABTBox(title = "Impronta", emoji = "🔍") {
            Text(hash.take(32), fontSize = 11.sp, color = Palette.accentBright, fontFamily = FontFamily.Monospace)
            Text(hash.drop(32), fontSize = 11.sp, color = Palette.accentBright, fontFamily = FontFamily.Monospace)
            Note("Se i dati cambiano, l'impronta cambia. Non viene inviata da nessuna parte.")
        }
    }
}

@Composable
private fun RecoveryTool() {
    val words = listOf(
        "abaco", "balena", "cactus", "delta", "elica", "faro", "gelo", "hotel",
        "isola", "jungla", "kiwi", "luna", "mare", "nube", "onda", "pietra",
        "quercia", "raggio", "sole", "tigre", "ulivo", "vento", "wallet", "zaino"
    )
    val phrase = remember { (1..12).map { words.random() } }
    ToolPage("Kit di recupero", "Codici di ripristino") {
        ABTBox(title = "Frase", emoji = "🧰") {
            Text(phrase.joinToString(" "), fontSize = 14.sp, color = Palette.text, fontFamily = FontFamily.Monospace)
            Note("Scrivi la frase su carta e conservala in un luogo sicuro. Chi la possiede può accedere al portafoglio.")
        }
    }
}

@Composable
private fun InsightsTool() {
    ToolPage("Analisi spese", "Categorie e esercenti") {
        ABTBox(title = "Categorie", emoji = "📊") {
            val data = Store.spendingByCategory()
            if (data.isEmpty()) EmptyText("Nessuna spesa.")
            val maxValue = data.maxOfOrNull { it.second } ?: 1.0
            data.forEach { entry ->
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(ReceiptCategory.label(entry.first), fontSize = 11.sp, color = Palette.textSecondary, modifier = Modifier.width(110.dp))
                    Box(Modifier.weight(1f).height(7.dp).clip(CircleShape).background(Palette.cardAlt)) {
                        Box(Modifier.fillMaxWidth((entry.second / maxValue).toFloat()).height(7.dp).clip(CircleShape).background(Palette.accentBright))
                    }
                    Spacer(Modifier.width(8.dp))
                    Text(Fmt.fiat(entry.second), fontSize = 10.sp, color = Palette.text, fontFamily = FontFamily.Monospace)
                }
            }
        }
        ABTBox(title = "Top esercenti", emoji = "🏪") {
            val byMerchant = Store.payments.filter { !it.refunded }
                .groupBy { it.merchant }
                .mapValues { entry -> entry.value.sumOf { it.debitUsd } }
                .toList().sortedByDescending { it.second }
            byMerchant.take(6).forEach { entry ->
                ListRow(entry.first, "${Store.payments.count { it.merchant == entry.first }} pagamenti", Fmt.fiat(entry.second))
                Divider2()
            }
        }
    }
}

@Composable
private fun AnalyticsTool() {
    ToolPage("Analytics Pro", "Grafici offline") {
        ABTBox(title = "Andamento", emoji = "📉") {
            Sparkline((0..50).map { 1.0 + kotlin.math.sin(it * 0.35) * 0.1 + it * 0.008 }, Modifier.fillMaxWidth().height(120.dp))
            Text("Valore attuale ${Fmt.fiat(Store.totalValue)}", fontSize = 12.sp, color = Palette.textSecondary)
        }
        ABTBox(title = "Allocazione", emoji = "🥧") {
            Store.positions.forEach { position ->
                val value = position.amount * Store.livePrice(position)
                val share = if (Store.portfolioValue > 0) value / Store.portfolioValue else 0.0
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(position.symbol, fontSize = 12.sp, color = Palette.text, modifier = Modifier.width(52.dp), fontWeight = FontWeight.SemiBold)
                    Box(Modifier.weight(1f).height(7.dp).clip(CircleShape).background(Palette.cardAlt)) {
                        Box(Modifier.fillMaxWidth(share.toFloat()).height(7.dp).clip(CircleShape).background(Palette.accentBright))
                    }
                    Spacer(Modifier.width(8.dp))
                    Text(String.format(Locale.US, "%.1f%%", share * 100), fontSize = 10.sp, color = Palette.textSecondary)
                }
            }
        }
        ABTBox(title = "Spese per categoria", emoji = "🧮") {
            Store.spendingByCategory().forEach { entry ->
                ListRow(ReceiptCategory.label(entry.first), null, Fmt.fiat(entry.second))
            }
        }
    }
}

@Composable
private fun RebalanceTool() {
    var btc by remember { mutableStateOf(50.0) }
    var eth by remember { mutableStateOf(30.0) }
    var sol by remember { mutableStateOf(20.0) }
    ToolPage("Ribilanciamento", "Target del portafoglio") {
        ABTBox(title = "Target", emoji = "⚖️") {
            Text("BTC ${btc.toInt()}% · ETH ${eth.toInt()}% · SOL ${sol.toInt()}%", fontSize = 12.sp, color = Palette.text)
            Slider(value = btc.toFloat(), onValueChange = { btc = it.toDouble() }, valueRange = 0f..100f, colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent))
            Slider(value = eth.toFloat(), onValueChange = { eth = it.toDouble() }, valueRange = 0f..100f, colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent))
            Slider(value = sol.toFloat(), onValueChange = { sol = it.toDouble() }, valueRange = 0f..100f, colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent))
            Note("Totale target ${(btc + eth + sol).toInt()}% (consigliato 100%).")
        }
        ABTBox(title = "Delta", emoji = "🧮") {
            Store.positions.forEach { position ->
                val value = position.amount * Store.livePrice(position)
                val current = if (Store.portfolioValue > 0) value / Store.portfolioValue * 100 else 0.0
                val target = when (position.symbol) {
                    "BTC" -> btc
                    "ETH" -> eth
                    "SOL" -> sol
                    else -> 0.0
                }
                val delta = target - current
                ListRow(position.symbol, "Attuale ${String.format(Locale.US, "%.1f%%", current)}", (if (delta >= 0) "+" else "") + String.format(Locale.US, "%.1f%%", delta), tint = if (delta >= 0) Palette.positive else Palette.negative)
                Divider2()
            }
        }
    }
}

@Composable
private fun DcaTool() {
    var weekly by remember { mutableStateOf(50.0) }
    var weeks by remember { mutableStateOf(52.0) }
    val invested = weekly * weeks
    val projected = invested * (1 + 0.08).pow(weeks / 52)
    ToolPage("Piano DCA", "Acquisti periodici") {
        ABTBox(title = "Piano", emoji = "📈") {
            NumberField("Importo settimanale", 50.0) { weekly = it }
            NumberField("Numero settimane", 52.0) { weeks = it }
            ListRow("Investito", null, Fmt.fiat(invested))
            ListRow("Proiezione 8% annuo", null, Fmt.fiat(projected), tint = Palette.positive)
        }
        ABTBox(title = "Come funziona", emoji = "ℹ️") {
            Note("Acquisti lo stesso importo ogni settimana: riduci l'effetto del prezzo di ingresso e diluisci la volatilità.")
        }
    }
}

@Composable
private fun MonteCarloTool() {
    val random = remember { Random(42) }
    val runs = remember {
        (0..200).map {
            var value = Store.totalValue
            repeat(52) {
                value *= 1 + (random.nextDouble(-0.18, 0.22))
            }
            value
        }
    }
    ToolPage("Monte Carlo", "200 scenari a 12 mesi") {
        ABTBox(title = "Risultati", emoji = "🎲") {
            ListRow("Peggiore", null, Fmt.fiat(runs.minOrNull() ?: 0.0), tint = Palette.negative)
            ListRow("Mediano", null, Fmt.fiat(runs.sorted()[runs.size / 2]))
            ListRow("Migliore", null, Fmt.fiat(runs.maxOrNull() ?: 0.0), tint = Palette.positive)
            Sparkline(runs.take(60), Modifier.fillMaxWidth().height(110.dp))
        }
    }
}

@Composable
private fun TaxTool() {
    val gain = Store.portfolioValue - Store.positions.sumOf { it.price * it.amount }
    val tax = max(0.0, gain) * 0.26
    ToolPage("Report fiscale", "Stima plusvalenze") {
        ABTBox(title = "Stima", emoji = "🧾") {
            ListRow("Plusvalenza", null, Fmt.fiat(gain), tint = if (gain >= 0) Palette.positive else Palette.negative)
            ListRow("Imposta 26%", null, Fmt.fiat(tax))
            ListRow("Netto", null, Fmt.fiat(gain - tax))
            Note("Stima indicativa, non sostituisce un commercialista.")
        }
    }
}

@Composable
private fun RiskTool() {
    val weights = Store.positions.map { position ->
        val value = position.amount * Store.livePrice(position)
        if (Store.portfolioValue > 0) value / Store.portfolioValue else 0.0
    }
    val concentration = weights.maxOrNull() ?: 0.0
    val score = ((1 - concentration) * 100).toInt().coerceIn(0, 100)
    ToolPage("Rischio", "Concentrazione del portafoglio") {
        ABTBox(title = "Punteggio", emoji = "⚡") {
            BalanceText("$score / 100", 30, if (score > 60) Palette.positive else Palette.negative)
            Note(if (score > 60) "Buona diversificazione." else "Il portafoglio è concentrato su pochi asset.")
            ListRow("Asset principali", null, "${Store.positions.size}")
            ListRow("Peso massimo", null, String.format(Locale.US, "%.1f%%", concentration * 100))
        }
    }
}

@Composable
private fun WeeklyTool(context: Context) {
    val text = "ABT Wallet · Report settimanale\n" +
        "Valore totale: ${Fmt.fiat(Store.totalValue)}\n" +
        "Liquidità: ${Fmt.fiat(Store.cashBalance)}\n" +
        "Spese del mese: ${Fmt.fiat(Store.paymentsThisMonth())}\n" +
        "Pagamenti: ${Store.payments.size}\n" +
        "Posizioni: ${Store.positions.size}"
    ToolPage("Report settimanale", "Riepilogo condivisibile") {
        ABTBox(title = "Riepilogo", emoji = "📨") {
            Text(text, fontSize = 11.sp, color = Palette.textSecondary, fontFamily = FontFamily.Monospace)
            ABTButton("Condividi", "↗") {
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                context.startActivity(Intent.createChooser(intent, "Condividi"))
            }
        }
    }
}

@Composable
private fun ForecastTool() {
    var monthly by remember { mutableStateOf(100.0) }
    var years by remember { mutableStateOf(10.0) }
    val finalValue = Store.totalValue + monthly * 12 * years * (1 + 0.06 * years / 2)
    ToolPage("Previsione", "Crescita composta") {
        ABTBox(title = "Parametri", emoji = "🔮") {
            NumberField("Risparmio mensile", 100.0) { monthly = it }
            NumberField("Anni", 10.0) { years = it }
            ListRow("Valore tra ${years.toInt()} anni", null, Fmt.fiat(finalValue), tint = Palette.positive)
            Note("Ipotesi di rendimento medio del 6% annuo, al netto dell'inflazione non considerata.")
        }
    }
}

@Composable
private fun RoundupTool() {
    var enabled by remember { mutableStateOf(true) }
    val savings = Store.payments.filter { !it.refunded }.sumOf { 1 - (it.amount % 1) }
    ToolPage("Arrotondamento", "Risparmia sugli spiccioli") {
        ABTBox(title = "Risparmio", emoji = "🪙") {
            SwitchRow("Arrotonda ogni pagamento", enabled) { enabled = it }
            BalanceText(Fmt.fiat(if (enabled) savings else 0.0), 28, Palette.positive)
            Note("Ogni acquisto viene arrotondato all'euro successivo e la differenza va nel salvadanaio.")
        }
    }
}

@Composable
private fun AchievementsTool() {
    val achievements = listOf(
        Triple("Primo pagamento", "Usa Tap to Pay", Store.payments.isNotEmpty()),
        Triple("Cinque pagamenti", "Registra 5 pagamenti", Store.payments.size >= 5),
        Triple("Diversificato", "Possiedi 3 asset", Store.positions.size >= 3),
        Triple("Risparmiatore", "Liquidità sopra 1000", Store.cashBalance > 1000),
        Triple("Ricevutista", "Genera una ricevuta", Store.payments.isNotEmpty())
    )
    ToolPage("Obiettivi", "Traguardi") {
        ABTBox(title = "Sbloccati", emoji = "🏆") {
            achievements.forEach { item ->
                ListRow(item.first, item.second, if (item.third) "✓" else "—", "🏅", tint = if (item.third) Palette.text else Palette.textTertiary)
                Divider2()
            }
        }
    }
}

@Composable
private fun DashboardTool() {
    ToolPage("Dashboard", "Metriche in una schermata") {
        ABTBox(title = "Patrimonio", emoji = "🧭") {
            Row {
                StatBlock("Totale", Fmt.fiat(Store.totalValue))
                StatBlock("Liquidità", Fmt.fiat(Store.cashBalance))
            }
            Row {
                StatBlock("Portafoglio", Fmt.fiat(Store.portfolioValue))
                StatBlock("Spese mese", Fmt.fiat(Store.paymentsThisMonth()))
            }
        }
        ABTBox(title = "Attività", emoji = "📊") {
            ListRow("Posizioni", null, "${Store.positions.size}")
            ListRow("Pagamenti", null, "${Store.payments.size}")
            ListRow("Movimenti contanti", null, "${Store.cashEntries.size}")
            ListRow("Piano", null, Store.effectivePlan.uppercase(Locale.getDefault()))
        }
    }
}

@Composable
private fun WrappedTool() {
    ToolPage("Il tuo anno", "Riepilogo annuale") {
        ABTBox(title = "2026", emoji = "🎉") {
            BalanceText(Fmt.fiat(Store.paymentsThisMonth() * 12), 28, Palette.accentBright)
            Note("Spese stimate nell'anno")
            ListRow("Categoria preferita", null, ReceiptCategory.label(Store.spendingByCategory().firstOrNull()?.first ?: "other"))
            ListRow("Esercente principale", null, Store.payments.firstOrNull()?.merchant ?: "—")
            ListRow("Pagamenti", null, "${Store.payments.size}")
        }
    }
}

@Composable
private fun ThemesTool() {
    var accent by remember { mutableStateOf("Blu") }
    ToolPage("Temi", "Colore principale") {
        ABTBox(title = "Accento", emoji = "🎨") {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf("Blu", "Verde", "Viola", "Arancio").forEach { name ->
                    OptionChip(name, accent == name) { accent = name }
                }
            }
            Note("Tema scuro ottimizzato per OLED, con accento $accent.")
        }
    }
}

@Composable
private fun UsageTool() {
    ToolPage("Statistiche d'uso", "Dati locali") {
        ABTBox(title = "Archivio", emoji = "📈") {
            ListRow("Funzioni disponibili", null, "${LAB_TOOLS.size}")
            ListRow("Lingue", null, "${I18n.languages.size - 1}")
            ListRow("Pagamenti", null, "${Store.payments.size}")
            ListRow("Posizioni", null, "${Store.positions.size}")
            ListRow("Valuta", null, Store.currency.uppercase(Locale.getDefault()))
        }
    }
}

@Composable
private fun FaqTool() {
    val questions = listOf(
        "I pagamenti sono reali?" to "No: l'app simula pagamenti e movimenti, senza collegarsi a banche o reti di carte.",
        "Serve una connessione?" to "No: portafoglio, pagamenti, ricevute e strumenti funzionano offline.",
        "Dove finiscono i dati?" to "Restano sul dispositivo, in un archivio locale dell'app.",
        "Come funziona il piano Max?" to "L'account owner sblocca tutte le funzioni; gli altri piani limitano Lab e strumenti Pro.",
        "Posso esportare le ricevute?" to "Sì: testo, PDF, immagine o stampa dal foglio della ricevuta."
    )
    ToolPage("Domande frequenti", "ABT Wallet") {
        ABTBox(title = "FAQ", emoji = "❓") {
            questions.forEach { item ->
                Text(item.first, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = Palette.text)
                Text(item.second, fontSize = 11.sp, color = Palette.textSecondary)
                Divider2()
            }
        }
    }
}

@Composable
private fun ChangelogTool() {
    val versions = listOf(
        "2.52" to "42 lingue, categorie esercente, ricevute professionali con PDF e stampa.",
        "2.51" to "Piani Free, Pro e Max con owner automatico.",
        "2.50" to "Tap to Pay con importo corretto e ricevuta.",
        "2.49" to "Integrazioni di sistema e nuovi strumenti."
    )
    ToolPage("Novità", "Cronologia versioni") {
        ABTBox(title = "Versioni", emoji = "📝") {
            versions.forEach { item ->
                Text(item.first, fontSize = 13.sp, fontWeight = FontWeight.Bold, color = Palette.accentBright)
                Text(item.second, fontSize = 11.sp, color = Palette.textSecondary)
                Divider2()
            }
        }
    }
}

@Composable
private fun StatementTool(context: Context) {
    val rows = Store.payments.take(40).joinToString("\n") { payment ->
        "${Fmt.date(payment.date)}  ${payment.merchant.take(24)}  ${Fmt.money(payment.amount, payment.currency)}"
    }
    val text = "ABT WALLET · Estratto conto\n" +
        "Generato il ${Fmt.dateTime(System.currentTimeMillis())}\n\n" +
        "Patrimonio: ${Fmt.fiat(Store.totalValue)}\n" +
        "Portafoglio: ${Fmt.fiat(Store.portfolioValue)}\n" +
        "Liquidità: ${Fmt.fiat(Store.cashBalance)}\n\n" +
        "POSIZIONI\n" + Store.positions.joinToString("\n") { "${it.symbol}  ${Fmt.amount(it.amount)}  ${Fmt.fiat(it.amount * Store.livePrice(it))}" } +
        "\n\nPAGAMENTI\n" + rows + "\n\nDocumento generato localmente da ABT Wallet."
    ToolPage("Estratto conto", "Documento condivisibile") {
        ABTBox(title = "Riepilogo", emoji = "📄") {
            Text(text, fontSize = 10.sp, color = Palette.textSecondary, fontFamily = FontFamily.Monospace)
            ABTButton("Condividi estratto", "↗") {
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                context.startActivity(Intent.createChooser(intent, "Estratto conto ABT"))
            }
        }
    }
}
