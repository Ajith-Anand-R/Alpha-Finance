package com.alphafinance.app.ui.screens

import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CameraAlt
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Description
import androidx.compose.material.icons.rounded.Image
import androidx.compose.material.icons.rounded.ContentPaste
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material.icons.rounded.WarningAmber
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.ImportQueueState
import com.alphafinance.app.ui.components.BadgeChip
import com.alphafinance.app.ui.components.SectionHeader
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.GoldAccent
import com.alphafinance.app.ui.theme.IncomeTeal
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.StandardCategories
import com.alphafinance.core.parser.ParsedTransaction

@Composable
fun ImportScreen(
    state: AlphaUiState,
    queue: ImportQueueState,
    onProcessUri: (Uri, String, String) -> Unit,
    onProcessBitmap: (android.graphics.Bitmap) -> Unit,
    onProcessPastedText: (String) -> Unit,
    onToggleItem: (String) -> Unit,
    onUpdateCategory: (String, String) -> Unit,
    onCommit: (targetBankAccountId: String) -> Unit,
    onClearQueue: () -> Unit
) {
    val context = LocalContext.current
    var showPasteDialog by remember { mutableStateOf(false) }

    val bankAccounts = remember(state.accounts) {
        state.accounts.filter {
            it.type in setOf(AccountType.BANK_SAVINGS, AccountType.BANK_CURRENT, AccountType.UPI_WALLET, AccountType.CREDIT_CARD, AccountType.CASH_IN_HAND)
        }
    }
    var targetAccountId by remember(bankAccounts) {
        mutableStateOf(
            bankAccounts.firstOrNull { it.type == AccountType.BANK_SAVINGS }?.id
                ?: bankAccounts.firstOrNull()?.id.orEmpty()
        )
    }

    val docLauncher = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) {
            val mime = context.contentResolver.getType(uri).orEmpty()
            val name = queryFileName(context, uri) ?: "statement"
            onProcessUri(uri, name, mime)
        }
    }

    val imageLauncher = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        if (uri != null) {
            val mime = context.contentResolver.getType(uri) ?: "image/*"
            val name = queryFileName(context, uri) ?: "receipt.jpg"
            onProcessUri(uri, name, mime)
        }
    }

    val cameraLauncher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicturePreview()) { bmp ->
        if (bmp != null) onProcessBitmap(bmp)
    }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background),
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 96.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Text("Intelligent Import", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
            Text(
                "On-device OCR & parsing for Bank Statements, GPay, PhonePe, Paytm & Bills",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }

        item {
            Card(
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primaryContainer)
            ) {
                Row(
                    modifier = Modifier.padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Icon(Icons.Rounded.Shield, null, tint = MaterialTheme.colorScheme.primary)
                    Text(
                        "Processed 100% locally on your device. OTPs, PINs & card numbers are automatically redacted.",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onPrimaryContainer
                    )
                }
            }
        }

        // Source Pickers
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    ImportTile(
                        icon = Icons.Rounded.Description,
                        title = "Bank Statement",
                        subtitle = "PDF, CSV or Excel (.xlsx)",
                        modifier = Modifier.weight(1f)
                    ) {
                        docLauncher.launch(
                            arrayOf(
                                "text/csv",
                                "text/comma-separated-values",
                                "application/pdf",
                                "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                                "*/*"
                            )
                        )
                    }
                    ImportTile(
                        icon = Icons.Rounded.Image,
                        title = "UPI Screenshot",
                        subtitle = "GPay, PhonePe, Paytm",
                        modifier = Modifier.weight(1f)
                    ) {
                        imageLauncher.launch("image/*")
                    }
                }
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    ImportTile(
                        icon = Icons.Rounded.CameraAlt,
                        title = "Capture Bill",
                        subtitle = "Scan paper receipt photo",
                        modifier = Modifier.weight(1f)
                    ) {
                        cameraLauncher.launch(null)
                    }
                    ImportTile(
                        icon = Icons.Rounded.ContentPaste,
                        title = "Paste Text / SMS",
                        subtitle = "CSV rows or bank alert",
                        modifier = Modifier.weight(1f)
                    ) {
                        showPasteDialog = true
                    }
                }
            }
        }

        if (queue.isProcessing) {
            item {
                Card(shape = RoundedCornerShape(16.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(20.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(14.dp)
                    ) {
                        CircularProgressIndicator(modifier = Modifier.size(26.dp))
                        Column {
                            Text("Analyzing ${queue.fileName}…", style = MaterialTheme.typography.titleMedium)
                            Text("Running on-device OCR, categorization & duplicate checks", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                }
            }
        }

        if (queue.warnings.isNotEmpty()) {
            item {
                Card(
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.secondaryContainer)
                ) {
                    Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        queue.warnings.forEach { w ->
                            Text(w, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSecondaryContainer)
                        }
                    }
                }
            }
        }

        val rec = queue.reconciliation
        if (rec != null && rec.items.isNotEmpty()) {
            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text("Review Queue (${queue.detectedLabel})", style = MaterialTheme.typography.titleMedium)
                                Text(
                                    "${rec.uniqueCount} new • ${rec.duplicateCount} duplicates • ${rec.uncertainCount} uncertain",
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                            TextButton(onClick = onClearQueue) { Text("Clear") }
                        }

                        Text("Target Account for Posting:", style = MaterialTheme.typography.labelLarge)
                        Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            bankAccounts.forEach { acc ->
                                FilterChip(selected = targetAccountId == acc.id, onClick = { targetAccountId = acc.id }, label = { Text(acc.name) })
                            }
                        }

                        val selectedCount = rec.items.count { it.selected }
                        Button(
                            onClick = { onCommit(targetAccountId) },
                            enabled = selectedCount > 0 && targetAccountId.isNotBlank(),
                            modifier = Modifier.fillMaxWidth().height(48.dp)
                        ) {
                            Text("Reconcile & Import $selectedCount Entry(s)")
                        }
                    }
                }
            }

            items(rec.items, key = { it.id }) { item ->
                ParsedTransactionCard(
                    item = item,
                    onToggle = { onToggleItem(item.id) },
                    onCategorySelected = { cat -> onUpdateCategory(item.id, cat) }
                )
            }
        }

        // Import History
        if (state.importBatches.isNotEmpty()) {
            item { SectionHeader("Recent Import Batches") }
            items(state.importBatches.take(8), key = { it.id }) { batch ->
                val date = IndianFinancialYear.formatShortDate(IndianFinancialYear.epochMillisToLocalDate(batch.createdAt))
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(14.dp),
                    color = MaterialTheme.colorScheme.surface
                ) {
                    Row(
                        modifier = Modifier.padding(12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Rounded.CheckCircle, null, tint = IncomeTeal, modifier = Modifier.size(20.dp))
                        Spacer(Modifier.width(10.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(batch.fileName, style = MaterialTheme.typography.titleMedium)
                            Text(
                                "$date • ${batch.importedCount} imported • ${batch.duplicateCount} dup skipped",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }
        }
    }

    if (showPasteDialog) {
        var text by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showPasteDialog = false },
            title = { Text("Paste SMS, UPI Text, or CSV") },
            text = {
                OutlinedTextField(
                    value = text,
                    onValueChange = { text = it },
                    placeholder = { Text("e.g. Paid ₹450 to Swiggy on 12/12/2026 via UPI. UTR: 432198765432") },
                    minLines = 5,
                    modifier = Modifier.fillMaxWidth()
                )
            },
            confirmButton = {
                Button(enabled = text.isNotBlank(), onClick = { showPasteDialog = false; onProcessPastedText(text) }) {
                    Text("Parse Now")
                }
            },
            dismissButton = { TextButton(onClick = { showPasteDialog = false }) { Text("Cancel") } }
        )
    }
}

@Composable
private fun ImportTile(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    title: String,
    subtitle: String,
    modifier: Modifier = Modifier,
    onClick: () -> Unit
) {
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp,
        onClick = onClick
    ) {
        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(icon, null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(26.dp))
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            Text(subtitle, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

@Composable
private fun ParsedTransactionCard(
    item: ParsedTransaction,
    onToggle: () -> Unit,
    onCategorySelected: (String) -> Unit
) {
    val date = IndianFinancialYear.formatShortDate(IndianFinancialYear.epochMillisToLocalDate(item.dateEpochMillis))
    val confColor = when {
        item.confidenceScore >= 0.8f -> IncomeTeal
        item.confidenceScore >= 0.6f -> GoldAccent
        else -> ExpenseCoral
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
    ) {
        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Checkbox(checked = item.selected, onCheckedChange = { onToggle() })
                Column(modifier = Modifier.weight(1f)) {
                    Text(item.merchant, style = MaterialTheme.typography.titleMedium)
                    Text(
                        "$date • ${item.paymentMethod.displayName} • ${item.detectedKind.displayName}",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                Text(
                    (if (item.isCredit) "+" else "-") + item.amount.formatIndian(false),
                    style = MaterialTheme.typography.labelLarge,
                    color = if (item.isCredit) IncomeTeal else ExpenseCoral,
                    fontWeight = FontWeight.Bold
                )
            }

            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("Conf: ${(item.confidenceScore * 100).toInt()}%", style = MaterialTheme.typography.labelMedium, color = confColor)
                LinearProgressIndicator(
                    progress = { item.confidenceScore.coerceIn(0f, 1f) },
                    modifier = Modifier.width(64.dp).height(5.dp).clip(RoundedCornerShape(3.dp)),
                    color = confColor
                )
                if (item.status == ReconciliationStatus.DUPLICATE_FLAGGED) {
                    BadgeChip("Possible Duplicate", ExpenseCoral)
                } else if (item.status == ReconciliationStatus.UNCERTAIN) {
                    BadgeChip("Review", GoldAccent)
                }
                if (item.referenceId.isNotBlank()) {
                    BadgeChip("Ref: ${item.referenceId.take(10)}", MaterialTheme.colorScheme.tertiary)
                }
            }

            item.duplicateReason?.let { reason ->
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Icon(Icons.Rounded.WarningAmber, null, tint = ExpenseCoral, modifier = Modifier.size(14.dp))
                    Text(reason, style = MaterialTheme.typography.bodyMedium, color = ExpenseCoral)
                }
            }

            Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                val cats = if (item.isCredit) StandardCategories.INCOME_CATEGORIES else StandardCategories.EXPENSE_CATEGORIES
                cats.take(8).forEach { cat ->
                    FilterChip(selected = item.suggestedCategory == cat, onClick = { onCategorySelected(cat) }, label = { Text(cat) })
                }
            }
        }
    }
}

private fun queryFileName(context: android.content.Context, uri: Uri): String? =
    context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
        if (c.moveToFirst()) c.getString(0) else null
    }
