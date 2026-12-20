package com.alphafinance.app.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.DeleteForever
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.EnhancedEncryption
import androidx.compose.material.icons.rounded.Fingerprint
import androidx.compose.material.icons.rounded.Password
import androidx.compose.material.icons.rounded.Restore
import androidx.compose.material.icons.rounded.VerifiedUser
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.AlphaUiState
import com.alphafinance.app.ui.theme.ExpenseCoral
import com.alphafinance.app.ui.theme.IncomeTeal
import kotlinx.coroutines.launch

@Composable
fun SecurityBackupScreen(
    state: AlphaUiState,
    onToggleBiometric: (Boolean) -> Unit,
    onToggleFlagSecure: (Boolean) -> Unit,
    onSavePin: (String) -> Unit,
    onDisablePin: () -> Unit,
    onVerifyAudit: suspend () -> Pair<Boolean, Int>,
    onExport: (String) -> Unit,
    onBackup: (String) -> Unit,
    onRestore: (Uri, String) -> Unit,
    onWipeAll: () -> Unit,
    onBack: () -> Unit
) {
    val scope = rememberCoroutineScope()
    var auditStatus by remember { mutableStateOf<String?>(null) }
    var showPinDialog by remember { mutableStateOf(false) }
    var showBackupDialog by remember { mutableStateOf(false) }
    var showRestorePassDialog by remember { mutableStateOf<Uri?>(null) }
    var showWipeConfirm by remember { mutableStateOf(false) }

    val restoreLauncher = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) showRestorePassDialog = uri
    }

    Column(modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
        Surface(tonalElevation = 2.dp) {
            Row(modifier = Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Back") }
                Text("Security, Backup & Privacy", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
            }
        }

        LazyColumn(contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Text("Authentication & Screen Privacy", style = MaterialTheme.typography.titleMedium)
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Rounded.Fingerprint, null, tint = MaterialTheme.colorScheme.primary)
                            Spacer(Modifier.width(12.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Text("Biometric Unlock", style = MaterialTheme.typography.bodyLarge)
                                Text("Fingerprint or Face unlock on launch", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            Switch(checked = state.prefs.biometricEnabled, onCheckedChange = onToggleBiometric)
                        }
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Rounded.Password, null, tint = MaterialTheme.colorScheme.primary)
                            Spacer(Modifier.width(12.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Text("App PIN (PBKDF2-HMAC-SHA256)", style = MaterialTheme.typography.bodyLarge)
                                Text(if (state.prefs.pinEnabled) "Active • 120k iterations + brute-force lockout" else "Not configured", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            TextButton(onClick = { if (state.prefs.pinEnabled) onDisablePin() else showPinDialog = true }) {
                                Text(if (state.prefs.pinEnabled) "Disable" else "Set PIN")
                            }
                        }
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text("Block Screenshots (FLAG_SECURE)", style = MaterialTheme.typography.bodyLarge)
                                Text("Protects recents preview & prevents screen capture", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            Switch(checked = state.prefs.flagSecureEnabled, onCheckedChange = onToggleFlagSecure)
                        }
                    }
                }
            }

            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Icon(Icons.Rounded.VerifiedUser, null, tint = IncomeTeal)
                            Text("Ledger Audit Integrity (SHA-256 Chain)", style = MaterialTheme.typography.titleMedium)
                        }
                        Text(auditStatus ?: "Verify that no transaction or audit record has been altered.", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        OutlinedButton(
                            onClick = {
                                scope.launch {
                                    val (ok, count) = onVerifyAudit()
                                    auditStatus = if (ok) "VERIFIED: All $count hash-chained audit record(s) intact." else "WARNING: Audit chain mismatch detected!"
                                }
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) { Text("Verify Audit Hash Chain") }
                    }
                }
            }

            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text("Encrypted Backups & Data Exports", style = MaterialTheme.typography.titleMedium)
                        Button(onClick = { showBackupDialog = true }, modifier = Modifier.fillMaxWidth()) {
                            Icon(Icons.Rounded.EnhancedEncryption, null)
                            Spacer(Modifier.width(8.dp))
                            Text("Create Encrypted Backup (.afbak)")
                        }
                        OutlinedButton(onClick = { restoreLauncher.launch(arrayOf("*/*")) }, modifier = Modifier.fillMaxWidth()) {
                            Icon(Icons.Rounded.Restore, null)
                            Spacer(Modifier.width(8.dp))
                            Text("Restore from Encrypted Backup")
                        }
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            OutlinedButton(onClick = { onExport("pdf") }, modifier = Modifier.weight(1f)) { Text("PDF") }
                            OutlinedButton(onClick = { onExport("xlsx") }, modifier = Modifier.weight(1f)) { Text("Excel") }
                            OutlinedButton(onClick = { onExport("csv") }, modifier = Modifier.weight(1f)) { Text("CSV") }
                        }
                    }
                }
            }

            item {
                Card(shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text("Permanent Data Erasure", style = MaterialTheme.typography.titleMedium, color = ExpenseCoral)
                        Text("Irreversibly wipes all workspaces, double-entry journals, budgets, investments, backups, and security settings from this device.", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        Button(
                            onClick = { showWipeConfirm = true },
                            colors = ButtonDefaults.buttonColors(containerColor = ExpenseCoral),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Icon(Icons.Rounded.DeleteForever, null)
                            Spacer(Modifier.width(8.dp))
                            Text("Permanently Delete All Data")
                        }
                    }
                }
            }
        }
    }

    if (showPinDialog) {
        var pin by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showPinDialog = false },
            title = { Text("Set 4-Digit App PIN") },
            text = {
                OutlinedTextField(
                    value = pin,
                    onValueChange = { pin = it.filter { c -> c.isDigit() }.take(4) },
                    label = { Text("4-digit numeric PIN") },
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
                    singleLine = true
                )
            },
            confirmButton = { Button(enabled = pin.length == 4, onClick = { onSavePin(pin); showPinDialog = false }) { Text("Save PIN") } },
            dismissButton = { TextButton(onClick = { showPinDialog = false }) { Text("Cancel") } }
        )
    }

    if (showBackupDialog) {
        var pass by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showBackupDialog = false },
            title = { Text("Encrypt Backup Archive") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("Uses AES-256-GCM + PBKDF2-HMAC-SHA256 (120,000 iterations). Remember this passphrase — it cannot be recovered.", style = MaterialTheme.typography.bodyMedium)
                    OutlinedTextField(
                        value = pass,
                        onValueChange = { pass = it },
                        label = { Text("Passphrase (min 6 chars)") },
                        visualTransformation = PasswordVisualTransformation(),
                        singleLine = true
                    )
                }
            },
            confirmButton = { Button(enabled = pass.length >= 6, onClick = { onBackup(pass); showBackupDialog = false }) { Text("Create & Share") } },
            dismissButton = { TextButton(onClick = { showBackupDialog = false }) { Text("Cancel") } }
        )
    }

    showRestorePassDialog?.let { uri ->
        var pass by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showRestorePassDialog = null },
            title = { Text("Decrypt & Restore Backup") },
            text = {
                OutlinedTextField(
                    value = pass,
                    onValueChange = { pass = it },
                    label = { Text("Backup Passphrase") },
                    visualTransformation = PasswordVisualTransformation(),
                    singleLine = true
                )
            },
            confirmButton = { Button(enabled = pass.length >= 6, onClick = { onRestore(uri, pass); showRestorePassDialog = null }) { Text("Restore") } },
            dismissButton = { TextButton(onClick = { showRestorePassDialog = null }) { Text("Cancel") } }
        )
    }

    if (showWipeConfirm) {
        var typed by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showWipeConfirm = false },
            title = { Text("Confirm Permanent Deletion") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Type DELETE to permanently wipe every local financial record.")
                    OutlinedTextField(value = typed, onValueChange = { typed = it }, singleLine = true)
                }
            },
            confirmButton = {
                Button(
                    enabled = typed == "DELETE",
                    colors = ButtonDefaults.buttonColors(containerColor = ExpenseCoral),
                    onClick = { onWipeAll(); showWipeConfirm = false }
                ) { Text("Erase Everything") }
            },
            dismissButton = { TextButton(onClick = { showWipeConfirm = false }) { Text("Cancel") } }
        )
    }
}
