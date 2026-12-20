package com.alphafinance.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.TrendingUp
import androidx.compose.material.icons.rounded.WarningAmber
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.ScrollableTabRow
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.components.BadgeChip
import com.alphafinance.app.ui.components.CategoryDonutChart
import com.alphafinance.app.ui.components.EmptyStateCard
import com.alphafinance.app.ui.components.IncomeExpenseBarChart
import com.alphafinance.app.ui.components.SectionHeader
import com.alphafinance.app.ui.components.SpendingHeatmap
import com.alphafinance.app.ui.components.TrendLineChart
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.GoldAccent
import com.alphafinance.app.ui.theme.IncomeTeal
import com.alphafinance.core.ai.InsightSeverity
import com.alphafinance.core.common.BillCategory
import com.alphafinance.core.common.BudgetPeriod
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.InvestmentType
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.RecurrenceFrequency
import com.alphafinance.core.common.StandardCategories
import com.alphafinance.core.database.SavingsGoalEntity

@Composable
fun InsightsScreen(
    state: AlphaUiState,
    onAddBudget: (String, BudgetPeriod, Money) -> Unit,
    onDeleteBudget: (String) -> Unit,
    onAddGoal: (String, Money, Money, Long) -> Unit,
    onContributeGoal: (SavingsGoalEntity, Money) -> Unit,
    onDeleteGoal: (String) -> Unit,
    onAddBill: (String, BillCategory, Money, Long, RecurrenceFrequency, String) -> Unit,
    onToggleBillPaid: (String, Boolean) -> Unit,
    onDeleteBill: (String) -> Unit,
    onAddInvestment: (String, InvestmentType, String, Double, Money, Money, Int) -> Unit,
    onDeleteInvestment: (String) -> Unit
) {
    val tabs = listOf("Analytics", "Budgets", "Bills & Debt", "Investments", "AI Insights")
    var selectedTab by remember { mutableIntStateOf(0) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Text(
            "Insights & Wealth",
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.padding(horizontal = 16.dp, vertical = 12.dp)
        )
        ScrollableTabRow(selectedTabIndex = selectedTab, edgePadding = 12.dp) {
            tabs.forEachIndexed { idx, title ->
                Tab(selected = selectedTab == idx, onClick = { selectedTab = idx }, text = { Text(title) })
            }
        }
        when (selectedTab) {
            0 -> AnalyticsTab(state)
            1 -> BudgetsGoalsTab(state, onAddBudget, onDeleteBudget, onAddGoal, onContributeGoal, onDeleteGoal)
            2 -> BillsDebtTab(state, onAddBill, onToggleBillPaid, onDeleteBill)
            3 -> InvestmentsTab(state, onAddInvestment, onDeleteInvestment)
            4 -> AiInsightsTab(state)
        }
    }
}

@Composable
private fun AnalyticsTab(state: AlphaUiState) {
    val masked = state.prefs.privacyMasked
    LazyColumn(
        contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 96.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Card(shape = RoundedCornerShape(18.dp)) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("Category Spending (This Month)", style = MaterialTheme.typography.titleMedium)
                    CategoryDonutChart(data = state.summary.expenseByCategory, masked = masked)
                }
            }
        }
        item {
            Card(shape = RoundedCornerShape(18.dp)) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("Income vs Expenses (6 Months)", style = MaterialTheme.typography.titleMedium)
                    IncomeExpenseBarChart(points = state.monthlyBars, masked = masked)
                }
            }
        }
        item {
            Card(shape = RoundedCornerShape(18.dp)) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("28-Day Spending Heatmap", style = MaterialTheme.typography.titleMedium)
                    SpendingHeatmap(dailyTotals = state.dailySpendHeatmap)
                }
            }
        }
        if (state.monthlyBars.size >= 2) {
            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("Net Savings Trajectory", style = MaterialTheme.typography.titleMedium)
                        TrendLineChart(
                            values = state.monthlyBars.map { (it.income - it.expense).toRupeesDouble().toFloat() },
                            lineColor = IncomeTeal
                        )
                    }
                }
            }
        }
        if (state.summary.expenseByMerchant.isNotEmpty()) {
            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("Top Merchants", style = MaterialTheme.typography.titleMedium)
                        state.summary.expenseByMerchant.entries.take(6).forEach { (m, amt) ->
                            Row(modifier = Modifier.fillMaxWidth()) {
                                Text(m, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
                                Text(amt.formatIndian(false, masked = masked), style = MaterialTheme.typography.labelLarge)
                            }
                        }
                    }
                }
            }
        }
        if (state.summary.expenseByMember.isNotEmpty()) {
            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("Member-wise Spending", style = MaterialTheme.typography.titleMedium)
                        state.summary.expenseByMember.entries.forEach { (memId, amt) ->
                            val name = state.memberNames[memId] ?: memId
                            val pct = amt.percentageOf(state.summary.periodExpense) / 100.0
                            Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                                Row(modifier = Modifier.fillMaxWidth()) {
                                    Text(name, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
                                    Text("${amt.formatIndian(false, masked = masked)} (${(pct * 100).toInt()}%)", style = MaterialTheme.typography.labelLarge)
                                }
                                LinearProgressIndicator(
                                    progress = { pct.toFloat().coerceIn(0f, 1f) },
                                    modifier = Modifier.fillMaxWidth().height(6.dp).clip(RoundedCornerShape(3.dp))
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun BudgetsGoalsTab(
    state: AlphaUiState,
    onAddBudget: (String, BudgetPeriod, Money) -> Unit,
    onDeleteBudget: (String) -> Unit,
    onAddGoal: (String, Money, Money, Long) -> Unit,
    onContributeGoal: (SavingsGoalEntity, Money) -> Unit,
    onDeleteGoal: (String) -> Unit
) {
    val masked = state.prefs.privacyMasked
    var showBudgetDlg by remember { mutableStateOf(false) }
    var showGoalDlg by remember { mutableStateOf(false) }

    LazyColumn(
        contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 96.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item { SectionHeader("Category Budgets", "+ Add") { showBudgetDlg = true } }
        if (state.budgetStatuses.isEmpty()) {
            item { EmptyStateCard(title = "No budgets yet", subtitle = "Set daily, weekly, monthly or annual limits.", ctaLabel = "Create Budget") { showBudgetDlg = true } }
        } else {
            items(state.budgetStatuses, key = { it.budget.id }) { item ->
                val color = when {
                    item.percent >= 100 -> ExpenseCoral
                    item.percent >= 80 -> GoldAccent
                    else -> IncomeTeal
                }
                Card(shape = RoundedCornerShape(16.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(item.budget.category, style = MaterialTheme.typography.titleMedium)
                                Text(item.budget.period, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            Text("${item.percent}%", style = MaterialTheme.typography.labelLarge, color = color)
                            IconButton(onClick = { onDeleteBudget(item.budget.id) }) {
                                Icon(Icons.Rounded.Delete, null, tint = MaterialTheme.colorScheme.onSurfaceVariant, modifier = Modifier.size(18.dp))
                            }
                        }
                        LinearProgressIndicator(
                            progress = { (item.percent / 100f).coerceIn(0f, 1f) },
                            modifier = Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)),
                            color = color,
                            trackColor = color.copy(alpha = 0.16f)
                        )
                        Text(
                            "${item.spent.formatIndian(false, masked = masked)} spent of ${item.limit.formatIndian(false, masked = masked)}",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
        }

        item { SectionHeader("Savings Goals", "+ Add") { showGoalDlg = true } }
        if (state.goals.isEmpty()) {
            item { EmptyStateCard(title = "No savings goals", subtitle = "Plan Emergency Fund, Home Downpayment, Education or Vacation.", ctaLabel = "Add Goal") { showGoalDlg = true } }
        } else {
            items(state.goals, key = { it.id }) { goal ->
                val pct = if (goal.targetPaise > 0) ((goal.savedPaise.toDouble() / goal.targetPaise) * 100).toInt() else 0
                Card(shape = RoundedCornerShape(16.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(goal.name, style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
                            BadgeChip("$pct%", IncomeTeal)
                            IconButton(onClick = { onDeleteGoal(goal.id) }) {
                                Icon(Icons.Rounded.Delete, null, modifier = Modifier.size(18.dp))
                            }
                        }
                        LinearProgressIndicator(
                            progress = { (pct / 100f).coerceIn(0f, 1f) },
                            modifier = Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)),
                            color = IncomeTeal
                        )
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                "${Money(goal.savedPaise).formatIndian(false, masked = masked)} / ${Money(goal.targetPaise).formatIndian(false, masked = masked)}",
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.weight(1f)
                            )
                            TextButton(onClick = { onContributeGoal(goal, Money.fromRupees(2_000)) }) {
                                Text("+ ₹2,000")
                            }
                        }
                    }
                }
            }
        }
    }

    if (showBudgetDlg) {
        var category by remember { mutableStateOf("Groceries") }
        var period by remember { mutableStateOf(BudgetPeriod.MONTHLY) }
        var limitStr by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showBudgetDlg = false },
            title = { Text("New Budget Limit") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        StandardCategories.EXPENSE_CATEGORIES.forEach { c ->
                            FilterChip(selected = category == c, onClick = { category = c }, label = { Text(c) })
                        }
                    }
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        BudgetPeriod.entries.forEach { p ->
                            FilterChip(selected = period == p, onClick = { period = p }, label = { Text(p.displayName) })
                        }
                    }
                    OutlinedTextField(value = limitStr, onValueChange = { limitStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Limit (₹)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                }
            },
            confirmButton = {
                val m = Money.parseOrNull(limitStr)
                Button(enabled = m != null && m.isPositive, onClick = { onAddBudget(category, period, m!!); showBudgetDlg = false }) { Text("Save") }
            },
            dismissButton = { TextButton(onClick = { showBudgetDlg = false }) { Text("Cancel") } }
        )
    }

    if (showGoalDlg) {
        var name by remember { mutableStateOf("") }
        var targetStr by remember { mutableStateOf("") }
        var savedStr by remember { mutableStateOf("0") }
        AlertDialog(
            onDismissRequest = { showGoalDlg = false },
            title = { Text("New Savings Goal") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Goal Name") }, singleLine = true)
                    OutlinedTextField(value = targetStr, onValueChange = { targetStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Target (₹)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                    OutlinedTextField(value = savedStr, onValueChange = { savedStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Already Saved (₹)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                }
            },
            confirmButton = {
                val t = Money.parseOrNull(targetStr)
                val s = Money.parseOrNull(savedStr) ?: Money.ZERO
                Button(enabled = name.isNotBlank() && t != null && t.isPositive, onClick = { onAddGoal(name, t!!, s, System.currentTimeMillis() + 180L * 86_400_000L); showGoalDlg = false }) { Text("Create") }
            },
            dismissButton = { TextButton(onClick = { showGoalDlg = false }) { Text("Cancel") } }
        )
    }
}

@Composable
private fun BillsDebtTab(
    state: AlphaUiState,
    onAddBill: (String, BillCategory, Money, Long, RecurrenceFrequency, String) -> Unit,
    onToggleBillPaid: (String, Boolean) -> Unit,
    onDeleteBill: (String) -> Unit
) {
    val masked = state.prefs.privacyMasked
    var showAdd by remember { mutableStateOf(false) }

    LazyColumn(
        contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 96.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        item { SectionHeader("Subscriptions, Bills, EMIs & Loans", "+ Add") { showAdd = true } }
        if (state.bills.isEmpty()) {
            item { EmptyStateCard(title = "No bills or debts tracked", subtitle = "Track rent, electricity, EMIs, insurance, card dues, money lent & borrowed.", ctaLabel = "Add Bill / Loan") { showAdd = true } }
        } else {
            items(state.bills, key = { it.id }) { b ->
                val cat = runCatching { BillCategory.valueOf(b.category) }.getOrDefault(BillCategory.OTHER)
                val due = IndianFinancialYear.formatDisplayDate(IndianFinancialYear.epochMillisToLocalDate(b.dueDateMillis))
                Card(shape = RoundedCornerShape(16.dp)) {
                    Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(b.name, style = MaterialTheme.typography.titleMedium)
                            Text("${cat.displayName} • Due $due • ${b.counterparty}", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            Spacer(Modifier.height(4.dp))
                            BadgeChip(if (b.isPaid) "Paid" else b.frequency, if (b.isPaid) IncomeTeal else GoldAccent)
                        }
                        Column(horizontalAlignment = Alignment.End) {
                            Text(Money(b.amountPaise).formatIndian(false, masked = masked), style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
                            Row {
                                IconButton(onClick = { onToggleBillPaid(b.id, !b.isPaid) }) {
                                    Icon(Icons.Rounded.CheckCircle, null, tint = if (b.isPaid) IncomeTeal else MaterialTheme.colorScheme.outline)
                                }
                                IconButton(onClick = { onDeleteBill(b.id) }) {
                                    Icon(Icons.Rounded.Delete, null, modifier = Modifier.size(18.dp))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showAdd) {
        var name by remember { mutableStateOf("") }
        var cat by remember { mutableStateOf(BillCategory.ELECTRICITY) }
        var amtStr by remember { mutableStateOf("") }
        var party by remember { mutableStateOf("") }
        var freq by remember { mutableStateOf(RecurrenceFrequency.MONTHLY) }
        AlertDialog(
            onDismissRequest = { showAdd = false },
            title = { Text("Add Bill / EMI / Loan") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Name") }, singleLine = true)
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        BillCategory.entries.forEach { c ->
                            FilterChip(selected = cat == c, onClick = { cat = c }, label = { Text(c.displayName) })
                        }
                    }
                    OutlinedTextField(value = amtStr, onValueChange = { amtStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Amount (₹)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                    OutlinedTextField(value = party, onValueChange = { party = it }, label = { Text("Biller / Person") }, singleLine = true)
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        RecurrenceFrequency.entries.forEach { f ->
                            FilterChip(selected = freq == f, onClick = { freq = f }, label = { Text(f.displayName) })
                        }
                    }
                }
            },
            confirmButton = {
                val m = Money.parseOrNull(amtStr)
                Button(enabled = name.isNotBlank() && m != null && m.isPositive, onClick = {
                    onAddBill(name, cat, m!!, System.currentTimeMillis() + 7L * 86_400_000L, freq, party.ifBlank { name })
                    showAdd = false
                }) { Text("Save") }
            },
            dismissButton = { TextButton(onClick = { showAdd = false }) { Text("Cancel") } }
        )
    }
}

@Composable
private fun InvestmentsTab(
    state: AlphaUiState,
    onAddInvestment: (String, InvestmentType, String, Double, Money, Money, Int) -> Unit,
    onDeleteInvestment: (String) -> Unit
) {
    val masked = state.prefs.privacyMasked
    var showAdd by remember { mutableStateOf(false) }
    val gain = state.investmentCurrentTotal - state.investmentCostTotal
    val gainPct = if (state.investmentCostTotal.isPositive) (gain.paise.toDouble() / state.investmentCostTotal.paise) * 100.0 else 0.0

    LazyColumn(
        contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 96.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Card(shape = RoundedCornerShape(18.dp), colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primaryContainer)) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("TOTAL PORTFOLIO VALUE", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.7f))
                    Text(state.investmentCurrentTotal.formatIndian(false, masked = masked), style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold)
                    Text(
                        "Invested: ${state.investmentCostTotal.formatIndian(false, masked = masked)} • P&L: ${gain.formatIndian(false, showSign = true, masked = masked)} (${String.format(java.util.Locale.ENGLISH, "%+.1f", gainPct)}%)",
                        style = MaterialTheme.typography.bodyMedium,
                        color = if (!gain.isNegative) IncomeTeal else ExpenseCoral
                    )
                }
            }
        }
        item { SectionHeader("Holdings (Gold, Stocks, MF, FD, EPF, PPF)", "+ Add") { showAdd = true } }
        if (state.investments.isEmpty()) {
            item { EmptyStateCard(icon = Icons.Rounded.TrendingUp, title = "No holdings yet", subtitle = "Manually track Gold, Silver, Stocks, ETFs, Mutual Funds, FD, EPF & PPF.", ctaLabel = "Add Holding") { showAdd = true } }
        } else {
            items(state.investments, key = { it.id }) { inv ->
                val type = runCatching { InvestmentType.valueOf(inv.type) }.getOrDefault(InvestmentType.OTHER)
                val cur = Money((inv.quantity * inv.currentPricePaise).toLong())
                val cost = Money((inv.quantity * inv.avgBuyPricePaise).toLong())
                val pnl = cur - cost
                Card(shape = RoundedCornerShape(16.dp)) {
                    Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(inv.name, style = MaterialTheme.typography.titleMedium)
                            Text("${type.displayName} • Qty ${inv.quantity} ${if (inv.interestRateBps > 0) "• ${inv.interestRateBps / 100.0}% p.a." else ""}", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Column(horizontalAlignment = Alignment.End) {
                            Text(cur.formatIndian(false, masked = masked), style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
                            Text(pnl.formatIndian(false, showSign = true, masked = masked), style = MaterialTheme.typography.labelMedium, color = if (!pnl.isNegative) IncomeTeal else ExpenseCoral)
                        }
                        IconButton(onClick = { onDeleteInvestment(inv.id) }) {
                            Icon(Icons.Rounded.Delete, null, modifier = Modifier.size(18.dp))
                        }
                    }
                }
            }
        }
    }

    if (showAdd) {
        var name by remember { mutableStateOf("") }
        var type by remember { mutableStateOf(InvestmentType.MUTUAL_FUND) }
        var symbol by remember { mutableStateOf("") }
        var qtyStr by remember { mutableStateOf("1") }
        var buyStr by remember { mutableStateOf("") }
        var curStr by remember { mutableStateOf("") }
        var rateStr by remember { mutableStateOf("0") }
        AlertDialog(
            onDismissRequest = { showAdd = false },
            title = { Text("Add Investment Holding") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Asset Name") }, singleLine = true)
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        InvestmentType.entries.forEach { t ->
                            FilterChip(selected = type == t, onClick = { type = t }, label = { Text(t.displayName) })
                        }
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedTextField(value = qtyStr, onValueChange = { qtyStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Qty/Grams") }, modifier = Modifier.weight(1f), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                        OutlinedTextField(value = rateStr, onValueChange = { rateStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Rate % p.a.") }, modifier = Modifier.weight(1f), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedTextField(value = buyStr, onValueChange = { buyStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Avg Cost ₹") }, modifier = Modifier.weight(1f), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                        OutlinedTextField(value = curStr, onValueChange = { curStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Current ₹") }, modifier = Modifier.weight(1f), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                    }
                    OutlinedTextField(value = symbol, onValueChange = { symbol = it }, label = { Text("Symbol / Folio (optional)") }, singleLine = true)
                }
            },
            confirmButton = {
                val qty = qtyStr.toDoubleOrNull() ?: 1.0
                val buy = Money.parseOrNull(buyStr)
                val cur = Money.parseOrNull(curStr) ?: buy
                val bps = ((rateStr.toDoubleOrNull() ?: 0.0) * 100).toInt()
                Button(enabled = name.isNotBlank() && buy != null && buy.isPositive && qty > 0, onClick = {
                    onAddInvestment(name, type, symbol, qty, buy!!, cur!!, bps)
                    showAdd = false
                }) { Text("Save") }
            },
            dismissButton = { TextButton(onClick = { showAdd = false }) { Text("Cancel") } }
        )
    }
}

@Composable
private fun AiInsightsTab(state: AlphaUiState) {
    val report = state.aiReport
    val masked = state.prefs.privacyMasked
    LazyColumn(
        contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 96.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        if (report == null) {
            item {
                EmptyStateCard(
                    icon = Icons.Rounded.AutoAwesome,
                    title = "AI Needs More Data",
                    subtitle = "Add transactions or import a bank statement to unlock anomaly detection, recurring detection & 90-day cash-flow forecasting."
                )
            }
            return@LazyColumn
        }

        // Forecast Cards
        item { SectionHeader("Cash-Flow Forecast (30 / 60 / 90 Days)") }
        item {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                report.forecasts.forEach { f ->
                    Surface(modifier = Modifier.weight(1f), shape = RoundedCornerShape(14.dp), color = MaterialTheme.colorScheme.surface) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text("${f.horizonDays} Days", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            Text(f.projectedLiquidBalance.formatCompact(masked), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                            Text(
                                f.projectedNetChange.formatCompact(masked),
                                style = MaterialTheme.typography.labelMedium,
                                color = if (!f.projectedNetChange.isNegative) IncomeTeal else ExpenseCoral
                            )
                        }
                    }
                }
            }
        }

        // Smart Insights
        if (report.insights.isNotEmpty()) {
            item { SectionHeader("Personalized Financial Insights") }
            items(report.insights, key = { it.id }) { ins ->
                val color = when (ins.severity) {
                    InsightSeverity.POSITIVE -> IncomeTeal
                    InsightSeverity.CRITICAL -> ExpenseCoral
                    InsightSeverity.WARNING -> GoldAccent
                    InsightSeverity.INFO -> MaterialTheme.colorScheme.tertiary
                }
                Card(shape = RoundedCornerShape(16.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Icon(if (ins.severity == InsightSeverity.POSITIVE) Icons.Rounded.CheckCircle else Icons.Rounded.WarningAmber, null, tint = color, modifier = Modifier.size(18.dp))
                            Text(ins.title, style = MaterialTheme.typography.titleMedium)
                        }
                        Text(ins.description, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        ins.potentialSavings?.let {
                            BadgeChip("Potential saving: ${it.formatIndian(false, masked = masked)}", IncomeTeal)
                        }
                    }
                }
            }
        }

        // Recurring Expenses Detected
        if (report.recurringExpenses.isNotEmpty()) {
            item { SectionHeader("Auto-Detected Recurring Expenses") }
            items(report.recurringExpenses, key = { "${it.merchant}_${it.frequency}" }) { rec ->
                Surface(modifier = Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp), color = MaterialTheme.colorScheme.surface) {
                    Row(modifier = Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(rec.merchant, style = MaterialTheme.typography.titleMedium)
                            Text("${rec.frequency.displayName} • Annual ~${rec.annualizedCost.formatIndian(false, masked = masked)}", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Text(rec.averageAmount.formatIndian(false, masked = masked), style = MaterialTheme.typography.labelLarge)
                    }
                }
            }
        }
    }
}
