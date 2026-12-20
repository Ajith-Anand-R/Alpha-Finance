package com.alphafinance.app

import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Assessment
import androidx.compose.material.icons.rounded.DocumentScanner
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.core.content.FileProvider
import com.alphafinance.app.ui.AlphaViewModel
import com.alphafinance.app.ui.components.QuickAddTransactionSheet
import com.alphafinance.app.ui.screens.AccountsScreen
import com.alphafinance.app.ui.screens.AssistantScreen
import com.alphafinance.app.ui.screens.CashManagementScreen
import com.alphafinance.app.ui.screens.FamilyScreen
import com.alphafinance.app.ui.screens.HomeScreen
import com.alphafinance.app.ui.screens.ImportScreen
import com.alphafinance.app.ui.screens.InsightsScreen
import com.alphafinance.app.ui.screens.LedgerScreen
import com.alphafinance.app.ui.screens.MoreScreen
import com.alphafinance.app.ui.screens.OnboardingScreen
import com.alphafinance.app.ui.screens.SecurityBackupScreen
import com.alphafinance.app.ui.screens.SecurityLockScreen
import com.alphafinance.app.ui.screens.TransactionDetailSheet
import com.alphafinance.app.ui.theme.AlphaFinanceTheme
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.security.BiometricAuthHelper
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.launch
import java.io.File

private enum class MainTab(val label: String, val icon: ImageVector) {
    HOME("Home", Icons.Rounded.Home),
    LEDGER("Ledger", Icons.Rounded.ReceiptLong),
    IMPORT("Import", Icons.Rounded.DocumentScanner),
    INSIGHTS("Insights", Icons.Rounded.Assessment),
    MORE("More", Icons.Rounded.GridView)
}

private enum class SubScreen { NONE, ASSISTANT, CASH, FAMILY, ACCOUNTS, SECURITY }

@AndroidEntryPoint
class MainActivity : AppCompatActivity() {

    private val viewModel: AlphaViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        setContent {
            val state by viewModel.uiState.collectAsState()
            val importQueue by viewModel.importQueue.collectAsState()
            val chatMessages by viewModel.chatMessages.collectAsState()
            val isUnlocked by viewModel.isUnlocked.collectAsState()
            val toast by viewModel.toastMessage.collectAsState()

            // Dynamically enforce FLAG_SECURE screenshot & recents protection
            LaunchedEffect(state.prefs.flagSecureEnabled) {
                if (state.prefs.flagSecureEnabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
            }

            AlphaFinanceTheme(themeMode = state.prefs.themeMode) {
                when {
                    !state.ready -> {
                        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            CircularProgressIndicator()
                        }
                    }

                    !state.prefs.onboardingCompleted -> {
                        OnboardingScreen(
                            onFinish = { name, cash, bankName, bankBal, createFam, loadSample ->
                                viewModel.completeOnboarding(name, cash, bankName, bankBal, createFam, loadSample)
                            }
                        )
                    }

                    (state.prefs.biometricEnabled || state.prefs.pinEnabled) && !isUnlocked -> {
                        LaunchedEffect(Unit) {
                            if (state.prefs.biometricEnabled && BiometricAuthHelper.canAuthenticate(this@MainActivity)) {
                                BiometricAuthHelper.promptUnlock(
                                    activity = this@MainActivity,
                                    onSuccess = { viewModel.unlockApp() },
                                    onError = { /* User can use PIN */ }
                                )
                            }
                        }
                        SecurityLockScreen(
                            biometricEnabled = state.prefs.biometricEnabled,
                            pinEnabled = state.prefs.pinEnabled,
                            lockoutUntilMillis = state.prefs.lockoutUntilMillis,
                            onBiometricRequest = {
                                if (BiometricAuthHelper.canAuthenticate(this@MainActivity)) {
                                    BiometricAuthHelper.promptUnlock(
                                        activity = this@MainActivity,
                                        onSuccess = { viewModel.unlockApp() },
                                        onError = { viewModel.postToast(it) }
                                    )
                                } else {
                                    viewModel.postToast("No biometric enrolled on this device")
                                }
                            },
                            onVerifyPin = { viewModel.verifyPin(it) },
                            onUnlocked = { viewModel.unlockApp() }
                        )
                    }

                    else -> {
                        MainAppShell(
                            state = state,
                            importQueue = importQueue,
                            chatMessages = chatMessages,
                            toastMessage = toast,
                            onClearToast = { viewModel.clearToast() },
                            viewModel = viewModel,
                            onShareFile = { file, mime -> shareGeneratedFile(file, mime) }
                        )
                    }
                }
            }
        }
    }

    private fun shareGeneratedFile(file: File, mimeType: String) {
        val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = mimeType
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(intent, "Share ${file.name}"))
    }
}

@Composable
private fun MainAppShell(
    state: com.alphafinance.app.ui.AlphaUiState,
    importQueue: com.alphafinance.app.ui.ImportQueueState,
    chatMessages: List<com.alphafinance.app.ui.ChatMessage>,
    toastMessage: String?,
    onClearToast: () -> Unit,
    viewModel: AlphaViewModel,
    onShareFile: (File, String) -> Unit
) {
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }
    var currentTab by remember { mutableStateOf(MainTab.HOME) }
    var subScreen by remember { mutableStateOf(SubScreen.NONE) }
    var quickAddKind by remember { mutableStateOf<TransactionKind?>(null) }
    var selectedEntry by remember { mutableStateOf<JournalEntry?>(null) }

    LaunchedEffect(toastMessage) {
        if (toastMessage != null) {
            snackbarHostState.showSnackbar(toastMessage)
            onClearToast()
        }
    }

    val doExport: (String) -> Unit = { fmt ->
        scope.launch {
            runCatching {
                val file = viewModel.exportReport(fmt)
                val mime = when (fmt.lowercase()) {
                    "csv" -> "text/csv"
                    "xlsx" -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                    else -> "application/pdf"
                }
                onShareFile(file, mime)
            }.onFailure { viewModel.postToast("Export failed: ${it.message}") }
        }
    }

    Scaffold(
        snackbarHost = { SnackbarHost(snackbarHostState) },
        floatingActionButton = {
            if (subScreen == SubScreen.NONE && currentTab != MainTab.IMPORT) {
                FloatingActionButton(
                    onClick = { quickAddKind = TransactionKind.EXPENSE },
                    containerColor = MaterialTheme.colorScheme.primary,
                    contentColor = MaterialTheme.colorScheme.onPrimary
                ) {
                    Icon(Icons.Rounded.Add, contentDescription = "Quick add transaction")
                }
            }
        },
        bottomBar = {
            if (subScreen == SubScreen.NONE) {
                NavigationBar {
                    MainTab.entries.forEach { tab ->
                        NavigationBarItem(
                            selected = currentTab == tab,
                            onClick = { currentTab = tab },
                            icon = { Icon(tab.icon, contentDescription = tab.label) },
                            label = { Text(tab.label) }
                        )
                    }
                }
            }
        }
    ) { padding ->
        Box(modifier = Modifier.fillMaxSize().padding(padding)) {
            when (subScreen) {
                SubScreen.ASSISTANT -> AssistantScreen(
                    messages = chatMessages,
                    onSend = { viewModel.askAssistant(it) },
                    onBack = { subScreen = SubScreen.NONE }
                )

                SubScreen.CASH -> CashManagementScreen(
                    state = state,
                    onQuickCashAction = { k -> quickAddKind = k },
                    onSelectEntry = { selectedEntry = it },
                    onBack = { subScreen = SubScreen.NONE }
                )

                SubScreen.FAMILY -> FamilyScreen(
                    state = state,
                    onCreateFamilyWorkspace = { viewModel.createFamilyWorkspace(it) },
                    onAddMember = { n, r, rel, allow -> viewModel.addMember(n, r, rel, allow) },
                    onSwitchWorkspace = { id, comb -> viewModel.switchWorkspace(id, comb) },
                    onBack = { subScreen = SubScreen.NONE }
                )

                SubScreen.ACCOUNTS -> AccountsScreen(
                    state = state,
                    onAddAccount = { n, t, inst, last4, lim -> viewModel.addAccount(n, t, inst, last4, lim) },
                    onBack = { subScreen = SubScreen.NONE }
                )

                SubScreen.SECURITY -> SecurityBackupScreen(
                    state = state,
                    onToggleBiometric = { viewModel.setBiometricEnabled(it) },
                    onToggleFlagSecure = { viewModel.setFlagSecureEnabled(it) },
                    onSavePin = { viewModel.saveAppPin(it) },
                    onDisablePin = { viewModel.disableAppPin() },
                    onVerifyAudit = { viewModel.verifyAuditIntegrity() },
                    onExport = doExport,
                    onBackup = { pass ->
                        scope.launch {
                            runCatching {
                                val file = viewModel.createEncryptedBackup(pass)
                                onShareFile(file, "application/octet-stream")
                            }.onFailure { viewModel.postToast("Backup error: ${it.message}") }
                        }
                    },
                    onRestore = { uri, pass ->
                        scope.launch {
                            runCatching { viewModel.restoreBackup(uri, pass) }
                                .onFailure { viewModel.postToast("Restore failed: ${it.message}") }
                        }
                    },
                    onWipeAll = { viewModel.wipeAllData() },
                    onBack = { subScreen = SubScreen.NONE }
                )

                SubScreen.NONE -> {
                    when (currentTab) {
                        MainTab.HOME -> HomeScreen(
                            state = state,
                            onSwitchWorkspace = { id, comb -> viewModel.switchWorkspace(id, comb) },
                            onToggleMask = { viewModel.togglePrivacyMask() },
                            onToggleCard = { viewModel.toggleDashboardCard(it) },
                            onQuickAdd = { k -> quickAddKind = k },
                            onOpenImport = { currentTab = MainTab.IMPORT },
                            onOpenAssistant = { subScreen = SubScreen.ASSISTANT },
                            onOpenCash = { subScreen = SubScreen.CASH },
                            onOpenLedger = { currentTab = MainTab.LEDGER },
                            onOpenInsights = { currentTab = MainTab.INSIGHTS },
                            onSelectEntry = { selectedEntry = it }
                        )

                        MainTab.LEDGER -> LedgerScreen(
                            state = state,
                            onExport = doExport,
                            onSelectEntry = { selectedEntry = it },
                            onCreateSplitExpense = { fromId, title, allocs, method ->
                                viewModel.addSplitExpense(fromId, title, allocs, method)
                            }
                        )

                        MainTab.IMPORT -> ImportScreen(
                            state = state,
                            queue = importQueue,
                            onProcessUri = { uri, name, mime -> viewModel.processDocumentUri(uri, name, mime) },
                            onProcessBitmap = { bmp -> viewModel.processBitmapOcr(bmp) },
                            onProcessPastedText = { txt -> viewModel.processPastedText(txt) },
                            onToggleItem = { viewModel.toggleImportItem(it) },
                            onUpdateCategory = { id, cat -> viewModel.updateImportItemCategory(id, cat) },
                            onCommit = { accId -> viewModel.commitImportQueue(accId) },
                            onClearQueue = { viewModel.clearImportQueue() }
                        )

                        MainTab.INSIGHTS -> InsightsScreen(
                            state = state,
                            onAddBudget = { c, p, l -> viewModel.addBudget(c, p, l) },
                            onDeleteBudget = { viewModel.deleteBudget(it) },
                            onAddGoal = { n, t, s, d -> viewModel.addGoal(n, t, s, d) },
                            onContributeGoal = { g, amt -> viewModel.contributeGoal(g, amt) },
                            onDeleteGoal = { viewModel.deleteGoal(it) },
                            onAddBill = { n, c, a, d, f, p -> viewModel.addBill(n, c, a, d, f, p) },
                            onToggleBillPaid = { id, paid -> viewModel.toggleBillPaid(id, paid) },
                            onDeleteBill = { viewModel.deleteBill(it) },
                            onAddInvestment = { n, t, sym, q, b, cur, r -> viewModel.addInvestment(n, t, sym, q, b, cur, r) },
                            onDeleteInvestment = { viewModel.deleteInvestment(it) }
                        )

                        MainTab.MORE -> MoreScreen(
                            state = state,
                            onOpenAssistant = { subScreen = SubScreen.ASSISTANT },
                            onOpenCash = { subScreen = SubScreen.CASH },
                            onOpenFamily = { subScreen = SubScreen.FAMILY },
                            onOpenAccounts = { subScreen = SubScreen.ACCOUNTS },
                            onOpenSecurity = { subScreen = SubScreen.SECURITY },
                            onSetTheme = { viewModel.setThemeMode(it) },
                            onSetFyStart = { viewModel.setFyStartMonth(it) }
                        )
                    }
                }
            }
        }
    }

    quickAddKind?.let { kind ->
        QuickAddTransactionSheet(
            accounts = state.accounts,
            members = state.members,
            learnedMappings = state.learnedMappings,
            initialKind = kind,
            onDismiss = { quickAddKind = null },
            onSaveExpense = { amt, from, cat, merch, method, notes, tags, mem ->
                viewModel.addExpense(amt, from, cat, merch, method, notes, tags, mem)
            },
            onSaveIncome = { amt, to, cat, src, method, notes, mem ->
                viewModel.addIncome(amt, to, cat, src, method, notes, mem)
            },
            onSaveTransfer = { amt, from, to, k, title, method, notes, mem ->
                viewModel.addTransfer(amt, from, to, k, title, method, notes, mem)
            }
        )
    }

    selectedEntry?.let { entry ->
        val accNames = state.accounts.associate { it.id to it.name }
        TransactionDetailSheet(
            entry = entry,
            accountNames = accNames,
            auditFlow = viewModel.observeAudit(entry.id),
            onDismiss = { selectedEntry = null },
            onUpdate = { t, m, c, a, n, tags -> viewModel.updateEntry(entry, t, m, c, a, n, tags) },
            onReconcile = { viewModel.markReconciled(entry.id) },
            onRefund = { amt -> viewModel.recordRefund(entry, amt) },
            onReverse = { reason -> viewModel.reverseEntry(entry, reason) },
            onDelete = { viewModel.deleteEntry(entry.id) }
        )
    }
}
