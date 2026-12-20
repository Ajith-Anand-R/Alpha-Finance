package com.alphafinance.core.ai

import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.LedgerAccount
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class AiIntelligenceTest {

    @Test
    fun categorizerHandlesIndianMerchantsAndLearnedOverrides() {
        assertEquals("Food & Dining", TransactionCategorizer.categorize("SWIGGY BANGALORE").category)
        assertEquals("Utilities & Bills", TransactionCategorizer.categorize("BESCOM ELECTRICITY BILL").category)
        assertEquals("Subscriptions", TransactionCategorizer.categorize("NETFLIX.COM").category)
        assertEquals("Salary", TransactionCategorizer.categorize("NEFT SAL CR TECH CORP", isIncome = true).category)

        val override = TransactionCategorizer.categorize(
            "Local Corner Shop",
            learnedMappings = mapOf("local corner shop" to "Family & Kids")
        )
        assertEquals("Family & Kids", override.category)
        assertTrue(override.confidence >= 0.95f)
    }

    @Test
    fun intelligenceEngineDetectsRecurringAnomaliesAndAnswersNaturalLanguage() {
        val ref = LocalDate.of(2026, 12, 20)
        fun day(daysAgo: Long) = IndianFinancialYear.localDateToStartMillis(ref.minusDays(daysAgo))

        val bank = LedgerAccount("bank", "ws", "Bank", AccountType.BANK_SAVINGS)
        val cash = LedgerAccount("cash", "ws", "Cash", AccountType.CASH_IN_HAND, isDefaultCash = true)
        val eq = LedgerAccount("eq", "ws", "Equity", AccountType.OPENING_EQUITY)
        val sal = LedgerAccount("sal", "ws", "Salary", AccountType.INCOME_CATEGORY)
        val sub = LedgerAccount("sub", "ws", "Subscriptions", AccountType.EXPENSE_CATEGORY)
        val food = LedgerAccount("food", "ws", "Food & Dining", AccountType.EXPENSE_CATEGORY)
        val accs = listOf(bank, cash, eq, sal, sub, food)

        val entries = listOf(
            DoubleEntryEngine.recordOpeningBalance("ws", cash.id, AccountGroup.ASSET, eq.id, Money.fromRupees(4_500), timestampMillis = day(40)),
            DoubleEntryEngine.recordIncome("ws", Money.fromRupees(1_00_000), bank.id, sal.id, "Salary", "Employer", timestampMillis = day(10)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(649), bank.id, sub.id, "Subscriptions", "Netflix", timestampMillis = day(65)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(649), bank.id, sub.id, "Subscriptions", "Netflix", timestampMillis = day(35)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(649), bank.id, sub.id, "Subscriptions", "Netflix", timestampMillis = day(5)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(400), bank.id, food.id, "Food & Dining", "Swiggy", timestampMillis = day(12)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(450), bank.id, food.id, "Food & Dining", "Swiggy", timestampMillis = day(8)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(500), bank.id, food.id, "Food & Dining", "Zomato", timestampMillis = day(4)),
            DoubleEntryEngine.recordExpense("ws", Money.fromRupees(8_500), bank.id, food.id, "Food & Dining", "Grand Hotel Banquet", timestampMillis = day(2))
        )

        val report = SpendingIntelligenceEngine.analyze(accs, entries, ref)
        assertTrue(report.recurringExpenses.any { it.merchant.equals("Netflix", true) })
        assertTrue(report.unusualTransactions.any { it.merchant.contains("Grand Hotel") })
        assertEquals(3, report.forecasts.size)

        val ctx = AssistantContext("Family", accs, entries)
        val cashAns = SmartFinancialAssistant.answer("How much cash do I have?", ctx, ref)
        assertTrue(cashAns.headline.contains("4,500"))

        val spendAns = SmartFinancialAssistant.answer("How much did my family spend this month?", ctx, ref)
        assertTrue(spendAns.headline.contains("10,499"))

        val wasteAns = SmartFinancialAssistant.answer("Where am I wasting money?", ctx, ref)
        assertTrue(wasteAns.body.isNotBlank())
    }
}
