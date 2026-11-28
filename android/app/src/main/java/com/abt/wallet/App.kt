package com.abt.wallet

import android.content.Intent
import android.os.Bundle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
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
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.fragment.app.FragmentActivity
import java.util.Locale
import kotlin.math.sin

class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Store.init(applicationContext)
        I18n.apply(Store.language)
        handleIntent(intent)
        setContent {
            ABTTheme { Root() }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        when (intent?.data?.toString()) {
            "abt://tap-to-pay" -> Nav.reset(Route.TapToPay)
            "abt://receipts" -> Nav.reset(Route.Receipts)
        }
    }
}

@Composable
fun Root() {
    var tab by remember { mutableStateOf("home") }
    BackHandler(enabled = Nav.canGoBack) { Nav.pop() }

    Box(Modifier.fillMaxSize().background(Palette.screenGradient)) {
        Column(Modifier.fillMaxSize().statusBarsPadding()) {
            Box(Modifier.weight(1f)) {
                when (val route = Nav.route) {
                    is Route.Tabs -> when (tab) {
                        "cards" -> CardsScreen()
                        "pay" -> PaymentsScreen()
                        "lab" -> LabHubScreen()
                        "more" -> MoreScreen()
                        else -> HomeScreen(onNavigate = { tab = it })
                    }
                    is Route.Tool -> ToolScreen(route.id)
                    is Route.PaymentDetail -> PaymentDetailScreen(route.id)
                    is Route.TapToPay -> TapToPayScreen()
                    is Route.Receipts -> ReceiptsScreen()
                    is Route.Plans -> PlansScreen()
                    is Route.Ecosystem -> EcosystemScreen()
                    is Route.About -> AboutScreen()
                }
            }
            if (Nav.route is Route.Tabs) {
                TabBar(tab) { tab = it }
            }
        }
    }
}

@Composable
private fun TabBar(selected: String, onSelect: (String) -> Unit) {
    val items = listOf(
        Triple("home", "⌂", I18n.t("Home")),
        Triple("cards", "▭", I18n.t("Carte")),
        Triple("pay", "⇄", I18n.t("Pagamenti")),
        Triple("lab", "◎", I18n.t("Lab")),
        Triple("more", "☰", I18n.t("Altro"))
    )
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(Palette.bgDeep)
            .padding(top = 8.dp, bottom = 10.dp, start = 8.dp, end = 8.dp)
    ) {
        items.forEach { item ->
            val isSelected = selected == item.first
            Column(
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(10.dp))
                    .clickable { onSelect(item.first) }
                    .padding(vertical = 5.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    item.second,
                    fontSize = 17.sp,
                    color = if (isSelected) Palette.accentBright else Palette.textTertiary
                )
                Text(
                    item.third,
                    fontSize = 9.sp,
                    fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Normal,
                    color = if (isSelected) Palette.accentBright else Palette.textTertiary
                )
            }
        }
    }
}

@Composable
private fun HomeScreen(onNavigate: (String) -> Unit) {
    var addCoin by remember { mutableStateOf<Coin?>(null) }

    Column(Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(Modifier.weight(1f)) {
                Text("ABT WALLET", fontSize = 10.sp, letterSpacing = 2.sp, color = Palette.textTertiary)
                Text(I18n.t("Portafoglio"), fontSize = 23.sp, fontWeight = FontWeight.Bold, color = Palette.text)
            }
            if (Store.isOwner) {
                Text(
                    "MAX",
                    fontSize = 8.sp,
                    fontWeight = FontWeight.Bold,
                    color = Palette.gold,
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(Palette.gold.copy(alpha = 0.16f))
                        .padding(horizontal = 9.dp, vertical = 4.dp)
                )
                Spacer(Modifier.width(8.dp))
            }
            Box(
                modifier = Modifier
                    .size(36.dp)
                    .clip(CircleShape)
                    .background(Palette.accentDim),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    Store.profileName.take(1).uppercase(Locale.getDefault()),
                    fontWeight = FontWeight.Bold,
                    color = Palette.accentBright
                )
            }
        }

        ScrollBody {
            BalanceCard()
            QuickActions(onNavigate)
            PositionsSection({ addCoin = it })
            MarketsSection({ addCoin = it })
        }
    }

    addCoin?.let { coin ->
        AddPositionSheet(coin) { addCoin = null }
    }
}

@Composable
private fun BalanceCard() {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(22.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF12335C), Color(0xFF0B1524), Color(0xFF0A0E15))))
            .padding(18.dp)
    ) {
        Column {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(I18n.t("Totale").uppercase(), fontSize = 9.sp, letterSpacing = 1.4.sp, color = Palette.textTertiary)
                Spacer(Modifier.weight(1f))
                Text("ABT", fontSize = 9.sp, fontWeight = FontWeight.Bold, color = Palette.accentBright)
            }
            Spacer(Modifier.height(6.dp))
            BalanceText(if (Store.hideBalances) "••••" else Fmt.fiat(Store.totalValue), 34)
            Spacer(Modifier.height(4.dp))
            Text(
                "+2.4% oggi · ${Store.coins.size} mercati",
                fontSize = 10.sp,
                color = Palette.positive
            )
            Spacer(Modifier.height(14.dp))
            Sparkline(
                points = remember { (0..40).map { i -> 1.0 + sin(i * 0.4) * 0.12 + i * 0.006 } },
                modifier = Modifier.fillMaxWidth().height(52.dp)
            )
            Spacer(Modifier.height(14.dp))
            Row {
                Column(Modifier.weight(1f)) {
                    Text(I18n.t("Liquidità").uppercase(), fontSize = 8.sp, color = Palette.textTertiary)
                    Text(Fmt.fiat(Store.cashBalance), fontSize = 14.sp, fontWeight = FontWeight.Bold, color = Palette.text, fontFamily = FontFamily.Monospace)
                }
                Column(Modifier.weight(1f)) {
                    Text(I18n.t("Portafoglio").uppercase(), fontSize = 8.sp, color = Palette.textTertiary)
                    Text(Fmt.fiat(Store.portfolioValue), fontSize = 14.sp, fontWeight = FontWeight.Bold, color = Palette.text, fontFamily = FontFamily.Monospace)
                }
            }
        }
    }
}

@Composable
fun Sparkline(points: List<Double>, modifier: Modifier = Modifier, tint: Color = Palette.accentBright) {
    Canvas(modifier) {
        if (points.size < 2) return@Canvas
        val min = points.minOrNull() ?: 0.0
        val max = points.maxOrNull() ?: 1.0
        val range = (max - min).coerceAtLeast(0.0001)
        val path = Path()
        points.forEachIndexed { index, value ->
            val x = size.width * index / (points.size - 1)
            val ratio = ((value - min) / range).toFloat()
            val y = size.height - (ratio * size.height * 0.82f + size.height * 0.09f)
            if (index == 0) path.moveTo(x, y) else path.lineTo(x, y)
        }
        drawPath(path, color = tint, style = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round))
    }
}

@Composable
private fun QuickActions(onNavigate: (String) -> Unit) {
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
        QuickAction("⚡", I18n.t("Tap to Pay"), Modifier.weight(1f)) {
            Nav.push(Route.TapToPay)
        }
        QuickAction("🧾", I18n.t("Ricevuta"), Modifier.weight(1f)) {
            Nav.push(Route.Receipts)
        }
        QuickAction("⇄", I18n.t("Converti"), Modifier.weight(1f)) {
            Nav.push(Route.Tool("convert"))
        }
        QuickAction("€", I18n.t("Liquidità"), Modifier.weight(1f)) {
            Nav.push(Route.Tool("cash"))
        }
    }
}

@Composable
private fun QuickAction(emoji: String, label: String, modifier: Modifier, onClick: () -> Unit) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(16.dp))
            .background(Palette.card)
            .clickable { onClick() }
            .padding(vertical = 12.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(emoji, fontSize = 17.sp)
        Spacer(Modifier.height(5.dp))
        Text(label, fontSize = 9.sp, fontWeight = FontWeight.SemiBold, color = Palette.textSecondary, maxLines = 1)
    }
}

@Composable
private fun PositionsSection(onAdd: (Coin) -> Unit) {
    ABTBox(title = I18n.t("Portafoglio"), emoji = "📊") {
        if (Store.positions.isEmpty()) {
            EmptyText("Nessuna posizione: aggiungi un asset dai mercati.")
        } else {
            Store.positions.forEach { position ->
                val coin = Store.coins.firstOrNull { it.id == position.coinId }
                val value = Store.livePrice(position) * position.amount
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                    Box(
                        modifier = Modifier
                            .size(30.dp)
                            .clip(CircleShape)
                            .background(Palette.accentDim),
                        contentAlignment = Alignment.Center
                    ) { Text(position.symbol.take(1), fontSize = 11.sp, fontWeight = FontWeight.Bold, color = Palette.accentBright) }
                    Spacer(Modifier.width(10.dp))
                    Column(Modifier.weight(1f)) {
                        Text("${position.symbol} · ${coin?.name ?: position.coinId}", fontSize = 12.sp, fontWeight = FontWeight.Medium, color = Palette.text)
                        Text("${Fmt.amount(position.amount)} · ${Fmt.fiat(value)}", fontSize = 10.sp, color = Palette.textTertiary)
                    }
                    SmallButton("−", Palette.negative) { Store.removePosition(position.id) }
                }
                Divider2()
            }
        }
        TextButton2("+ " + I18n.t("Aggiungi")) { Store.coins.firstOrNull()?.let(onAdd) }
    }
}

@Composable
fun TextButton2(title: String, onClick: () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(Palette.accent.copy(alpha = 0.12f))
            .clickable { onClick() }
            .padding(vertical = 11.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(title, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Palette.accentBright)
    }
}

@Composable
private fun MarketsSection(onSelect: (Coin) -> Unit) {
    ABTBox(title = "Mercati", emoji = "🌍") {
        Store.coins.take(8).forEach { coin ->
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable { onSelect(coin) }
                    .padding(vertical = 7.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(Modifier.weight(1f)) {
                    Text("${coin.symbol} · ${coin.name}", fontSize = 12.sp, fontWeight = FontWeight.Medium, color = Palette.text)
                    Text(Fmt.fiat(coin.price), fontSize = 10.sp, color = Palette.textTertiary)
                }
                Text(
                    (if (coin.change >= 0) "+" else "") + String.format(Locale.US, "%.2f%%", coin.change),
                    fontSize = 11.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = if (coin.change >= 0) Palette.positive else Palette.negative
                )
            }
            Divider2()
        }
    }
}

@Composable
private fun AddPositionSheet(coin: Coin, onDismiss: () -> Unit) {
    var amount by remember { mutableStateOf(0.0) }
    var chosen by remember { mutableStateOf(coin) }
    Sheet(I18n.t("Aggiungi"), onDismiss) {
        Selector(
            label = "Asset",
            value = "${chosen.symbol} · ${chosen.name}",
            options = Store.coins.map { it.symbol to "${it.symbol} · ${it.name}" },
            onSelect = { symbol -> Store.coins.firstOrNull { it.symbol == symbol }?.let { chosen = it } }
        )
        NumberField(label = "Quantità ${chosen.symbol}", initial = 0.0) { amount = it }
        Note("Prezzo attuale ${Fmt.fiat(chosen.price)} · valore ${Fmt.fiat(chosen.price * amount)}")
        ABTButton(I18n.t("Aggiungi"), "＋", enabled = amount > 0) {
            Store.addPosition(chosen, amount)
            onDismiss()
        }
    }
}

@Composable
fun SwitchRow(title: String, checked: Boolean, onChange: (Boolean) -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(title, fontSize = 13.sp, color = Palette.text, modifier = Modifier.weight(1f))
        Switch(
            checked = checked,
            onCheckedChange = onChange,
            colors = SwitchDefaults.colors(
                checkedThumbColor = Color.White,
                checkedTrackColor = Palette.accent,
                uncheckedTrackColor = Palette.cardAlt
            )
        )
    }
}
