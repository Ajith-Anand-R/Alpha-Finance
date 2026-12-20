package com.alphafinance.core.ai

import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.RecurrenceFrequency
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.LedgerAccount
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sqrt

enum class InsightSeverity { INFO, WARNING, POSITIVE, CRITICAL }

data class FinancialInsight(
    val id: String,
    val title: String,
    val description: String,
    val category: String,
    val severity: InsightSeverity,
    val potentialSavings: Money? = null,
    val actionLabel: String = ""
)

data class UnusualTransactionAlert(
    val entryId: String,
    val title: String,
    val merchant: String,
    val category: String,
    val amount: Money,
    val categoryAverage: Money,
    val ratioToAverage: Double,
    val reason: String,
    val timestampMillis: Long
)

data class DetectedRecurringExpense(
    val merchant: String,
    val category: String,
    val averageAmount: Money,
    val frequency: RecurrenceFrequency,
    val occurrenceCount: Int,
    val lastDate: LocalDate,
    val nextExpectedDate: LocalDate,
    val annualizedCost: Money
)

data class CashFlowForecastPoint(
    val horizonDays: Int,
    val projectedIncome: Money,
    val projectedExpense: Money,
    val projectedNetChange: Money,
    val projectedLiquidBalance: Money
)

data class SpendingPatternReport(
    val weekdayAverage: Money,
    val weekendAverage: Money,
    val highestSpendDay: DayOfWeek?,
    val topCategory: String?,
    val topCategorySharePercent: Double,
    val momChangePercent: Double?,
    val unusualTransactions: List<UnusualTransactionAlert>,
    val recurringExpenses: List<DetectedRecurringExpense>,
    val forecasts: List<CashFlowForecastPoint>,
    val insights: List<FinancialInsight>
)

/**
 * Pure on-device AI Financial Intelligence Engine:
 * - Spending pattern analysis (weekday vs weekend, MoM drift, concentration)
 * - Unusual transaction / anomaly detection (mean + std dev & IQR multiplier)
 * - Recurring expense & subscription identification
 * - 30 / 60 / 90 day cash-flow forecasting
 * - Unnecessary spending alerts & personalized Indian savings insights
 */
object SpendingIntelligenceEngine {

    fun analyze(
        accounts: List<LedgerAccount>,
        entries: List<JournalEntry>,
        referenceDate: LocalDate = LocalDate.now(IndianFinancialYear.INDIA_ZONE)
    ): SpendingPatternReport {
        val accountMap = accounts.associateBy { it.id }
        val activeEntries = entries.filter { !it.isDeleted }

        val expenses = activeEntries.filter { it.kind == TransactionKind.EXPENSE }
        val incomes = activeEntries.filter { it.kind == TransactionKind.INCOME }

        val (curStart, curEnd) = IndianFinancialYear.currentMonthRange(referenceDate)
        val (prevStart, prevEnd) = IndianFinancialYear.previousMonthRange(referenceDate)

        val curStartMs = IndianFinancialYear.localDateToStartMillis(curStart)
        val curEndMs = IndianFinancialYear.localDateToEndMillis(curEnd)
        val prevStartMs = IndianFinancialYear.localDateToStartMillis(prevStart)
        val prevEndMs = IndianFinancialYear.localDateToEndMillis(prevEnd)

        val currentSummary = DoubleEntryEngine.summarize(accounts, activeEntries, curStartMs, curEndMs)
        val prevSummary = DoubleEntryEngine.summarize(accounts, activeEntries, prevStartMs, prevEndMs)

        // Day-of-week pattern
        val spendByDay = mutableMapOf<LocalDate, Long>()
        val spendByDow = mutableMapOf<DayOfWeek, MutableList<Long>>()
        for (e in expenses) {
            val d = IndianFinancialYear.epochMillisToLocalDate(e.timestampMillis)
            spendByDay[d] = spendByDay.getOrDefault(d, 0L) + e.amount.paise
        }
        for ((date, total) in spendByDay) {
            spendByDow.getOrPut(date.dayOfWeek) { mutableListOf() }.add(total)
        }
        val weekdayVals = spendByDow.filterKeys { it != DayOfWeek.SATURDAY && it != DayOfWeek.SUNDAY }.values.flatten()
        val weekendVals = spendByDow.filterKeys { it == DayOfWeek.SATURDAY || it == DayOfWeek.SUNDAY }.values.flatten()
        val weekdayAvg = Money(if (weekdayVals.isNotEmpty()) weekdayVals.average().toLong() else 0L)
        val weekendAvg = Money(if (weekendVals.isNotEmpty()) weekendVals.average().toLong() else 0L)
        val highestDay = spendByDow.maxByOrNull { (_, vals) -> vals.average() }?.key

        val topCatEntry = currentSummary.expenseByCategory.entries.firstOrNull()
        val topCatShare = if (topCatEntry != null && currentSummary.periodExpense.isPositive) {
            topCatEntry.value.percentageOf(currentSummary.periodExpense)
        } else 0.0

        val momChange = if (prevSummary.periodExpense.isPositive) {
            ((currentSummary.periodExpense.paise - prevSummary.periodExpense.paise).toDouble() /
                prevSummary.periodExpense.paise.toDouble()) * 100.0
        } else null

        val anomalies = detectAnomalies(expenses)
        val recurring = detectRecurring(expenses, referenceDate)
        val forecasts = forecastCashFlow(
            currentLiquidBalance = currentSummary.cashInHand + currentSummary.bankAndUpiBalance,
            expenses = expenses,
            incomes = incomes,
            recurring = recurring,
            referenceDate = referenceDate
        )

        val insights = buildInsights(
            currentSummary = currentSummary,
            prevSummary = prevSummary,
            accountMap = accountMap,
            accounts = accounts,
            expenses = expenses,
            anomalies = anomalies,
            recurring = recurring,
            referenceDate = referenceDate
        )

        return SpendingPatternReport(
            weekdayAverage = weekdayAvg,
            weekendAverage = weekendAvg,
            highestSpendDay = highestDay,
            topCategory = topCatEntry?.key,
            topCategorySharePercent = topCatShare,
            momChangePercent = momChange,
            unusualTransactions = anomalies,
            recurringExpenses = recurring,
            forecasts = forecasts,
            insights = insights
        )
    }

    fun detectAnomalies(expenses: List<JournalEntry>): List<UnusualTransactionAlert> {
        val alerts = mutableListOf<UnusualTransactionAlert>()
        val byCategory = expenses.groupBy { it.primaryCategory }

        for ((category, catEntries) in byCategory) {
            if (catEntries.size < 3) continue
            val sortedAmounts = catEntries.map { it.amount.paise }.sorted()
            val median = sortedAmounts[sortedAmounts.size / 2].toDouble()

            for (entry in catEntries) {
                // Leave-one-out mean so a large outlier never masks itself inside the baseline!
                val others = catEntries.filter { it.id != entry.id }.map { it.amount.paise.toDouble() }
                val looMean = others.average()
                val looVar = others.map { (it - looMean) * (it - looMean) }.average()
                val looStd = sqrt(looVar)
                val baseline = if (median > 0.0) kotlin.math.min(looMean, median * 1.25) else looMean
                val threshold = max(baseline * 2.5, looMean + 2.5 * looStd)

                if (entry.amount.paise > threshold && entry.amount.paise >= 500_00L) {
                    val ratio = if (looMean > 0) entry.amount.paise / looMean else 1.0
                    alerts.add(
                        UnusualTransactionAlert(
                            entryId = entry.id,
                            title = entry.title,
                            merchant = entry.merchant.ifBlank { entry.title },
                            category = category,
                            amount = entry.amount,
                            categoryAverage = Money(looMean.toLong()),
                            ratioToAverage = ratio,
                            reason = "${String.format(java.util.Locale.ENGLISH, "%.1f", ratio)}x your usual $category spend",
                            timestampMillis = entry.timestampMillis
                        )
                    )
                }
            }
        }
        return alerts.sortedByDescending { it.ratioToAverage }.take(10)
    }

    fun detectRecurring(
        expenses: List<JournalEntry>,
        referenceDate: LocalDate = LocalDate.now(IndianFinancialYear.INDIA_ZONE)
    ): List<DetectedRecurringExpense> {
        val grouped = expenses.groupBy {
            TransactionCategorizer.normalizeMerchantKey(it.merchant.ifBlank { it.title })
        }.filterKeys { it.length >= 2 }

        val detected = mutableListOf<DetectedRecurringExpense>()
        for ((_, list) in grouped) {
            if (list.size < 2) continue
            val sorted = list.sortedBy { it.timestampMillis }
            val avgPaise = sorted.map { it.amount.paise }.average().toLong()
            if (avgPaise <= 0L) continue

            // Check amount consistency within ±12%
            val consistentAmount = sorted.all {
                abs(it.amount.paise - avgPaise).toDouble() / avgPaise.toDouble() <= 0.12
            }
            if (!consistentAmount) continue

            val dates = sorted.map { IndianFinancialYear.epochMillisToLocalDate(it.timestampMillis) }
            val intervals = dates.zipWithNext { a, b -> ChronoUnit.DAYS.between(a, b) }.filter { it > 0 }
            if (intervals.isEmpty()) continue
            val avgInterval = intervals.average()

            val frequency = when {
                avgInterval in 5.0..9.0 -> RecurrenceFrequency.WEEKLY
                avgInterval in 25.0..35.0 -> RecurrenceFrequency.MONTHLY
                avgInterval in 80.0..105.0 -> RecurrenceFrequency.QUARTERLY
                avgInterval in 340.0..390.0 -> RecurrenceFrequency.ANNUAL
                else -> continue
            }

            val last = dates.last()
            var next = when (frequency) {
                RecurrenceFrequency.WEEKLY -> last.plusWeeks(1)
                RecurrenceFrequency.MONTHLY -> last.plusMonths(1)
                RecurrenceFrequency.QUARTERLY -> last.plusMonths(3)
                RecurrenceFrequency.ANNUAL -> last.plusYears(1)
                RecurrenceFrequency.DAILY -> last.plusDays(1)
            }
            while (next.isBefore(referenceDate)) {
                next = when (frequency) {
                    RecurrenceFrequency.WEEKLY -> next.plusWeeks(1)
                    RecurrenceFrequency.MONTHLY -> next.plusMonths(1)
                    RecurrenceFrequency.QUARTERLY -> next.plusMonths(3)
                    RecurrenceFrequency.ANNUAL -> next.plusYears(1)
                    RecurrenceFrequency.DAILY -> next.plusDays(1)
                }
            }

            val annualMultiplier = when (frequency) {
                RecurrenceFrequency.DAILY -> 365L
                RecurrenceFrequency.WEEKLY -> 52L
                RecurrenceFrequency.MONTHLY -> 12L
                RecurrenceFrequency.QUARTERLY -> 4L
                RecurrenceFrequency.ANNUAL -> 1L
            }
            detected.add(
                DetectedRecurringExpense(
                    merchant = sorted.last().merchant.ifBlank { sorted.last().title },
                    category = sorted.last().primaryCategory,
                    averageAmount = Money(avgPaise),
                    frequency = frequency,
                    occurrenceCount = sorted.size,
                    lastDate = last,
                    nextExpectedDate = next,
                    annualizedCost = Money(avgPaise * annualMultiplier)
                )
            )
        }
        return detected.sortedByDescending { it.annualizedCost.paise }
    }

    fun forecastCashFlow(
        currentLiquidBalance: Money,
        expenses: List<JournalEntry>,
        incomes: List<JournalEntry>,
        recurring: List<DetectedRecurringExpense>,
        referenceDate: LocalDate = LocalDate.now(IndianFinancialYear.INDIA_ZONE)
    ): List<CashFlowForecastPoint> {
        val windowStart = referenceDate.minusDays(89)
        val windowStartMs = IndianFinancialYear.localDateToStartMillis(windowStart)
        val recentExpenses = expenses.filter { it.timestampMillis >= windowStartMs }
        val recentIncomes = incomes.filter { it.timestampMillis >= windowStartMs }

        val activeDays = if (recentExpenses.isEmpty()) 30.0 else {
            val earliest = IndianFinancialYear.epochMillisToLocalDate(recentExpenses.minOf { it.timestampMillis })
            ChronoUnit.DAYS.between(earliest, referenceDate).coerceIn(1L, 90L).toDouble()
        }

        val dailyExpensePaise = recentExpenses.sumOf { it.amount.paise } / activeDays
        val monthlyIncomePaise = if (recentIncomes.isNotEmpty()) {
            val incEarliest = IndianFinancialYear.epochMillisToLocalDate(recentIncomes.minOf { it.timestampMillis })
            val incDays = ChronoUnit.DAYS.between(incEarliest, referenceDate).coerceIn(30L, 90L).toDouble()
            (recentIncomes.sumOf { it.amount.paise } / incDays) * 30.0
        } else 0.0

        val monthlyRecurringPaise = recurring.sumOf { it.annualizedCost.paise / 12L }

        return listOf(30, 60, 90).map { days ->
            val months = days / 30.0
            val projIncome = Money((monthlyIncomePaise * months).toLong())
            val baselineExp = (dailyExpensePaise * days).toLong()
            val recurringFloor = (monthlyRecurringPaise * months).toLong()
            val projExpense = Money(max(baselineExp, recurringFloor))
            val net = projIncome - projExpense
            CashFlowForecastPoint(
                horizonDays = days,
                projectedIncome = projIncome,
                projectedExpense = projExpense,
                projectedNetChange = net,
                projectedLiquidBalance = currentLiquidBalance + net
            )
        }
    }

    private fun buildInsights(
        currentSummary: com.alphafinance.core.ledger.LedgerFinancialSummary,
        prevSummary: com.alphafinance.core.ledger.LedgerFinancialSummary,
        accountMap: Map<String, LedgerAccount>,
        accounts: List<LedgerAccount>,
        expenses: List<JournalEntry>,
        anomalies: List<UnusualTransactionAlert>,
        recurring: List<DetectedRecurringExpense>,
        referenceDate: LocalDate
    ): List<FinancialInsight> {
        val insights = mutableListOf<FinancialInsight>()

        // 1. Savings rate check
        if (currentSummary.periodIncome.isPositive) {
            val sr = currentSummary.savingsRatePercent
            when {
                sr >= 30.0 -> insights.add(
                    FinancialInsight(
                        id = "savings_strong",
                        title = "Strong ${sr.toInt()}% Savings Rate",
                        description = "You saved ${currentSummary.netSavings.formatIndian(false)} this month, well above the 20% benchmark. Consider channeling surplus into SIPs or PPF.",
                        category = "Savings",
                        severity = InsightSeverity.POSITIVE,
                        actionLabel = "View Investments"
                    )
                )
                sr in 0.0..19.9 -> insights.add(
                    FinancialInsight(
                        id = "savings_low",
                        title = "Savings Rate Below 20% Target",
                        description = "Current savings rate is ${sr.toInt()}% (${currentSummary.netSavings.formatIndian(false)}). Trimming top discretionary categories can boost your wealth faster.",
                        category = "Savings",
                        severity = InsightSeverity.WARNING,
                        potentialSavings = Money((currentSummary.periodExpense.paise * 0.12).toLong()),
                        actionLabel = "Review Budgets"
                    )
                )
                sr < 0.0 -> insights.add(
                    FinancialInsight(
                        id = "deficit_alert",
                        title = "Spending Exceeds Income This Month",
                        description = "Outflows exceed inflows by ${(-currentSummary.netSavings).formatIndian(false)}. Pause non-essential purchases to stabilize cash flow.",
                        category = "Cash Flow",
                        severity = InsightSeverity.CRITICAL,
                        actionLabel = "Audit Expenses"
                    )
                )
            }
        }

        // 2. Small-ticket food delivery / frequent discretionary alert
        val (curStart, curEnd) = IndianFinancialYear.currentMonthRange(referenceDate)
        val curStartMs = IndianFinancialYear.localDateToStartMillis(curStart)
        val curEndMs = IndianFinancialYear.localDateToEndMillis(curEnd)
        val foodOrders = expenses.filter {
            it.timestampMillis in curStartMs..curEndMs &&
                it.primaryCategory.equals("Food & Dining", ignoreCase = true)
        }
        if (foodOrders.size >= 8) {
            val totalFood = Money(foodOrders.sumOf { it.amount.paise })
            insights.add(
                FinancialInsight(
                    id = "food_freq",
                    title = "${foodOrders.size} Food & Dining Orders This Month",
                    description = "Frequent dining/delivery totals ${totalFood.formatIndian(false)}. Cutting orders by 40% could save ~${Money((totalFood.paise * 0.4).toLong()).formatIndian(false)}/month.",
                    category = "Food & Dining",
                    severity = InsightSeverity.WARNING,
                    potentialSavings = Money((totalFood.paise * 0.4).toLong()),
                    actionLabel = "Set Food Budget"
                )
            )
        }

        // 3. Subscriptions load check
        val subs = recurring.filter { it.category.equals("Subscriptions", true) }
        if (subs.size >= 2) {
            val annual = Money(subs.sumOf { it.annualizedCost.paise })
            insights.add(
                FinancialInsight(
                    id = "sub_audit",
                    title = "${subs.size} Active Recurring Subscriptions Detected",
                    description = "Estimated annual cost is ${annual.formatIndian(false)}. Review unused OTT/app memberships to plug silent leaks.",
                    category = "Subscriptions",
                    severity = InsightSeverity.INFO,
                    potentialSavings = Money(annual.paise / 4L),
                    actionLabel = "Audit Bills"
                )
            )
        }

        // 4. Category MoM spike alerts
        for ((cat, curAmt) in currentSummary.expenseByCategory) {
            val prevAmt = prevSummary.expenseByCategory[cat] ?: continue
            if (prevAmt.paise >= 1000_00L && curAmt.paise > (prevAmt.paise * 1.35).toLong()) {
                val pct = (((curAmt.paise - prevAmt.paise).toDouble() / prevAmt.paise) * 100).toInt()
                insights.add(
                    FinancialInsight(
                        id = "spike_$cat",
                        title = "$cat Up $pct% vs Last Month",
                        description = "Spent ${curAmt.formatIndian(false)} vs ${prevAmt.formatIndian(false)} last month.",
                        category = cat,
                        severity = InsightSeverity.WARNING,
                        potentialSavings = curAmt - prevAmt
                    )
                )
            }
        }

        // 5. Emergency fund runway
        val liquid = currentSummary.cashInHand + currentSummary.bankAndUpiBalance
        val monthlyBurn = if (prevSummary.periodExpense.isPositive) prevSummary.periodExpense else currentSummary.periodExpense
        if (monthlyBurn.isPositive) {
            val months = liquid.paise.toDouble() / monthlyBurn.paise.toDouble()
            if (months < 3.0) {
                insights.add(
                    FinancialInsight(
                        id = "emergency_low",
                        title = "Emergency Runway: ${String.format(java.util.Locale.ENGLISH, "%.1f", months)} Months",
                        description = "Liquid cash + bank (${liquid.formatCompact()}) covers less than 3 months of expenses. Aim for 6 months in savings/FD/liquid funds.",
                        category = "Safety Net",
                        severity = InsightSeverity.WARNING,
                        actionLabel = "Create Goal"
                    )
                )
            } else if (months >= 6.0) {
                insights.add(
                    FinancialInsight(
                        id = "emergency_ok",
                        title = "Healthy ${String.format(java.util.Locale.ENGLISH, "%.1f", months)}-Month Emergency Fund",
                        description = "Your liquid reserves comfortably meet the 6-month safety guideline.",
                        category = "Safety Net",
                        severity = InsightSeverity.POSITIVE
                    )
                )
            }
        }

        // 6. Credit card utilization warning
        val totalCreditLimit = accounts
            .filter { it.group == AccountGroup.LIABILITY && it.creditLimit.isPositive }
            .sumOf { it.creditLimit.paise }
        if (totalCreditLimit > 0L && currentSummary.creditCardOutstanding.isPositive) {
            val util = (currentSummary.creditCardOutstanding.paise.toDouble() / totalCreditLimit) * 100.0
            if (util >= 30.0) {
                insights.add(
                    FinancialInsight(
                        id = "cc_util",
                        title = "Credit Utilization at ${util.toInt()}%",
                        description = "Keeping card utilization under 30% helps maintain a strong CIBIL score. Consider paying ${currentSummary.creditCardOutstanding.formatIndian(false)} before statement close.",
                        category = "Credit Health",
                        severity = if (util >= 70.0) InsightSeverity.CRITICAL else InsightSeverity.WARNING
                    )
                )
            }
        }

        // 7. Anomaly highlight
        anomalies.firstOrNull()?.let { a ->
            insights.add(
                FinancialInsight(
                    id = "anomaly_${a.entryId}",
                    title = "Unusual Spend: ${a.merchant}",
                    description = "${a.amount.formatIndian(false)} (${a.reason}). Verify this entry isn't a duplicate or billing error.",
                    category = a.category,
                    severity = InsightSeverity.WARNING,
                    actionLabel = "Inspect"
                )
            )
        }

        return insights.take(8)
    }
}
