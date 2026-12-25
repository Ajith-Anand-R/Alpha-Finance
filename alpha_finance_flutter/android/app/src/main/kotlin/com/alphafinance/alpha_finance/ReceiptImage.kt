package com.alphafinance.alpha_finance

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapRegionDecoder
import android.graphics.Rect
import java.io.File

internal object ReceiptImage {
    /** Preserve small thermal-print text by recognizing overlapping image regions. */
    fun tiles(cache: File, path: String): List<Map<String, Any>> {
        try {
            val orientation = android.media.ExifInterface(path).getAttributeInt(
                android.media.ExifInterface.TAG_ORIENTATION, android.media.ExifInterface.ORIENTATION_NORMAL)
            if (orientation != android.media.ExifInterface.ORIENTATION_NORMAL &&
                orientation != android.media.ExifInterface.ORIENTATION_UNDEFINED) return emptyList()
        } catch (_: Exception) {
            // Some screenshot formats have no EXIF metadata.
        }
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        require(bounds.outWidth > 0 && bounds.outHeight > 0)
        if (bounds.outHeight <= 2400 && bounds.outWidth <= 2400) return emptyList()
        @Suppress("DEPRECATION")
        val decoder = BitmapRegionDecoder.newInstance(path, false) ?: return emptyList()
        val folder = File.createTempFile("receipt-tiles-", "", cache)
        check(folder.delete() && folder.mkdir())
        val result = mutableListOf<Map<String, Any>>()
        try {
            var sample = 1
            while (bounds.outWidth / sample > 2000) sample *= 2
            val height = 2200 * sample
            val overlap = 240 * sample
            var top = 0
            while (top < bounds.outHeight) {
                require(result.size < 100) { "Receipt image is too long" }
                val bottom = minOf(top + height, bounds.outHeight)
                val bitmap = decoder.decodeRegion(Rect(0, top, bounds.outWidth, bottom),
                    BitmapFactory.Options().apply { inSampleSize = sample })
                try {
                    val file = File(folder, "${result.size}.png")
                    file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    result.add(mapOf("path" to file.absolutePath, "offset" to top.toDouble() / sample))
                } finally { bitmap.recycle() }
                if (bottom == bounds.outHeight) break
                top = bottom - overlap
            }
            return result
        } catch (e: Exception) {
            folder.listFiles()?.forEach { it.delete() }
            folder.delete()
            throw e
        } finally { decoder.recycle() }
    }
}
