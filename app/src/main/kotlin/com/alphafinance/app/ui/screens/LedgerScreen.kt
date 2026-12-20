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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CallSplit
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.History
import androidx.compose.material.icons.rounded.Replay
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.components.EmptyStateCard
import com.alphafinance.app.ui.components.TransactionRow
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.StandardCategories
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.database.AuditLogEntity
import com.alphafinance.core.ledger.JournalEntry
import kotlinx.coroutines.flow.Flow

@Composable
fun LedgerScreen(
    state: AlphaUiState,
    onExport: (String) -> Unit,
    onSelectEntry: (JournalEntry) -> Unit,
    onCreateSplitExpense: (fromAccId: String, title: String, allocations: List<Pair<String, Money>>, method: PaymentMethod) -> Unit
) {
    var search by remember { mutableStateOf("") }
    var filterKind by remember { mutableStateOf<TransactionKind?>(null) }
    var filterReviewOnly by remember { mutableStateOf(false) }
    var showExportMenu by remember { mutableStateOf(false) }
    var showSplitDialog by remember { mutableStateOf(false) }

    val filtered = remember(state.entries, search, filterKind, filterReviewOnly) {
        state.entries.filter { e ->
            val matchesSearch = search.isBlank() ||
                e.title.contains(search, true) ||
                e.merchant.contains(search, true) ||
                e.primaryCategory.contains(search, true) ||
                e.referenceId.contains(search, true) ||
                e.tags.any { it.contains(search, true) }
            val matchesKind = filterKind == null || e.kind == filterKind
            val matchesReview = !filterReviewOnly || e.reconciliationStatus != ReconciliationStatus.RECONCILED
            matchesSearch && matchesKind && matchesReview
        }
    }

    val grouped = remember(filtered) {
        filtered.groupBy { IndianFinancialYear.epochMillisToLocalDate(it.timestampMillis) }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(start = 16.dp, end = 8.dp, top = 12.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text("Double-Entry Ledger", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                Text("${filtered.size} balanced journal entries", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            IconButton(onClick = { showSplitDialog = true }) {
                Icon(Icons.Rounded.CallSplit, contentDescription = "Split expense")
            }
            IconButton(onClick = { showExportMenu = true }) {
                Icon(Icons.Rounded.Download, contentDescription = "Export report")
                DropdownMenu(expanded = showExportMenu, onDismissRequest = { showExportMenu = false }) {
                    DropdownMenuItem(text = { Text("Export PDF Report") }, onClick = { showExportMenu = false; onExport("pdf") })
                    DropdownMenuItem(text = { Text("Export Excel (.xlsx)") }, onClick = { showExportMenu = false; onExport("xlsx") })
                    DropdownMenuItem(text = { Text("Export CSV (UTF-8)") }, onClick = { showExportMenu = false; onExport("csv") })
                }
            }
        }

        OutlinedTextField(
            value = search,
            onValueChange = { search = it },
            leadingIcon = { Icon(Icons.Rounded.Search, null) },
            placeholder = { Text("Search merchant, category, UTR, tag...") },
            singleLine = true,
            shape = RoundedCornerShape(14.dp),
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 8.dp)
        )

        Row(
            modifier = Modifier
                .fillMaxWidth()
                .horizontalScroll(rememberScrollState())
                .padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            FilterChip(selected = filterKind == null && !filterReviewOnly, onClick = { filterKind = null; filterReviewOnly = false }, label = { Text("All") })
            FilterChip(selected = filterKind == TransactionKind.EXPENSE, onClick = { filterKind = if (filterKind == TransactionKind.EXPENSE) null else TransactionKind.EXPENSE }, label = { Text("Expenses") })
            FilterChip(selected = filterKind == TransactionKind.INCOME, onClick = { filterKind = if (filterKind == TransactionKind.INCOME) null else TransactionKind.INCOME }, label = { Text("Income") })
            FilterChip(selected = filterKind == TransactionKind.CASH_WITHDRAWAL, onClick = { filterKind = if (filterKind == TransactionKind.CASH_WITHDRAWAL) null else TransactionKind.CASH_WITHDRAWAL }, label = { Text("ATM Cash") })
            FilterChip(selected = filterKind == TransactionKind.TRANSFER, onClick = { filterKind = if (filterKind == TransactionKind.TRANSFER) null else TransactionKind.TRANSFER }, label = { Text("Transfers") })
            FilterChip(selected = filterReviewOnly, onClick = { filterReviewOnly = !filterReviewOnly }, label = { Text("Unreconciled") })
        }

        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 96.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            if (filtered.isEmpty()) {
                item {
                    EmptyStateCard(
                        title = "No matching entries",
                        subtitle = "Try clearing filters or import a bank statement / UPI screenshot."
                    )
                }
            } else {
                grouped.forEach { (date, list) ->
                    item(key = "hdr_$date") {
                        Text(
                            IndianFinancialYear.formatDisplayDate(date),
                            style = MaterialTheme.typography.labelLarge,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(top = 6.dp, bottom = 2.dp)
                        )
                    }
                    items(list, key = { it.id }) { entry ->
                        TransactionRow(
                            entry = entry,
                            memberName = entry.memberId?.let { state.memberNames[it] },
                            masked = state.prefs.privacyMasked,
                            onClick = { onSelectEntry(entry) }
                        )
                    }
                }
            }
        }
    }

    if (showSplitDialog) {
        SplitExpenseDialog(
            state = state,
            onDismiss = { showSplitDialog = false },
            onSave = { fromAccId, title, allocs, method ->
                onCreateSplitExpense(fromAccId, title, allocs, method)
                showSplitDialog = false
            }
        )
    }
}

@Composable
private fun SplitExpenseDialog(
    state: AlphaUiState,
    onDismiss: () -> Unit,
    onSave: (String, String, List<Pair<String, Money>>, PaymentMethod) -> Unit
) {
    val payAccounts = state.accounts.filter {
        it.type in setOf(AccountType.BANK_SAVINGS, AccountType.CASH_IN_HAND, AccountType.CREDIT_CARD, AccountType.UPI_WALLET)
    }
    var title by remember { mutableStateOf("Supermarket Bill") }
    var cat1 by remember { mutableStateOf("Groceries") }
    var amt1 by remember { mutableStateOf("") }
    var cat2 by remember { mutableStateOf("Personal Care") }
    var amt2 by remember { mutableStateOf("") }
    var accId by remember { mutableStateOf(payAccounts.firstOrNull()?.id.orEmpty()) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Split Expense (Multi-Line Journal)") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(value = title, onValueChange = { title = it }, label = { Text("Title / Merchant") }, singleLine = true)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = cat1, onValueChange = { cat1 = it }, label = { Text("Category 1") }, modifier = Modifier.weight(1f), singleLine = true)
                    OutlinedTextField(value = amt1, onValueChange = { amt1 = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("₹ Amount") }, modifier = Modifier.weight(1f), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = cat2, onValueChange = { cat2 = it }, label = { Text("Category 2") }, modifier = Modifier.weight(1f), singleLine = true)
                    OutlinedTextField(value = amt2, onValueChange = { amt2 = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("₹ Amount") }, modifier = Modifier.weight(1f), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                }
                Text("Pay From:", style = MaterialTheme.typography.labelLarge)
                Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    payAccounts.forEach { acc ->
                        FilterChip(selected = accId == acc.id, onClick = { accId = acc.id }, label = { Text(acc.name) })
                    }
                }
            }
        },
        confirmButton = {
            val m1 = Money.parseOrNull(amt1)
            val m2 = Money.parseOrNull(amt2)
            Button(
                enabled = accId.isNotBlank() && m1 != null && m1.isPositive && m2 != null && m2.isPositive,
                onClick = { onSave(accId, title.ifBlank { "Split Expense" }, listOf(cat1 to m1!!, cat2 to m2!!), PaymentMethod.UPI) }
            ) { Text("Save Split") }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Cancel") } }
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TransactionDetailSheet(
    entry: JournalEntry,
    accountNames: Map<String, String>,
    auditFlow: Flow<List<AuditLogEntity>>,
    onDismiss: () -> Unit,
    onUpdate: (title: String, merchant: String, category: String, amount: Money, notes: String, tags: List<String>) -> Unit,
    onReconcile: () -> Unit,
    onRefund: (Money) -> Unit,
    onReverse: (String) -> Unit,
    onDelete: () -> Unit
) {
    val auditLogs by auditFlow.collectAsState(initial = emptyList())
    var editTitle by remember { mutableStateOf(entry.title) }
    var editMerchant by remember { mutableStateOf(entry.merchant) }
    var editCategory by remember { mutableStateOf(entry.primaryCategory) }
    var editAmount by remember { mutableStateOf(entry.amount.toRupeesBigDecimal().toPlainString()) }
    var editNotes by remember { mutableStateOf(entry.notes) }
    var editTags by remember { mutableStateOf(entry.tags.joinToString(", ")) }
    var showAudit by remember { mutableStateOf(false) }

    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp)
                .padding(bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(entry.kind.displayName, style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.primary)
                    Text(entry.amount.formatIndian(), style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold)
                }
                IconButton(onClick = { showAudit = !showAudit }) {
                    Icon(Icons.Rounded.History, contentDescription = "Audit trail")
                }
                IconButton(onClick = { onDelete(); onDismiss() }) {
                    Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = MaterialTheme.colorScheme.error)
                }
            }

            if (showAudit) {
                Surface(shape = RoundedCornerShape(12.dp), color = MaterialTheme.colorScheme.surfaceVariant) {
                    Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text("Tamper-Evident Audit Trail (SHA-256)", style = MaterialTheme.typography.labelLarge)
                        if (auditLogs.isEmpty()) {
                            Text("No audit records yet", style = MaterialTheme.typography.bodyMedium)
                        } else {
                            auditLogs.forEach { log ->
                                Text("${log.action}: ${log.summary}", style = MaterialTheme.typography.bodyMedium)
                                Text("Hash: ${log.recordHash.take(20)}…", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                        }
                    }
                }
            }

            // Double-entry postings display
            Surface(shape = RoundedCornerShape(12.dp), color = MaterialTheme.colorScheme.surfaceVariant) {
                Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text("Double-Entry Postings (Balanced)", style = MaterialTheme.typography.labelLarge)
                    entry.lines.forEach { line ->
                        val accName = accountNames[line.accountId] ?: line.accountId
                        val side = if (line.debit.isPositive) "Dr ${line.debit.formatIndian()}" else "Cr ${line.credit.formatIndian()}"
                        Row(modifier = Modifier.fillMaxWidth()) {
                            Text(accName, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium)
                            Text(side, style = MaterialTheme.typography.labelLarge)
                        }
                    }
                }
            }

            OutlinedTextField(value = editMerchant, onValueChange = { editMerchant = it }, label = { Text("Merchant") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = editAmount, onValueChange = { editAmount = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Amount (₹)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = editNotes, onValueChange = { editNotes = it }, label = { Text("Notes") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = editTags, onValueChange = { editTags = it }, label = { Text("Tags") }, singleLine = true, modifier = Modifier.fillMaxWidth())

            if (entry.kind == TransactionKind.EXPENSE || entry.kind == TransactionKind.INCOME) {
                val cats = if (entry.kind == TransactionKind.INCOME) StandardCategories.INCOME_CATEGORIES else StandardCategories.EXPENSE_CATEGORIES
                Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    cats.forEach { c ->
                        FilterChip(selected = editCategory == c, onClick = { editCategory = c }, label = { Text(c) })
                    }
                }
            }

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { onReconcile(); onDismiss() }, modifier = Modifier.weight(1f)) {
                    Icon(Icons.Rounded.CheckCircle, null)
                    Spacer(Modifier.width(4.dp))
                    Text("Reconcile")
                }
                if (entry.kind == TransactionKind.EXPENSE) {
                    OutlinedButton(onClick = { onRefund(entry.amount); onDismiss() }, modifier = Modifier.weight(1f)) {
                        Icon(Icons.Rounded.Replay, null)
                        Spacer(Modifier.width(4.dp))
                        Text("Refund")
                    }
                }
            }

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { onReverse("User-initiated reversal"); onDismiss() }, modifier = Modifier.weight(1f)) {
                    Text("Reverse Entry")
                }
                Button(
                    onClick = {
                        val amt = Money.parseOrNull(editAmount) ?: entry.amount
                        val tags = editTags.split(",").map { it.trim() }.filter { it.isNotEmpty() }
                        onUpdate(editTitle.ifBlank { editMerchant }, editMerchant, editCategory, amt, editNotes, tags)
                        onDismiss()
                    },
                    modifier = Modifier.weight(1f)
                ) { Text("Save Changes") }
            }
        }
    }
}
