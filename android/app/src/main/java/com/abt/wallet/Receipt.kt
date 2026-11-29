package com.abt.wallet

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.MediaStore
import androidx.core.content.FileProvider
import com.google.zxing.BarcodeFormat
import com.google.zxing.qrcode.QRCodeWriter
import java.io.File
import java.io.FileOutputStream
import java.util.Locale

object ReceiptExport {

    fun qr(text: String, size: Int = 480): Bitmap? {
        return runCatching {
            val matrix = QRCodeWriter().encode(text, BarcodeFormat.QR_CODE, size, size)
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            for (x in 0 until size) {
                for (y in 0 until size) {
                    bitmap.setPixel(x, y, if (matrix[x, y]) Color.rgb(12, 16, 22) else Color.WHITE)
                }
            }
            bitmap
        }.getOrNull()
    }

    // MARK: - PDF

    fun pdfFile(context: Context, receipt: ReceiptData): File {
        val document = PdfDocument()
        val pageInfo = PdfDocument.PageInfo.Builder(595, 842, 1).create()
        val page = document.startPage(pageInfo)
        drawReceipt(page.canvas, 595f, 842f, receipt)
        document.finishPage(page)
        val file = File(context.cacheDir, "ABT-Ricevuta-${receipt.number}.pdf")
        FileOutputStream(file).use { output -> document.writeTo(output) }
        document.close()
        return file
    }

    private fun drawReceipt(canvas: Canvas, pageWidth: Float, pageHeight: Float, r: ReceiptData) {
        val margin = 44f
        val contentWidth = pageWidth - margin * 2
        val ink = Color.rgb(18, 22, 29)
        val muted = Color.rgb(108, 116, 128)
        val hair = Color.rgb(224, 225, 222)
        val band = Color.rgb(10, 14, 22)
        val accent = Color.rgb(10, 110, 205)

        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val sans = Typeface.create("sans-serif", Typeface.NORMAL)
        val sansBold = Typeface.create("sans-serif", Typeface.BOLD)
        val sansMedium = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        val mono = Typeface.create("monospace", Typeface.NORMAL)
        val monoBold = Typeface.create("monospace", Typeface.BOLD)
        var y = 0f

        fun text(value: String, x: Float, top: Float, size: Float, typeface: Typeface, color: Int, align: Paint.Align = Paint.Align.LEFT, maxWidth: Float = 0f) {
            paint.reset()
            paint.isAntiAlias = true
            paint.typeface = typeface
            paint.textSize = size
            paint.color = color
            paint.textAlign = align
            if (maxWidth > 0f) {
                var textValue = value
                while (paint.measureText(textValue) > maxWidth && textValue.length > 3) {
                    textValue = textValue.dropLast(2)
                }
                if (textValue != value) textValue += "…"
                canvas.drawText(textValue, x, top + size, paint)
            } else {
                canvas.drawText(value, x, top + size, paint)
            }
        }

        fun rule(atY: Float, color: Int = hair, height: Float = 0.8f) {
            paint.reset()
            paint.color = color
            canvas.drawRect(RectF(margin, atY, pageWidth - margin, atY + height), paint)
        }

        fun money(value: Double): String = Fmt.money(value, r.currency)

        // Intestazione
        paint.color = band
        canvas.drawRect(RectF(0f, 0f, pageWidth, 128f), paint)
        text("ABT WALLET", margin, 30f, 23f, sansBold, Color.WHITE)
        text(I18n.t("Ricevuta").uppercase(Locale.getDefault()), margin, 62f, 10f, sansMedium, Color.rgb(210, 216, 226))
        text(I18n.t("Documento non fiscale"), margin, 80f, 9f, sans, Color.rgb(160, 168, 180))
        text(r.number, pageWidth - margin, 32f, 12f, monoBold, Color.WHITE, Paint.Align.RIGHT)
        text("${Fmt.date(r.date)} · ${Fmt.time(r.date)}", pageWidth - margin, 52f, 10f, mono, Color.rgb(200, 208, 220), Paint.Align.RIGHT)
        text("${I18n.t("Stato")}: ${r.status}", pageWidth - margin, 70f, 10f, sansMedium, Color.rgb(150, 230, 180), Paint.Align.RIGHT)

        y = 154f
        text(r.merchant, margin, y, 18f, sansBold, ink, maxWidth = contentWidth - 160f)
        text(r.category.uppercase(Locale.getDefault()), pageWidth - margin, y + 3f, 9f, sansMedium, muted, Paint.Align.RIGHT)
        y += 28f
        text("${I18n.t("Carta")}: •••• ${r.last4}   ·   ${r.network}", margin, y, 9.5f, mono, muted)
        y += 20f

        rule(y)
        y += 16f

        val meta = listOf(
            I18n.t("Numero ricevuta") to r.number,
            I18n.t("Data") to "${Fmt.date(r.date)} · ${Fmt.time(r.date)}",
            I18n.t("Metodo") to r.cardBrand,
            I18n.t("Titolare") to r.holder,
            I18n.t("Autorizzazione") to r.authCode,
            I18n.t("ID transazione") to r.transactionId.take(22)
        )
        meta.forEachIndexed { index, pair ->
            val column = index % 2
            val row = index / 2
            val x = margin + column * (contentWidth / 2)
            val rowY = y + row * 30f
            text(pair.first.uppercase(Locale.getDefault()), x, rowY, 7.5f, sansBold, muted)
            text(pair.second, x, rowY + 10f, 9.5f, mono, ink, maxWidth = contentWidth / 2 - 10f)
        }
        y += ((meta.size + 1) / 2) * 30f + 8f

        rule(y)
        y += 16f

        text(I18n.t("Articolo").uppercase(Locale.getDefault()), margin, y, 8f, sansBold, muted)
        text(I18n.t("Quantità").uppercase(Locale.getDefault()), pageWidth - margin - 190f, y, 8f, sansBold, muted, Paint.Align.RIGHT)
        text(I18n.t("Prezzo").uppercase(Locale.getDefault()), pageWidth - margin - 110f, y, 8f, sansBold, muted, Paint.Align.RIGHT)
        text(I18n.t("Totale").uppercase(Locale.getDefault()), pageWidth - margin, y, 8f, sansBold, muted, Paint.Align.RIGHT)
        y += 16f
        rule(y)
        y += 8f

        val rows = if (r.items.isEmpty()) listOf(ReceiptItem(r.category, 1.0, r.subtotal)) else r.items
        rows.take(24).forEachIndexed { index, item ->
            if (index % 2 == 0) {
                paint.reset()
                paint.color = Color.rgb(247, 247, 244)
                canvas.drawRect(RectF(margin - 6f, y - 4f, pageWidth - margin + 6f, y + 18f), paint)
            }
            text(item.name, margin, y, 9.5f, sansMedium, ink, maxWidth = contentWidth - 230f)
            text(Fmt.quantity(item.quantity), pageWidth - margin - 190f, y, 9.5f, mono, muted, Paint.Align.RIGHT)
            text(money(item.unitPrice), pageWidth - margin - 110f, y, 9.5f, mono, muted, Paint.Align.RIGHT)
            text(money(item.total), pageWidth - margin, y, 9.5f, monoBold, ink, Paint.Align.RIGHT)
            y += 22f
            rule(y - 5f, Color.rgb(238, 238, 235), 0.6f)
        }

        y += 14f
        val totalsX = margin + contentWidth * 0.46f
        fun totalRow(title: String, value: String, bold: Boolean = false) {
            text(title, totalsX, y, 9.5f, if (bold) sansBold else sans, if (bold) ink else muted)
            text(value, pageWidth - margin, y, if (bold) 11f else 9.5f, monoBold, ink, Paint.Align.RIGHT)
            y += 19f
        }
        totalRow(I18n.t("Subtotale"), money(r.subtotal))
        if (r.discount > 0) totalRow(I18n.t("Sconto"), "-" + money(r.discount))
        if (r.service > 0) totalRow("${I18n.t("Servizio")} ${r.serviceRate.toInt()}%", money(r.service))
        if (r.tax > 0) {
            totalRow(I18n.t("Imponibile"), money(r.subtotal - r.discount + r.service + r.tip - r.tax))
            totalRow("${I18n.t("IVA")} ${r.taxRate.toInt()}%", money(r.tax))
        }
        if (r.tip > 0) totalRow(I18n.t("Mancia"), money(r.tip))

        y += 4f
        paint.color = band
        canvas.drawRoundRect(RectF(totalsX - 10f, y, pageWidth - margin + 6f, y + 40f), 6f, 6f, paint)
        text(I18n.t("Totale").uppercase(Locale.getDefault()), totalsX, y + 12f, 10f, sansBold, Color.rgb(180, 188, 200))
        text(money(r.total), pageWidth - margin, y + 8f, 16f, sansBold, Color.WHITE, Paint.Align.RIGHT)
        y += 58f

        text(I18n.t("Pagato con").uppercase(Locale.getDefault()), margin, y, 8f, sansBold, muted)
        y += 15f
        val paymentRows = listOf(
            I18n.t("Metodo") to r.cardBrand,
            I18n.t("Carta") to "•••• ${r.last4}",
            I18n.t("Autorizzazione") to r.authCode,
            I18n.t("Stato") to r.status
        )
        paymentRows.forEach { pair ->
            text(pair.first, margin, y, 9f, sans, muted)
            text(pair.second, margin + 120f, y, 9.5f, sansMedium, ink)
            y += 16f
        }

        if (r.note.isNotEmpty()) {
            y += 6f
            text(I18n.t("Ricevuta"), margin, y, 8.5f, sansBold, muted)
            text(r.note, margin, y + 12f, 9f, sans, ink, maxWidth = contentWidth)
        }

        // QR e piè di pagina
        val footerY = pageHeight - 120f
        rule(footerY)
        qr(r.qrPayload(), 90)?.let { bitmap ->
            val target = RectF(margin, footerY + 10f, margin + 62f, footerY + 72f)
            canvas.drawBitmap(bitmap, null, target, paint)
        }
        text("ABT Wallet · Android", margin + 76f, footerY + 16f, 9f, sansBold, ink)
        text(I18n.t("Documento non fiscale"), margin + 76f, footerY + 32f, 8.5f, sans, muted)
        text(I18n.t("Grazie"), margin + 76f, footerY + 46f, 8.5f, sans, ink)
        text("ABT / ${r.authCode}", pageWidth - margin, footerY + 16f, 8f, mono, muted, Paint.Align.RIGHT)
        text(r.number, pageWidth - margin, footerY + 30f, 8f, mono, muted, Paint.Align.RIGHT)
        paint.color = accent
        canvas.drawRect(RectF(0f, pageHeight - 6f, pageWidth, pageHeight), paint)
    }

    // MARK: - Condivisione

    fun shareText(context: Context, receipt: ReceiptData) {
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, "ABT Wallet · ${I18n.t("Ricevuta")} ${receipt.number}")
            putExtra(Intent.EXTRA_TEXT, receipt.plainText())
        }
        context.startActivity(Intent.createChooser(intent, I18n.t("Condividi")))
    }

    fun sharePdf(context: Context, receipt: ReceiptData) {
        val file = pdfFile(context, receipt)
        val uri = FileProvider.getUriForFile(context, context.packageName + ".files", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "application/pdf"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, "ABT Wallet · ${receipt.number}")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(intent, I18n.t("Esporta PDF")))
    }

    fun print(context: Context, receipt: ReceiptData) {
        val file = pdfFile(context, receipt)
        val manager = context.getSystemService(Context.PRINT_SERVICE) as PrintManager
        val jobName = "ABT Wallet · ${receipt.number}"
        manager.print(jobName, PdfAdapter(file), PrintAttributes.Builder().build())
    }

    fun saveToGallery(context: Context, receipt: ReceiptData): Boolean {
        return runCatching {
            val width = 1240
            val height = 1754
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            canvas.drawColor(Color.WHITE)
            val scale = width / 595f
            canvas.save()
            canvas.scale(scale, scale)
            drawReceipt(canvas, 595f, 842f, receipt)
            canvas.restore()

            val name = "ABT-Ricevuta-${receipt.number}.png"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, name)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/ABT Wallet")
                }
                val uri = context.contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                if (uri != null) {
                    context.contentResolver.openOutputStream(uri)?.use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                }
            } else {
                val file = File(context.cacheDir, name)
                FileOutputStream(file).use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                @Suppress("DEPRECATION")
                MediaStore.Images.Media.insertImage(context.contentResolver, bitmap, name, "ABT Wallet")
            }
            true
        }.getOrDefault(false)
    }

    fun shareRawPdf(context: Context, file: File) {
        val uri = FileProvider.getUriForFile(context, context.packageName + ".files", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "application/pdf"
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(intent, I18n.t("Esporta PDF")))
    }

    private class PdfAdapter(private val file: File) : PrintDocumentAdapter() {
        override fun onLayout(
            oldAttributes: PrintAttributes?,
            newAttributes: PrintAttributes?,
            cancellationSignal: CancellationSignal?,
            callback: PrintDocumentAdapter.LayoutResultCallback,
            extras: Bundle?
        ) {
            if (cancellationSignal?.isCanceled == true) {
                callback.onLayoutCancelled()
                return
            }
            val info = PrintDocumentInfo.Builder(file.name)
                .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
                .build()
            callback.onLayoutFinished(info, true)
        }

        override fun onWrite(
            pages: Array<out PageRange>?,
            destination: ParcelFileDescriptor,
            cancellationSignal: CancellationSignal?,
            callback: PrintDocumentAdapter.WriteResultCallback
        ) {
            try {
                FileOutputStream(destination.fileDescriptor).use { output ->
                    file.inputStream().use { input -> input.copyTo(output) }
                }
                callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
            } catch (error: Exception) {
                callback.onWriteFailed(error.message)
            }
        }
    }
}
