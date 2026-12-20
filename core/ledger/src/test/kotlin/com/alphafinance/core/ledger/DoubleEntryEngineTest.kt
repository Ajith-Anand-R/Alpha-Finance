package com.alphafinance.core.ledger

import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.TransactionKind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class DoubleEntryEngineTest {

    private val ws = "ws_test"
    private val bank = LedgerAccount("bank", ws, "HDFC Bank", AccountType.BANK_SAVINGS)
    private val cash = LedgerAccount("cash", ws, "Cash in Hand", AccountType.CASH_IN_HAND, isDefaultCash = true)
    private val cc = LedgerAccount("cc", ws, "HDFC Card", AccountType.CREDIT_CARD, creditLimit = Money.fromRupees(1_00_000))
    private val equity = LedgerAccount("eq", ws, "Opening Equity", AccountType.OPENING_EQUITY)
    private val salary = LedgerAccount("inc_sal", ws, "Salary", AccountType.INCOME_CATEGORY)
    private val groceries = LedgerAccount("exp_groc", ws, "Groceries", AccountType.EXPENSE_CATEGORY)
    private val food = LedgerAccount("exp_food", ws, "Food & Dining", AccountType.EXPENSE_CATEGORY)
    private val accounts = listOf(bank, cash, cc, equity, salary, groceries, food)

    @Test
    fun atmWithdrawalAndCardBillPaymentDoNotDoubleCountExpenses() {
        val day = IndianFinancialYear.localDateToStartMillis(LocalDate.of(2026, 12, 10))
        val entries = listOf(
            // Opening bank 50,000, cash 2,000
            DoubleEntryEngine.recordOpeningBalance(ws, bank.id, AccountGroup.ASSET, equity.id, Money.fromRupees(50_000), timestampMillis = day),
            DoubleEntryEngine.recordOpeningBalance(ws, cash.id, AccountGroup.ASSET, equity.id, Money.fromRupees(2_000), timestampMillis = day),
            // Salary 1,00,000
            DoubleEntryEngine.recordIncome(ws, Money.fromRupees(1_00_000), bank.id, salary.id, "Salary", "Employer", timestampMillis = day),
            // ATM Withdrawal 5,000 -> moves Bank to Cash, NOT an expense!
            DoubleEntryEngine.recordTransfer(ws, Money.fromRupees(5_000), bank.id, cash.id, TransactionKind.CASH_WITHDRAWAL, "ATM", PaymentMethod.CASH, day),
            // Cash grocery spend 1,200
            DoubleEntryEngine.recordExpense(ws, Money.fromRupees(1_200), cash.id, groceries.id, "Groceries", "Sabzi", paymentMethod = PaymentMethod.CASH, timestampMillis = day),
            // Credit card dinner 3,000
            DoubleEntryEngine.recordExpense(ws, Money.fromRupees(3_000), cc.id, food.id, "Food & Dining", "Restaurant", paymentMethod = PaymentMethod.CARD_CREDIT, timestampMillis = day),
            // Pay credit card bill 2,000 -> reduces CC liability & bank, NOT a second expense!
            DoubleEntryEngine.recordTransfer(ws, Money.fromRupees(2_000), bank.id, cc.id, TransactionKind.CREDIT_CARD_PAYMENT, "CC Bill", PaymentMethod.UPI, day)
        )

        val summary = DoubleEntryEngine.summarize(accounts, entries, day - 1000, day + 86_400_000L)

        // Cash: 2,000 opening + 5,000 ATM - 1,200 spent = 5,800
        assertEquals(Money.fromRupees(5_800), summary.cashInHand)
        // Bank: 50,000 + 1,00,000 - 5,000 - 2,000 = 1,43,000
        assertEquals(Money.fromRupees(1_43_000), summary.bankAndUpiBalance)
        // CC Outstanding: 3,000 - 2,000 = 1,000
        assertEquals(Money.fromRupees(1_000), summary.creditCardOutstanding)
        // Income: exactly 1,00,000
        assertEquals(Money.fromRupees(1_00_000), summary.periodIncome)
        // Expense: ONLY 1,200 + 3,000 = 4,200 (NO ATM or CC bill double-counting!)
        assertEquals(Money.fromRupees(4_200), summary.periodExpense)
        // Net Worth: (1,43,000 + 5,800) - 1,000 = 1,47,800
        assertEquals(Money.fromRupees(1_47_800), summary.netWorth)
    }

    @Test
    fun refundSplitAndReversalMaintainExactBalance() {
        val day = IndianFinancialYear.localDateToStartMillis(LocalDate.of(2026, 12, 12))
        val split = DoubleEntryEngine.recordSplitExpense(
            workspaceId = ws,
            paidFromAccountId = bank.id,
            splits = listOf(
                SplitAllocation(groceries.id, "Groceries", Money.fromRupees(1_500)),
                SplitAllocation(food.id, "Food & Dining", Money.fromRupees(500))
            ),
            title = "DMart",
            timestampMillis = day
        )
        assertTrue(split.isBalanced)
        assertEquals(Money.fromRupees(2_000), split.amount)

        val refund = DoubleEntryEngine.recordRefund(
            workspaceId = ws,
            amount = Money.fromRupees(300),
            refundedToAccountId = bank.id,
            expenseAccountId = groceries.id,
            category = "Groceries",
            title = "Item return",
            linkedEntryId = split.id,
            timestampMillis = day
        )
        val summary = DoubleEntryEngine.summarize(accounts, listOf(split, refund), day - 1000, day + 1000)
        assertEquals(Money.fromRupees(1_700), summary.periodExpense)

        val reversal = DoubleEntryEngine.createReversal(split, "Cancelled order", day + 500)
        val zeroed = DoubleEntryEngine.summarize(accounts, listOf(split, reversal), day - 1000, day + 1000)
        assertEquals(Money.ZERO, zeroed.periodExpense)
    }

    @Test
    fun auditHashChainDetectsTampering() {
        val h1 = DoubleEntryEngine.computeAuditHash(DoubleEntryEngine.GENESIS_HASH, "e1", "CREATED", "m1", "init", 100L)
        val r1 = AuditRecord("a1", "e1", ws, "CREATED", "m1", "init", 100L, DoubleEntryEngine.GENESIS_HASH, h1)
        val h2 = DoubleEntryEngine.computeAuditHash(h1, "e1", "EDITED", "m1", "edit", 200L)
        val r2 = AuditRecord("a2", "e1", ws, "EDITED", "m1", "edit", 200L, h1, h2)

        assertTrue(DoubleEntryEngine.verifyAuditChain(listOf(r1, r2)))
        assertFalse(DoubleEntryEngine.verifyAuditChain(listOf(r1.copy(summary = "tampered"), r2)))
    }
}
