package com.abt.wallet

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.widget.Toast
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import java.util.Locale

// MARK: - Carte

@Composable
fun CardsScreen() {
    val context = LocalContext.current
    var dialog by remember { mutableStateOf<String?>(null) }
    var limit by remember { mutableStateOf(2500.0) }

    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Carte"), "ABT Pay · ${Store.cardHolder}")
        ScrollBody {
            CardVisual()

            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ABTButton(I18n.t("Tap to Pay"), "⚡", Modifier.weight(1f)) { Nav.push(Route.TapToPay) }
                ABTButton(
                    if (Store.cardLocked) "Sblocca" else "Blocca",
                    if (Store.cardLocked) "🔓" else "🔒",
                    Modifier.weight(1f),
                    if (Store.cardLocked) Palette.positive else Palette.cardAlt
                ) {
                    Store.cardLocked = !Store.cardLocked
                    Store.persist()
                    toast(context, if (Store.cardLocked) "Carta bloccata" else "Carta sbloccata")
                }
            }

            ABTBox(title = "Gestione carta", emoji = "💳") {
                ListRow("Limiti di spesa", "Massimo ${Fmt.fiat(limit)} al mese", "Modifica", "📈") { dialog = "limits" }
                Divider2()
                ListRow("PIN della carta", "4 cifre, mai salvate in chiaro", "Cambia", "🔑") { dialog = "pin" }
                Divider2()
                ListRow("Carta virtuale", "Numero usa e getta per gli acquisti online", "Crea", "🌐") { dialog = "virtual" }
                Divider2()
                ListRow("Sostituisci carta", "Nuovo numero e nuovo PIN", "Avvia", "♻️") { dialog = "replace" }
                Divider2()
                ListRow("Blocco programmato", "Attiva il blocco fuori dagli orari", "Configura", "⏱️") { dialog = "schedule" }
                Divider2()
                ListRow("ESP / CVV", "Dati carta protetti", "Mostra", "👁️") { dialog = "secret" }
            }

            ABTBox(title = "Dati carta", emoji = "📇") {
                ListRow("Numero", "•••• •••• •••• ${Store.cardLast4}", null, "🔢")
                Divider2()
                ListRow("Titolare", Store.cardHolder, null, "👤")
                Divider2()
                ListRow("Scadenza", "09/29", null, "📅")
                Divider2()
                ListRow("Circuito", "Visa · ABT Pay", null, "🔗")
            }

            ABTBox(title = "Ricevute", emoji = "🧾") {
                Note("Ogni pagamento genera una ricevuta professionale con anteprima, PDF e stampa.")
                TextButton2("Apri ricevute") { Nav.push(Route.Receipts) }
            }
        }
    }

    when (dialog) {
        "limits" -> Sheet("Limiti di spesa", { dialog = null }) {
            Text("Limite mensile", fontSize = 12.sp, color = Palette.text)
            Slider(
                value = limit.toFloat(),
                onValueChange = { limit = it.toDouble() },
                valueRange = 100f..5000f,
                colors = SliderDefaults.colors(thumbColor = Palette.accentBright, activeTrackColor = Palette.accent)
            )
            Text(Fmt.fiat(limit), fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Palette.text, fontFamily = FontFamily.Monospace)
            Note("Il limite viene applicato ai pagamenti simulati dell'app.")
            ABTButton(I18n.t("Salva")) { dialog = null }
        }
        "pin" -> PinSheet { dialog = null }
        "virtual" -> VirtualCardSheet { dialog = null }
        "replace" -> Sheet("Sostituisci carta", { dialog = null }) {
            Note("Verrà generato un nuovo numero virtuale e un nuovo PIN. La carta attuale resta attiva fino alla conferma.")
            ABTButton("Genera nuova carta", "♻️") {
                Store.cardLast4 = String.format(Locale.US, "%04d", (1000..9999).random())
                Store.persist()
                dialog = null
                toast(context, "Nuova carta emessa")
            }
        }
        "schedule" -> Sheet("Blocco programmato", { dialog = null }) {
            Note("Blocca la carta automaticamente tra le 23:00 e le 07:00 e nei fine settimana.")
            ABTButton("Attiva blocco notturno", "⏱️") { dialog = null; toast(context, "Blocco notturno attivo") }
        }
        "secret" -> Sheet("Dati carta", { dialog = null }) {
            Text("Numero completo", fontSize = 10.sp, color = Palette.textTertiary)
            Text("4242 4242 4242 ${Store.cardLast4}", fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Palette.text, fontFamily = FontFamily.Monospace)
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(20.dp)) {
                Column {
                    Text("SCADENZA", fontSize = 9.sp, color = Palette.textTertiary)
                    Text("09/29", fontSize = 14.sp, color = Palette.text, fontFamily = FontFamily.Monospace)
                }
                Column {
                    Text("CVV", fontSize = 9.sp, color = Palette.textTertiary)
                    Text("317", fontSize = 14.sp, color = Palette.text, fontFamily = FontFamily.Monospace)
                }
            }
            Spacer(Modifier.height(12.dp))
            Note("Dati dimostrativi: questa carta non esiste su nessuna rete di pagamento.")
        }
    }
}

@Composable
private fun CardVisual() {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(196.dp)
            .clip(RoundedCornerShape(22.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF0A84FF), Color(0xFF5E5CE6), Color(0xFF0B1A33))))
            .padding(18.dp)
    ) {
        Column(Modifier.fillMaxSize()) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("ABT", fontSize = 13.sp, fontWeight = FontWeight.Bold, color = Color.White, letterSpacing = 1.sp)
                Spacer(Modifier.weight(1f))
                Text(if (Store.cardLocked) "🔒" else "VISA", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = Color.White.copy(alpha = 0.9f))
            }
            Spacer(Modifier.weight(1f))
            Text(
                "••••  ••••  ••••  ${Store.cardLast4}",
                fontSize = 19.sp,
                fontWeight = FontWeight.SemiBold,
                color = Color.White,
                fontFamily = FontFamily.Monospace,
                letterSpacing = 1.sp
            )
            Spacer(Modifier.height(14.dp))
            Row {
                Column(Modifier.weight(1f)) {
                    Text("TITOLARE", fontSize = 7.sp, color = Color.White.copy(alpha = 0.6f), letterSpacing = 1.sp)
                    Text(Store.cardHolder.uppercase(Locale.getDefault()), fontSize = 11.sp, color = Color.White, fontWeight = FontWeight.SemiBold)
                }
                Column {
                    Text("SCADENZA", fontSize = 7.sp, color = Color.White.copy(alpha = 0.6f), letterSpacing = 1.sp)
                    Text("09/29", fontSize = 11.sp, color = Color.White, fontWeight = FontWeight.SemiBold)
                }
            }
        }
    }
}

@Composable
private fun PinSheet(onDismiss: () -> Unit) {
    var pin by remember { mutableStateOf("") }
    Sheet("PIN della carta", onDismiss) {
        ABTField(
            label = "Nuovo PIN",
            value = pin,
            onChange = { if (it.length <= 4) pin = it.filter { c -> c.isDigit() } },
            placeholder = "••••",
            keyboardType = KeyboardType.NumberPassword
        )
        Note("Il PIN resta sul dispositivo e non viene mai inviato altrove.")
        ABTButton(I18n.t("Salva"), enabled = pin.length == 4) {
            Store.pin = pin
            Store.persist()
            onDismiss()
        }
    }
}

@Composable
private fun VirtualCardSheet(onDismiss: () -> Unit) {
    var generated by remember { mutableStateOf(false) }
    val context = LocalContext.current
    Sheet("Carta virtuale", onDismiss) {
        if (!generated) {
            Note("Crea un numero usa e getta per un singolo acquisto online. Si disattiva dopo il primo pagamento.")
            ABTButton("Genera numero", "🌐") { generated = true }
        } else {
            Text("Numero virtuale", fontSize = 10.sp, color = Palette.textTertiary)
            Text("5312 8841 0092 7734", fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Palette.text, fontFamily = FontFamily.Monospace)
            Text("CVV 908 · scade 12/26", fontSize = 11.sp, color = Palette.textSecondary, fontFamily = FontFamily.Monospace)
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ABTButton(I18n.t("Copia testo"), "📋", Modifier.weight(1f)) {
                    val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    manager.setPrimaryClip(ClipData.newPlainText("ABT virtual card", "5312 8841 0092 7734"))
                    toast(context, "Numero copiato")
                }
                ABTButton("Chiudi", "✓", Modifier.weight(1f), Palette.positive) { onDismiss() }
            }
        }
    }
}

// MARK: - Pagamenti

@Composable
fun PaymentsScreen() {
    var query by remember { mutableStateOf("") }
    var filter by remember { mutableStateOf("all") }

    val filtered = Store.payments.filter { payment ->
        val text = (payment.merchant + " " + payment.symbol + " " + ReceiptCategory.label(payment.category)).lowercase(Locale.getDefault())
        (query.isBlank() || text.contains(query.lowercase(Locale.getDefault()))) &&
            (filter == "all" || payment.category == filter)
    }

    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Pagamenti"), "Spese del mese ${Fmt.fiat(Store.paymentsThisMonth())}")
        ScrollBody {
            OutlinedTextField(
                value = query,
                onValueChange = { query = it },
                placeholder = { Text(I18n.t("Cerca") + "…", color = Palette.textTertiary, fontSize = 13.sp) },
                singleLine = true,
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = Palette.accent,
                    unfocusedBorderColor = Palette.stroke,
                    focusedContainerColor = Palette.card,
                    unfocusedContainerColor = Palette.card,
                    focusedTextColor = Palette.text,
                    unfocusedTextColor = Palette.text
                )
            )

            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(7.dp)
            ) {
                val chips = listOf(
                    "all" to I18n.t("Altro"),
                    "food" to I18n.t("Ristorante"),
                    "travel" to I18n.t("Viaggi"),
                    "shopping" to I18n.t("Acquisti"),
                    "entertainment" to I18n.t("Intrattenimento")
                )
                chips.forEach { chip ->
                    OptionChip(if (chip.first == "all") I18n.t("Categorie") else chip.second, filter == chip.first) {
                        filter = chip.first
                    }
                }
            }

            ABTBox(title = I18n.t("Spese"), emoji = "📊") {
                val byCategory = Store.spendingByCategory()
                if (byCategory.isEmpty()) {
                    EmptyText("Nessun pagamento registrato.")
                } else {
                    val maxValue = byCategory.maxOf { it.second }.coerceAtLeast(1.0)
                    byCategory.forEach { entry ->
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(ReceiptCategory.label(entry.first), fontSize = 11.sp, color = Palette.textSecondary, modifier = Modifier.width(110.dp))
                            Box(
                                Modifier
                                    .weight(1f)
                                    .height(7.dp)
                                    .clip(CircleShape)
                                    .background(Palette.cardAlt)
                            ) {
                                Box(
                                    Modifier
                                        .fillMaxWidth((entry.second / maxValue).toFloat().coerceIn(0.03f, 1f))
                                        .height(7.dp)
                                        .clip(CircleShape)
                                        .background(Palette.accentBright)
                                )
                            }
                            Spacer(Modifier.width(8.dp))
                            Text(Fmt.fiat(entry.second), fontSize = 10.sp, color = Palette.text, fontFamily = FontFamily.Monospace)
                        }
                    }
                }
            }

            ABTBox(title = I18n.t("Pagamenti"), emoji = "🧾") {
                if (filtered.isEmpty()) {
                    EmptyText("Nessun pagamento trovato.")
                } else {
                    filtered.forEach { payment ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { Nav.push(Route.PaymentDetail(payment.id)) }
                                .padding(vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(34.dp)
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(Palette.accentDim),
                                contentAlignment = Alignment.Center
                            ) { Text(payment.merchant.take(1).uppercase(Locale.getDefault()), fontSize = 13.sp, fontWeight = FontWeight.Bold, color = Palette.accentBright) }
                            Spacer(Modifier.width(10.dp))
                            Column(Modifier.weight(1f)) {
                                Text(payment.merchant, fontSize = 12.sp, fontWeight = FontWeight.Medium, color = Palette.text, maxLines = 1)
                                Text(Fmt.dateTime(payment.date) + " · " + ReceiptCategory.label(payment.category), fontSize = 9.sp, color = Palette.textTertiary)
                            }
                            Column(horizontalAlignment = Alignment.End) {
                                Text(Fmt.money(payment.amount, payment.currency), fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = if (payment.refunded) Palette.textTertiary else Palette.text, fontFamily = FontFamily.Monospace)
                                if (payment.refunded) Text(I18n.t("Rimborsato"), fontSize = 8.sp, color = Palette.positive)
                            }
                        }
                        Divider2()
                    }
                }
            }
        }
    }
}

@Composable
fun PaymentDetailScreen(id: String) {
    val payment = Store.payments.firstOrNull { it.id == id }
    var showReceipt by remember { mutableStateOf(false) }

    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Ricevuta"), payment?.merchant, onBack = { Nav.pop() })
        if (payment == null) {
            EmptyText("Pagamento non trovato.")
            return@Column
        }
        val receipt = remember(payment) { ReceiptData.fromPayment(payment) }
        ScrollBody {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Text(
                    if (Store.hideBalances) "••••" else Fmt.money(payment.amount, payment.currency),
                    fontSize = 34.sp,
                    fontWeight = FontWeight.Bold,
                    fontFamily = FontFamily.Monospace,
                    color = Palette.text
                )
                Text(
                    if (payment.refunded) I18n.t("Rimborsato") else I18n.t("Completato"),
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = if (payment.refunded) Palette.textSecondary else Palette.positive
                )
                Spacer(Modifier.height(4.dp))
                Text(payment.merchant, fontSize = 13.sp, color = Palette.textSecondary)
            }

            ABTBox(title = "Dettagli", emoji = "🧾") {
                DetailRow("Esercente", payment.merchant)
                Divider2()
                DetailRow("Categoria", ReceiptCategory.label(payment.category))
                Divider2()
                DetailRow("Data", Fmt.dateTime(payment.date))
                Divider2()
                DetailRow("Carta", "${payment.symbol} · •••• ${payment.last4}")
                Divider2()
                DetailRow("Stato", if (payment.refunded) I18n.t("Rimborsato") else I18n.t("Completato"))
                Divider2()
                DetailRow("ID transazione", String.format(Locale.US, "0x%08X", payment.id.hashCode()))
            }

            ABTButton(I18n.t("Anteprima ricevuta"), "📄") { showReceipt = true }
            if (!payment.refunded) {
                ABTButton(I18n.t("Rimborsa"), "↩", tint = Palette.negative) {
                    Store.refund(payment.id)
                }
            }
            ABTBox(title = "Cronologia", emoji = "🕓") {
                TimelineRow("Transazione creata", Fmt.time(payment.date), true)
                TimelineRow("Autorizzazione carta", Fmt.time(payment.date + 2000), true)
                TimelineRow(if (payment.refunded) "Rimborsata sulla carta" else "Pagamento completato", Fmt.time(payment.date + 4000), true)
            }
        }
    }

    if (showReceipt && payment != null) {
        val receipt = ReceiptData.fromPayment(payment)
        ReceiptSheet(receipt) { showReceipt = false }
    }
}

@Composable
private fun DetailRow(title: String, value: String) {
    Row(Modifier.fillMaxWidth().padding(vertical = 9.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(title, fontSize = 12.sp, color = Palette.textSecondary, modifier = Modifier.weight(1f))
        Text(value, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Palette.text, fontFamily = FontFamily.Monospace, maxLines = 1)
    }
}

@Composable
private fun TimelineRow(title: String, detail: String, done: Boolean) {
    Row(Modifier.padding(vertical = 5.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(if (done) "✓" else "○", color = Palette.positive, fontSize = 12.sp)
        Spacer(Modifier.width(8.dp))
        Text(title, fontSize = 11.sp, color = Palette.text, modifier = Modifier.weight(1f))
        Text(detail, fontSize = 9.sp, color = Palette.textTertiary)
    }
}

// MARK: - Ricevute

@Composable
fun ReceiptsScreen() {
    var selected by remember { mutableStateOf<ReceiptData?>(null) }
    Column(Modifier.fillMaxSize()) {
        TopBar(I18n.t("Ricevuta"), "Layout professionale · PDF · stampa", onBack = { Nav.pop() })
        ScrollBody {
            ABTBox(title = I18n.t("Pagamenti"), emoji = "🧾") {
                if (Store.payments.isEmpty()) {
                    EmptyText("Nessun pagamento: usa Tap to Pay o registra una ricevuta.")
                } else {
                    Store.payments.forEach { payment ->
                        ListRow(
                            title = payment.merchant,
                            subtitle = Fmt.dateTime(payment.date) + " · " + ReceiptCategory.label(payment.category),
                            trailing = Fmt.money(payment.amount, payment.currency),
                            emoji = "🧾"
                        ) { selected = ReceiptData.fromPayment(payment) }
                        Divider2()
                    }
                }
            }
            ABTBox(title = "Cosa contiene", emoji = "✨") {
                Note("Intestazione, numero ricevuta, esercente e categoria, dati carta, articoli con quantità e prezzi, subtotale, IVA, totale, autorizzazione, QR code e nota finale. Condivisibile come testo, PDF A4, immagine o stampa.")
            }
        }
    }
    selected?.let { ReceiptSheet(it) { selected = null } }
}

@Composable
fun ReceiptSheet(receipt: ReceiptData, onDismiss: () -> Unit) {
    val context = LocalContext.current
    var copied by remember { mutableStateOf(false) }
    Sheet(I18n.t("Ricevuta"), onDismiss) {
        ReceiptPaper(receipt)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            ABTButton(I18n.t("Condividi"), "↗", Modifier.weight(1f)) {
                ReceiptExport.shareText(context, receipt)
            }
            ABTButton(I18n.t("Esporta PDF"), "📄", Modifier.weight(1f)) {
                ReceiptExport.sharePdf(context, receipt)
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            ABTButton(I18n.t("Stampa"), "🖨", Modifier.weight(1f), Palette.cardAlt) {
                ReceiptExport.print(context, receipt)
            }
            ABTButton("Salva in Foto", "🖼", Modifier.weight(1f), Palette.cardAlt) {
                val ok = ReceiptExport.saveToGallery(context, receipt)
                toast(context, if (ok) "Ricevuta salvata in Foto" else "Salvataggio non riuscito")
            }
        }
        ABTButton(if (copied) "✓" else I18n.t("Copia testo"), "📋", Modifier.fillMaxWidth(), Palette.cardAlt) {
            val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            manager.setPrimaryClip(ClipData.newPlainText("ABT receipt", receipt.plainText()))
            copied = true
            toast(context, "Testo copiato")
        }
    }
}

@Composable
private fun ReceiptPaper(receipt: ReceiptData) {
    val paper = Color(0xFFFBFAF7)
    val ink = Color(0xFF12161D)
    val muted = Color(0xFF6C7480)
    val hair = Color(0xFFE2E1DC)
    val qr = remember(receipt.number) { ReceiptExport.qr(receipt.qrPayload(), 420) }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(paper)
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(9.dp)
    ) {
        Row(verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f)) {
                Text("ABT WALLET", fontSize = 13.sp, fontWeight = FontWeight.Black, color = ink, letterSpacing = 1.2.sp)
                Text(I18n.t("Ricevuta").uppercase(Locale.getDefault()), fontSize = 7.sp, letterSpacing = 1.sp, color = muted)
            }
            Column(horizontalAlignment = Alignment.End) {
                Text(receipt.number, fontSize = 8.sp, fontWeight = FontWeight.Bold, color = ink, fontFamily = FontFamily.Monospace)
                Text(Fmt.date(receipt.date) + " · " + Fmt.time(receipt.date), fontSize = 7.sp, color = muted, fontFamily = FontFamily.Monospace)
            }
        }
        Box(Modifier.fillMaxWidth().height(1.dp).background(hair))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(32.dp)
                    .clip(RoundedCornerShape(9.dp))
                    .background(ink),
                contentAlignment = Alignment.Center
            ) { Text(MerchantCategory.detect(receipt.merchant).emoji, fontSize = 14.sp) }
            Spacer(Modifier.width(9.dp))
            Column {
                Text(receipt.merchant, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = ink, maxLines = 2)
                Text(receipt.category.uppercase(Locale.getDefault()), fontSize = 7.sp, letterSpacing = 0.8.sp, color = muted)
            }
        }
        ReceiptMeta("Numero", receipt.number, ink, muted)
        ReceiptMeta(I18n.t("Data"), Fmt.date(receipt.date) + " · " + Fmt.time(receipt.date), ink, muted)
        ReceiptMeta(I18n.t("Metodo"), receipt.cardBrand, ink, muted)
        ReceiptMeta(I18n.t("Carta"), "•••• ${receipt.last4}", ink, muted)
        ReceiptMeta(I18n.t("Titolare"), receipt.holder, ink, muted)
        ReceiptMeta(I18n.t("Autorizzazione"), receipt.authCode, ink, muted)
        ReceiptMeta(I18n.t("ID transazione"), receipt.transactionId.take(24), ink, muted)
        Box(Modifier.fillMaxWidth().height(1.dp).background(hair))

        Row {
            Text(I18n.t("Articolo").uppercase(Locale.getDefault()), fontSize = 7.sp, fontWeight = FontWeight.Bold, color = muted, modifier = Modifier.weight(1f))
            Text(I18n.t("Quantità").uppercase(Locale.getDefault()), fontSize = 7.sp, fontWeight = FontWeight.Bold, color = muted, textAlign = TextAlign.End, modifier = Modifier.width(28.dp))
            Text(I18n.t("Totale").uppercase(Locale.getDefault()), fontSize = 7.sp, fontWeight = FontWeight.Bold, color = muted, textAlign = TextAlign.End, modifier = Modifier.width(76.dp))
        }
        val rows = if (receipt.items.isEmpty()) listOf(ReceiptItem(receipt.category, 1.0, receipt.subtotal)) else receipt.items
        rows.forEach { item ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(item.name, fontSize = 9.sp, fontWeight = FontWeight.Medium, color = ink, modifier = Modifier.weight(1f), maxLines = 2)
                Text(Fmt.quantity(item.quantity), fontSize = 8.sp, color = muted, fontFamily = FontFamily.Monospace, textAlign = TextAlign.End, modifier = Modifier.width(28.dp))
                Text(receipt.money(item.total), fontSize = 8.sp, fontWeight = FontWeight.SemiBold, color = ink, fontFamily = FontFamily.Monospace, textAlign = TextAlign.End, modifier = Modifier.width(76.dp))
            }
            Box(Modifier.fillMaxWidth().height(0.5.dp).background(hair))
        }

        ReceiptTotal(I18n.t("Subtotale"), receipt.money(receipt.subtotal), ink, muted, false)
        if (receipt.discount > 0) ReceiptTotal(I18n.t("Sconto"), "-" + receipt.money(receipt.discount), ink, muted, false)
        if (receipt.tax > 0) {
            ReceiptTotal(I18n.t("Imponibile"), receipt.money(receipt.subtotal - receipt.discount + receipt.service + receipt.tip - receipt.tax), ink, muted, false)
            ReceiptTotal(I18n.t("IVA") + " ${receipt.taxRate.toInt()}%", receipt.money(receipt.tax), ink, muted, false)
        }
        if (receipt.tip > 0) ReceiptTotal(I18n.t("Mancia"), receipt.money(receipt.tip), ink, muted, false)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(7.dp))
                .background(ink)
                .padding(horizontal = 9.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(I18n.t("Totale").uppercase(Locale.getDefault()), fontSize = 9.sp, fontWeight = FontWeight.Bold, color = Color.White, letterSpacing = 1.sp, modifier = Modifier.weight(1f))
            Text(receipt.money(receipt.total), fontSize = 14.sp, fontWeight = FontWeight.Black, color = Color.White, fontFamily = FontFamily.Monospace)
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(I18n.t("Pagato con").uppercase(Locale.getDefault()), fontSize = 7.sp, fontWeight = FontWeight.Bold, color = muted)
                Text(receipt.cardBrand, fontSize = 9.sp, fontWeight = FontWeight.SemiBold, color = ink)
                Text("•••• ${receipt.last4} · ${receipt.network}", fontSize = 8.sp, color = muted, fontFamily = FontFamily.Monospace)
                Text(receipt.status, fontSize = 8.sp, color = muted)
            }
            if (qr != null) {
                Image(
                    bitmap = qr.asImageBitmap(),
                    contentDescription = "QR ricevuta",
                    modifier = Modifier.size(58.dp),
                    contentScale = ContentScale.Fit
                )
            }
        }
        Text(
            "ABT Wallet · Android · " + I18n.t("Documento non fiscale") + " · " + I18n.t("Grazie"),
            fontSize = 7.sp,
            color = muted,
            textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth()
        )
    }
}

@Composable
private fun ReceiptMeta(title: String, value: String, ink: Color, muted: Color) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(title.uppercase(Locale.getDefault()), fontSize = 6.5.sp, fontWeight = FontWeight.SemiBold, color = muted, modifier = Modifier.width(92.dp))
        Text(value, fontSize = 8.sp, color = ink, fontFamily = FontFamily.Monospace, maxLines = 1)
    }
}

@Composable
private fun ReceiptTotal(title: String, value: String, ink: Color, muted: Color, bold: Boolean) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(title, fontSize = 8.5.sp, color = muted, modifier = Modifier.weight(1f))
        Text(value, fontSize = 9.sp, fontWeight = if (bold) FontWeight.Bold else FontWeight.SemiBold, color = ink, fontFamily = FontFamily.Monospace)
    }
}

// MARK: - Tap to Pay

@Composable
fun TapToPayScreen() {
    val context = LocalContext.current
    var amount by remember { mutableStateOf(12.0) }
    var merchant by remember { mutableStateOf(MerchantCategory.CAFE.example) }
    var category by remember { mutableStateOf(MerchantCategory.CAFE) }
    var phase by remember { mutableStateOf(0) }
    var receipt by remember { mutableStateOf<ReceiptData?>(null) }

    LaunchedEffect(phase) {
        if (phase == 1) {
            delay(1200)
            Store.recordPayment(
                symbol = "ABT",
                amount = amount,
                currency = Store.currency.uppercase(Locale.getDefault()),
                last4 = Store.cardLast4,
                merchant = merchant.ifBlank { category.example },
                category = category.spending,
                debitUsd = Store.toUSD(amount)
            )
            receipt = ReceiptData.build(
                merchant = merchant.ifBlank { category.example },
                category = category.label,
                items = listOf(ReceiptItem(category.label, 1.0, amount)),
                total = amount,
                taxRate = 22.0,
                cardBrand = "ABT Pay · " + category.label
            )
            phase = 2
        }
    }

    Column(Modifier.fillMaxSize()) {
        TopBar("Tap to Pay", "Pagamento di prossimità simulato", onBack = { Nav.pop() })
        ScrollBody {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Box(
                    modifier = Modifier
                        .size(150.dp)
                        .clip(CircleShape)
                        .background(
                            Brush.radialGradient(
                                listOf(
                                    (if (phase == 2) Palette.positive else Palette.accent).copy(alpha = 0.22f),
                                    Color.Transparent
                                )
                            )
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(if (phase == 2) "✓" else ")))", fontSize = 38.sp, color = if (phase == 2) Palette.positive else Palette.accentBright)
                        Text(
                            if (phase == 2) "Pagato" else if (phase == 1) "Lettura…" else "Pronto",
                            fontSize = 13.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = Palette.text
                        )
                        Text(
                            if (Store.hideBalances) "••••" else Fmt.money(amount),
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            fontFamily = FontFamily.Monospace,
                            color = Palette.text
                        )
                    }
                }
            }

            ABTBox(title = I18n.t("Esercente"), emoji = "🏪") {
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(7.dp)
                ) {
                    MerchantCategory.entries.forEach { item ->
                        OptionChip(item.emoji + " " + item.label, category == item) {
                            category = item
                            if (merchant.isBlank() || MerchantCategory.entries.any { it.example == merchant }) {
                                merchant = item.example
                            }
                        }
                    }
                }
                ABTField(
                    label = I18n.t("Nome esercente"),
                    value = merchant,
                    onChange = { merchant = it },
                    placeholder = category.example
                )
                Text(I18n.t("Categoria esercente") + ": " + category.label, fontSize = 10.sp, color = Palette.textTertiary)
            }

            ABTBox(title = I18n.t("Importo"), emoji = "💰") {
                NumberField(label = I18n.t("Importo"), initial = amount) { amount = it }
                ABTButton(
                    if (phase == 2) I18n.t("Nuovo pagamento") else I18n.t("Avvicina e paga"),
                    if (phase == 2) "↻" else "⚡",
                    enabled = amount > 0
                ) {
                    if (phase == 2) {
                        phase = 0
                        amount = 12.0
                    } else {
                        phase = 1
                    }
                }
                if (phase == 2) {
                    ABTButton(I18n.t("Anteprima ricevuta"), "🧾", tint = Palette.positive) { phase = 3 }
                }
            }

            ABTBox(title = "Suggerimenti", emoji = "💡") {
                Note("Funziona senza NFC e senza carta fisica: il pagamento viene registrato nello storico, scala la liquidità e genera una ricevuta completa.")
            }
        }
    }

    if (phase == 3 && receipt != null) {
        ReceiptSheet(receipt!!) { phase = 2 }
    }
}

fun toast(context: Context, message: String) {
    Toast.makeText(context, message, Toast.LENGTH_SHORT).show()
}
