package com.alphafinance.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalance
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.CreditCard
import androidx.compose.material.icons.rounded.DashboardCustomize
import androidx.compose.material.icons.rounded.DocumentScanner
import androidx.compose.material.icons.rounded.TrendingUp
import androidx.compose.material.icons.rounded.Visibility
import androidx.compose.material.icons.rounded.VisibilityOff
import androidx.compose.material.icons.rounded.WarningAmber
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.components.EmptyStateCard
import com.alphafinance.app.ui.components.SectionHeader
import com.alphafinance.app.ui.components.TransactionRow
import com.alphafinance.app.ui.theme.EmeraldDeep
import com.alphafinance.app.ui.theme.EmeraldPrimary
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.GoldAccent
import com.alphafinance.app.ui.theme.GoldSoft
import com.alphafinance.app.ui.theme.IncomeTeal
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.ledger.JournalEntry

private val DASHBOARD_CARDS = listOf(
    "cash_grid" to "Balances (Cash / Bank / Cards)",
    "quick_actions" to "Quick Action Bar",
    "ai_insight" to "AI Smart Insight Banner",
    "budgets" to "Budget Alerts",
    "bills" to "Upcoming Bills",
    "recent" to "Recent Transactions"
)

@Composable
fun HomeScreen(
    state: AlphaUiState,
    onSwitchWorkspace: (String, Boolean) -> Unit,
    onToggleMask: () -> Unit,
    onToggleCard: (String) -> Unit,
    onQuickAdd: (TransactionKind) -> Unit,
    onOpenImport: () -> Unit,
    onOpenAssistant: () -> Unit,
    onOpenCash: () -> Unit,
    onOpenLedger: () -> Unit,
    onOpenInsights: () -> Unit,
    onSelectEntry: (JournalEntry) -> Unit
) {
    val masked = state.prefs.privacyMasked
    val hidden = state.prefs.hiddenDashboardCards
    var showCustomize by remember { mutableStateOf(false) }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background),
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 96.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        // Header + Workspace Switcher
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        "Alpha Finance",
                        style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        "${state.activeWorkspaceName} • ${state.fyLabel}",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                IconButton(onClick = onToggleMask) {
                    Icon(
                        if (masked) Icons.Rounded.VisibilityOff else Icons.Rounded.Visibility,
                        contentDescription = if (masked) "Show amounts" else "Hide amounts"
                    )
                }
                IconButton(onClick = { showCustomize = true }) {
                    Icon(Icons.Rounded.DashboardCustomize, contentDescription = "Customize dashboard")
                }
            }
            Spacer(Modifier.height(6.dp))
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                state.workspaces.forEach { ws ->
                    FilterChip(
                        selected = !state.combinedView && state.activeWorkspaceId == ws.id,
                        onClick = { onSwitchWorkspace(ws.id, false) },
                        label = { Text(ws.name) }
                    )
                }
                if (state.workspaces.size > 1) {
                    FilterChip(
                        selected = state.combinedView,
                        onClick = { onSwitchWorkspace(state.activeWorkspaceId, true) },
                        label = { Text("All Combined") }
                    )
                }
            }
        }

        // Net Worth Hero Card
        item {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(24.dp))
                    .background(Brush.linearGradient(listOf(EmeraldDeep, EmeraldPrimary)))
                    .padding(20.dp)
            ) {
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            "TOTAL NET WORTH",
                            style = MaterialTheme.typography.labelMedium,
                            color = Color.White.copy(alpha = 0.78f),
                            modifier = Modifier.weight(1f)
                        )
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(20.dp))
                                .background(Color.White.copy(alpha = 0.16f))
                                .padding(horizontal = 10.dp, vertical = 4.dp)
                        ) {
                            Text(
                                "Savings ${state.summary.savingsRatePercent.toInt()}%",
                                style = MaterialTheme.typography.labelMedium,
                                color = GoldSoft
                            )
                        }
                    }
                    val totalNetWorthWithInvestments = state.summary.netWorth +
                        (state.investmentCurrentTotal - state.summary.investmentAssets).let { if (it.isPositive) it else Money.ZERO }
                    Text(
                        totalNetWorthWithInvestments.formatIndian(showDecimals = false, masked = masked),
                        style = MaterialTheme.typography.headlineLarge,
                        color = Color.White
                    )
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        HeroMiniMetric("Income (Mo)", state.summary.periodIncome.formatCompact(masked), Color(0xFF7BE3C6), Modifier.weight(1f))
                        HeroMiniMetric("Expenses (Mo)", state.summary.periodExpense.formatCompact(masked), Color(0xFFFFB4A2), Modifier.weight(1f))
                        HeroMiniMetric("Savings", state.summary.netSavings.formatCompact(masked), GoldSoft, Modifier.weight(1f))
                    }
                }
            }
        }

        // Quick Actions Bar
        if ("quick_actions" !in hidden) {
            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    QuickActionButton(Icons.Rounded.Add, "Add", Modifier.weight(1f)) { onQuickAdd(TransactionKind.EXPENSE) }
                    QuickActionButton(Icons.Rounded.DocumentScanner, "Scan/Import", Modifier.weight(1f), onOpenImport)
                    QuickActionButton(Icons.Rounded.AccountBalanceWallet, "Cash", Modifier.weight(1f), onOpenCash)
                    QuickActionButton(Icons.Rounded.AutoAwesome, "Ask AI", Modifier.weight(1f), onOpenAssistant)
                }
            }
        }

        // Balances 2x2 Grid
        if ("cash_grid" !in hidden) {
            item {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        BalanceTile(
                            title = "Cash in Hand",
                            amount = state.summary.cashInHand,
                            icon = Icons.Rounded.AccountBalanceWallet,
                            tint = EmeraldPrimary,
                            masked = masked,
                            modifier = Modifier.weight(1f),
                            onClick = onOpenCash
                        )
                        BalanceTile(
                            title = "Bank & UPI",
                            amount = state.summary.bankAndUpiBalance,
                            icon = Icons.Rounded.AccountBalance,
                            tint = MaterialTheme.colorScheme.tertiary,
                            masked = masked,
                            modifier = Modifier.weight(1f),
                            onClick = onOpenLedger
                        )
                    }
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        BalanceTile(
                            title = "Credit Card Due",
                            amount = state.summary.creditCardOutstanding,
                            icon = Icons.Rounded.CreditCard,
                            tint = ExpenseCoral,
                            masked = masked,
                            modifier = Modifier.weight(1f),
                            onClick = onOpenLedger
                        )
                        BalanceTile(
                            title = "Investments",
                            amount = if (state.investmentCurrentTotal.isPositive) state.investmentCurrentTotal else state.summary.investmentAssets,
                            icon = Icons.Rounded.TrendingUp,
                            tint = GoldAccent,
                            masked = masked,
                            modifier = Modifier.weight(1f),
                            onClick = onOpenInsights
                        )
                    }
                }
            }
        }

        // AI Smart Insight Banner
        if ("ai_insight" !in hidden) {
            val topInsight = state.aiReport?.insights?.firstOrNull()
            if (topInsight != null) {
                item {
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable(onClick = onOpenInsights),
                        shape = RoundedCornerShape(18.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primaryContainer)
                    ) {
                        Row(
                            modifier = Modifier.padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(40.dp)
                                    .clip(CircleShape)
                                    .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.16f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Rounded.AutoAwesome, null, tint = MaterialTheme.colorScheme.primary)
                            }
                            Column(modifier = Modifier.weight(1f)) {
                                Text(topInsight.title, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onPrimaryContainer)
                                Text(topInsight.description, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.85f), maxLines = 2)
                            }
                        }
                    }
                }
            }
        }

        // Budget Alerts
        if ("budgets" !in hidden && state.budgetStatuses.isNotEmpty()) {
            item {
                SectionHeader("Budget Pulse", "See all", onOpenInsights)
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    state.budgetStatuses.sortedByDescending { it.percent }.take(3).forEach { b ->
                        val color = when {
                            b.percent >= 100 -> ExpenseCoral
                            b.percent >= 80 -> GoldAccent
                            else -> IncomeTeal
                        }
                        Surface(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(14.dp),
                            color = MaterialTheme.colorScheme.surface
                        ) {
                            Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Text(b.budget.category, style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
                                    Text(
                                        "${b.spent.formatCompact(masked)} / ${b.limit.formatCompact(masked)} (${b.percent}%)",
                                        style = MaterialTheme.typography.labelMedium,
                                        color = color
                                    )
                                }
                                LinearProgressIndicator(
                                    progress = { (b.percent / 100f).coerceIn(0f, 1f) },
                                    modifier = Modifier.fillMaxWidth().height(7.dp).clip(RoundedCornerShape(4.dp)),
                                    color = color,
                                    trackColor = color.copy(alpha = 0.16f)
                                )
                            }
                        }
                    }
                }
            }
        }

        // Upcoming Bills
        if ("bills" !in hidden) {
            val unpaid = state.bills.filter { !it.isPaid }.take(3)
            if (unpaid.isNotEmpty()) {
                item {
                    SectionHeader("Upcoming Bills & EMIs", "Manage", onOpenInsights)
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        unpaid.forEach { bill ->
                            val due = IndianFinancialYear.formatShortDate(IndianFinancialYear.epochMillisToLocalDate(bill.dueDateMillis))
                            Surface(
                                modifier = Modifier.fillMaxWidth().clickable(onClick = onOpenInsights),
                                shape = RoundedCornerShape(14.dp),
                                color = MaterialTheme.colorScheme.surface
                            ) {
                                Row(
                                    modifier = Modifier.padding(12.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Icon(Icons.Rounded.WarningAmber, null, tint = GoldAccent, modifier = Modifier.size(20.dp))
                                    Spacer(Modifier.width(10.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(bill.name, style = MaterialTheme.typography.titleMedium)
                                        Text("Due $due • ${bill.counterparty}", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                    }
                                    Text(Money(bill.amountPaise).formatIndian(false, masked = masked), style = MaterialTheme.typography.labelLarge)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Recent Transactions
        if ("recent" !in hidden) {
            item {
                SectionHeader("Recent Transactions", "View Ledger", onOpenLedger)
            }
            if (state.entries.isEmpty()) {
                item {
                    EmptyStateCard(
                        title = "Start Your Double-Entry Ledger",
                        subtitle = "Tap + to record an expense/income or Scan/Import a bank statement or UPI screenshot.",
                        ctaLabel = "Add First Entry",
                        onCta = { onQuickAdd(TransactionKind.EXPENSE) }
                    )
                }
            } else {
                items(state.entries.take(6), key = { it.id }) { entry ->
                    TransactionRow(
                        entry = entry,
                        memberName = entry.memberId?.let { state.memberNames[it] },
                        masked = masked,
                        onClick = { onSelectEntry(entry) }
                    )
                }
            }
        }
    }

    if (showCustomize) {
        AlertDialog(
            onDismissRequest = { showCustomize = false },
            title = { Text("Customize Dashboard") },
            text = {
                Column {
                    DASHBOARD_CARDS.forEach { (key, label) ->
                        val visible = key !in hidden
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { onToggleCard(key) }
                                .padding(vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Checkbox(checked = visible, onCheckedChange = { onToggleCard(key) })
                            Text(label, style = MaterialTheme.typography.bodyLarge)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showCustomize = false }) { Text("Done") }
            }
        )
    }
}

@Composable
private fun HeroMiniMetric(label: String, value: String, valueColor: Color, modifier: Modifier) {
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(14.dp))
            .background(Color.White.copy(alpha = 0.11f))
            .padding(10.dp)
    ) {
        Column {
            Text(label, style = MaterialTheme.typography.labelMedium, color = Color.White.copy(alpha = 0.72f))
            Spacer(Modifier.height(2.dp))
            Text(value, style = MaterialTheme.typography.labelLarge, color = valueColor, fontWeight = FontWeight.Bold, maxLines = 1)
        }
    }
}

@Composable
private fun QuickActionButton(
    icon: ImageVector,
    label: String,
    modifier: Modifier = Modifier,
    onClick: () -> Unit
) {
    Surface(
        modifier = modifier
            .clip(RoundedCornerShape(16.dp))
            .clickable(onClick = onClick),
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp
    ) {
        Column(
            modifier = Modifier.padding(vertical = 12.dp, horizontal = 4.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(36.dp)
                    .clip(CircleShape)
                    .background(MaterialTheme.colorScheme.primaryContainer),
                contentAlignment = Alignment.Center
            ) {
                Icon(icon, contentDescription = label, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(19.dp))
            }
            Text(label, style = MaterialTheme.typography.labelMedium, maxLines = 1)
        }
    }
}

@Composable
private fun BalanceTile(
    title: String,
    amount: Money,
    icon: ImageVector,
    tint: Color,
    masked: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit
) {
    Surface(
        modifier = modifier
            .clip(RoundedCornerShape(18.dp))
            .clickable(onClick = onClick),
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp
    ) {
        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier
                        .size(30.dp)
                        .clip(CircleShape)
                        .background(tint.copy(alpha = 0.14f)),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(icon, contentDescription = null, tint = tint, modifier = Modifier.size(17.dp))
                }
                Spacer(Modifier.width(8.dp))
                Text(title, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
            }
            Text(
                amount.formatIndian(showDecimals = false, masked = masked),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold
            )
        }
    }
}
