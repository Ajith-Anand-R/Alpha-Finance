package com.alphafinance.core.ai

import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.LedgerAccount
import java.time.LocalDate

data class AssistantContext(
    val workspaceName: String,
    val accounts: List<LedgerAccount>,
    val entries: List<JournalEntry>,
    val memberNames: Map<String, String> = emptyMap(),
    val upcomingBillsSummary: List<Pair<String, Money>> = emptyList(),
    val investmentCurrentTotal: Money = Money.ZERO,
    val investmentCostTotal: Money = Money.ZERO,
    val budgetUsageSummary: List<Triple<String, Money, Money>> = emptyList(), // category, spent, limit
    val masked: Boolean = false
)

data class AssistantAnswer(
    val headline: String,
    val body: String,
    val metrics: List<Pair<String, String>> = emptyList(),
    val suggestedFollowUps: List<String> = emptyList()
)

/**
 * Private, 100% on-device natural language financial assistant answering queries
 * directly from the verified double-entry ledger with exact INR figures.
 */
object SmartFinancialAssistant {

    val QUICK_PROMPTS = listOf(
        "How much did my family spend this month?",
        "Where am I wasting money?",
        "How much cash do I have?",
        "What is my net worth?",
        "Forecast my balance next month",
        "Compare income vs expenses",
        "What bills are due soon?",
        "Check my budgets"
    )

    fun answer(
        query: String,
        context: AssistantContext,
        referenceDate: LocalDate = LocalDate.now(IndianFinancialYear.INDIA_ZONE)
    ): AssistantAnswer {
        val q = query.lowercase().trim()
        val masked = context.masked
        val (startDate, endDate, periodLabel) = resolvePeriod(q, referenceDate)
        val startMs = IndianFinancialYear.localDateToStartMillis(startDate)
        val endMs = IndianFinancialYear.localDateToEndMillis(endDate)

        val summary = DoubleEntryEngine.summarize(context.accounts, context.entries, startMs, endMs)
        val report = SpendingIntelligenceEngine.analyze(context.accounts, context.entries, referenceDate)

        fun fmt(m: Money) = m.formatIndian(showDecimals = false, masked = masked)

        return when {
            q.contains("cash") && (q.contains("how much") || q.contains("balance") || q.contains("have") || q.contains("hand")) -> {
                val liquid = summary.cashInHand + summary.bankAndUpiBalance
                AssistantAnswer(
                    headline = "Cash in Hand: ${fmt(summary.cashInHand)}",
                    body = "Your exact double-entry cash-in-hand balance accounts for opening cash, cash income, ATM withdrawals (without double-counting as expenses), deposits, and manual cash expenses.",
                    metrics = listOf(
                        "Cash in Hand" to fmt(summary.cashInHand),
                        "Bank & UPI Balance" to fmt(summary.bankAndUpiBalance),
                        "Total Liquid Cash" to fmt(liquid)
                    ),
                    suggestedFollowUps = listOf("What is my net worth?", "Forecast my balance next month")
                )
            }

            q.contains("net worth") || (q.contains("assets") && q.contains("liabilit")) -> {
                AssistantAnswer(
                    headline = "Net Worth: ${fmt(summary.netWorth)}",
                    body = "Calculated live from all active Asset and Liability accounts in ${context.workspaceName}.",
                    metrics = listOf(
                        "Total Assets" to fmt(summary.totalAssets),
                        "Total Liabilities" to fmt(summary.totalLiabilities),
                        "Bank & UPI" to fmt(summary.bankAndUpiBalance),
                        "Cash in Hand" to fmt(summary.cashInHand),
                        "Investments" to fmt(if (context.investmentCurrentTotal.isPositive) context.investmentCurrentTotal else summary.investmentAssets),
                        "Card Dues" to fmt(summary.creditCardOutstanding)
                    ),
                    suggestedFollowUps = listOf("How are my investments performing?", "Where am I wasting money?")
                )
            }

            q.contains("wast") || q.contains("unnecessary") || q.contains("leak") || q.contains("cut") || q.contains("save more") -> {
                val topCategories = summary.expenseByCategory.entries.take(4)
                val warnings = report.insights.filter {
                    it.severity == InsightSeverity.WARNING || it.severity == InsightSeverity.CRITICAL || it.potentialSavings != null
                }
                val potentialTotal = Money(warnings.mapNotNull { it.potentialSavings?.paise }.sum())
                val sb = StringBuilder()
                if (warnings.isNotEmpty()) {
                    sb.append("I spotted ${warnings.size} optimization opportunities:\n")
                    warnings.take(4).forEach { ins ->
                        sb.append("• ${ins.title}: ${ins.description}\n")
                    }
                } else if (topCategories.isNotEmpty()) {
                    sb.append("No sharp leaks flagged right now! Your largest spending areas for $periodLabel are:\n")
                    topCategories.forEach { (cat, amt) ->
                        val pct = amt.percentageOf(summary.periodExpense).toInt()
                        sb.append("• $cat: ${fmt(amt)} ($pct%)\n")
                    }
                } else {
                    sb.append("Add more transactions so I can analyze spending leaks and recurring subscriptions accurately.")
                }
                val metrics = mutableListOf<Pair<String, String>>()
                if (potentialTotal.isPositive) metrics.add("Est. Saveable" to fmt(potentialTotal))
                topCategories.take(3).forEach { (c, m) -> metrics.add(c to fmt(m)) }
                AssistantAnswer(
                    headline = if (potentialTotal.isPositive) "Potential Savings: ${fmt(potentialTotal)}" else "Spending Leak Audit ($periodLabel)",
                    body = sb.toString().trim(),
                    metrics = metrics,
                    suggestedFollowUps = listOf("Check my budgets", "Show my biggest expenses")
                )
            }

            q.contains("forecast") || q.contains("predict") || q.contains("next month") || q.contains("projection") -> {
                val f30 = report.forecasts.firstOrNull { it.horizonDays == 30 }
                val f90 = report.forecasts.firstOrNull { it.horizonDays == 90 }
                val body = if (f30 != null && f90 != null) {
                    "Based on your last 90 days of income, recurring bills, and discretionary burn rate:\n" +
                        "• In 30 days: Projected liquid balance ${fmt(f30.projectedLiquidBalance)} (net ${fmt(f30.projectedNetChange)}).\n" +
                        "• In 90 days: Projected liquid balance ${fmt(f90.projectedLiquidBalance)} (net ${fmt(f90.projectedNetChange)})."
                } else "Need more transaction history to build a cash-flow projection."
                AssistantAnswer(
                    headline = "30-Day Balance Forecast: ${f30?.let { fmt(it.projectedLiquidBalance) } ?: "N/A"}",
                    body = body,
                    metrics = listOfNotNull(
                        f30?.let { "30d Income" to fmt(it.projectedIncome) },
                        f30?.let { "30d Expense" to fmt(it.projectedExpense) },
                        f90?.let { "90d Balance" to fmt(it.projectedLiquidBalance) }
                    ),
                    suggestedFollowUps = listOf("What bills are due soon?", "How much cash do I have?")
                )
            }

            q.contains("bill") || q.contains("due") || q.contains("emi") || q.contains("subscription") -> {
                val totalUpcoming = Money(context.upcomingBillsSummary.sumOf { it.second.paise })
                val body = if (context.upcomingBillsSummary.isNotEmpty()) {
                    context.upcomingBillsSummary.take(6).joinToString("\n") { (name, amt) ->
                        "• $name: ${fmt(amt)}"
                    }
                } else if (report.recurringExpenses.isNotEmpty()) {
                    "Detected recurring expenses:\n" + report.recurringExpenses.take(5).joinToString("\n") { r ->
                        "• ${r.merchant} (${r.frequency.displayName}): ${fmt(r.averageAmount)} — next ~${IndianFinancialYear.formatShortDate(r.nextExpectedDate)}"
                    }
                } else "No upcoming bills recorded yet. Add EMIs, rent, or subscriptions in Insights → Bills & Debt."
                AssistantAnswer(
                    headline = if (totalUpcoming.isPositive) "Upcoming Bills: ${fmt(totalUpcoming)}" else "Bills & Subscriptions",
                    body = body,
                    metrics = context.upcomingBillsSummary.take(4).map { it.first to fmt(it.second) },
                    suggestedFollowUps = listOf("Where am I wasting money?", "Forecast my balance next month")
                )
            }

            q.contains("invest") || q.contains("portfolio") || q.contains("gold") || q.contains("stock") || q.contains("mutual") -> {
                val gain = context.investmentCurrentTotal - context.investmentCostTotal
                val pct = if (context.investmentCostTotal.isPositive) {
                    (gain.paise.toDouble() / context.investmentCostTotal.paise.toDouble()) * 100.0
                } else 0.0
                AssistantAnswer(
                    headline = "Portfolio Value: ${fmt(context.investmentCurrentTotal)}",
                    body = if (context.investmentCurrentTotal.isPositive) {
                        "Total invested cost basis is ${fmt(context.investmentCostTotal)}, giving unrealized P&L of ${fmt(gain)} (${String.format(java.util.Locale.ENGLISH, "%+.1f", pct)}%)."
                    } else "No investments recorded yet. Track Gold, Silver, Stocks, ETFs, Mutual Funds, FD, EPF & PPF under Insights → Investments.",
                    metrics = listOf(
                        "Current Value" to fmt(context.investmentCurrentTotal),
                        "Invested" to fmt(context.investmentCostTotal),
                        "Unrealized P&L" to fmt(gain)
                    ),
                    suggestedFollowUps = listOf("What is my net worth?", "Check my budgets")
                )
            }

            q.contains("budget") || q.contains("limit") -> {
                val overBudget = context.budgetUsageSummary.filter { it.second > it.third }
                val body = if (context.budgetUsageSummary.isEmpty()) {
                    "No budgets configured yet. Create daily, weekly, monthly, or annual category budgets in Insights → Budgets."
                } else {
                    context.budgetUsageSummary.joinToString("\n") { (cat, spent, limit) ->
                        val pct = if (limit.isPositive) (spent.percentageOf(limit)).toInt() else 0
                        val flag = if (spent > limit) " [OVER]" else if (pct >= 80) " [NEAR LIMIT]" else ""
                        "• $cat: ${fmt(spent)} / ${fmt(limit)} ($pct%)$flag"
                    }
                }
                AssistantAnswer(
                    headline = if (overBudget.isEmpty()) "All Budgets On Track" else "${overBudget.size} Budget(s) Exceeded",
                    body = body,
                    suggestedFollowUps = listOf("Where am I wasting money?", "How much did my family spend this month?")
                )
            }

            q.contains("who") || q.contains("member") -> {
                val memberEntries = summary.expenseByMember.entries
                    .map { (id, amt) -> (context.memberNames[id] ?: id) to amt }
                val top = memberEntries.firstOrNull()
                val body = if (memberEntries.isNotEmpty()) {
                    memberEntries.joinToString("\n") { (name, amt) ->
                        val pct = amt.percentageOf(summary.periodExpense).toInt()
                        "• $name: ${fmt(amt)} ($pct%)"
                    }
                } else "No member-wise expenses found for $periodLabel."
                AssistantAnswer(
                    headline = top?.let { "Top Spender: ${it.first} (${fmt(it.second)})" } ?: "Member Breakdown ($periodLabel)",
                    body = body,
                    metrics = memberEntries.take(4).map { it.first to fmt(it.second) },
                    suggestedFollowUps = listOf("How much did my family spend this month?", "What is my net worth?")
                )
            }

            q.contains("biggest") || q.contains("largest") || q.contains("highest") || q.contains("top expense") -> {
                val top = context.entries
                    .filter { !it.isDeleted && it.kind == TransactionKind.EXPENSE && it.timestampMillis in startMs..endMs }
                    .sortedByDescending { it.amount.paise }
                    .take(5)
                val body = if (top.isNotEmpty()) {
                    top.joinToString("\n") { e ->
                        val d = IndianFinancialYear.formatShortDate(IndianFinancialYear.epochMillisToLocalDate(e.timestampMillis))
                        "• ${e.merchant.ifBlank { e.title }} ($d): ${fmt(e.amount)} [${e.primaryCategory}]"
                    }
                } else "No expenses found for $periodLabel."
                AssistantAnswer(
                    headline = "Top Expenses ($periodLabel)",
                    body = body,
                    metrics = top.take(3).map { it.merchant.ifBlank { it.title } to fmt(it.amount) }
                )
            }

            q.contains("compare") || (q.contains("income") && q.contains("expense")) || q.contains("saving") -> {
                AssistantAnswer(
                    headline = "Income vs Expense ($periodLabel)",
                    body = "You earned ${fmt(summary.periodIncome)} and spent ${fmt(summary.periodExpense)}, resulting in net savings of ${fmt(summary.netSavings)} (${summary.savingsRatePercent.toInt()}% savings rate).",
                    metrics = listOf(
                        "Income" to fmt(summary.periodIncome),
                        "Expenses" to fmt(summary.periodExpense),
                        "Net Savings" to fmt(summary.netSavings),
                        "Savings Rate" to "${summary.savingsRatePercent.toInt()}%"
                    ),
                    suggestedFollowUps = listOf("Where am I wasting money?", "Forecast my balance next month")
                )
            }

            else -> {
                // Default rich spending summary for resolved period & optional category mention
                val mentionedCategory = summary.expenseByCategory.keys.firstOrNull { cat ->
                    q.contains(cat.lowercase().split(" ").first())
                }
                if (mentionedCategory != null) {
                    val catAmt = summary.expenseByCategory[mentionedCategory] ?: Money.ZERO
                    val pct = catAmt.percentageOf(summary.periodExpense).toInt()
                    AssistantAnswer(
                        headline = "$mentionedCategory ($periodLabel): ${fmt(catAmt)}",
                        body = "$mentionedCategory accounts for $pct% of your total ${fmt(summary.periodExpense)} spending in $periodLabel.",
                        metrics = listOf(
                            mentionedCategory to fmt(catAmt),
                            "Total Spend" to fmt(summary.periodExpense),
                            "Share" to "$pct%"
                        ),
                        suggestedFollowUps = listOf("Where am I wasting money?", "Show my biggest expenses")
                    )
                } else {
                    val topCats = summary.expenseByCategory.entries.take(4)
                    val breakdown = if (topCats.isNotEmpty()) {
                        "Top categories:\n" + topCats.joinToString("\n") { (c, a) ->
                            "• $c: ${fmt(a)} (${a.percentageOf(summary.periodExpense).toInt()}%)"
                        }
                    } else "No expenses recorded for $periodLabel yet."
                    AssistantAnswer(
                        headline = "Spent ${fmt(summary.periodExpense)} ($periodLabel)",
                        body = "Across ${context.workspaceName} (excluding internal transfers & ATM withdrawals):\n$breakdown",
                        metrics = listOf(
                            "Expenses" to fmt(summary.periodExpense),
                            "Income" to fmt(summary.periodIncome),
                            "Savings" to fmt(summary.netSavings),
                            "Cash in Hand" to fmt(summary.cashInHand)
                        ),
                        suggestedFollowUps = listOf("Where am I wasting money?", "How much cash do I have?", "Who spent the most in my family?")
                    )
                }
            }
        }
    }

    private fun resolvePeriod(q: String, ref: LocalDate): Triple<LocalDate, LocalDate, String> {
        return when {
            q.contains("today") -> Triple(ref, ref, "Today")
            q.contains("this week") -> Triple(ref.minusDays(6), ref, "Last 7 Days")
            q.contains("last month") -> {
                val (s, e) = IndianFinancialYear.previousMonthRange(ref)
                Triple(s, e, IndianFinancialYear.formatMonthYear(s))
            }
            q.contains("this year") || q.contains("financial year") || q.contains("fy") -> {
                val fy = IndianFinancialYear.forDate(ref)
                Triple(fy.startDate, fy.endDate, fy.label)
            }
            else -> {
                val (s, e) = IndianFinancialYear.currentMonthRange(ref)
                Triple(s, e, IndianFinancialYear.formatMonthYear(s))
            }
        }
    }
}
