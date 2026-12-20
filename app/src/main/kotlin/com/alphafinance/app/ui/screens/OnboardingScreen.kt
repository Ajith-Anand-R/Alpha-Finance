package com.alphafinance.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.alphafinance.app.ui.theme.EmeraldDeep
import com.alphafinance.app.ui.theme.EmeraldPrimary
import com.alphafinance.core.common.Money

@Composable
fun OnboardingScreen(
    onFinish: (
        ownerName: String,
        openingCash: Money,
        bankName: String,
        openingBank: Money,
        createFamily: Boolean,
        loadSample: Boolean
    ) -> Unit
) {
    var name by remember { mutableStateOf("") }
    var openingCashStr by remember { mutableStateOf("") }
    var bankName by remember { mutableStateOf("HDFC Savings") }
    var openingBankStr by remember { mutableStateOf("") }
    var createFamily by remember { mutableStateOf(true) }
    var loadSample by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .verticalScroll(rememberScrollState())
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .background(Brush.verticalGradient(listOf(EmeraldDeep, EmeraldPrimary)))
                .padding(horizontal = 24.dp, vertical = 44.dp)
        ) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Box(
                    modifier = Modifier
                        .size(52.dp)
                        .clip(CircleShape)
                        .background(Color.White.copy(alpha = 0.16f)),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(Icons.Rounded.Shield, contentDescription = null, tint = Color.White, modifier = Modifier.size(28.dp))
                }
                Text(
                    "Alpha Finance",
                    style = MaterialTheme.typography.headlineLarge,
                    color = Color.White
                )
                Text(
                    "AI-powered personal & family double-entry finance built for India. 100% offline-first & private — we never ask for banking passwords, OTPs, or UPI PINs.",
                    style = MaterialTheme.typography.bodyLarge,
                    color = Color.White.copy(alpha = 0.88f)
                )
            }
        }

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Text("Quick Workspace Setup", style = MaterialTheme.typography.titleLarge)

            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                label = { Text("Your Name") },
                placeholder = { Text("e.g. Aarav Sharma") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            OutlinedTextField(
                value = openingCashStr,
                onValueChange = { openingCashStr = it.filter { c -> c.isDigit() || c == '.' } },
                label = { Text("Opening Cash in Hand (₹)") },
                prefix = { Text("₹ ") },
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                modifier = Modifier.fillMaxWidth()
            )

            OutlinedTextField(
                value = bankName,
                onValueChange = { bankName = it },
                label = { Text("Primary Bank Account Name") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            OutlinedTextField(
                value = openingBankStr,
                onValueChange = { openingBankStr = it.filter { c -> c.isDigit() || c == '.' } },
                label = { Text("Opening Bank Balance (₹, optional)") },
                prefix = { Text("₹ ") },
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                modifier = Modifier.fillMaxWidth()
            )

            Card(
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
            ) {
                Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text("Create Family Workspace", style = MaterialTheme.typography.titleMedium)
                            Text("Separate shared household finances & member roles", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Switch(checked = createFamily, onCheckedChange = { createFamily = it })
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text("Load Optional Sample Data", style = MaterialTheme.typography.titleMedium)
                            Text("Preview with realistic Indian family entries (removable anytime)", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Switch(checked = loadSample, onCheckedChange = {
                            loadSample = it
                            if (it) createFamily = true
                        })
                    }
                }
            }

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(Icons.Rounded.Lock, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(16.dp))
                Text(
                    "All OCR, parsing & AI analytics execute locally on your device.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }

            Spacer(Modifier.height(6.dp))

            Button(
                onClick = {
                    val cash = Money.parseOrNull(openingCashStr)?.abs() ?: Money.ZERO
                    val bank = Money.parseOrNull(openingBankStr)?.abs() ?: Money.ZERO
                    onFinish(name.ifBlank { "Me" }, cash, bankName.ifBlank { "Primary Bank" }, bank, createFamily, loadSample)
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp),
                shape = RoundedCornerShape(16.dp)
            ) {
                Text("Launch Alpha Finance", fontWeight = FontWeight.Bold)
            }
        }
    }
}
