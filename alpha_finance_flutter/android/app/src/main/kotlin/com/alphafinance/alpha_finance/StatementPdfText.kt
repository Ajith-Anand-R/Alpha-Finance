package com.alphafinance.alpha_finance

import android.graphics.pdf.LoadParams
import android.graphics.pdf.PdfRenderer
import android.os.Build
import android.os.ParcelFileDescriptor
import java.io.File

internal object StatementPdfText {
    private const val maxBytes = 15 * 1024 * 1024
    private const val maxPages = 200
    private const val maxCharacters = 300_000

    fun read(cache: File, bytes: ByteArray, password: String): String {
        check(Build.VERSION.SDK_INT >= 35)
        require(bytes.size in 5..maxBytes && bytes.copyOfRange(0, 5).decodeToString() == "%PDF-")
        val file = File.createTempFile("statement-", ".pdf", cache)
        try {
            file.writeBytes(bytes)
            val descriptor = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
            val renderer = try {
                PdfRenderer(descriptor, LoadParams.Builder().setPassword(password).build())
            } catch (error: Exception) {
                descriptor.close()
                throw error
            }
            return renderer.use { pdf ->
                require(pdf.pageCount <= maxPages) { "Too many pages" }
                val result = StringBuilder()
                for (index in 0 until pdf.pageCount) {
                    pdf.openPage(index).use { page ->
                        var lastTop: Float? = null
                        for (part in page.textContents) {
                            val bounds = part.bounds.firstOrNull()
                            val top = bounds?.top
                            val previous = lastTop
                            if (top != null && previous != null &&
                                kotlin.math.abs(top - previous) <= 3f) {
                                result.append(' ')
                            } else if (result.isNotEmpty()) {
                                result.append('\n')
                            }
                            result.append(part.text)
                            lastTop = top
                            require(result.length <= maxCharacters) { "Too much text" }
                        }
                    }
                    result.append('\n')
                }
                result.toString()
            }
        } finally {
            file.delete()
        }
    }
}
