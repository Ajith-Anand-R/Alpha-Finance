package com.alphafinance.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.components.EmptyStateCard
import com.alphafinance.app.ui.components.SectionHeader
import com.alphafinance.app.ui.components.TransactionRow
import com.alphafinance.app.ui.theme.EmeraldDeep
import com.alphafinance.app.ui.theme.EmeraldPrimary
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.ledger.JournalEntry

@Composable
fun CashManagementScreen(
    state: AlphaUiState,
    onQuickCashAction: (TransactionKind) -> Unit,
    onSelectEntry: (JournalEntry) -> Unit,
    onBack: () -> Unit
) {
    val cashAccountIds = state.accounts.filter { it.isDefaultCash }.map { it.id }.toSet()
    val cashEntries = state.entries.filter { e -> e.lines.any { it.accountId in cashAccountIds } }
    val masked = state.prefs.privacyMasked

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Surface(tonalElevation = 2.dp) {
            Row(modifier = Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Back") }
                Text("Cash Management", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
            }
        }

        LazyColumn(
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(22.dp))
                        .background(Brush.linearGradient(listOf(EmeraldDeep, EmeraldPrimary)))
                        .padding(20.dp)
                ) {
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text("REMAINING CASH IN HAND", style = MaterialTheme.typography.labelMedium, color = Color.White.copy(alpha = 0.78f))
                        Text(
                            state.summary.cashInHand.formatIndian(masked = masked),
                            style = MaterialTheme.typography.headlineLarge,
                            color = Color.White
                        )
                        Text(
                            "Maintained automatically via double-entry ledger. ATM withdrawals transfer Bank → Cash without double-counting as expenses.",
                            style = MaterialTheme.typography.bodyMedium,
                            color = Color.White.copy(alpha = 0.85f)
                        )
                    }
                }
            }

            item {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Button(onClick = { onQuickCashAction(TransactionKind.CASH_WITHDRAWAL) }, modifier = Modifier.weight(1f)) {
                            Text("ATM Withdrawal")
                        }
                        OutlinedButton(onClick = { onQuickCashAction(TransactionKind.CASH_DEPOSIT) }, modifier = Modifier.weight(1f)) {
                            Text("Cash Deposit")
                        }
                    }
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedButton(onClick = { onQuickCashAction(TransactionKind.EXPENSE) }, modifier = Modifier.weight(1f)) {
                            Text("Cash Expense")
                        }
                        OutlinedButton(onClick = { onQuickCashAction(TransactionKind.INCOME) }, modifier = Modifier.weight(1f)) {
                            Text("Cash Income")
                        }
                    }
                }
            }

            item { SectionHeader("Cash Ledger (${cashEntries.size} entries)") }
            if (cashEntries.isEmpty()) {
                item {
                    EmptyStateCard(
                        icon = Icons.Rounded.AccountBalanceWallet,
                        title = "No cash movements yet",
                        subtitle = "Record an opening balance, ATM withdrawal, or cash expense."
                    )
                }
            } else {
                items(cashEntries, key = { it.id }) { entry ->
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
}
