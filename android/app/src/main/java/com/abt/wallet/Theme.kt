package com.abt.wallet

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.material3.Text

object Palette {
    val bg = Color(0xFF05070C)
    val bgDeep = Color(0xFF020409)
    val card = Color(0xFF0D121C)
    val cardAlt = Color(0xFF161D2A)
    val stroke = Color(0xFF232B3A)
    val text = Color(0xFFF2F5FA)
    val textSecondary = Color(0xFF9BA6B8)
    val textTertiary = Color(0xFF667284)
    val accent = Color(0xFF0A84FF)
    val accentBright = Color(0xFF4DA3FF)
    val accentDim = Color(0xFF10243D)
    val positive = Color(0xFF22C55E)
    val negative = Color(0xFFEF4444)
    val gold = Color(0xFFE8C37A)

    val screenGradient = Brush.verticalGradient(
        listOf(Color(0xFF080C14), Color(0xFF05070C), Color(0xFF03050A))
    )
    val accentGradient = Brush.linearGradient(listOf(Color(0xFF0A84FF), Color(0xFF5E5CE6)))
}

val ABTColorScheme = darkColorScheme(
    primary = Palette.accent,
    onPrimary = Color.White,
    secondary = Palette.accentBright,
    background = Palette.bg,
    onBackground = Palette.text,
    surface = Palette.card,
    onSurface = Palette.text,
    surfaceVariant = Palette.cardAlt,
    onSurfaceVariant = Palette.textSecondary,
    outline = Palette.stroke,
    error = Palette.negative
)

@Composable
fun ABTTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = ABTColorScheme,
        typography = MaterialTheme.typography,
        content = content
    )
}

// MARK: - Componenti riutilizzabili

@Composable
fun ScreenTitle(title: String, subtitle: String? = null) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp)
            .padding(top = 6.dp, bottom = 10.dp)
    ) {
        Text(
            text = title,
            fontSize = 26.sp,
            fontWeight = FontWeight.Bold,
            color = Palette.text
        )
        if (subtitle != null) {
            Spacer(Modifier.height(4.dp))
            Text(
                text = subtitle,
                fontSize = 12.sp,
                color = Palette.textSecondary
            )
        }
    }
}

@Composable
fun SectionLabel(text: String) {
    Text(
        text = text.uppercase(),
        fontSize = 10.sp,
        fontWeight = FontWeight.Bold,
        letterSpacing = 1.2.sp,
        color = Palette.textTertiary
    )
}

@Composable
fun ABTCard(
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit
) {
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(18.dp))
            .background(Palette.card)
            .padding(14.dp)
    ) {
        content()
    }
}

@Composable
fun ABTBox(title: String, emoji: String? = null, content: @Composable () -> Unit) {
    ABTCard(modifier = Modifier.fillMaxWidth()) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) {
                if (emoji != null) {
                    Text(emoji, fontSize = 13.sp)
                    Spacer(Modifier.width(6.dp))
                }
                Text(
                    text = title.uppercase(),
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Bold,
                    letterSpacing = 1.1.sp,
                    color = Palette.textTertiary
                )
            }
            content()
        }
    }
}

@Composable
fun Divider2() {
    Box(
        Modifier
            .fillMaxWidth()
            .height(1.dp)
            .background(Palette.stroke.copy(alpha = 0.5f))
    )
}

@Composable
fun Note(text: String) {
    Text(
        text = text,
        fontSize = 11.sp,
        color = Palette.textSecondary,
        lineHeight = 16.sp
    )
}

@Composable
fun Muted(text: String, size: Int = 10) {
    Text(text = text, fontSize = size.sp, color = Palette.textTertiary)
}

@Composable
fun StatBlock(label: String, value: String, tint: Color = Palette.text) {
    Column(modifier = Modifier.fillMaxWidth()) {
        Text(
            label.uppercase(),
            fontSize = 9.sp,
            fontWeight = FontWeight.SemiBold,
            color = Palette.textTertiary,
            maxLines = 1
        )
        Spacer(Modifier.height(3.dp))
        Text(
            value,
            fontSize = 15.sp,
            fontWeight = FontWeight.Bold,
            color = tint,
            fontFamily = FontFamily.Monospace,
            maxLines = 1
        )
    }
}

@Composable
fun PageFooter() {
    Text(
        text = "ABT Wallet · 2.52 · Android",
        fontSize = 9.sp,
        color = Palette.textTertiary,
        textAlign = TextAlign.Center,
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 18.dp)
    )
}
