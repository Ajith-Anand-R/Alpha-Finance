package com.alphafinance.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.PersonAdd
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.components.BadgeChip
import com.alphafinance.app.ui.components.SectionHeader
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.WorkspaceRole

@Composable
fun FamilyScreen(
    state: AlphaUiState,
    onCreateFamilyWorkspace: (String) -> Unit,
    onAddMember: (name: String, role: WorkspaceRole, relationship: String, allowance: Money) -> Unit,
    onSwitchWorkspace: (String, Boolean) -> Unit,
    onBack: () -> Unit
) {
    var showAddMember by remember { mutableStateOf(false) }
    var showCreateWs by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)
    ) {
        Surface(tonalElevation = 2.dp) {
            Row(modifier = Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Back") }
                Text("Family & Workspaces", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                IconButton(onClick = { showAddMember = true }) { Icon(Icons.Rounded.PersonAdd, "Add member") }
            }
        }

        LazyColumn(
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item { SectionHeader("Workspaces", "+ New Family") { showCreateWs = true } }
            items(state.workspaces, key = { it.id }) { ws ->
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    color = if (state.activeWorkspaceId == ws.id && !state.combinedView) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surface,
                    onClick = { onSwitchWorkspace(ws.id, false) }
                ) {
                    Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(ws.name, style = MaterialTheme.typography.titleMedium)
                            Text("${ws.type} • Currency: ${ws.currency} • FY starts month ${ws.fyStartMonth}", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        if (state.activeWorkspaceId == ws.id && !state.combinedView) {
                            BadgeChip("Active", MaterialTheme.colorScheme.primary)
                        }
                    }
                }
            }

            item { SectionHeader("Members & Role Permissions (${state.members.size})", "+ Add") { showAddMember = true } }
            items(state.members, key = { it.id }) { mem ->
                val role = runCatching { WorkspaceRole.valueOf(mem.role) }.getOrDefault(WorkspaceRole.VIEWER)
                val spent = state.summary.expenseByMember[mem.id] ?: Money.ZERO
                val color = runCatching { Color(android.graphics.Color.parseColor(mem.colorHex)) }.getOrDefault(MaterialTheme.colorScheme.primary)
                Card(shape = RoundedCornerShape(16.dp)) {
                    Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier.size(42.dp).clip(CircleShape).background(color.copy(alpha = 0.2f)),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(mem.name.take(1).uppercase(), style = MaterialTheme.typography.titleMedium, color = color, fontWeight = FontWeight.Bold)
                        }
                        Spacer(Modifier.width(12.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text("${mem.name} (${mem.relationship})", style = MaterialTheme.typography.titleMedium)
                            val perms = buildList {
                                if (role.canEditTransactions) add("Edit")
                                if (role.canManageBudgets) add("Budgets")
                                if (role.canManageMembers) add("Admin")
                                if (role.canExport) add("Export")
                            }.ifEmpty { listOf("View Only") }.joinToString(" • ")
                            Text(perms, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Column(horizontalAlignment = Alignment.End) {
                            BadgeChip(role.displayName, color)
                            Text(spent.formatIndian(false, masked = state.prefs.privacyMasked), style = MaterialTheme.typography.labelLarge)
                        }
                    }
                }
            }
        }
    }

    if (showCreateWs) {
        var name by remember { mutableStateOf("Sharma Family") }
        AlertDialog(
            onDismissRequest = { showCreateWs = false },
            title = { Text("Create Family Workspace") },
            text = { OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Workspace Name") }, singleLine = true) },
            confirmButton = { Button(enabled = name.isNotBlank(), onClick = { onCreateFamilyWorkspace(name); showCreateWs = false }) { Text("Create") } },
            dismissButton = { TextButton(onClick = { showCreateWs = false }) { Text("Cancel") } }
        )
    }

    if (showAddMember) {
        var name by remember { mutableStateOf("") }
        var relation by remember { mutableStateOf("Spouse") }
        var role by remember { mutableStateOf(WorkspaceRole.EDITOR) }
        var allowance by remember { mutableStateOf("0") }
        AlertDialog(
            onDismissRequest = { showAddMember = false },
            title = { Text("Add Family Member") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Full Name") }, singleLine = true)
                    OutlinedTextField(value = relation, onValueChange = { relation = it }, label = { Text("Relationship") }, singleLine = true)
                    Text("Access Role", style = MaterialTheme.typography.labelLarge)
                    Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        WorkspaceRole.entries.forEach { r ->
                            FilterChip(selected = role == r, onClick = { role = r }, label = { Text(r.displayName) })
                        }
                    }
                    OutlinedTextField(value = allowance, onValueChange = { allowance = it.filter { c -> c.isDigit() || c == '.' } }, label = { Text("Monthly Allowance (₹, optional)") }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal), singleLine = true)
                }
            },
            confirmButton = {
                Button(enabled = name.isNotBlank(), onClick = {
                    onAddMember(name, role, relation, Money.parseOrNull(allowance) ?: Money.ZERO)
                    showAddMember = false
                }) { Text("Add") }
            },
            dismissButton = { TextButton(onClick = { showAddMember = false }) { Text("Cancel") } }
        )
    }
}
