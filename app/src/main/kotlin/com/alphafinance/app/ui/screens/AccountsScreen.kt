package com.alphafinance.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.IncomeTeal
import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.Money

@Composable
fun AccountsScreen(
    state: AlphaUiState,
    onAddAccount: (name: String, type: AccountType, institution: String, lastFour: String, limit: Money) -> Unit,
    onBack: () -> Unit
) {
    var showAdd by remember { mutableStateOf(false) }

    Column(modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
        Surface(tonalElevation = 2.dp) {
            Row(modifier = Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Back") }
                Text("Ledger Accounts", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                IconButton(onClick = { showAdd = true }) { Icon(Icons.Rounded.Add, "Add account") }
            }
        }
        LazyColumn(contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            items(state.accountBalances, key = { it.account.id }) { ab ->
                val isLiab = ab.account.group == AccountGroup.LIABILITY
                Card(shape = RoundedCornerShape(16.dp)) {
                    Row(modifier = Modifier.fillMaxWidth().padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(ab.account.name, style = MaterialTheme.typography.titleMedium)
                            val meta = buildString {
                                append(ab.account.type.displayName)
                                if (ab.account.institution.isNotBlank()) append(" • ${ab.account.institution}")
                                if (ab.account.lastFourDigits.isNotBlank()) append(" • •••• ${ab.account.lastFourDigits}")
                            }
                            Text(meta, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Text(
                            ab.balance.formatIndian(false, masked = state.prefs.privacyMasked),
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold,
                            color = if (isLiab && ab.balance.isPositive) ExpenseCoral else IncomeTeal
                        )
                    }
                }
            }
        }
    }

    if (showAdd) {
        var name by remember { mutableStateOf("") }
        var institution by remember { mutableStateOf("") }
        var lastFour by remember { mutableStateOf("") }
        var limitStr by remember { mutableStateOf("") }
        var type by remember { mutableStateOf(AccountType.BANK_SAVINGS) }
        val selectable = listOf(
            AccountType.BANK_SAVINGS, AccountType.BANK_CURRENT, AccountType.CASH_IN_HAND,
            AccountType.UPI_WALLET, AccountType.CREDIT_CARD, AccountType.LOAN,
            AccountType.FIXED_DEPOSIT, AccountType.EPF_PPF, AccountType.GOLD_SILVER, AccountType.RECEIVABLE, AccountType.PAYABLE
        )
        AlertDialog(
            onDismissRequest = { showAdd = false },
            title = { Text("Add Ledger Account") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Account Name") }, singleLine = true)
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        selectable.forEach { t -> FilterChip(selected = type == t, onClick = { type = t }, label = { Text(t.displayName) }) }
                    }
                    OutlinedTextField(value = institution, onValueChange = { institution = it }, label = { Text("Bank / Institution") }, singleLine = true)
                    OutlinedTextField(value = lastFour, onValueChange = { lastFour = it.filter { c -> c.isDigit() }.take(4) }, label = { Text("Last 4 Digits Only (never full card #)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), singleLine = true)
                    if (type == AccountType.CREDIT_CARD) {
                        OutlinedTextField(value = limitStr, onValueChange = { limitStr = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Credit Limit (₹)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                    }
                }
            },
            confirmButton = {
                Button(enabled = name.isNotBlank(), onClick = {
                    onAddAccount(name, type, institution, lastFour, Money.parseOrNull(limitStr) ?: Money.ZERO)
                    showAdd = false
                }) { Text("Add") }
            },
            dismissButton = { TextButton(onClick = { showAdd = false }) { Text("Cancel") } }
        )
    }
}
