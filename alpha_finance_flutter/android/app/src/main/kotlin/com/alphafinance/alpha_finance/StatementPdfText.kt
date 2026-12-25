package com.alphafinance.alpha_finance

import android.content.Context
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.rendering.PDFRenderer
import com.tom_roush.pdfbox.text.PDFTextStripper
import java.io.ByteArrayOutputStream
import java.util.UUID

/** Page-at-a-time extraction bounds bitmap memory for long scanned statements. */
internal object StatementPdfText {
    private val documents = linkedMapOf<String, PDDocument>()

    @Synchronized
    fun open(context: Context, bytes: ByteArray, password: String): Map<String, Any> {
        require(bytes.size in 5..(15 * 1024 * 1024) && bytes.copyOfRange(0, 5).decodeToString() == "%PDF-")
        PDFBoxResourceLoader.init(context.applicationContext)
        val document = PDDocument.load(bytes, password)
        if (document.numberOfPages !in 1..200) {
            document.close()
            error("PDF must contain between 1 and 200 pages")
        }
        while (documents.size >= 2) close(documents.keys.first())
        val id = UUID.randomUUID().toString()
        documents[id] = document
        return mapOf("id" to id, "pageCount" to document.numberOfPages)
    }

    @Synchronized
    fun page(id: String, index: Int, render: Boolean): Map<String, Any> {
        val document = documents[id] ?: error("PDF session expired")
        require(index in 0 until document.numberOfPages)
        if (!render) {
            val stripper = PDFTextStripper().apply {
                sortByPosition = true
                startPage = index + 1
                endPage = index + 1
            }
            val text = stripper.getText(document)
            require(text.length <= 300_000) { "PDF page contains too much text" }
            return mapOf("text" to text)
        }
        val box = document.getPage(index).cropBox
        val longest = maxOf(box.width, box.height)
        require(longest.isFinite() && longest > 0)
        val scale = minOf(3f, 2400f / longest)
        val bitmap = PDFRenderer(document).renderImage(index, scale)
        try {
            val output = ByteArrayOutputStream()
            bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, output)
            return mapOf("image" to output.toByteArray())
        } finally {
            bitmap.recycle()
        }
    }

    @Synchronized
    fun close(id: String) {
        documents.remove(id)?.close()
    }
}
