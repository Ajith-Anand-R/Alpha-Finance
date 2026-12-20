package com.alphafinance.core.parser

import com.alphafinance.core.ai.TransactionCategorizer
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.SensitiveDataGuard
import java.util.UUID

/**
 * Intelligent CSV parser tuned for Indian bank statements (HDFC, ICICI, SBI, Axis, Kotak,
 * Yes Bank, PNB, BOB, generic CSV exports). Handles quoted fields, preamble metadata rows,
 * CR/DR columns, separate debit/credit columns, multi-format dates and Indian comma amounts.
 */
object CsvStatementParser {

    fun parse(
        csvContent: String,
        source: ImportSource = ImportSource.CSV,
        learnedMappings: Map<String, String> = emptyMap()
    ): DocumentParseResult {
        val cleaned = csvContent.removePrefix("\uFEFF")
        val rows = parseCsvRows(cleaned)
        if (rows.isEmpty()) {
            return DocumentParseResult(source, emptyList(), listOf("File is empty."))
        }
        return parseTabularRows(rows, source, learnedMappings)
    }

    fun parseTabularRows(
        rows: List<List<String>>,
        source: ImportSource,
        learnedMappings: Map<String, String> = emptyMap()
    ): DocumentParseResult {
        val warnings = mutableListOf<String>()
        val detectedBank = detectBankName(rows.take(15).flatten().joinToString(" "))

        // Find header row in first 30 rows
        var headerIndex = -1
        var colMap: ColumnMap? = null
        for (i in 0 until rows.size.coerceAtMost(30)) {
            val map = detectColumns(rows[i])
            if (map != null) {
                headerIndex = i
                colMap = map
                break
            }
        }

        if (headerIndex < 0 || colMap == null) {
            return DocumentParseResult(
                source = source,
                transactions = emptyList(),
                warnings = listOf("Could not detect Date/Amount/Narration columns in the statement."),
                detectedBankOrApp = detectedBank
            )
        }

        val results = mutableListOf<ParsedTransaction>()
        var skippedRows = 0

        for (r in (headerIndex + 1) until rows.size) {
            val row = rows[r]
            if (row.all { it.isBlank() }) continue

            val rawDate = row.getOrNull(colMap.dateIdx)?.trim().orEmpty()
            val date = IndianDateParser.parseOrNull(rawDate)
            if (date == null) {
                skippedRows++
                continue
            }

            val rawDesc = row.getOrNull(colMap.descIdx)?.trim().orEmpty()
            if (rawDesc.equals("opening balance", true) || rawDesc.equals("closing balance", true)) {
                continue
            }
            val safeDesc = SensitiveDataGuard.inspectAndRedact(rawDesc).redactedText

            val rawRef = colMap.refIdx?.let { row.getOrNull(it)?.trim() }.orEmpty()
            val amountAndDir = extractAmountAndDirection(row, colMap)
            if (amountAndDir == null || !amountAndDir.first.isPositive) {
                skippedRows++
                continue
            }
            val (amount, isCredit) = amountAndDir

            val merchant = extractCleanMerchant(safeDesc)
            val referenceId = rawRef.ifBlank { extractUtrFromText(safeDesc) }
            val paymentMethod = detectPaymentMethod(safeDesc)
            val detectedKind = TransactionCategorizer.detectTransactionKind(safeDesc, isCredit)
            val prediction = TransactionCategorizer.categorize(
                merchantOrDescription = safeDesc,
                isIncome = isCredit,
                learnedMappings = learnedMappings
            )

            val uncertain = mutableListOf<String>()
            if (prediction.confidence < 0.6f) uncertain.add("category")
            if (merchant.length < 2) uncertain.add("merchant")
            val overallConf = (
                0.45f +
                    (if (referenceId.isNotBlank()) 0.2f else 0.05f) +
                    (if (merchant.length >= 3) 0.15f else 0.0f) +
                    (prediction.confidence * 0.2f)
                ).coerceIn(0.35f, 0.99f)

            results.add(
                ParsedTransaction(
                    id = UUID.randomUUID().toString(),
                    dateEpochMillis = IndianFinancialYear.localDateToStartMillis(date),
                    amount = amount,
                    isCredit = isCredit,
                    detectedKind = detectedKind,
                    merchant = merchant.ifBlank { safeDesc.take(40) },
                    description = safeDesc,
                    suggestedCategory = prediction.category,
                    paymentMethod = paymentMethod,
                    referenceId = referenceId,
                    source = source,
                    confidenceScore = overallConf,
                    uncertainFields = uncertain,
                    status = if (uncertain.isEmpty()) ReconciliationStatus.PENDING else ReconciliationStatus.UNCERTAIN,
                    rawSnippet = row.joinToString(" | ").take(180)
                )
            )
        }

        if (skippedRows > 0) {
            warnings.add("Skipped $skippedRows non-transaction/summary row(s).")
        }

        return DocumentParseResult(
            source = source,
            transactions = results,
            warnings = warnings,
            detectedBankOrApp = detectedBank
        )
    }

    private data class ColumnMap(
        val dateIdx: Int,
        val descIdx: Int,
        val refIdx: Int?,
        val debitIdx: Int?,
        val creditIdx: Int?,
        val amountIdx: Int?,
        val typeIdx: Int?
    )

    private fun detectColumns(row: List<String>): ColumnMap? {
        val norm = row.map { it.lowercase().trim().replace(Regex("[^a-z0-9 ]"), " ") }
        val dateIdx = norm.indexOfFirst { it.contains("date") && !it.contains("value") }.takeIf { it >= 0 }
            ?: norm.indexOfFirst { it.contains("date") }.takeIf { it >= 0 } ?: return null
        val descIdx = norm.indexOfFirst {
            it.contains("narration") || it.contains("description") || it.contains("particular") ||
                it.contains("remark") || it.contains("details") || it.contains("merchant")
        }.takeIf { it >= 0 } ?: return null

        val refIdx = norm.indexOfFirst {
            it.contains("ref") || it.contains("utr") || it.contains("chq") || it.contains("cheque") || it.contains("txn id")
        }.takeIf { it >= 0 }
        val debitIdx = norm.indexOfFirst {
            it.contains("debit") || it.contains("withdrawal") || it == "dr" || it.contains("paid out")
        }.takeIf { it >= 0 }
        val creditIdx = norm.indexOfFirst {
            it.contains("credit") || it.contains("deposit") || it == "cr" || it.contains("paid in")
        }.takeIf { it >= 0 }
        val amountIdx = norm.indexOfFirst {
            it == "amount" || it.contains("transaction amount") || it.contains("txn amount") || it.contains("inr")
        }.takeIf { it >= 0 }
        val typeIdx = norm.indexOfFirst {
            it.contains("type") || it == "dr cr" || it == "cr dr" || it == "d c"
        }.takeIf { it >= 0 }

        if (debitIdx == null && creditIdx == null && amountIdx == null) return null
        return ColumnMap(dateIdx, descIdx, refIdx, debitIdx, creditIdx, amountIdx, typeIdx)
    }

    private fun extractAmountAndDirection(row: List<String>, map: ColumnMap): Pair<Money, Boolean>? {
        if (map.debitIdx != null || map.creditIdx != null) {
            val dr = map.debitIdx?.let { Money.parseOrNull(row.getOrNull(it)) }?.abs()
            val cr = map.creditIdx?.let { Money.parseOrNull(row.getOrNull(it)) }?.abs()
            if (dr != null && dr.isPositive) return dr to false
            if (cr != null && cr.isPositive) return cr to true
        }
        val rawAmt = map.amountIdx?.let { row.getOrNull(it)?.trim() } ?: return null
        val parsed = Money.parseOrNull(rawAmt) ?: return null
        val typeStr = map.typeIdx?.let { row.getOrNull(it)?.lowercase()?.trim() }.orEmpty()
        val isCredit = when {
            rawAmt.endsWith("CR", ignoreCase = true) || typeStr.contains("cr") || typeStr == "c" || typeStr.contains("credit") -> true
            rawAmt.endsWith("DR", ignoreCase = true) || typeStr.contains("dr") || typeStr == "d" || typeStr.contains("debit") -> false
            parsed.isNegative -> false
            else -> false
        }
        return parsed.abs() to isCredit
    }

    fun parseCsvRows(csv: String): List<List<String>> {
        val rows = mutableListOf<List<String>>()
        val currentRow = mutableListOf<String>()
        val field = StringBuilder()
        var inQuotes = false
        var i = 0
        while (i < csv.length) {
            val ch = csv[i]
            when {
                ch == '"' -> {
                    if (inQuotes && i + 1 < csv.length && csv[i + 1] == '"') {
                        field.append('"')
                        i++
                    } else {
                        inQuotes = !inQuotes
                    }
                }
                ch == ',' && !inQuotes -> {
                    currentRow.add(field.toString().trim())
                    field.setLength(0)
                }
                (ch == '\n' || ch == '\r') && !inQuotes -> {
                    if (ch == '\r' && i + 1 < csv.length && csv[i + 1] == '\n') i++
                    currentRow.add(field.toString().trim())
                    field.setLength(0)
                    if (currentRow.any { it.isNotEmpty() }) {
                        rows.add(currentRow.toList())
                    }
                    currentRow.clear()
                }
                else -> field.append(ch)
            }
            i++
        }
        if (field.isNotEmpty() || currentRow.isNotEmpty()) {
            currentRow.add(field.toString().trim())
            if (currentRow.any { it.isNotEmpty() }) rows.add(currentRow.toList())
        }
        return rows
    }

    internal fun detectBankName(headerText: String): String {
        val l = headerText.lowercase()
        return when {
            l.contains("hdfc") -> "HDFC Bank"
            l.contains("icici") -> "ICICI Bank"
            l.contains("state bank") || l.contains("sbi") -> "State Bank of India"
            l.contains("axis") -> "Axis Bank"
            l.contains("kotak") -> "Kotak Mahindra Bank"
            l.contains("punjab national") || l.contains("pnb") -> "Punjab National Bank"
            l.contains("bank of baroda") || l.contains("bob") -> "Bank of Baroda"
            l.contains("yes bank") -> "Yes Bank"
            l.contains("idfc") -> "IDFC First Bank"
            l.contains("indusind") -> "IndusInd Bank"
            else -> ""
        }
    }

    internal fun detectPaymentMethod(desc: String): PaymentMethod {
        val l = desc.lowercase()
        return when {
            l.contains("upi") || l.contains("@ok") || l.contains("@ybl") || l.contains("@ibl") -> PaymentMethod.UPI
            l.contains("neft") -> PaymentMethod.NEFT
            l.contains("imps") -> PaymentMethod.IMPS
            l.contains("rtgs") -> PaymentMethod.RTGS
            l.contains("atm") || l.contains("cwdr") || l.contains("cash wdl") || l.contains("cash deposit") -> PaymentMethod.CASH
            l.contains("nach") || l.contains("ecs") || l.contains("auto debit") || l.contains("autopay") -> PaymentMethod.AUTO_DEBIT
            l.contains("credit card") || l.contains("cc ") -> PaymentMethod.CARD_CREDIT
            l.contains("pos") || l.contains("debit card") -> PaymentMethod.CARD_DEBIT
            l.contains("chq") || l.contains("cheque") -> PaymentMethod.CHEQUE
            l.contains("paytm") || l.contains("wallet") -> PaymentMethod.WALLET
            else -> PaymentMethod.NET_BANKING
        }
    }

    internal fun extractUtrFromText(desc: String): String {
        val patterns = listOf(
            Regex("(?i)(?:utr|rrn|ref(?:erence)?(?:\\s*no)?|upi\\s*(?:ref|txn\\s*id))\\s*[:\\-#/ ]*([A-Za-z0-9]{8,24})"),
            Regex("UPI/\\d{9,14}"),
            Regex("\\b\\d{12}\\b")
        )
        for (p in patterns) {
            val m = p.find(desc)
            if (m != null) {
                return (if (m.groupValues.size > 1 && m.groupValues[1].isNotBlank()) m.groupValues[1] else m.value)
                    .removePrefix("UPI/")
            }
        }
        return ""
    }

    internal fun extractCleanMerchant(desc: String): String {
        val upiParts = desc.split("/", "-", "|")
        if (desc.startsWith("UPI", ignoreCase = true) && upiParts.size >= 3) {
            val candidate = upiParts.firstOrNull { part ->
                val t = part.trim()
                t.length in 3..32 &&
                    !t.equals("UPI", true) &&
                    !t.equals("DR", true) &&
                    !t.equals("CR", true) &&
                    !t.matches(Regex("\\d+")) &&
                    !t.contains("@")
            }
            if (candidate != null) return candidate.trim()
        }
        return desc
            .replace(Regex("(?i)\\b(upi|imps|neft|rtgs|pos|p2m|p2a|dr|cr|ref|utr|txn|payment)\\b"), " ")
            .replace(Regex("\\b\\d{8,}\\b"), " ")
            .replace(Regex("\\s+"), " ")
            .trim()
            .take(40)
    }
}
