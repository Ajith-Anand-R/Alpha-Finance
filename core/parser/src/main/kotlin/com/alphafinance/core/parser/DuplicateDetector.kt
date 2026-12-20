package com.alphafinance.core.parser

import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.ledger.JournalEntry
import kotlin.math.abs

data class ReconciliationSummary(
    val items: List<ParsedTransaction>,
    val uniqueCount: Int,
    val duplicateCount: Int,
    val uncertainCount: Int,
    val reconciledPairCount: Int
)

/**
 * Deduplicates and cross-reconciles parsed transactions across bank statements (PDF/CSV/XLSX),
 * UPI screenshots (GPay/PhonePe/Paytm), receipts, and existing double-entry ledger entries.
 */
object DuplicateDetector {

    private const val DAY_MS = 86_400_000L

    fun reconcileAgainstLedger(
        candidates: List<ParsedTransaction>,
        existingEntries: List<JournalEntry>
    ): ReconciliationSummary {
        val activeExisting = existingEntries.filter { !it.isDeleted }
        val seenInBatch = mutableListOf<ParsedTransaction>()
        var dupCount = 0
        var uncertainCount = 0
        var reconciledCount = 0

        val processed = candidates.map { item ->
            // 1. Check exact UTR/reference ID match against existing ledger
            val exactRefMatch = if (item.referenceId.length >= 6) {
                activeExisting.firstOrNull { e ->
                    e.referenceId.isNotBlank() && e.referenceId.equals(item.referenceId, ignoreCase = true)
                }
            } else null

            if (exactRefMatch != null) {
                dupCount++
                reconciledCount++
                return@map item.copy(
                    status = ReconciliationStatus.DUPLICATE_FLAGGED,
                    duplicateOfEntryId = exactRefMatch.id,
                    duplicateReason = "Exact UTR/Ref match (${item.referenceId}) with '${exactRefMatch.title}'",
                    selected = false
                )
            }

            // 2. Fuzzy match against existing ledger: exact amount + ±2 days + merchant token overlap
            val fuzzyLedgerMatch = activeExisting.firstOrNull { e ->
                e.amount == item.amount &&
                    abs(e.timestampMillis - item.dateEpochMillis) <= 2 * DAY_MS &&
                    (merchantSimilarity(e.merchant.ifBlank { e.title }, item.merchant) >= 0.45 ||
                        e.paymentMethod == item.paymentMethod)
            }

            if (fuzzyLedgerMatch != null) {
                dupCount++
                reconciledCount++
                val isCrossSource = fuzzyLedgerMatch.importSource != item.source
                return@map item.copy(
                    status = ReconciliationStatus.DUPLICATE_FLAGGED,
                    duplicateOfEntryId = fuzzyLedgerMatch.id,
                    duplicateReason = if (isCrossSource) {
                        "Cross-source match with ${fuzzyLedgerMatch.importSource.displayName} entry '${fuzzyLedgerMatch.title}'"
                    } else {
                        "Same amount & date (±2d) as '${fuzzyLedgerMatch.title}'"
                    },
                    selected = false
                )
            }

            // 3. Duplicate within the same import batch
            val batchDup = seenInBatch.firstOrNull { prev ->
                (item.referenceId.length >= 6 && prev.referenceId.equals(item.referenceId, ignoreCase = true)) ||
                    (prev.amount == item.amount &&
                        prev.isCredit == item.isCredit &&
                        abs(prev.dateEpochMillis - item.dateEpochMillis) <= DAY_MS &&
                        merchantSimilarity(prev.merchant, item.merchant) >= 0.6)
            }

            if (batchDup != null) {
                dupCount++
                return@map item.copy(
                    status = ReconciliationStatus.DUPLICATE_FLAGGED,
                    duplicateOfEntryId = batchDup.id,
                    duplicateReason = "Duplicate within this import batch",
                    selected = false
                )
            }

            seenInBatch.add(item)
            if (item.uncertainFields.isNotEmpty() || item.confidenceScore < 0.7f) {
                uncertainCount++
                item.copy(status = ReconciliationStatus.UNCERTAIN)
            } else {
                item
            }
        }

        return ReconciliationSummary(
            items = processed,
            uniqueCount = processed.size - dupCount,
            duplicateCount = dupCount,
            uncertainCount = uncertainCount,
            reconciledPairCount = reconciledCount
        )
    }

    fun merchantSimilarity(a: String, b: String): Double {
        val tokA = tokenize(a)
        val tokB = tokenize(b)
        if (tokA.isEmpty() || tokB.isEmpty()) return 0.0
        val intersection = tokA.intersect(tokB).size.toDouble()
        val union = tokA.union(tokB).size.toDouble()
        return if (union > 0) intersection / union else 0.0
    }

    private fun tokenize(raw: String): Set<String> =
        raw.lowercase()
            .replace(Regex("[^a-z0-9 ]"), " ")
            .split(Regex("\\s+"))
            .filter { it.length >= 2 && it !in setOf("upi", "paid", "to", "from", "the", "pvt", "ltd", "india") }
            .toSet()
}
