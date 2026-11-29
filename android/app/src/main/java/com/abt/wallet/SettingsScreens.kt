package com.abt.wallet

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.speech.RecognizerIntent
import android.speech.tts.TextToSpeech
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.util.Locale

// MARK: - Altro e impostazioni

@Composable
fun MoreScreen() {
    val context = LocalContext.current
    var dialog by remember { mutableStateOf<String?>(null) }

    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Altro"), "Profilo, piano e impostazioni")
        ScrollBody {
            ABTBox(title = "Profilo", emoji = "👤") {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(44.dp)
                            .clip(CircleShape)
                            .background(Palette.accentDim),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(Store.profileName.take(1).uppercase(Locale.getDefault()), fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Palette.accentBright)
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text(Store.profileName, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = Palette.text)
                        Text(Store.profileEmail, fontSize = 10.sp, color = Palette.textTertiary)
                    }
                    if (Store.isOwner) {
                        Text("OWNER", fontSize = 8.sp, fontWeight = FontWeight.Bold, color = Palette.gold)
                    }
                }
            }

            ABTBox(title = I18n.t("Abbonamento"), emoji = "⭐") {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("ABT ${Store.effectivePlan.replaceFirstChar { it.uppercase() }}", fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Palette.text)
                        Text(
                            when (Store.effectivePlan) {
                                "max" -> "Tutte le funzioni, per sempre su questo dispositivo"
                                "pro" -> "Lab esteso e strumenti Pro"
                                else -> "Funzioni base e 3 gruppi Lab"
                            },
                            fontSize = 10.sp,
                            color = Palette.textTertiary
                        )
                    }
                    SmallButton("Piani") { Nav.push(Route.Plans) }
                }
            }

            ABTBox(title = I18n.t("Impostazioni"), emoji = "⚙️") {
                ListRow(I18n.t("Lingua"), I18n.label(Store.language), "›", "🌐") { dialog = "language" }
                Divider2()
                ListRow(I18n.t("Valuta"), Store.currency.uppercase(Locale.getDefault()), "›", "💱") { dialog = "currency" }
                Divider2()
                SwitchRow(I18n.t("Nascondi saldi"), Store.hideBalances) {
                    Store.hideBalances = it
                    Store.persist()
                }
                Divider2()
                ListRow(I18n.t("Sicurezza"), if (Store.pin.isEmpty()) "Nessun PIN" else "PIN attivo", "›", "🔒") { dialog = "security" }
                Divider2()
                ListRow("Ecosistema Android", "Calendario, contatti, mappe, voce", "›", "🤖") { Nav.push(Route.Ecosystem) }
                Divider2()
                ListRow("Analytics Pro", "Allocazione e spese", "›", "📉") { Nav.push(Route.Tool("analytics")) }
                Divider2()
                ListRow("Estratto conto", "Documento condivisibile", "›", "📄") { Nav.push(Route.Tool("statement")) }
            }

            ABTBox(title = I18n.t("Backup"), emoji = "🗂️") {
                ListRow(I18n.t("Esporta CSV"), "Pagamenti e movimenti", "↗", "📑") { exportCsv(context) }
                Divider2()
                ListRow("Backup JSON", "Copia completa dei dati", "↗", "💾") { backup(context) }
                Divider2()
                ListRow("Copia dati", "Appunti", "📋", "📋") { copyData(context) }
                Divider2()
                ListRow(I18n.t("Elimina"), "Azzera tutti i dati locali", trailing = "⚠️", emoji = "🗑️", tint = Palette.negative) { dialog = "wipe" }
            }

            ABTBox(title = I18n.t("Informazioni"), emoji = "ℹ️") {
                ListRow(I18n.t("Versione"), "2.52 (build 1)", null, "📱")
                Divider2()
                ListRow("Piattaforma", "Android · ${android.os.Build.VERSION.RELEASE}", null, "🤖")
                Divider2()
                ListRow(I18n.t("Informazioni"), "Privacy, funzioni e limiti", "›", "❔") { Nav.push(Route.About) }
            }
        }
    }

    when (dialog) {
        "language" -> LanguageDialog { dialog = null }
        "currency" -> CurrencyDialog { dialog = null }
        "security" -> Sheet(I18n.t("Sicurezza"), { dialog = null }) {
            SwitchRow("Blocco biometrico", Store.biometrics) {
                Store.biometrics = it
                Store.persist()
            }
            ABTField(
                label = "PIN app (4 cifre)",
                value = Store.pin,
                onChange = {
                    Store.pin = it.filter { c -> c.isDigit() }.take(4)
                    Store.persist()
                },
                placeholder = "••••"
            )
            Note("Il PIN protegge l'apertura dell'app e resta sul dispositivo.")
            ABTButton(I18n.t("Salva")) { dialog = null }
        }
        "wipe" -> AlertDialog(
            onDismissRequest = { dialog = null },
            title = { Text("Azzerare tutti i dati?") },
            text = { Text("Posizioni, pagamenti e movimenti verranno eliminati dal dispositivo.") },
            confirmButton = {
                TextButton(onClick = {
                    Store.wipeAll()
                    dialog = null
                    toast(context, "Dati azzerati")
                }) { Text(I18n.t("Elimina"), color = Palette.negative) }
            },
            dismissButton = { TextButton(onClick = { dialog = null }) { Text(I18n.t("Annulla")) } }
        )
    }
}

@Composable
private fun LanguageDialog(onDismiss: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(I18n.t("Lingua")) },
        text = {
            LazyColumn(modifier = Modifier.height(420.dp)) {
                items(I18n.languages) { option ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable {
                                Store.language = option.first
                                I18n.apply(option.first)
                                Store.persist()
                                onDismiss()
                            }
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(option.second, fontSize = 14.sp, color = Palette.text, modifier = Modifier.weight(1f))
                        if (Store.language == option.first) {
                            Text("✓", color = Palette.accentBright)
                        }
                    }
                }
            }
        },
        confirmButton = { TextButton(onClick = onDismiss) { Text(I18n.t("Annulla")) } }
    )
}

@Composable
private fun CurrencyDialog(onDismiss: () -> Unit) {
    val codes = listOf("usd", "eur", "gbp", "chf", "jpy", "cny", "cad", "aud", "chf", "sek", "pln", "inr", "brl", "try", "rub")
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(I18n.t("Valuta")) },
        text = {
            LazyColumn(modifier = Modifier.height(380.dp)) {
                items(codes.distinct()) { code ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable {
                                Store.currency = code
                                Store.persist()
                                onDismiss()
                            }
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("${code.uppercase(Locale.getDefault())} · ${Fmt.symbol(code)}", fontSize = 14.sp, color = Palette.text, modifier = Modifier.weight(1f))
                        if (Store.currency == code) Text("✓", color = Palette.accentBright)
                    }
                }
            }
        },
        confirmButton = { TextButton(onClick = onDismiss) { Text(I18n.t("Annulla")) } }
    )
}

private fun exportCsv(context: Context) {
    val builder = StringBuilder("data;esercente;categoria;importo;valuta;carta;rimborsato\n")
    Store.payments.forEach { payment ->
        builder.append(Fmt.date(payment.date)).append(';')
            .append(payment.merchant.replace(";", " ")).append(';')
            .append(ReceiptCategory.label(payment.category)).append(';')
            .append(String.format(Locale.US, "%.2f", payment.amount)).append(';')
            .append(payment.currency).append(';')
            .append("•••• ").append(payment.last4).append(';')
            .append(if (payment.refunded) "si" else "no").append('\n')
    }
    val intent = Intent(Intent.ACTION_SEND).apply {
        type = "text/csv"
        putExtra(Intent.EXTRA_SUBJECT, "ABT Wallet · pagamenti.csv")
        putExtra(Intent.EXTRA_TEXT, builder.toString())
    }
    context.startActivity(Intent.createChooser(intent, I18n.t("Esporta CSV")))
}

private fun backup(context: Context) {
    val text = buildString {
        appendLine("ABT WALLET BACKUP")
        appendLine("generato: " + Fmt.dateTime(System.currentTimeMillis()))
        appendLine("profilo: ${Store.profileName} <${Store.profileEmail}>")
        appendLine("piano: ${Store.effectivePlan}")
        appendLine("liquidità: ${Store.cashBalance}")
        appendLine("posizioni:")
        Store.positions.forEach { appendLine("${it.symbol};${it.amount};${it.price}") }
        appendLine("pagamenti:")
        Store.payments.forEach { appendLine("${it.date};${it.merchant};${it.amount};${it.currency};${it.category}") }
    }
    val intent = Intent(Intent.ACTION_SEND).apply {
        type = "text/plain"
        putExtra(Intent.EXTRA_SUBJECT, "ABT Wallet · backup")
        putExtra(Intent.EXTRA_TEXT, text)
    }
    context.startActivity(Intent.createChooser(intent, "Backup"))
}

private fun copyData(context: Context) {
    val text = "ABT Wallet · totale ${Fmt.fiat(Store.totalValue)} · ${Store.payments.size} pagamenti"
    val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    manager.setPrimaryClip(ClipData.newPlainText("ABT", text))
    toast(context, "Dati copiati")
}

// MARK: - Piani

@Composable
fun PlansScreen() {
    val context = LocalContext.current
    data class Plan(val id: String, val name: String, val price: String, val features: List<String>, val tint: Color)
    val plans = listOf(
        Plan(
            "free", "Free", "0 €",
            listOf("30 strumenti Lab", "Portafoglio e pagamenti", "Ricevute professionali", "42 lingue"),
            Palette.cardAlt
        ),
        Plan(
            "pro", "Pro", "2,99 € / mese",
            listOf("Tutto di Free", "100 strumenti Lab", "Analytics Pro", "Estratto conto e report fiscale"),
            Palette.accent
        ),
        Plan(
            "max", "Max", "5,99 € / mese",
            listOf("Tutto di Pro", "Ecosistema Android completo", "Funzioni future incluse", "Supporto prioritario"),
            Palette.gold
        )
    )

    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Abbonamento"), "Free, Pro e Max", onBack = { Nav.pop() })
        ScrollBody {
            if (Store.isOwner) {
                ResultBanner("Account owner: piano Max sbloccato automaticamente.")
            }
            plans.forEach { plan ->
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(18.dp))
                        .background(Brush.linearGradient(listOf(plan.tint.copy(alpha = 0.55f), Palette.card)))
                        .padding(16.dp)
                ) {
                    Column {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(plan.name, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Palette.text, modifier = Modifier.weight(1f))
                            Text(plan.price, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Palette.textSecondary)
                        }
                        Spacer(Modifier.height(8.dp))
                        plan.features.forEach { feature ->
                            Text("✓  $feature", fontSize = 11.sp, color = Palette.textSecondary)
                        }
                        Spacer(Modifier.height(10.dp))
                        if (Store.effectivePlan == plan.id) {
                            Text("Piano attivo", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = Palette.positive)
                        } else {
                            ABTButton("Attiva ${plan.name}", "⭐") {
                                Store.updatePlan(plan.id)
                                toast(context, "Piano ${plan.name} attivato")
                            }
                        }
                    }
                }
            }
            ABTBox(title = "Nota", emoji = "ℹ️") {
                Note("L'attivazione è locale e gratuita: questa build non usa Google Play Billing. L'account lucabrelle@icloud.com è sempre Max.")
            }
        }
    }
}

// MARK: - Ecosistema Android

@Composable
fun EcosystemScreen() {
    val context = LocalContext.current
    var speechResult by remember { mutableStateOf("") }
    var spoken by remember { mutableStateOf("") }
    var contactResult by remember { mutableStateOf("") }
    var ttsReady by remember { mutableStateOf(false) }
    val tts = remember { TextToSpeech(context) { status -> ttsReady = status == TextToSpeech.SUCCESS } }
    DisposableEffect(Unit) { onDispose { tts.stop(); tts.shutdown() } }

    val contactPicker = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val uri = result.data?.data
        contactResult = if (uri == null) {
            "Nessun contatto selezionato"
        } else {
            runCatching {
                context.contentResolver.query(uri, arrayOf(ContactsContract.Contacts.DISPLAY_NAME), null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else "Contatto selezionato"
                } ?: "Contatto selezionato"
            }.getOrDefault("Contatto selezionato")
        }
    }

    val speechLauncher = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val list = result.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
        speechResult = list?.firstOrNull() ?: "Nessun testo riconosciuto"
    }

    Column(Modifier.fillMaxSize()) {
        TopBar("Ecosistema Android", "Servizi di sistema al posto di quelli Apple", onBack = { Nav.pop() })
        ScrollBody {
            ABTBox(title = "Sistema", emoji = "🤖") {
                ListRow("Calendario", "Aggiungi una scadenza di pagamento", "Apri", "📅") {
                    val intent = Intent(Intent.ACTION_INSERT).apply {
                        data = CalendarContract.Events.CONTENT_URI
                        putExtra(CalendarContract.Events.TITLE, "Pagamento ABT")
                        putExtra(CalendarContract.Events.DESCRIPTION, "Scadenza creata da ABT Wallet")
                        putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, System.currentTimeMillis() + 3600000L)
                        putExtra(CalendarContract.EXTRA_EVENT_END_TIME, System.currentTimeMillis() + 7200000L)
                    }
                    context.startActivity(intent)
                }
                Divider2()
                ListRow("Contatti", contactResult.ifBlank { "Scegli un contatto" }, "Apri", "👥") {
                    val intent = Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI)
                    contactPicker.launch(intent)
                }
                Divider2()
                ListRow("Mappe", "Cerca un esercente vicino", "Apri", "🗺️") {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode("ristorante")))
                    context.startActivity(intent)
                }
                Divider2()
                ListRow("Email", "Invia la ricevuta via mail", "Scrivi", "✉️") {
                    val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
                    intent.putExtra(Intent.EXTRA_SUBJECT, "ABT Wallet · ricevuta")
                    intent.putExtra(Intent.EXTRA_TEXT, "Ricevuta: ${Store.payments.firstOrNull()?.merchant ?: "ABT"}")
                    context.startActivity(intent)
                }
                Divider2()
                ListRow("Messaggi", "Condividi un pagamento via SMS", "Scrivi", "💬") {
                    val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:"))
                    intent.putExtra("sms_body", "ABT Wallet · totale ${Fmt.fiat(Store.totalValue)}")
                    context.startActivity(intent)
                }
                Divider2()
                ListRow("Condivisione", "Foglio di condivisione Android", "Apri", "↗️") {
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, "ABT Wallet · ${Fmt.fiat(Store.totalValue)}")
                    }
                    context.startActivity(Intent.createChooser(intent, "Condividi"))
                }
                Divider2()
                ListRow("Salva ricevuta in Foto", "Ultimo pagamento", "Salva", "🖼") {
                    val payment = Store.payments.firstOrNull()
                    if (payment != null) {
                        val ok = ReceiptExport.saveToGallery(context, ReceiptData.fromPayment(payment))
                        toast(context, if (ok) "Salvata in Foto" else "Salvataggio non riuscito")
                    } else {
                        toast(context, "Nessun pagamento")
                    }
                }
                Divider2()
                ListRow("Stampa", "Stampa l'ultima ricevuta", "Stampa", "🖨") {
                    Store.payments.firstOrNull()?.let { ReceiptExport.print(context, ReceiptData.fromPayment(it)) }
                }
            }

            ABTBox(title = "Voce", emoji = "🎙️") {
                ListRow("Dettatura", speechResult.ifBlank { "Tocca per parlare" }, "Avvia", "🎤") {
                    val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                        putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                        putExtra(RecognizerIntent.EXTRA_PROMPT, "Parla ora")
                        putExtra(RecognizerIntent.EXTRA_LANGUAGE, Locale.getDefault().toLanguageTag())
                    }
                    runCatching { speechLauncher.launch(intent) }.onFailure { toast(context, "Riconoscimento vocale non disponibile") }
                }
                Divider2()
                ListRow("Sintesi vocale", "Leggi il saldo", "Ascolta", "🔊") {
                    spoken = "Il tuo totale è ${Fmt.fiat(Store.totalValue)}"
                    tts.language = Locale.ITALIAN
                    tts.speak(spoken, TextToSpeech.QUEUE_FLUSH, null, "abt-balance")
                }
                if (spoken.isNotEmpty()) Note(spoken)
            }

            ABTBox(title = "Scorciatoie", emoji = "⚡") {
                Note("Tieni premuto l'icona dell'app per aprire Tap to Pay o le Ricevute. La ricerca in-app è disponibile nella scheda Pagamenti.")
                ListRow("Tap to Pay", "Scorciatoia rapida", "Pronta", "⚡") { Nav.push(Route.TapToPay) }
                Divider2()
                ListRow("Ricevute", "Scorciatoia rapida", "Pronta", "🧾") { Nav.push(Route.Receipts) }
            }
        }
    }
}

// MARK: - Informazioni

@Composable
fun AboutScreen() {
    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Informazioni"), "ABT Wallet per Android", onBack = { Nav.pop() })
        ScrollBody {
            ABTBox(title = "App", emoji = "📱") {
                ListRow("Versione", "2.52 (build 1)", null, "🔖")
                Divider2()
                ListRow("Bundle", "com.abt.wallet", null, "📦")
                Divider2()
                ListRow("Lingue", "${I18n.languages.size - 1}", null, "🌐")
                Divider2()
                ListRow("Funzioni", "${LAB_TOOLS.size} strumenti", null, "🧰")
            }
            ABTBox(title = "Privacy", emoji = "🔒") {
                Note("Tutti i dati restano sul dispositivo. Non ci sono account remoti, server o tracciamento. Le ricevute vengono generate localmente e condivise solo quando lo chiedi tu.")
            }
            ABTBox(title = "Differenze da iOS", emoji = "🤖") {
                Note("Al posto dei servizi Apple l'app usa gli equivalenti Android: Calendario, Contatti, Mappe, condivisione di sistema, stampa, sintesi e dettatura vocale, Foto e scorciatoie dell'icona. Siri, Handoff, AirDrop, Apple Watch e StoreKit non esistono su questa piattaforma.")
            }
            ABTBox(title = "Nota", emoji = "⚠️") {
                Note("Questa è una build dimostrativa non firmata per la distribuzione: non collega carte reali e non effettua addebiti.")
            }
        }
    }
}
