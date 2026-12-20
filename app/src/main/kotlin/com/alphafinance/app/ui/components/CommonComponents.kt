package com.alphafinance.app.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.ArrowUpward
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.CreditCard
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material.icons.rounded.Replay
import androidx.compose.material.icons.rounded.SwapHoriz
import androidx.compose.material.icons.rounded.WarningAmber
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.GoldAccent
import com.alphafinance.app.ui.theme.IncomeTeal
import com.alphafinance.core.ai.TransactionCategorizer
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.StandardCategories
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.database.FamilyMemberEntity
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.LedgerAccount

@Composable
fun SectionHeader(
    title: String,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(title, style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
        if (actionLabel != null && onAction != null) {
            Text(
                actionLabel,
                style = MaterialTheme.typography.labelLarge,
                color = MaterialTheme.colorScheme.primary,
                modifier = Modifier
                    .clip(RoundedCornerShape(8.dp))
                    .clickable(onClick = onAction)
                    .padding(horizontal = 8.dp, vertical = 4.dp)
            )
        }
    }
}

@Composable
fun TransactionRow(
    entry: JournalEntry,
    memberName: String?,
    masked: Boolean,
    onClick: () -> Unit
) {
    val isIncome = entry.kind == TransactionKind.INCOME || entry.kind == TransactionKind.REFUND
    val isTransfer = entry.kind in setOf(
        TransactionKind.TRANSFER,
        TransactionKind.CASH_WITHDRAWAL,
        TransactionKind.CASH_DEPOSIT,
        TransactionKind.CREDIT_CARD_PAYMENT,
        TransactionKind.OPENING_BALANCE
    )
    val icon: ImageVector = when (entry.kind) {
        TransactionKind.INCOME -> Icons.Rounded.ArrowDownward
        TransactionKind.REFUND -> Icons.Rounded.Replay
        TransactionKind.CASH_WITHDRAWAL, TransactionKind.CASH_DEPOSIT -> Icons.Rounded.AccountBalanceWallet
        TransactionKind.CREDIT_CARD_PAYMENT -> Icons.Rounded.CreditCard
        TransactionKind.TRANSFER, TransactionKind.OPENING_BALANCE -> Icons.Rounded.SwapHoriz
        else -> Icons.Rounded.ArrowUpward
    }
    val tint = when {
        isIncome -> IncomeTeal
        isTransfer -> MaterialTheme.colorScheme.tertiary
        else -> ExpenseCoral
    }
    val dateStr = IndianFinancialYear.formatShortDate(IndianFinancialYear.epochMillisToLocalDate(entry.timestampMillis))

    Surface(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .clickable(onClick = onClick),
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 11.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(tint.copy(alpha = 0.13f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(icon, contentDescription = null, tint = tint, modifier = Modifier.size(20.dp))
            }
            Spacer(Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    entry.merchant.ifBlank { entry.title },
                    style = MaterialTheme.typography.titleMedium,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        "${entry.primaryCategory} • ${entry.paymentMethod.displayName} • $dateStr",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false)
                    )
                    if (memberName != null && memberName != "Self") {
                        BadgeChip(memberName, MaterialTheme.colorScheme.primary)
                    }
                    when (entry.reconciliationStatus) {
                        ReconciliationStatus.RECONCILED -> Icon(
                            Icons.Rounded.CheckCircle,
                            contentDescription = "Reconciled",
                            tint = IncomeTeal,
                            modifier = Modifier.size(13.dp)
                        )
                        ReconciliationStatus.UNCERTAIN, ReconciliationStatus.DUPLICATE_FLAGGED -> Icon(
                            Icons.Rounded.WarningAmber,
                            contentDescription = "Review needed",
                            tint = GoldAccent,
                            modifier = Modifier.size(13.dp)
                        )
                        else -> Unit
                    }
                }
            }
            Spacer(Modifier.width(8.dp))
            val prefix = when {
                isIncome -> "+"
                isTransfer -> ""
                else -> "-"
            }
            Text(
                text = if (masked) "₹ ••••" else "$prefix${entry.amount.formatIndian(false)}",
                style = MaterialTheme.typography.labelLarge,
                color = tint,
                fontWeight = FontWeight.Bold
            )
        }
    }
}

@Composable
fun BadgeChip(text: String, color: Color) {
    Box(
        modifier = Modifier
            .clip(RoundedCornerShape(6.dp))
            .background(color.copy(alpha = 0.14f))
            .padding(horizontal = 6.dp, vertical = 2.dp)
    ) {
        Text(text, style = MaterialTheme.typography.labelMedium, color = color, maxLines = 1)
    }
}

@Composable
fun EmptyStateCard(
    icon: ImageVector = Icons.Rounded.ReceiptLong,
    title: String,
    subtitle: String,
    ctaLabel: String? = null,
    onCta: (() -> Unit)? = null
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Box(
                modifier = Modifier
                    .size(52.dp)
                    .clip(CircleShape)
                    .background(MaterialTheme.colorScheme.primaryContainer),
                contentAlignment = Alignment.Center
            ) {
                Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
            }
            Spacer(Modifier.height(12.dp))
            Text(title, style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(4.dp))
            Text(subtitle, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            if (ctaLabel != null && onCta != null) {
                Spacer(Modifier.height(14.dp))
                Button(onClick = onCta) { Text(ctaLabel) }
            }
        }
    }
}

/**
 * Global Quick Add Bottom Sheet supporting Expense, Income, ATM Cash Withdrawal,
 * Cash Deposit, Internal Transfer, and Credit Card Bill Payment — with live
 * on-device AI category suggestions as the user types the merchant!
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun QuickAddTransactionSheet(
    accounts: List<LedgerAccount>,
    members: List<FamilyMemberEntity>,
    learnedMappings: Map<String, String>,
    initialKind: TransactionKind = TransactionKind.EXPENSE,
    onDismiss: () -> Unit,
    onSaveExpense: (amount: Money, fromAccId: String, category: String, merchant: String, method: PaymentMethod, notes: String, tags: List<String>, memberId: String?) -> Unit,
    onSaveIncome: (amount: Money, toAccId: String, category: String, source: String, method: PaymentMethod, notes: String, memberId: String?) -> Unit,
    onSaveTransfer: (amount: Money, fromAccId: String, toAccId: String, kind: TransactionKind, title: String, method: PaymentMethod, notes: String, memberId: String?) -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    var kind by remember { mutableStateOf(initialKind) }
    var amountStr by remember { mutableStateOf("") }
    var merchant by remember { mutableStateOf("") }
    var notes by remember { mutableStateOf("") }
    var tagsStr by remember { mutableStateOf("") }
    var category by remember { mutableStateOf(if (kind == TransactionKind.INCOME) "Salary" else "Groceries") }
    var aiSuggested by remember { mutableStateOf<String?>(null) }
    var paymentMethod by remember { mutableStateOf(if (kind == TransactionKind.CASH_WITHDRAWAL) PaymentMethod.CASH else PaymentMethod.UPI) }

    val assetAndLiabilityAccounts = remember(accounts) {
        accounts.filter {
            it.type in setOf(
                AccountType.BANK_SAVINGS,
                AccountType.BANK_CURRENT,
                AccountType.CASH_IN_HAND,
                AccountType.UPI_WALLET,
                AccountType.CREDIT_CARD
            )
        }
    }
    var fromAccId by remember(assetAndLiabilityAccounts) {
        mutableStateOf(
            assetAndLiabilityAccounts.firstOrNull { it.type == AccountType.BANK_SAVINGS }?.id
                ?: assetAndLiabilityAccounts.firstOrNull()?.id.orEmpty()
        )
    }
    var toAccId by remember(assetAndLiabilityAccounts) {
        mutableStateOf(
            assetAndLiabilityAccounts.firstOrNull { it.isDefaultCash }?.id
                ?: assetAndLiabilityAccounts.lastOrNull()?.id.orEmpty()
        )
    }
    var selectedMemberId by remember(members) { mutableStateOf(members.firstOrNull()?.id) }

    // Live on-device AI categorization
    LaunchedEffect(merchant, kind) {
        if ((kind == TransactionKind.EXPENSE || kind == TransactionKind.INCOME) && merchant.length >= 3) {
            val pred = TransactionCategorizer.categorize(
                merchantOrDescription = merchant,
                isIncome = kind == TransactionKind.INCOME,
                learnedMappings = learnedMappings
            )
            if (pred.confidence >= 0.65f) {
                category = pred.category
                aiSuggested = "AI: ${pred.category} (${(pred.confidence * 100).toInt()}%)"
            }
        }
    }

    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = sheetState) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp)
                .padding(bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text("Quick Record", style = MaterialTheme.typography.titleLarge)

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                listOf(
                    TransactionKind.EXPENSE to "Expense",
                    TransactionKind.INCOME to "Income",
                    TransactionKind.CASH_WITHDRAWAL to "ATM Cash",
                    TransactionKind.CASH_DEPOSIT to "Deposit",
                    TransactionKind.TRANSFER to "Transfer",
                    TransactionKind.CREDIT_CARD_PAYMENT to "Card Bill"
                ).forEach { (k, label) ->
                    FilterChip(
                        selected = kind == k,
                        onClick = {
                            kind = k
                            category = if (k == TransactionKind.INCOME) "Salary" else "Groceries"
                            if (k == TransactionKind.CASH_WITHDRAWAL) {
                                paymentMethod = PaymentMethod.CASH
                                assetAndLiabilityAccounts.firstOrNull { it.isDefaultCash }?.let { toAccId = it.id }
                            } else if (k == TransactionKind.CASH_DEPOSIT) {
                                paymentMethod = PaymentMethod.CASH
                                assetAndLiabilityAccounts.firstOrNull { it.isDefaultCash }?.let { fromAccId = it.id }
                            } else if (k == TransactionKind.CREDIT_CARD_PAYMENT) {
                                assetAndLiabilityAccounts.firstOrNull { it.type == AccountType.CREDIT_CARD }?.let { toAccId = it.id }
                            }
                        },
                        label = { Text(label) }
                    )
                }
            }

            OutlinedTextField(
                value = amountStr,
                onValueChange = { amountStr = it.filter { c -> c.isDigit() || c == '.' } },
                label = { Text("Amount (₹)") },
                prefix = { Text("₹ ") },
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                modifier = Modifier.fillMaxWidth()
            )

            OutlinedTextField(
                value = merchant,
                onValueChange = { merchant = it },
                label = {
                    Text(
                        when (kind) {
                            TransactionKind.INCOME -> "Source / Employer"
                            TransactionKind.CASH_WITHDRAWAL -> "ATM Location / Note"
                            else -> "Merchant / Description"
                        }
                    )
                },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            if (aiSuggested != null && (kind == TransactionKind.EXPENSE || kind == TransactionKind.INCOME)) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(Icons.Rounded.AutoAwesome, null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(16.dp))
                    Text(aiSuggested!!, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.primary)
                }
            }

            if (kind == TransactionKind.EXPENSE || kind == TransactionKind.INCOME) {
                val cats = if (kind == TransactionKind.INCOME) StandardCategories.INCOME_CATEGORIES else StandardCategories.EXPENSE_CATEGORIES
                Text("Category", style = MaterialTheme.typography.labelLarge)
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    cats.forEach { cat ->
                        FilterChip(
                            selected = category == cat,
                            onClick = { category = cat },
                            label = { Text(cat) }
                        )
                    }
                }
            }

            Text(
                if (kind == TransactionKind.INCOME) "Receive Into" else "From Account",
                style = MaterialTheme.typography.labelLarge
            )
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                assetAndLiabilityAccounts.forEach { acc ->
                    FilterChip(
                        selected = fromAccId == acc.id,
                        onClick = { fromAccId = acc.id },
                        label = { Text(acc.name) }
                    )
                }
            }

            val isTransferType = kind in setOf(
                TransactionKind.CASH_WITHDRAWAL,
                TransactionKind.CASH_DEPOSIT,
                TransactionKind.TRANSFER,
                TransactionKind.CREDIT_CARD_PAYMENT
            )
            if (isTransferType) {
                Text("To Account", style = MaterialTheme.typography.labelLarge)
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    assetAndLiabilityAccounts.filter { it.id != fromAccId }.forEach { acc ->
                        FilterChip(
                            selected = toAccId == acc.id,
                            onClick = { toAccId = acc.id },
                            label = { Text(acc.name) }
                        )
                    }
                }
            } else {
                Text("Payment Method", style = MaterialTheme.typography.labelLarge)
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    listOf(PaymentMethod.UPI, PaymentMethod.CASH, PaymentMethod.CARD_CREDIT, PaymentMethod.CARD_DEBIT, PaymentMethod.NEFT, PaymentMethod.NET_BANKING).forEach { m ->
                        FilterChip(
                            selected = paymentMethod == m,
                            onClick = { paymentMethod = m },
                            label = { Text(m.displayName) }
                        )
                    }
                }
            }

            if (members.size > 1) {
                Text("Member", style = MaterialTheme.typography.labelLarge)
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    members.forEach { mem ->
                        FilterChip(
                            selected = selectedMemberId == mem.id,
                            onClick = { selectedMemberId = mem.id },
                            label = { Text(mem.name) }
                        )
                    }
                }
            }

            OutlinedTextField(
                value = notes,
                onValueChange = { notes = it },
                label = { Text("Notes (passwords/OTPs auto-redacted)") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            if (kind == TransactionKind.EXPENSE) {
                OutlinedTextField(
                    value = tagsStr,
                    onValueChange = { tagsStr = it },
                    label = { Text("Tags (comma separated, optional)") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
            }

            val parsedAmount = Money.parseOrNull(amountStr)
            val valid = parsedAmount != null && parsedAmount.isPositive && fromAccId.isNotBlank() &&
                (!isTransferType || (toAccId.isNotBlank() && toAccId != fromAccId))

            Button(
                onClick = {
                    val amt = parsedAmount ?: return@Button
                    val tags = tagsStr.split(",").map { it.trim() }.filter { it.isNotEmpty() }
                    when (kind) {
                        TransactionKind.EXPENSE -> onSaveExpense(amt, fromAccId, category, merchant.ifBlank { category }, paymentMethod, notes, tags, selectedMemberId)
                        TransactionKind.INCOME -> onSaveIncome(amt, fromAccId, category, merchant.ifBlank { category }, paymentMethod, notes, selectedMemberId)
                        else -> onSaveTransfer(amt, fromAccId, toAccId, kind, merchant.ifBlank { kind.displayName }, paymentMethod, notes, selectedMemberId)
                    }
                    onDismiss()
                },
                enabled = valid,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(50.dp)
            ) {
                Text("Save to Double-Entry Ledger")
            }
        }
    }
}
