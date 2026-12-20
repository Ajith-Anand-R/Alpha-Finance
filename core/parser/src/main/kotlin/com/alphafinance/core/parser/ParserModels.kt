package com.alphafinance.core.parser

import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.TransactionKind
import kotlinx.serialization.Serializable
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeFormatterBuilder
import java.util.Locale

@Serializable
data class ParsedTransaction(
    val id: String,
    val dateEpochMillis: Long,
    val amount: Money,
    val isCredit: Boolean,
    val detectedKind: TransactionKind,
    val merchant: String,
    val description: String,
    val suggestedCategory: String,
    val paymentMethod: PaymentMethod,
    val referenceId: String = "",
    val source: ImportSource,
    val confidenceScore: Float,
    val uncertainFields: List<String> = emptyList(),
    val status: ReconciliationStatus = ReconciliationStatus.PENDING,
    val duplicateOfEntryId: String? = null,
    val duplicateReason: String? = null,
    val rawSnippet: String = "",
    val selected: Boolean = true
)

data class DocumentParseResult(
    val source: ImportSource,
    val transactions: List<ParsedTransaction>,
    val warnings: List<String> = emptyList(),
    val detectedBankOrApp: String = ""
)

object IndianDateParser {

    private val FORMATTERS: List<DateTimeFormatter> = listOf(
        "dd/MM/yyyy",
        "dd-MM-yyyy",
        "d/M/yyyy",
        "d-M-yyyy",
        "dd/MM/yy",
        "dd-MM-yy",
        "d/M/yy",
        "yyyy-MM-dd",
        "yyyy/MM/dd",
        "dd MMM yyyy",
        "d MMM yyyy",
        "dd-MMM-yyyy",
        "d-MMM-yyyy",
        "dd MMM yy",
        "d MMM yy",
        "dd-MMM-yy",
        "d-MMM-yy",
        "dd MMMM yyyy",
        "d MMMM yyyy",
        "MMM d, yyyy",
        "MMMM d, yyyy",
        "dd.MM.yyyy",
        "dd MMM, yyyy",
        "d MMM, yyyy"
    ).map { pattern ->
        DateTimeFormatterBuilder()
            .parseCaseInsensitive()
            .appendPattern(pattern)
            .toFormatter(Locale.ENGLISH)
    }

    private val DATE_REGEXES = listOf(
        Regex("\\b\\d{1,2}[/\\-.]\\d{1,2}[/\\-.]\\d{2,4}\\b"),
        Regex("\\b\\d{4}[/\\-]\\d{1,2}[/\\-]\\d{1,2}\\b"),
        Regex("\\b\\d{1,2}[\\s\\-][A-Za-z]{3,9},?[\\s\\-]\\d{2,4}\\b"),
        Regex("\\b[A-Za-z]{3,9}\\s+\\d{1,2},\\s+\\d{4}\\b")
    )

    fun parseOrNull(raw: String?): LocalDate? {
        if (raw.isNullOrBlank()) return null
        val cleaned = raw.trim()
            .replace(Regex("(?i)(on|date|txn|at)\\s*[:\\-]\\s*"), "")
            .replace(Regex("\\s+\\d{1,2}:\\d{2}(:\\d{2})?(\\s*(am|pm))?.*$", RegexOption.IGNORE_CASE), "")
            .trim()

        // Excel serial date check (days since 1899-12-30)
        val asDouble = cleaned.toDoubleOrNull()
        if (asDouble != null && asDouble in 30000.0..65000.0) {
            return LocalDate.of(1899, 12, 30).plusDays(asDouble.toLong())
        }

        for (fmt in FORMATTERS) {
            try {
                val parsed = LocalDate.parse(cleaned, fmt)
                val fixedYear = if (parsed.year < 100) parsed.year + 2000 else parsed.year
                if (fixedYear in 1995..2040) {
                    return LocalDate.of(fixedYear, parsed.month, parsed.dayOfMonth)
                }
            } catch (_: Exception) {
                // try next pattern
            }
        }
        return null
    }

    fun extractFirstDate(text: String): LocalDate? {
        for (regex in DATE_REGEXES) {
            for (match in regex.findAll(text)) {
                parseOrNull(match.value)?.let { return it }
            }
        }
        return null
    }
}
