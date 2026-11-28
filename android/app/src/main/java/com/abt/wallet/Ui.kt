package com.abt.wallet

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog

@Composable
fun TopBar(title: String, subtitle: String? = null, onBack: (() -> Unit)? = null) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        if (onBack != null) {
            Box(
                modifier = Modifier
                    .size(34.dp)
                    .clip(CircleShape)
                    .background(Palette.cardAlt)
                    .clickable { onBack() },
                contentAlignment = Alignment.Center
            ) {
                Text("←", color = Palette.text, fontSize = 16.sp)
            }
            Spacer(Modifier.width(12.dp))
        }
        Column(modifier = Modifier.weight(1f)) {
            Text(
                title,
                fontSize = 22.sp,
                fontWeight = FontWeight.Bold,
                color = Palette.text,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            if (subtitle != null) {
                Text(subtitle, fontSize = 12.sp, color = Palette.textSecondary, maxLines = 2)
            }
        }
    }
}

@Composable
fun ScrollBody(content: @Composable () -> Unit) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 18.dp)
            .padding(bottom = 96.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        content()
        PageFooter()
    }
}

@Composable
fun ABTButton(
    title: String,
    emoji: String? = null,
    modifier: Modifier = Modifier,
    tint: Color = Palette.accent,
    enabled: Boolean = true,
    onClick: () -> Unit
) {
    Button(
        onClick = { if (enabled) onClick() },
        enabled = enabled,
        modifier = modifier
            .fillMaxWidth()
            .height(48.dp),
        shape = RoundedCornerShape(14.dp),
        colors = ButtonDefaults.buttonColors(
            containerColor = tint,
            contentColor = Color.White,
            disabledContainerColor = tint.copy(alpha = 0.3f),
            disabledContentColor = Color.White.copy(alpha = 0.6f)
        )
    ) {
        if (emoji != null) {
            Text(emoji, fontSize = 14.sp)
            Spacer(Modifier.width(7.dp))
        }
        Text(title, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
fun SmallButton(title: String, tint: Color = Palette.accentBright, onClick: () -> Unit) {
    Box(
        modifier = Modifier
            .clip(CapsuleShape)
            .background(tint.copy(alpha = 0.14f))
            .clickable { onClick() }
            .padding(horizontal = 12.dp, vertical = 7.dp)
    ) {
        Text(title, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, color = tint)
    }
}

val CapsuleShape = RoundedCornerShape(50)

@Composable
fun ABTField(
    label: String,
    value: String,
    onChange: (String) -> Unit,
    placeholder: String = "",
    keyboardType: KeyboardType = KeyboardType.Text,
    numeric: Boolean = false
) {
    Column {
        Text(label, fontSize = 10.sp, fontWeight = FontWeight.SemiBold, color = Palette.textTertiary)
        Spacer(Modifier.height(5.dp))
        OutlinedTextField(
            value = value,
            onValueChange = { onChange(if (numeric) it.filter { c -> c.isDigit() || c == '.' || c == ',' } else it) },
            placeholder = { Text(placeholder, color = Palette.textTertiary, fontSize = 14.sp) },
            singleLine = true,
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(12.dp),
            keyboardOptions = KeyboardOptions(keyboardType = if (numeric) KeyboardType.Decimal else keyboardType),
            colors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = Palette.accent,
                unfocusedBorderColor = Palette.stroke,
                focusedContainerColor = Palette.cardAlt.copy(alpha = 0.65f),
                unfocusedContainerColor = Palette.cardAlt.copy(alpha = 0.65f),
                focusedTextColor = Palette.text,
                unfocusedTextColor = Palette.text
            )
        )
    }
}

@Composable
fun NumberField(label: String, initial: Double, onChange: (Double) -> Unit) {
    var text by remember { mutableStateOf(if (initial == 0.0) "" else String.format(java.util.Locale.US, "%.2f", initial)) }
    ABTField(
        label = label,
        value = text,
        onChange = {
            text = it
            onChange(it.replace(",", ".").toDoubleOrNull() ?: 0.0)
        },
        placeholder = "0,00",
        numeric = true
    )
}

@Composable
fun Selector(
    label: String,
    value: String,
    options: List<Pair<String, String>>,
    onSelect: (String) -> Unit
) {
    var expanded by remember { mutableStateOf(false) }
    Column {
        Text(label, fontSize = 10.sp, fontWeight = FontWeight.SemiBold, color = Palette.textTertiary)
        Spacer(Modifier.height(5.dp))
        Box {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(Palette.cardAlt.copy(alpha = 0.65f))
                    .clickable { expanded = true }
                    .padding(horizontal = 12.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(value, color = Palette.text, fontSize = 14.sp, modifier = Modifier.weight(1f))
                Text("▾", color = Palette.textTertiary, fontSize = 12.sp)
            }
            DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
                options.forEach { pair ->
                    DropdownMenuItem(
                        text = { Text(pair.second, color = Palette.text) },
                        onClick = {
                            expanded = false
                            onSelect(pair.first)
                        }
                    )
                }
            }
        }
    }
}

@Composable
fun OptionChip(text: String, selected: Boolean, onClick: () -> Unit) {
    Box(
        modifier = Modifier
            .clip(CapsuleShape)
            .background(if (selected) Palette.accent else Palette.cardAlt.copy(alpha = 0.8f))
            .clickable { onClick() }
            .padding(horizontal = 12.dp, vertical = 8.dp)
    ) {
        Text(
            text,
            fontSize = 11.sp,
            fontWeight = FontWeight.SemiBold,
            color = if (selected) Color.White else Palette.textSecondary,
            maxLines = 1
        )
    }
}

@Composable
fun ListRow(
    title: String,
    subtitle: String? = null,
    trailing: String? = null,
    emoji: String? = null,
    tint: Color = Palette.text,
    onClick: (() -> Unit)? = null
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .then(if (onClick != null) Modifier.clickable { onClick() } else Modifier)
            .padding(vertical = 9.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        if (emoji != null) {
            Box(
                modifier = Modifier
                    .size(32.dp)
                    .clip(RoundedCornerShape(9.dp))
                    .background(Palette.accentDim.copy(alpha = 0.6f)),
                contentAlignment = Alignment.Center
            ) { Text(emoji, fontSize = 14.sp) }
            Spacer(Modifier.width(10.dp))
        }
        Column(modifier = Modifier.weight(1f)) {
            Text(title, fontSize = 13.sp, fontWeight = FontWeight.Medium, color = tint, maxLines = 1, overflow = TextOverflow.Ellipsis)
            if (subtitle != null) {
                Text(subtitle, fontSize = 10.sp, color = Palette.textTertiary, maxLines = 2, overflow = TextOverflow.Ellipsis)
            }
        }
        if (trailing != null) {
            Spacer(Modifier.width(8.dp))
            Text(trailing, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Palette.textSecondary, fontFamily = FontFamily.Monospace)
        }
    }
}

@Composable
fun Sheet(title: String, onDismiss: () -> Unit, content: @Composable () -> Unit) {
    Dialog(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(22.dp))
                .background(Palette.card)
                .border(1.dp, Palette.stroke, RoundedCornerShape(22.dp))
                .padding(18.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(title, fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Palette.text, modifier = Modifier.weight(1f))
                TextButton(onClick = onDismiss) { Text("✕", color = Palette.textSecondary) }
            }
            Spacer(Modifier.height(6.dp))
            Column(
                modifier = Modifier
                    .heightIn(max = 460.dp)
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                content()
            }
        }
    }
}

@Composable
fun BalanceText(value: String, size: Int = 32, tint: Color = Palette.text) {
    Text(
        value,
        fontSize = size.sp,
        fontWeight = FontWeight.Bold,
        fontFamily = FontFamily.Monospace,
        color = tint,
        maxLines = 1
    )
}

@Composable
fun EmptyText(text: String) {
    Text(
        text,
        fontSize = 12.sp,
        color = Palette.textTertiary,
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 16.dp)
    )
}

@Composable
fun ResultBanner(text: String, positive: Boolean = true) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background((if (positive) Palette.positive else Palette.negative).copy(alpha = 0.12f))
            .padding(12.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(if (positive) "✓" else "!", color = if (positive) Palette.positive else Palette.negative, fontWeight = FontWeight.Bold)
        Spacer(Modifier.width(8.dp))
        Text(text, fontSize = 12.sp, color = Palette.text)
    }
}
