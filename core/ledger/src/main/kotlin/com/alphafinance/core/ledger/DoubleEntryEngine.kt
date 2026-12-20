package com.alphafinance.core.ledger

import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.SensitiveDataGuard
import com.alphafinance.core.common.TransactionKind
import java.security.MessageDigest
import java.util.UUID

data class SplitAllocation(
    val expenseAccountId: String,
    val category: String,
    val amount: Money,
    val memo: String = "",
    val memberId: String? = null
)

/**
 * Core double-entry accounting engine enforcing:
 *   sum(debits) == sum(credits) in exact integer paise for every journal entry.
 *
 * Guarantees financial accuracy for ATM cash withdrawals, internal bank transfers,
 * credit card bill payments, refunds, reversals, split transactions, merges,
 * loans lent/borrowed, and opening balances.
 */
object DoubleEntryEngine {

    const val GENESIS_HASH = "0000000000000000000000000000000000000000000000000000000000000000"

    fun validateEntry(entry: JournalEntry) {
        require(entry.lines.size >= 2) {
            "Journal entry '${entry.title}' must have at least 2 posting lines."
        }
        val debits = entry.lines.fold(0L) { acc, line -> Math.addExact(acc, line.debit.paise) }
        val credits = entry.lines.fold(0L) { acc, line -> Math.addExact(acc, line.credit.paise) }
        require(debits > 0L) { "Journal entry amount must be strictly positive." }
        require(debits == credits) {
            "Unbalanced journal entry '${entry.title}': debits=$debits paise != credits=$credits paise."
        }
    }

    fun recordExpense(
        workspaceId: String,
        amount: Money,
        paidFromAccountId: String,
        expenseAccountId: String,
        category: String,
        title: String,
        merchant: String = title,
        paymentMethod: PaymentMethod = PaymentMethod.UPI,
        timestampMillis: Long = System.currentTimeMillis(),
        referenceId: String = "",
        notes: String = "",
        tags: List<String> = emptyList(),
        memberId: String? = null,
        importSource: ImportSource = ImportSource.MANUAL,
        reconciliationStatus: ReconciliationStatus = ReconciliationStatus.PENDING,
        confidenceScore: Float = 1.0f,
        receiptPath: String? = null,
        isRecurring: Boolean = false,
        entryId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        require(amount.isPositive) { "Expense amount must be positive." }
        val safeNotes = SensitiveDataGuard.inspectAndRedact(notes).redactedText
        val entry = JournalEntry(
            id = entryId,
            workspaceId = workspaceId,
            timestampMillis = timestampMillis,
            kind = TransactionKind.EXPENSE,
            title = title.trim().ifBlank { category },
            merchant = merchant.trim(),
            paymentMethod = paymentMethod,
            referenceId = referenceId.trim(),
            notes = safeNotes,
            tags = tags.map { it.trim() }.filter { it.isNotEmpty() }.distinct(),
            memberId = memberId,
            importSource = importSource,
            reconciliationStatus = reconciliationStatus,
            confidenceScore = confidenceScore.coerceIn(0f, 1f),
            receiptPath = receiptPath,
            isRecurring = isRecurring,
            lines = listOf(
                JournalLine(
                    id = "${entryId}_dr",
                    entryId = entryId,
                    accountId = expenseAccountId,
                    debit = amount,
                    category = category,
                    memo = title,
                    memberId = memberId
                ),
                JournalLine(
                    id = "${entryId}_cr",
                    entryId = entryId,
                    accountId = paidFromAccountId,
                    credit = amount,
                    category = category,
                    memo = title,
                    memberId = memberId
                )
            )
        )
        validateEntry(entry)
        return entry
    }

    fun recordSplitExpense(
        workspaceId: String,
        paidFromAccountId: String,
        splits: List<SplitAllocation>,
        title: String,
        merchant: String = title,
        paymentMethod: PaymentMethod = PaymentMethod.UPI,
        timestampMillis: Long = System.currentTimeMillis(),
        referenceId: String = "",
        notes: String = "",
        tags: List<String> = emptyList(),
        memberId: String? = null,
        entryId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        require(splits.isNotEmpty()) { "Split expense requires at least one allocation." }
        require(splits.all { it.amount.isPositive }) { "All split amounts must be positive." }
        val total = Money(splits.fold(0L) { acc, s -> Math.addExact(acc, s.amount.paise) })
        val safeNotes = SensitiveDataGuard.inspectAndRedact(notes).redactedText
        val debitLines = splits.mapIndexed { idx, s ->
            JournalLine(
                id = "${entryId}_dr_$idx",
                entryId = entryId,
                accountId = s.expenseAccountId,
                debit = s.amount,
                category = s.category,
                memo = s.memo.ifBlank { title },
                memberId = s.memberId ?: memberId
            )
        }
        val creditLine = JournalLine(
            id = "${entryId}_cr",
            entryId = entryId,
            accountId = paidFromAccountId,
            credit = total,
            category = splits.first().category,
            memo = title,
            memberId = memberId
        )
        val entry = JournalEntry(
            id = entryId,
            workspaceId = workspaceId,
            timestampMillis = timestampMillis,
            kind = TransactionKind.EXPENSE,
            title = title.trim(),
            merchant = merchant.trim(),
            paymentMethod = paymentMethod,
            referenceId = referenceId.trim(),
            notes = safeNotes,
            tags = tags.distinct(),
            memberId = memberId,
            lines = debitLines + creditLine
        )
        validateEntry(entry)
        return entry
    }

    fun recordIncome(
        workspaceId: String,
        amount: Money,
        receivedIntoAccountId: String,
        incomeAccountId: String,
        category: String,
        title: String,
        merchant: String = title,
        paymentMethod: PaymentMethod = PaymentMethod.NEFT,
        timestampMillis: Long = System.currentTimeMillis(),
        referenceId: String = "",
        notes: String = "",
        tags: List<String> = emptyList(),
        memberId: String? = null,
        importSource: ImportSource = ImportSource.MANUAL,
        reconciliationStatus: ReconciliationStatus = ReconciliationStatus.PENDING,
        confidenceScore: Float = 1.0f,
        isRecurring: Boolean = false,
        entryId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        require(amount.isPositive) { "Income amount must be positive." }
        val safeNotes = SensitiveDataGuard.inspectAndRedact(notes).redactedText
        val entry = JournalEntry(
            id = entryId,
            workspaceId = workspaceId,
            timestampMillis = timestampMillis,
            kind = TransactionKind.INCOME,
            title = title.trim().ifBlank { category },
            merchant = merchant.trim(),
            paymentMethod = paymentMethod,
            referenceId = referenceId.trim(),
            notes = safeNotes,
            tags = tags.distinct(),
            memberId = memberId,
            importSource = importSource,
            reconciliationStatus = reconciliationStatus,
            confidenceScore = confidenceScore.coerceIn(0f, 1f),
            isRecurring = isRecurring,
            lines = listOf(
                JournalLine(
                    id = "${entryId}_dr",
                    entryId = entryId,
                    accountId = receivedIntoAccountId,
                    debit = amount,
                    category = category,
                    memo = title,
                    memberId = memberId
                ),
                JournalLine(
                    id = "${entryId}_cr",
                    entryId = entryId,
                    accountId = incomeAccountId,
                    credit = amount,
                    category = category,
                    memo = title,
                    memberId = memberId
                )
            )
        )
        validateEntry(entry)
        return entry
    }

    /**
     * Records an ATM Cash Withdrawal or Bank-to-Bank transfer or Credit Card bill payment.
     * NEVER counted as expense or income, eliminating double-counting!
     */
    fun recordTransfer(
        workspaceId: String,
        amount: Money,
        fromAccountId: String,
        toAccountId: String,
        kind: TransactionKind = TransactionKind.TRANSFER,
        title: String,
        paymentMethod: PaymentMethod = PaymentMethod.UPI,
        timestampMillis: Long = System.currentTimeMillis(),
        referenceId: String = "",
        notes: String = "",
        memberId: String? = null,
        importSource: ImportSource = ImportSource.MANUAL,
        reconciliationStatus: ReconciliationStatus = ReconciliationStatus.RECONCILED,
        entryId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        require(amount.isPositive) { "Transfer amount must be positive." }
        require(fromAccountId != toAccountId) { "Source and destination accounts must differ." }
        val safeNotes = SensitiveDataGuard.inspectAndRedact(notes).redactedText
        val categoryLabel = when (kind) {
            TransactionKind.CASH_WITHDRAWAL -> "ATM Withdrawal"
            TransactionKind.CASH_DEPOSIT -> "Cash Deposit"
            TransactionKind.CREDIT_CARD_PAYMENT -> "Card Bill Payment"
            TransactionKind.LOAN_GIVEN -> "Money Lent"
            TransactionKind.LOAN_RECEIVED -> "Loan Repayment Received"
            TransactionKind.BORROWED -> "Money Borrowed"
            TransactionKind.DEBT_REPAYMENT -> "Debt Repayment"
            TransactionKind.INVESTMENT_BUY -> "Investment Purchase"
            TransactionKind.INVESTMENT_SELL -> "Investment Redemption"
            else -> "Internal Transfer"
        }
        val entry = JournalEntry(
            id = entryId,
            workspaceId = workspaceId,
            timestampMillis = timestampMillis,
            kind = kind,
            title = title.trim().ifBlank { categoryLabel },
            merchant = categoryLabel,
            paymentMethod = paymentMethod,
            referenceId = referenceId.trim(),
            notes = safeNotes,
            memberId = memberId,
            importSource = importSource,
            reconciliationStatus = reconciliationStatus,
            lines = listOf(
                JournalLine(
                    id = "${entryId}_dr",
                    entryId = entryId,
                    accountId = toAccountId,
                    debit = amount,
                    category = categoryLabel,
                    memo = title,
                    memberId = memberId
                ),
                JournalLine(
                    id = "${entryId}_cr",
                    entryId = entryId,
                    accountId = fromAccountId,
                    credit = amount,
                    category = categoryLabel,
                    memo = title,
                    memberId = memberId
                )
            )
        )
        validateEntry(entry)
        return entry
    }

    /**
     * Records a refund reducing the original expense category and restoring the asset/card account.
     */
    fun recordRefund(
        workspaceId: String,
        amount: Money,
        refundedToAccountId: String,
        expenseAccountId: String,
        category: String,
        title: String,
        merchant: String = title,
        paymentMethod: PaymentMethod = PaymentMethod.UPI,
        timestampMillis: Long = System.currentTimeMillis(),
        referenceId: String = "",
        linkedEntryId: String? = null,
        notes: String = "",
        memberId: String? = null,
        entryId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        require(amount.isPositive) { "Refund amount must be positive." }
        val safeNotes = SensitiveDataGuard.inspectAndRedact(notes).redactedText
        val entry = JournalEntry(
            id = entryId,
            workspaceId = workspaceId,
            timestampMillis = timestampMillis,
            kind = TransactionKind.REFUND,
            title = title.trim().ifBlank { "Refund" },
            merchant = merchant.trim(),
            paymentMethod = paymentMethod,
            referenceId = referenceId.trim(),
            notes = safeNotes,
            linkedEntryId = linkedEntryId,
            memberId = memberId,
            lines = listOf(
                JournalLine(
                    id = "${entryId}_dr",
                    entryId = entryId,
                    accountId = refundedToAccountId,
                    debit = amount,
                    category = category,
                    memo = title,
                    memberId = memberId
                ),
                JournalLine(
                    id = "${entryId}_cr",
                    entryId = entryId,
                    accountId = expenseAccountId,
                    credit = amount,
                    category = category,
                    memo = title,
                    memberId = memberId
                )
            )
        )
        validateEntry(entry)
        return entry
    }

    /**
     * Records an opening balance for any Asset (Dr Asset, Cr Equity) or Liability (Dr Equity, Cr Liability).
     */
    fun recordOpeningBalance(
        workspaceId: String,
        accountId: String,
        accountGroup: AccountGroup,
        equityAccountId: String,
        amount: Money,
        title: String = "Opening Balance",
        timestampMillis: Long = System.currentTimeMillis(),
        entryId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        require(amount.isPositive) { "Opening balance must be positive." }
        val (debitId, creditId) = when (accountGroup) {
            AccountGroup.ASSET -> accountId to equityAccountId
            AccountGroup.LIABILITY -> equityAccountId to accountId
            else -> throw IllegalArgumentException("Opening balance applies only to Asset or Liability accounts.")
        }
        val entry = JournalEntry(
            id = entryId,
            workspaceId = workspaceId,
            timestampMillis = timestampMillis,
            kind = TransactionKind.OPENING_BALANCE,
            title = title,
            merchant = "Opening Balance",
            paymentMethod = PaymentMethod.OTHER,
            reconciliationStatus = ReconciliationStatus.RECONCILED,
            lines = listOf(
                JournalLine("${entryId}_dr", entryId, debitId, debit = amount, category = "Opening Balance", memo = title),
                JournalLine("${entryId}_cr", entryId, creditId, credit = amount, category = "Opening Balance", memo = title)
            )
        )
        validateEntry(entry)
        return entry
    }

    /**
     * Creates an exact reversing journal entry swapping debits and credits, preserving complete audit history.
     */
    fun createReversal(
        original: JournalEntry,
        reason: String = "Transaction reversed",
        timestampMillis: Long = System.currentTimeMillis(),
        reversalId: String = UUID.randomUUID().toString()
    ): JournalEntry {
        val reversedLines = original.lines.mapIndexed { idx, line ->
            JournalLine(
                id = "${reversalId}_rev_$idx",
                entryId = reversalId,
                accountId = line.accountId,
                debit = line.credit,
                credit = line.debit,
                category = line.category,
                memo = "Reversal: ${line.memo}",
                memberId = line.memberId
            )
        }
        val entry = JournalEntry(
            id = reversalId,
            workspaceId = original.workspaceId,
            timestampMillis = timestampMillis,
            kind = TransactionKind.REVERSAL,
            title = "Reversal: ${original.title}",
            merchant = original.merchant,
            paymentMethod = original.paymentMethod,
            referenceId = original.referenceId,
            notes = SensitiveDataGuard.inspectAndRedact(reason).redactedText,
            memberId = original.memberId,
            reconciliationStatus = ReconciliationStatus.RECONCILED,
            linkedEntryId = original.id,
            lines = reversedLines
        )
        validateEntry(entry)
        return entry
    }

    /**
     * Computes exact signed account balance using natural accounting sign:
     * - ASSET / EXPENSE: debits - credits
     * - LIABILITY / INCOME / EQUITY: credits - debits
     */
    fun computeAccountBalances(
        accounts: List<LedgerAccount>,
        entries: List<JournalEntry>
    ): Map<String, Money> {
        val accountMap = accounts.associateBy { it.id }
        val rawNet = mutableMapOf<String, Long>()
        for (entry in entries) {
            if (entry.isDeleted) continue
            for (line in entry.lines) {
                val acc = accountMap[line.accountId] ?: continue
                val delta = when (acc.group) {
                    AccountGroup.ASSET, AccountGroup.EXPENSE -> line.debit.paise - line.credit.paise
                    AccountGroup.LIABILITY, AccountGroup.INCOME, AccountGroup.EQUITY -> line.credit.paise - line.debit.paise
                }
                rawNet[acc.id] = Math.addExact(rawNet.getOrDefault(acc.id, 0L), delta)
            }
        }
        return accounts.associate { it.id to Money(rawNet.getOrDefault(it.id, 0L)) }
    }

    /**
     * Computes a complete Balance Sheet & period Income/Expense summary.
     * Transfers, ATM withdrawals, credit card payments, opening balances and loan principals
     * are strictly excluded from Income/Expense totals.
     */
    fun summarize(
        accounts: List<LedgerAccount>,
        entries: List<JournalEntry>,
        periodStartMillis: Long,
        periodEndMillis: Long
    ): LedgerFinancialSummary {
        val accountMap = accounts.associateBy { it.id }
        val balances = computeAccountBalances(accounts, entries)

        var totalAssets = 0L
        var totalLiabilities = 0L
        var cashInHand = 0L
        var bankAndUpi = 0L
        var creditCard = 0L
        var loans = 0L
        var investments = 0L
        var receivable = 0L
        var payable = 0L

        for (acc in accounts) {
            val bal = balances[acc.id]?.paise ?: 0L
            when (acc.group) {
                AccountGroup.ASSET -> {
                    totalAssets = Math.addExact(totalAssets, bal)
                    when (acc.type) {
                        AccountType.CASH_IN_HAND -> cashInHand = Math.addExact(cashInHand, bal)
                        AccountType.BANK_SAVINGS, AccountType.BANK_CURRENT, AccountType.UPI_WALLET ->
                            bankAndUpi = Math.addExact(bankAndUpi, bal)
                        AccountType.INVESTMENT, AccountType.FIXED_DEPOSIT, AccountType.EPF_PPF,
                        AccountType.GOLD_SILVER, AccountType.OTHER_ASSET ->
                            investments = Math.addExact(investments, bal)
                        AccountType.RECEIVABLE -> receivable = Math.addExact(receivable, bal)
                        else -> Unit
                    }
                }
                AccountGroup.LIABILITY -> {
                    totalLiabilities = Math.addExact(totalLiabilities, bal)
                    when (acc.type) {
                        AccountType.CREDIT_CARD -> creditCard = Math.addExact(creditCard, bal)
                        AccountType.LOAN -> loans = Math.addExact(loans, bal)
                        AccountType.PAYABLE -> payable = Math.addExact(payable, bal)
                        else -> Unit
                    }
                }
                else -> Unit
            }
        }

        var periodIncome = 0L
        var periodExpense = 0L
        val expByCat = mutableMapOf<String, Long>()
        val expByMember = mutableMapOf<String, Long>()
        val expByMerchant = mutableMapOf<String, Long>()
        val incByCat = mutableMapOf<String, Long>()

        for (entry in entries) {
            if (entry.isDeleted) continue
            if (entry.timestampMillis !in periodStartMillis..periodEndMillis) continue
            for (line in entry.lines) {
                val acc = accountMap[line.accountId] ?: continue
                when (acc.group) {
                    AccountGroup.EXPENSE -> {
                        // Net expense handles refunds and reversals automatically!
                        val delta = line.debit.paise - line.credit.paise
                        periodExpense = Math.addExact(periodExpense, delta)
                        val cat = line.category.ifBlank { acc.name }
                        expByCat[cat] = Math.addExact(expByCat.getOrDefault(cat, 0L), delta)
                        val memKey = line.memberId ?: entry.memberId ?: "Self"
                        expByMember[memKey] = Math.addExact(expByMember.getOrDefault(memKey, 0L), delta)
                        val merchKey = entry.merchant.ifBlank { entry.title }
                        expByMerchant[merchKey] = Math.addExact(expByMerchant.getOrDefault(merchKey, 0L), delta)
                    }
                    AccountGroup.INCOME -> {
                        val delta = line.credit.paise - line.debit.paise
                        periodIncome = Math.addExact(periodIncome, delta)
                        val cat = line.category.ifBlank { acc.name }
                        incByCat[cat] = Math.addExact(incByCat.getOrDefault(cat, 0L), delta)
                    }
                    else -> Unit
                }
            }
        }

        val netSavings = periodIncome - periodExpense
        val savingsRate = if (periodIncome > 0L) (netSavings.toDouble() / periodIncome.toDouble()) * 100.0 else 0.0

        return LedgerFinancialSummary(
            totalAssets = Money(totalAssets),
            totalLiabilities = Money(totalLiabilities),
            netWorth = Money(totalAssets - totalLiabilities),
            cashInHand = Money(cashInHand),
            bankAndUpiBalance = Money(bankAndUpi),
            creditCardOutstanding = Money(creditCard),
            loansOutstanding = Money(loans),
            investmentAssets = Money(investments),
            moneyLentReceivable = Money(receivable),
            moneyBorrowedPayable = Money(payable),
            periodIncome = Money(periodIncome),
            periodExpense = Money(periodExpense),
            netSavings = Money(netSavings),
            savingsRatePercent = savingsRate,
            expenseByCategory = expByCat.filterValues { it > 0L }.entries
                .sortedByDescending { it.value }
                .associate { it.key to Money(it.value) },
            expenseByMember = expByMember.filterValues { it > 0L }.entries
                .sortedByDescending { it.value }
                .associate { it.key to Money(it.value) },
            expenseByMerchant = expByMerchant.filterValues { it > 0L }.entries
                .sortedByDescending { it.value }
                .associate { it.key to Money(it.value) },
            incomeByCategory = incByCat.filterValues { it > 0L }.entries
                .sortedByDescending { it.value }
                .associate { it.key to Money(it.value) }
        )
    }

    /**
     * Generates a tamper-evident SHA-256 audit hash chaining to the previous audit record.
     */
    fun computeAuditHash(
        previousHash: String,
        entryId: String,
        action: String,
        actorMemberId: String,
        summary: String,
        timestampMillis: Long
    ): String {
        val payload = "$previousHash|$entryId|$action|$actorMemberId|$summary|$timestampMillis"
        val digest = MessageDigest.getInstance("SHA-256").digest(payload.toByteArray(Charsets.UTF_8))
        return digest.joinToString("") { "%02x".format(it) }
    }

    fun verifyAuditChain(records: List<AuditRecord>): Boolean {
        var expectedPrev = GENESIS_HASH
        for (record in records.sortedBy { it.timestampMillis }) {
            if (record.previousHash != expectedPrev) return false
            val recomputed = computeAuditHash(
                previousHash = record.previousHash,
                entryId = record.entryId,
                action = record.action,
                actorMemberId = record.actorMemberId,
                summary = record.summary,
                timestampMillis = record.timestampMillis
            )
            if (recomputed != record.recordHash) return false
            expectedPrev = record.recordHash
        }
        return true
    }

    /**
     * Deterministic content hash used for deduplication and tamper checking.
     */
    fun computeEntryFingerprint(
        timestampMillis: Long,
        amount: Money,
        merchant: String,
        referenceId: String
    ): String {
        val dayBucket = timestampMillis / 86_400_000L
        val normMerch = merchant.lowercase().replace(Regex("[^a-z0-9]"), "")
        val normRef = referenceId.lowercase().replace(Regex("[^a-z0-9]"), "")
        val raw = if (normRef.isNotBlank()) "ref:$normRef:${amount.paise}" else "fp:$dayBucket:${amount.paise}:$normMerch"
        val digest = MessageDigest.getInstance("SHA-256").digest(raw.toByteArray(Charsets.UTF_8))
        return digest.joinToString("") { "%02x".format(it) }.take(24)
    }
}
