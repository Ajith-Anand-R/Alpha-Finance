package com.alphafinance.core.parser

import com.alphafinance.core.ai.TransactionCategorizer
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.SensitiveDataGuard
import java.time.LocalDate
import java.util.UUID

/**
 * Intelligent parser for OCR-extracted text from:
 * - Google Pay (GPay) screenshots
 * - PhonePe screenshots
 * - Paytm screenshots
 * - Paper bills, supermarket receipts & GST invoices
 * - Pasted bank/UPI SMS alerts
 */
object UpiReceiptOcrParser {

    fun parseOcrText(
        rawText: String,
        sourceHint: ImportSource? = null,
        learnedMappings: Map<String, String> = emptyMap(),
        fallbackDate: LocalDate = LocalDate.now(IndianFinancialYear.INDIA_ZONE)
    ): DocumentParseResult {
        val safeText = SensitiveDataGuard.inspectAndRedact(rawText).redactedText
        if (safeText.isBlank()) {
            return DocumentParseResult(
                source = sourceHint ?: ImportSource.BILL_PHOTO,
                transactions = emptyList(),
                warnings = listOf("No readable text detected.")
            )
        }

        val detectedSource = sourceHint ?: detectSource(safeText)
        val appLabel = when (detectedSource) {
            ImportSource.GPAY_SCREENSHOT -> "Google Pay"
            ImportSource.PHONEPE_SCREENSHOT -> "PhonePe"
            ImportSource.PAYTM_SCREENSHOT -> "Paytm"
            ImportSource.SMS_TEXT -> "Bank / UPI Alert"
            ImportSource.BILL_PHOTO -> "Bill / Receipt"
            else -> detectedSource.displayName
        }

        val lines = safeText.lines().map { it.trim() }.filter { it.isNotEmpty() }
        val amount = extractBestAmount(safeText, detectedSource)
        if (amount == null || !amount.isPositive) {
            return DocumentParseResult(
                source = detectedSource,
                transactions = emptyList(),
                warnings = listOf("Could not confidently detect a transaction amount. Please verify the image or enter manually."),
                detectedBankOrApp = appLabel
            )
        }

        val isCredit = safeText.contains(Regex("(?i)\\b(received from|credited|money received|payment received|refund received|deposited)\\b")) &&
            !safeText.contains(Regex("(?i)\\b(paid to|sent to|debited from|payment to|grand total|total payable|net amount)\\b"))

        val extractedDate = IndianDateParser.extractFirstDate(safeText)
        val date = extractedDate ?: fallbackDate
        val merchant = extractMerchant(lines, detectedSource, isCredit)
        val referenceId = extractReferenceId(safeText)
        val paymentMethod = when (detectedSource) {
            ImportSource.GPAY_SCREENSHOT, ImportSource.PHONEPE_SCREENSHOT, ImportSource.PAYTM_SCREENSHOT -> PaymentMethod.UPI
            ImportSource.BILL_PHOTO -> CsvStatementParser.detectPaymentMethod(safeText)
                .takeIf { it != PaymentMethod.NET_BANKING } ?: PaymentMethod.CASH
            else -> CsvStatementParser.detectPaymentMethod(safeText)
        }
        val kind = TransactionCategorizer.detectTransactionKind("$merchant $safeText", isCredit)
        val prediction = TransactionCategorizer.categorize(
            merchantOrDescription = "$merchant ${lines.take(5).joinToString(" ")}",
            isIncome = isCredit,
            learnedMappings = learnedMappings
        )

        val uncertain = mutableListOf<String>()
        if (extractedDate == null) uncertain.add("date")
        if (merchant.equals("Unknown Merchant", true)) uncertain.add("merchant")
        if (prediction.confidence < 0.6f) uncertain.add("category")
        if (detectedSource != ImportSource.BILL_PHOTO && referenceId.isBlank()) uncertain.add("referenceId")

        val confidence = (
            0.35f +
                (0.25f) + // amount extracted
                (if (extractedDate != null) 0.15f else 0f) +
                (if (referenceId.isNotBlank()) 0.12f else 0f) +
                (if (!merchant.equals("Unknown Merchant", true)) 0.10f else 0f) +
                (prediction.confidence * 0.08f)
            ).coerceIn(0.35f, 0.99f)

        val tx = ParsedTransaction(
            id = UUID.randomUUID().toString(),
            dateEpochMillis = IndianFinancialYear.localDateToStartMillis(date),
            amount = amount,
            isCredit = isCredit,
            detectedKind = kind,
            merchant = merchant,
            description = buildDescription(merchant, detectedSource, safeText),
            suggestedCategory = prediction.category,
            paymentMethod = paymentMethod,
            referenceId = referenceId,
            source = detectedSource,
            confidenceScore = confidence,
            uncertainFields = uncertain,
            status = if (uncertain.isEmpty()) ReconciliationStatus.PENDING else ReconciliationStatus.UNCERTAIN,
            rawSnippet = safeText.replace("\n", " ").take(200)
        )

        return DocumentParseResult(
            source = detectedSource,
            transactions = listOf(tx),
            detectedBankOrApp = appLabel
        )
    }

    fun detectSource(text: String): ImportSource {
        val l = text.lowercase()
        return when {
            l.contains("google pay") || l.contains("google transaction id") || l.contains("gpay") || l.contains("@ok") ->
                ImportSource.GPAY_SCREENSHOT
            l.contains("phonepe") || l.contains("utr:") || l.contains("debited from") && l.contains("transaction successful") ->
                ImportSource.PHONEPE_SCREENSHOT
            l.contains("paytm") || l.contains("order id") && l.contains("upi ref") ->
                ImportSource.PAYTM_SCREENSHOT
            l.contains("gstin") || l.contains("tax invoice") || l.contains("grand total") ||
                l.contains("subtotal") || l.contains("cgst") || l.contains("sgst") || l.contains("bill no") ->
                ImportSource.BILL_PHOTO
            l.contains("a/c") || l.contains("acct") || l.contains("debited by") || l.contains("credited with") ->
                ImportSource.SMS_TEXT
            else -> ImportSource.BILL_PHOTO
        }
    }

    private fun extractBestAmount(text: String, source: ImportSource): Money? {
        // Priority 1: Explicit labeled totals for receipts & bills
        if (source == ImportSource.BILL_PHOTO) {
            val totalPatterns = listOf(
                Regex("(?i)(?:grand\\s*total|net\\s*payable|amount\\s*payable|total\\s*amount|invoice\\s*total|total)\\s*[:\\-=₹rs.\\s]*([\\d,]+(?:\\.\\d{1,2})?)")
            )
            for (p in totalPatterns) {
                val matches = p.findAll(text).mapNotNull { Money.parseOrNull(it.groupValues[1]) }
                    .filter { it.isPositive }
                    .toList()
                if (matches.isNotEmpty()) return matches.maxByOrNull { it.paise }
            }
        }

        // Priority 2: Currency symbol prefixed amounts (₹, Rs., INR)
        val currencyMatches = Regex("(?:₹|Rs\\.?|INR)\\s*([\\d,]+(?:\\.\\d{1,2})?)", RegexOption.IGNORE_CASE)
            .findAll(text)
            .mapNotNull { Money.parseOrNull(it.groupValues[1]) }
            .filter { it.paise in 100L..10_00_00_000_00L } // ₹1 to ₹10Cr sanity guard
            .toList()
        if (currencyMatches.isNotEmpty()) {
            return if (source == ImportSource.BILL_PHOTO) currencyMatches.maxByOrNull { it.paise } else currencyMatches.first()
        }

        // Priority 3: Standalone line decimal amount (e.g., "450.00" or "1,299")
        val fallback = Regex("(?m)^\\s*([\\d,]+\\.\\d{2})\\s*$")
            .findAll(text)
            .mapNotNull { Money.parseOrNull(it.groupValues[1]) }
            .filter { it.isPositive }
            .toList()
        return fallback.maxByOrNull { it.paise }
    }

    private fun extractMerchant(lines: List<String>, source: ImportSource, isCredit: Boolean): String {
        val labelPattern = if (isCredit) {
            Regex("(?i)(?:from|received from|sender)\\s*[:\\-]?\\s*(.+)")
        } else {
            Regex("(?i)(?:paid to|sent to|payment to|merchant|payee|to)\\s*[:\\-]?\\s*(.+)")
        }
        for (i in lines.indices) {
            val line = lines[i]
            val m = labelPattern.find(line)
            if (m != null) {
                val candidate = m.groupValues[1].trim()
                if (candidate.length in 2..48 && !candidate.startsWith("₹") && !candidate.equals("you", true)) {
                    return cleanMerchantLine(candidate)
                }
                // Check next line if label was alone (common in GPay/PhonePe screenshots)
                val next = lines.getOrNull(i + 1)?.trim()
                if (next != null && next.length in 2..48 && !next.startsWith("₹")) {
                    return cleanMerchantLine(next)
                }
            }
        }

        // For bills, first meaningful non-numeric header line is usually the merchant name
        if (source == ImportSource.BILL_PHOTO) {
            val header = lines.firstOrNull { l ->
                l.length in 3..45 &&
                    !l.contains(Regex("(?i)(tax invoice|receipt|bill|gstin|phone|tel|date|original)")) &&
                    l.count { it.isLetter() } >= 3
            }
            if (header != null) return cleanMerchantLine(header)
        }

        // SMS "at <MERCHANT> on" or "to <MERCHANT>"
        val full = lines.joinToString(" ")
        val smsAt = Regex("(?i)\\b(?:at|to|info:)\\s+([A-Za-z0-9 &.'\\-]{3,35})\\s+(?:on|ref|via|avl|upi|bal)").find(full)
        if (smsAt != null) return cleanMerchantLine(smsAt.groupValues[1])

        return "Unknown Merchant"
    }

    private fun extractReferenceId(text: String): String {
        val patterns = listOf(
            Regex("(?i)upi\\s*transaction\\s*id\\s*[:\\-]?\\s*([A-Za-z0-9]{8,24})"),
            Regex("(?i)upi\\s*ref(?:erence)?\\s*(?:no\\.?|id)?\\s*[:\\-]?\\s*([A-Za-z0-9]{8,24})"),
            Regex("(?i)google\\s*transaction\\s*id\\s*[:\\-]?\\s*([A-Za-z0-9\\-_]{8,28})"),
            Regex("(?i)utr\\s*(?:no\\.?)?\\s*[:\\-]?\\s*([A-Za-z0-9]{10,22})"),
            Regex("(?i)transaction\\s*id\\s*[:\\-]?\\s*([A-Za-z0-9]{8,24})"),
            Regex("(?i)order\\s*id\\s*[:\\-]?\\s*([A-Za-z0-9\\-]{8,24})")
        )
        for (p in patterns) {
            val m = p.find(text)
            if (m != null) return m.groupValues[1].trim()
        }
        return ""
    }

    private fun cleanMerchantLine(raw: String): String =
        raw.replace(Regex("(?i)(verified|bank|completed|successful|paid|@\\w+)"), "")
            .replace(Regex("\\s+"), " ")
            .trim()
            .take(42)
            .ifBlank { "Unknown Merchant" }

    private fun buildDescription(merchant: String, source: ImportSource, text: String): String {
        val gst = Regex("(?i)gstin\\s*[:\\-]?\\s*([0-9A-Z]{15})").find(text)?.groupValues?.get(1)
        val suffix = if (gst != null) " (GSTIN: $gst)" else ""
        return "Imported from ${source.displayName}: $merchant$suffix"
    }
}
