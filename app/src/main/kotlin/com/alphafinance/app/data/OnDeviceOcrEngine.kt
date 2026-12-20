package com.alphafinance.app.data

import android.content.Context
import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * 100% on-device OCR powered by Google ML Kit Latin Text Recognition.
 * Images, UPI screenshots, receipts, and scanned PDFs NEVER leave the device.
 */
object OnDeviceOcrEngine {

    private val recognizer by lazy {
        TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    }

    suspend fun recognizeFromUri(context: Context, uri: Uri): String = withContext(Dispatchers.IO) {
        val image = InputImage.fromFilePath(context, uri)
        recognizeInputImage(image)
    }

    suspend fun recognizeFromBitmap(bitmap: Bitmap): String = withContext(Dispatchers.IO) {
        val image = InputImage.fromBitmap(bitmap, 0)
        recognizeInputImage(image)
    }

    /**
     * Fallback OCR for scanned/image-only PDF bank statements using Android PdfRenderer.
     * Processes up to 8 pages locally to keep memory and battery usage low.
     */
    suspend fun recognizeScannedPdf(context: Context, pdfBytes: ByteArray, maxPages: Int = 8): String =
        withContext(Dispatchers.IO) {
            val tempFile = File(context.cacheDir, "tmp_scan_${System.currentTimeMillis()}.pdf")
            try {
                FileOutputStream(tempFile).use { it.write(pdfBytes) }
                val sb = StringBuilder()
                ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        val pages = renderer.pageCount.coerceAtMost(maxPages)
                        for (i in 0 until pages) {
                            renderer.openPage(i).use { page ->
                                val scale = 2
                                val bmp = Bitmap.createBitmap(
                                    page.width * scale,
                                    page.height * scale,
                                    Bitmap.Config.ARGB_8888
                                )
                                try {
                                    bmp.eraseColor(android.graphics.Color.WHITE)
                                    page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                    sb.appendLine(recognizeInputImage(InputImage.fromBitmap(bmp, 0)))
                                } finally {
                                    bmp.recycle()
                                }
                            }
                        }
                    }
                }
                sb.toString()
            } finally {
                tempFile.delete()
            }
        }

    private suspend fun recognizeInputImage(image: InputImage): String =
        suspendCancellableCoroutine { cont ->
            recognizer.process(image)
                .addOnSuccessListener { result ->
                    if (cont.isActive) cont.resume(result.text)
                }
                .addOnFailureListener { exc ->
                    if (cont.isActive) cont.resumeWithException(exc)
                }
        }
}
