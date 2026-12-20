package com.alphafinance.core.parser

import com.alphafinance.core.ai.TransactionCategorizer
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.SensitiveDataGuard
import java.io.ByteArrayOutputStream
import java.util.UUID
import java.util.zip.InflaterInputStream

/**
 * Pure-Kotlin PDF bank statement text extractor.
 * Decompresses `/FlateDecode` streams, extracts PDF text operators (`Tj`, `TJ`),
 * and parses transaction lines. For scanned/image-only PDFs, the Android app falls back
 * seamlessly to `PdfRenderer` + on-device ML Kit OCR.
 */
object PdfStatementParser {

    fun parse(
        pdfBytes: ByteArray,
        learnedMappings: Map<String, String> = emptyMap()
    ): DocumentParseResult {
        val text = extractText(pdfBytes)
        if (text.isBlank()) {
            return DocumentParseResult(
                source = ImportSource.PDF,
                transactions = emptyList(),
                warnings = listOf("No embedded text layer found. This may be a scanned/encrypted PDF — try OCR scan mode.")
            )
        }
        return parseExtractedText(text, learnedMappings)
    }

    fun extractText(pdfBytes: ByteArray): String {
        val content = String(pdfBytes, Charsets.ISO_8859_1)
        val extracted = StringBuilder()

        var searchPos = 0
        while (searchPos < content.length) {
            val streamIdx = content.indexOf("stream", searchPos)
            if (streamIdx < 0) break
            var dataStart = streamIdx + 6
            if (dataStart < pdfBytes.size && pdfBytes[dataStart] == '\r'.code.toByte()) dataStart++
            if (dataStart < pdfBytes.size && pdfBytes[dataStart] == '\n'.code.toByte()) dataStart++

            val endStreamIdx = content.indexOf("endstream", dataStart)
            if (endStreamIdx < 0) break
            var dataEnd = endStreamIdx
            while (dataEnd > dataStart && (pdfBytes[dataEnd - 1] == '\n'.code.toByte() || pdfBytes[dataEnd - 1] == '\r'.code.toByte())) {
                dataEnd--
            }

            val dictWindowStart = (streamIdx - 300).coerceAtLeast(0)
            val dictWindow = content.substring(dictWindowStart, streamIdx)
            val slice = pdfBytes.copyOfRange(dataStart, dataEnd)

            val decoded = if (dictWindow.contains("FlateDecode")) {
                inflateSafely(slice) ?: ""
            } else {
                String(slice, Charsets.ISO_8859_1)
            }

            if (decoded.contains("BT") || decoded.contains("Tj") || decoded.contains("TJ")) {
                extractTextOperators(decoded, extracted)
            }
            searchPos = endStreamIdx + 9
        }
        return extracted.toString()
    }

    fun parseExtractedText(
        text: String,
        learnedMappings: Map<String, String> = emptyMap()
    ): DocumentParseResult {
        val detectedBank = CsvStatementParser.detectBankName(text.take(1000))
        val lines = text.lines().map { it.trim() }.filter { it.length >= 8 }
        val transactions = mutableListOf<ParsedTransaction>()

        val amountPattern = Regex("(?:₹|Rs\\.?|INR)?\\s*([\\d,]+\\.\\d{2})(?:\\s*(CR|DR|Cr|Dr))?")

        for (line in lines) {
            val date = IndianDateParser.extractFirstDate(line) ?: continue
            val amounts = amountPattern.findAll(line).toList()
            if (amounts.isEmpty()) continue

            val safeLine = SensitiveDataGuard.inspectAndRedact(line).redactedText
            val isCredit = safeLine.contains(Regex("(?i)\\b(cr|credit|credited|deposit|salary|refund)\\b")) &&
                !safeLine.contains(Regex("(?i)\\b(dr|debit|debited|paid|withdrawal)\\b"))
            val selectedMatch = if (amounts.size >= 2) amounts[amounts.size - 2] else amounts.last()
            val money = Money.parseOrNull(selectedMatch.groupValues[1]) ?: continue
            if (!money.isPositive) continue

            val merchant = CsvStatementParser.extractCleanMerchant(safeLine)
            val refId = CsvStatementParser.extractUtrFromText(safeLine)
            val method = CsvStatementParser.detectPaymentMethod(safeLine)
            val kind = TransactionCategorizer.detectTransactionKind(safeLine, isCredit)
            val pred = TransactionCategorizer.categorize(safeLine, isIncome = isCredit, learnedMappings = learnedMappings)

            val uncertain = mutableListOf<String>()
            if (amounts.size >= 2) uncertain.add("amount")
            if (pred.confidence < 0.6f) uncertain.add("category")

            transactions.add(
                ParsedTransaction(
                    id = UUID.randomUUID().toString(),
                    dateEpochMillis = IndianFinancialYear.localDateToStartMillis(date),
                    amount = money,
                    isCredit = isCredit,
                    detectedKind = kind,
                    merchant = merchant.ifBlank { "Bank Entry" },
                    description = safeLine,
                    suggestedCategory = pred.category,
                    paymentMethod = method,
                    referenceId = refId,
                    source = ImportSource.PDF,
                    confidenceScore = if (uncertain.isEmpty()) 0.84f else 0.62f,
                    uncertainFields = uncertain,
                    status = if (uncertain.isEmpty()) ReconciliationStatus.PENDING else ReconciliationStatus.UNCERTAIN,
                    rawSnippet = safeLine.take(180)
                )
            )
        }

        val warnings = if (transactions.isEmpty()) {
            listOf("Text extracted, but no structured transaction lines matched. You can also try exporting CSV/XLSX or OCR scanning.")
        } else emptyList()

        return DocumentParseResult(
            source = ImportSource.PDF,
            transactions = transactions,
            warnings = warnings,
            detectedBankOrApp = detectedBank
        )
    }

    private fun inflateSafely(data: ByteArray): String? {
        return try {
            InflaterInputStream(data.inputStream()).use { inf ->
                val out = ByteArrayOutputStream()
                val buf = ByteArray(4096)
                var total = 0
                while (total < 10_000_000) { // zip-bomb guard
                    val read = inf.read(buf)
                    if (read <= 0) break
                    out.write(buf, 0, read)
                    total += read
                }
                String(out.toByteArray(), Charsets.ISO_8859_1)
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun extractTextOperators(stream: String, out: StringBuilder) {
        val lineBreakTokens = Regex("(Td|TD|T\\*|Tm)")
        val literalTj = Regex("\\(([^()\\\\]*(?:\\\\.[^()\\\\]*)*)\\)\\s*Tj")
        val arrayTJ = Regex("\\[(.*?)\\]\\s*TJ", RegexOption.DOT_MATCHES_ALL)

        val chunks = stream.split(lineBreakTokens)
        for (chunk in chunks) {
            val lineBuf = StringBuilder()
            literalTj.findAll(chunk).forEach { m ->
                lineBuf.append(unescapePdfString(m.groupValues[1])).append(' ')
            }
            arrayTJ.findAll(chunk).forEach { m ->
                Regex("\\(([^()\\\\]*(?:\\\\.[^()\\\\]*)*)\\)").findAll(m.groupValues[1]).forEach { inner ->
                    lineBuf.append(unescapePdfString(inner.groupValues[1]))
                }
                lineBuf.append(' ')
            }
            val cleaned = lineBuf.toString().replace(Regex("\\s+"), " ").trim()
            if (cleaned.isNotEmpty()) out.appendLine(cleaned)
        }
    }

    private fun unescapePdfString(s: String): String =
        s.replace("\\(", "(")
            .replace("\\)", ")")
            .replace("\\\\", "\\")
            .replace("\\n", " ")
            .replace("\\r", " ")
            .replace("\\t", " ")
}
