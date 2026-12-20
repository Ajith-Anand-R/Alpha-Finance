package com.alphafinance.core.ledger

import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.TransactionKind
import kotlinx.serialization.Serializable

@Serializable
data class LedgerAccount(
    val id: String,
    val workspaceId: String,
    val name: String,
    val type: AccountType,
    val institution: String = "",
    val lastFourDigits: String = "",
    val creditLimit: Money = Money.ZERO,
    val isDefaultCash: Boolean = false,
    val isActive: Boolean = true
) {
    val group: AccountGroup get() = type.group
}

@Serializable
data class JournalLine(
    val id: String,
    val entryId: String,
    val accountId: String,
    val debit: Money = Money.ZERO,
    val credit: Money = Money.ZERO,
    val category: String = "",
    val memo: String = "",
    val memberId: String? = null
) {
    init {
        require(!debit.isNegative && !credit.isNegative) { "Debit/credit must be non-negative" }
        require(!(debit.isPositive && credit.isPositive)) { "Line cannot carry both debit and credit" }
        require(debit.isPositive || credit.isPositive) { "Line must carry a positive debit or credit" }
    }
}

@Serializable
data class JournalEntry(
    val id: String,
    val workspaceId: String,
    val timestampMillis: Long,
    val kind: TransactionKind,
    val title: String,
    val merchant: String = "",
    val paymentMethod: PaymentMethod = PaymentMethod.UPI,
    val referenceId: String = "",
    val notes: String = "",
    val tags: List<String> = emptyList(),
    val memberId: String? = null,
    val importSource: ImportSource = ImportSource.MANUAL,
    val reconciliationStatus: ReconciliationStatus = ReconciliationStatus.PENDING,
    val confidenceScore: Float = 1.0f,
    val linkedEntryId: String? = null,
    val receiptPath: String? = null,
    val isRecurring: Boolean = false,
    val isDeleted: Boolean = false,
    val lines: List<JournalLine>
) {
    val totalDebits: Money get() = Money(lines.sumOf { it.debit.paise })
    val totalCredits: Money get() = Money(lines.sumOf { it.credit.paise })
    val amount: Money get() = totalDebits

    val primaryCategory: String
        get() = lines.firstOrNull { it.category.isNotBlank() }?.category ?: kind.displayName

    val isBalanced: Boolean get() = lines.size >= 2 && totalDebits == totalCredits && totalDebits.isPositive
}

@Serializable
data class AuditRecord(
    val id: String,
    val entryId: String,
    val workspaceId: String,
    val action: String,
    val actorMemberId: String,
    val summary: String,
    val timestampMillis: Long,
    val previousHash: String,
    val recordHash: String
)

@Serializable
data class AccountBalance(
    val account: LedgerAccount,
    val balance: Money
)

@Serializable
data class LedgerFinancialSummary(
    val totalAssets: Money,
    val totalLiabilities: Money,
    val netWorth: Money,
    val cashInHand: Money,
    val bankAndUpiBalance: Money,
    val creditCardOutstanding: Money,
    val loansOutstanding: Money,
    val investmentAssets: Money,
    val moneyLentReceivable: Money,
    val moneyBorrowedPayable: Money,
    val periodIncome: Money,
    val periodExpense: Money,
    val netSavings: Money,
    val savingsRatePercent: Double,
    val expenseByCategory: Map<String, Money>,
    val expenseByMember: Map<String, Money>,
    val expenseByMerchant: Map<String, Money>,
    val incomeByCategory: Map<String, Money>
)
