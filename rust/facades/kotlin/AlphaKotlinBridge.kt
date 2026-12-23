package com.alphafinance.bridge

import com.alphafinance.core.ai.SpendingIntelligenceEngine
import com.alphafinance.core.ai.TransactionCategorizer
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.IndianCurrencyFormatter
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.SensitiveDataGuard
import com.alphafinance.core.export.CsvExporter
import com.alphafinance.core.export.ExportReportData
import com.alphafinance.core.export.PdfReportExporter
import com.alphafinance.core.export.XlsxExporter
import com.alphafinance.core.ledger.AccountBalance
import com.alphafinance.core.ledger.AuditRecord
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.LedgerAccount
import com.alphafinance.core.ledger.LedgerFinancialSummary
import com.alphafinance.core.parser.CsvStatementParser
import com.alphafinance.core.parser.DocumentParseResult
import com.alphafinance.core.parser.DuplicateDetector
import com.alphafinance.core.parser.IndianDateParser
import com.alphafinance.core.parser.ParsedTransaction
import com.alphafinance.core.parser.UpiReceiptOcrParser
import java.io.ByteArrayInputStream
import java.time.LocalDate
import java.time.Month
import java.util.zip.ZipInputStream
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put

object AlphaKotlinBridge {
    private val json = Json { encodeDefaults = true }

    // --- core/common ---
    @JvmStatic
    fun formatInr(paise: Long, showDecimals: Boolean, showSign: Boolean, masked: Boolean, symbol: String): String =
        IndianCurrencyFormatter.format(paise, showDecimals, showSign, masked, symbol)

    @JvmStatic
    fun formatInrCompact(paise: Long, masked: Boolean, symbol: String): String =
        IndianCurrencyFormatter.formatCompact(paise, masked, symbol)

    @JvmStatic
    fun groupIndianDigits(digits: String): String =
        IndianCurrencyFormatter.groupIndianDigits(digits)

    @JvmStatic
    fun parseMoneyPaise(raw: String?): String =
        Money.parseOrNull(raw)?.paise?.toString() ?: ""

    @JvmStatic
    fun moneyPercentageOf(paise: Long, totalPaise: Long): Double =
        Money(paise).percentageOf(Money(totalPaise))

    @JvmStatic
    fun passesLuhn(digits: String): Boolean =
        SensitiveDataGuard.passesLuhn(digits)

    @JvmStatic
    fun containsBlockedCredential(input: String): Boolean =
        SensitiveDataGuard.containsBlockedCredential(input)

    @JvmStatic
    fun inspectAndRedactJson(input: String): String {
        val res = SensitiveDataGuard.inspectAndRedact(input)
        return buildJsonObject {
            put("hasSensitiveData", res.hasSensitiveData)
            put("findings", buildJsonArray { res.findings.forEach { add(JsonPrimitive(it)) } })
            put("redactedText", res.redactedText)
        }.toString()
    }

    @JvmStatic
    fun fyLabel(startYear: Int): String =
        IndianFinancialYear(startYear, Month.APRIL).label

    @JvmStatic
    fun fyStartYear(year: Int, month: Int, startMonth: Int): Int =
        IndianFinancialYear.forDate(LocalDate.of(year, month, 1), Month.of(startMonth)).startYear

    @JvmStatic
    fun fyQuarter(year: Int, month: Int, startYear: Int, startMonth: Int): Int =
        IndianFinancialYear(startYear, Month.of(startMonth)).quarterOf(LocalDate.of(year, month, 1))

    @JvmStatic
    fun fyForEpochMillis(epochMillis: Long): String =
        IndianFinancialYear.forDate(
            IndianFinancialYear.epochMillisToLocalDate(epochMillis, IndianFinancialYear.INDIA_ZONE),
            Month.APRIL
        ).label

    @JvmStatic
    fun formatDisplayDate(epochMillis: Long): String =
        IndianFinancialYear.formatDisplayDate(
            IndianFinancialYear.epochMillisToLocalDate(epochMillis, IndianFinancialYear.INDIA_ZONE)
        )

    @JvmStatic
    fun formatShortDate(epochMillis: Long): String =
        IndianFinancialYear.formatShortDate(
            IndianFinancialYear.epochMillisToLocalDate(epochMillis, IndianFinancialYear.INDIA_ZONE)
        )

    @JvmStatic
    fun formatMonthYear(epochMillis: Long): String =
        IndianFinancialYear.formatMonthYear(
            IndianFinancialYear.epochMillisToLocalDate(epochMillis, IndianFinancialYear.INDIA_ZONE)
        )

    @JvmStatic
    fun monthName(month: Int): String =
        IndianFinancialYear.monthName(LocalDate.of(2026, month, 1))

    @JvmStatic
    fun localDateStartMillis(year: Int, month: Int, day: Int): Long =
        IndianFinancialYear.localDateToStartMillis(LocalDate.of(year, month, day), IndianFinancialYear.INDIA_ZONE)

    @JvmStatic
    fun localDateEndMillis(year: Int, month: Int, day: Int): Long =
        IndianFinancialYear.localDateToEndMillis(LocalDate.of(year, month, day), IndianFinancialYear.INDIA_ZONE)

    // Exact formula from core/security/PinSecurityManager.kt
    @JvmStatic
    fun pinLockoutDurationMillis(failedAttempts: Int): Long {
        if (failedAttempts < 5) return 0L
        val exponent = (failedAttempts - 5).coerceAtMost(5)
        return 30_000L * (1L shl exponent)
    }

    // --- core/ledger ---
    @JvmStatic
    fun computeAuditHash(
        previousHash: String,
        entryId: String,
        action: String,
        actorMemberId: String,
        summary: String,
        timestampMillis: Long
    ): String = DoubleEntryEngine.computeAuditHash(
        previousHash, entryId, action, actorMemberId, summary, timestampMillis
    )

    @JvmStatic
    fun computeEntryFingerprint(
        timestampMillis: Long,
        amountPaise: Long,
        merchant: String,
        referenceId: String
    ): String = DoubleEntryEngine.computeEntryFingerprint(
        timestampMillis, Money(amountPaise), merchant, referenceId
    )

    @JvmStatic
    fun verifyAuditChainJson(recordsJson: String): Boolean {
        val records = json.decodeFromString<List<AuditRecord>>(recordsJson)
        return DoubleEntryEngine.verifyAuditChain(records)
    }

    @JvmStatic
    fun validateEntryJson(entryJson: String): Boolean {
        val entry = json.decodeFromString<JournalEntry>(entryJson)
        DoubleEntryEngine.validateEntry(entry)
        return true
    }

    @JvmStatic
    fun computeAccountBalancesJson(accountsJson: String, entriesJson: String): String {
        val accounts = json.decodeFromString<List<LedgerAccount>>(accountsJson)
        val entries = json.decodeFromString<List<JournalEntry>>(entriesJson)
        val balances = DoubleEntryEngine.computeAccountBalances(accounts, entries)
        return json.encodeToString(balances.mapValues { it.value.paise })
    }

    @JvmStatic
    fun summarizeLedgerJson(
        accountsJson: String,
        entriesJson: String,
        periodStartMillis: Long,
        periodEndMillis: Long
    ): String {
        val accounts = json.decodeFromString<List<LedgerAccount>>(accountsJson)
        val entries = json.decodeFromString<List<JournalEntry>>(entriesJson)
        val summary = DoubleEntryEngine.summarize(accounts, entries, periodStartMillis, periodEndMillis)
        return json.encodeToString(summary)
    }

    // --- core/parser ---
    @JvmStatic
    fun merchantSimilarity(a: String, b: String): Double =
        DuplicateDetector.merchantSimilarity(a, b)

    @JvmStatic
    fun detectOcrSource(text: String): String =
        UpiReceiptOcrParser.detectSource(text).name

    @JvmStatic
    fun parseIndianDate(raw: String?): String =
        IndianDateParser.parseOrNull(raw)?.toString() ?: ""

    @JvmStatic
    fun extractFirstIndianDate(text: String): String =
        IndianDateParser.extractFirstDate(text)?.toString() ?: ""

    @JvmStatic
    fun parseCsvRowsJson(csv: String): String =
        json.encodeToString(CsvStatementParser.parseCsvRows(csv))

    @JvmStatic
    fun parseCsvStatementJson(csv: String, sourceName: String, learnedMappingsJson: String): String {
        val source = ImportSource.valueOf(sourceName)
        val learned = if (learnedMappingsJson.isBlank()) emptyMap() else json.decodeFromString<Map<String, String>>(learnedMappingsJson)
        return encodeDocResultDeterministic(CsvStatementParser.parse(csv, source, learned))
    }

    @JvmStatic
    fun parseUpiReceiptOcrJson(
        rawText: String,
        sourceHint: String,
        learnedMappingsJson: String,
        fallbackDateIso: String
    ): String {
        val hint = if (sourceHint.isBlank()) null else ImportSource.valueOf(sourceHint)
        val learned = if (learnedMappingsJson.isBlank()) emptyMap() else json.decodeFromString<Map<String, String>>(learnedMappingsJson)
        val fallback = LocalDate.parse(fallbackDateIso)
        return encodeDocResultDeterministic(UpiReceiptOcrParser.parseOcrText(rawText, hint, learned, fallback))
    }

    @JvmStatic
    fun reconcileAgainstLedgerJson(candidatesJson: String, existingEntriesJson: String): String {
        val candidates = json.decodeFromString<List<ParsedTransaction>>(candidatesJson)
        val existing = json.decodeFromString<List<JournalEntry>>(existingEntriesJson)
        val summary = DuplicateDetector.reconcileAgainstLedger(candidates, existing)
        return buildJsonObject {
            put("items", json.encodeToJsonElement(kotlinx.serialization.builtins.ListSerializer(ParsedTransaction.serializer()), summary.items))
            put("uniqueCount", summary.uniqueCount)
            put("duplicateCount", summary.duplicateCount)
            put("uncertainCount", summary.uncertainCount)
            put("reconciledPairCount", summary.reconciledPairCount)
        }.toString()
    }

    private fun encodeDocResultDeterministic(res: DocumentParseResult): String {
        val normalized = res.transactions.mapIndexed { idx, t -> t.copy(id = "tx_$idx") }
        return buildJsonObject {
            put("source", res.source.name)
            put("detectedBankOrApp", res.detectedBankOrApp)
            put("warnings", buildJsonArray { res.warnings.forEach { add(JsonPrimitive(it)) } })
            put("transactions", json.encodeToJsonElement(kotlinx.serialization.builtins.ListSerializer(ParsedTransaction.serializer()), normalized))
        }.toString()
    }

    // --- core/ai ---
    @JvmStatic
    fun normalizeMerchantKey(raw: String): String =
        TransactionCategorizer.normalizeMerchantKey(raw)

    @JvmStatic
    fun detectTransactionKind(text: String, isCredit: Boolean): String =
        TransactionCategorizer.detectTransactionKind(text, isCredit).name

    @JvmStatic
    fun categorizeJson(merchantOrDescription: String, isIncome: Boolean, learnedMappingsJson: String): String {
        val learned = if (learnedMappingsJson.isBlank()) emptyMap() else json.decodeFromString<Map<String, String>>(learnedMappingsJson)
        val pred = TransactionCategorizer.categorize(merchantOrDescription, isIncome, learned)
        return buildJsonObject {
            put("category", pred.category)
            put("confidence", pred.confidence.toDouble())
            put("matchedRule", pred.matchedRule)
            put("isIncome", pred.isIncome)
        }.toString()
    }

    @JvmStatic
    fun detectAnomaliesJson(expensesJson: String): String {
        val expenses = json.decodeFromString<List<JournalEntry>>(expensesJson)
        val alerts = SpendingIntelligenceEngine.detectAnomalies(expenses)
        return buildJsonArray {
            for (a in alerts) {
                add(buildJsonObject {
                    put("entryId", a.entryId)
                    put("title", a.title)
                    put("merchant", a.merchant)
                    put("category", a.category)
                    put("amountPaise", a.amount.paise)
                    put("categoryAveragePaise", a.categoryAverage.paise)
                    put("ratioToAverage", a.ratioToAverage)
                    put("reason", a.reason)
                    put("timestampMillis", a.timestampMillis)
                })
            }
        }.toString()
    }

    @JvmStatic
    fun detectRecurringJson(expensesJson: String, referenceDateIso: String): String {
        val expenses = json.decodeFromString<List<JournalEntry>>(expensesJson)
        val ref = LocalDate.parse(referenceDateIso)
        val items = SpendingIntelligenceEngine.detectRecurring(expenses, ref)
        return buildJsonArray {
            for (r in items) {
                add(buildJsonObject {
                    put("merchant", r.merchant)
                    put("category", r.category)
                    put("averageAmountPaise", r.averageAmount.paise)
                    put("frequency", r.frequency.name)
                    put("occurrenceCount", r.occurrenceCount)
                    put("lastDate", r.lastDate.toString())
                    put("nextExpectedDate", r.nextExpectedDate.toString())
                    put("annualizedCostPaise", r.annualizedCost.paise)
                })
            }
        }.toString()
    }

    // --- core/export ---
    @JvmStatic
    fun exportTransactionsCsv(entriesJson: String, memberNamesJson: String): String {
        val entries = json.decodeFromString<List<JournalEntry>>(entriesJson)
        val members = if (memberNamesJson.isBlank()) emptyMap() else json.decodeFromString<Map<String, String>>(memberNamesJson)
        return String(CsvExporter.exportTransactions(entries, members), Charsets.UTF_8)
    }

    @JvmStatic
    fun exportReportPdf(
        workspaceName: String,
        periodLabel: String,
        summaryJson: String,
        accountBalancesJson: String,
        entriesJson: String,
        memberNamesJson: String
    ): String {
        val data = decodeReportData(workspaceName, periodLabel, summaryJson, accountBalancesJson, entriesJson, memberNamesJson)
        return String(PdfReportExporter.exportReport(data), Charsets.ISO_8859_1)
    }

    @JvmStatic
    fun exportReportXlsxXmlJson(
        workspaceName: String,
        periodLabel: String,
        summaryJson: String,
        accountBalancesJson: String,
        entriesJson: String,
        memberNamesJson: String
    ): String {
        val data = decodeReportData(workspaceName, periodLabel, summaryJson, accountBalancesJson, entriesJson, memberNamesJson)
        val bytes = XlsxExporter.exportReport(data)
        val parts = linkedMapOf<String, String>()
        ZipInputStream(ByteArrayInputStream(bytes)).use { zis ->
            var entry = zis.nextEntry
            while (entry != null) {
                parts[entry.name] = String(zis.readBytes(), Charsets.UTF_8)
                zis.closeEntry()
                entry = zis.nextEntry
            }
        }
        return json.encodeToString(parts)
    }

    private fun decodeReportData(
        workspaceName: String,
        periodLabel: String,
        summaryJson: String,
        accountBalancesJson: String,
        entriesJson: String,
        memberNamesJson: String
    ): ExportReportData {
        val summary = json.decodeFromString<LedgerFinancialSummary>(summaryJson)
        val balances = json.decodeFromString<List<AccountBalance>>(accountBalancesJson)
        val entries = json.decodeFromString<List<JournalEntry>>(entriesJson)
        val members = if (memberNamesJson.isBlank()) emptyMap() else json.decodeFromString<Map<String, String>>(memberNamesJson)
        return ExportReportData(workspaceName, periodLabel, summary, balances, entries, members)
    }
}
