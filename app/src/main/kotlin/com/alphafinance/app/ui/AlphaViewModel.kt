package com.alphafinance.app.ui

import android.content.Context
import android.net.Uri
import androidx.glance.appwidget.updateAll
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.alphafinance.app.data.AlphaRepository
import com.alphafinance.app.data.OnDeviceOcrEngine
import com.alphafinance.app.ui.components.MonthlyBarPoint
import com.alphafinance.app.widget.AlphaFinanceWidget
import com.alphafinance.core.ai.AssistantAnswer
import com.alphafinance.core.ai.AssistantContext
import com.alphafinance.core.ai.SmartFinancialAssistant
import com.alphafinance.core.ai.SpendingIntelligenceEngine
import com.alphafinance.core.ai.SpendingPatternReport
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.BillCategory
import com.alphafinance.core.common.BudgetPeriod
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.InvestmentType
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.RecurrenceFrequency
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.common.WorkspaceRole
import com.alphafinance.core.database.AuditLogEntity
import com.alphafinance.core.database.BillDebtEntity
import com.alphafinance.core.database.BudgetEntity
import com.alphafinance.core.database.FamilyMemberEntity
import com.alphafinance.core.database.ImportBatchEntity
import com.alphafinance.core.database.InvestmentEntity
import com.alphafinance.core.database.RecurringRuleEntity
import com.alphafinance.core.database.SavingsGoalEntity
import com.alphafinance.core.database.WorkspaceEntity
import com.alphafinance.core.export.ExportReportData
import com.alphafinance.core.ledger.AccountBalance
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.LedgerAccount
import com.alphafinance.core.ledger.LedgerFinancialSummary
import com.alphafinance.core.parser.CsvStatementParser
import com.alphafinance.core.parser.DuplicateDetector
import com.alphafinance.core.parser.ParsedTransaction
import com.alphafinance.core.parser.PdfStatementParser
import com.alphafinance.core.parser.ReconciliationSummary
import com.alphafinance.core.parser.UpiReceiptOcrParser
import com.alphafinance.core.parser.XlsxStatementParser
import com.alphafinance.core.security.AppPreferences
import com.alphafinance.core.security.AppThemeMode
import dagger.hilt.android.lifecycle.HiltViewModel
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.time.LocalDate
import java.time.format.TextStyle
import java.util.Locale
import javax.inject.Inject

data class ChatMessage(
    val id: String,
    val isUser: Boolean,
    val text: String,
    val answer: AssistantAnswer? = null
)

data class BudgetStatusItem(
    val budget: BudgetEntity,
    val spent: Money,
    val limit: Money,
    val percent: Int
)

data class AlphaUiState(
    val ready: Boolean = false,
    val prefs: AppPreferences = AppPreferences(),
    val workspaces: List<WorkspaceEntity> = emptyList(),
    val activeWorkspaceId: String = "ws_personal",
    val activeWorkspaceName: String = "Personal",
    val combinedView: Boolean = false,
    val members: List<FamilyMemberEntity> = emptyList(),
    val memberNames: Map<String, String> = emptyMap(),
    val accounts: List<LedgerAccount> = emptyList(),
    val accountBalances: List<AccountBalance> = emptyList(),
    val entries: List<JournalEntry> = emptyList(),
    val summary: LedgerFinancialSummary = emptySummary(),
    val monthlyBars: List<MonthlyBarPoint> = emptyList(),
    val dailySpendHeatmap: Map<LocalDate, Money> = emptyMap(),
    val budgetStatuses: List<BudgetStatusItem> = emptyList(),
    val goals: List<SavingsGoalEntity> = emptyList(),
    val bills: List<BillDebtEntity> = emptyList(),
    val investments: List<InvestmentEntity> = emptyList(),
    val investmentCurrentTotal: Money = Money.ZERO,
    val investmentCostTotal: Money = Money.ZERO,
    val recurringRules: List<RecurringRuleEntity> = emptyList(),
    val importBatches: List<ImportBatchEntity> = emptyList(),
    val learnedMappings: Map<String, String> = emptyMap(),
    val aiReport: SpendingPatternReport? = null,
    val fyLabel: String = IndianFinancialYear.current().label
)

private fun emptySummary() = LedgerFinancialSummary(
    Money.ZERO, Money.ZERO, Money.ZERO, Money.ZERO, Money.ZERO,
    Money.ZERO, Money.ZERO, Money.ZERO, Money.ZERO, Money.ZERO,
    Money.ZERO, Money.ZERO, Money.ZERO, 0.0,
    emptyMap(), emptyMap(), emptyMap(), emptyMap()
)

data class ImportQueueState(
    val isProcessing: Boolean = false,
    val fileName: String = "",
    val detectedLabel: String = "",
    val source: ImportSource = ImportSource.CSV,
    val warnings: List<String> = emptyList(),
    val reconciliation: ReconciliationSummary? = null
)

@HiltViewModel
class AlphaViewModel @Inject constructor(
    @ApplicationContext private val appContext: Context,
    val repository: AlphaRepository
) : ViewModel() {

    private val _importQueue = MutableStateFlow(ImportQueueState())
    val importQueue: StateFlow<ImportQueueState> = _importQueue.asStateFlow()

    private val _chatMessages = MutableStateFlow(
        listOf(
            ChatMessage(
                id = "welcome",
                isUser = false,
                text = "Namaste! I'm your private on-device Alpha AI Assistant. Ask me anything about your spending, family expenses, cash balance, budgets, bills, or savings — zero data ever leaves your phone."
            )
        )
    )
    val chatMessages: StateFlow<List<ChatMessage>> = _chatMessages.asStateFlow()

    private val _toastMessage = MutableStateFlow<String?>(null)
    val toastMessage: StateFlow<String?> = _toastMessage.asStateFlow()

    private val _isUnlocked = MutableStateFlow(false)
    val isUnlocked: StateFlow<Boolean> = _isUnlocked.asStateFlow()

    val uiState: StateFlow<AlphaUiState> = combine(
        combine(
            repository.prefs.preferences,
            repository.workspaces,
            repository.members,
            repository.accounts,
            repository.entries
        ) { prefs, workspaces, members, accounts, entries ->
            CoreBundle(prefs, workspaces, members, accounts, entries)
        },
        combine(
            repository.budgets,
            repository.goals,
            repository.bills,
            repository.investments,
            repository.recurringRules
        ) { budgets, goals, bills, investments, recurring ->
            PlanningBundle(budgets, goals, bills, investments, recurring)
        },
        combine(
            repository.importBatches,
            repository.learnedMappings
        ) { batches, learned -> batches to learned }
    ) { core, plan, meta ->
        buildUiState(core, plan, meta.first, meta.second)
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), AlphaUiState())

    private data class CoreBundle(
        val prefs: AppPreferences,
        val workspaces: List<WorkspaceEntity>,
        val members: List<FamilyMemberEntity>,
        val accounts: List<LedgerAccount>,
        val entries: List<JournalEntry>
    )

    private data class PlanningBundle(
        val budgets: List<BudgetEntity>,
        val goals: List<SavingsGoalEntity>,
        val bills: List<BillDebtEntity>,
        val investments: List<InvestmentEntity>,
        val recurring: List<RecurringRuleEntity>
    )

    private fun buildUiState(
        core: CoreBundle,
        plan: PlanningBundle,
        batches: List<ImportBatchEntity>,
        learned: Map<String, String>
    ): AlphaUiState {
        val activeWs = core.workspaces.firstOrNull { it.id == core.prefs.activeWorkspaceId }
            ?: core.workspaces.firstOrNull()
        val activeWsId = activeWs?.id ?: "ws_personal"
        val combined = core.prefs.combinedView

        val scopedAccounts = if (combined) core.accounts else core.accounts.filter { it.workspaceId == activeWsId }
        val scopedEntries = if (combined) core.entries else core.entries.filter { it.workspaceId == activeWsId }
        val scopedMembers = if (combined) core.members else core.members.filter { it.workspaceId == activeWsId }
        val scopedBudgets = if (combined) plan.budgets else plan.budgets.filter { it.workspaceId == activeWsId }
        val scopedGoals = if (combined) plan.goals else plan.goals.filter { it.workspaceId == activeWsId }
        val scopedBills = if (combined) plan.bills else plan.bills.filter { it.workspaceId == activeWsId }
        val scopedInvestments = if (combined) plan.investments else plan.investments.filter { it.workspaceId == activeWsId }
        val scopedRecurring = if (combined) plan.recurring else plan.recurring.filter { it.workspaceId == activeWsId }

        val memberNames = core.members.associate { it.id to it.name }

        val today = LocalDate.now(IndianFinancialYear.INDIA_ZONE)
        val (mStart, mEnd) = IndianFinancialYear.currentMonthRange(today)
        val summary = DoubleEntryEngine.summarize(
            scopedAccounts,
            scopedEntries,
            IndianFinancialYear.localDateToStartMillis(mStart),
            IndianFinancialYear.localDateToEndMillis(mEnd)
        )
        val balMap = DoubleEntryEngine.computeAccountBalances(scopedAccounts, scopedEntries)
        val accountBalances = scopedAccounts
            .filter { it.type != AccountType.EXPENSE_CATEGORY && it.type != AccountType.INCOME_CATEGORY && it.type != AccountType.OPENING_EQUITY }
            .map { AccountBalance(it, balMap[it.id] ?: Money.ZERO) }

        // Last 6 months bars
        val bars = (5 downTo 0).map { offset ->
            val ref = today.minusMonths(offset.toLong())
            val (s, e) = IndianFinancialYear.currentMonthRange(ref)
            val ms = DoubleEntryEngine.summarize(
                scopedAccounts,
                scopedEntries,
                IndianFinancialYear.localDateToStartMillis(s),
                IndianFinancialYear.localDateToEndMillis(e)
            )
            MonthlyBarPoint(
                label = ref.month.getDisplayName(TextStyle.SHORT, Locale.ENGLISH),
                income = ms.periodIncome,
                expense = ms.periodExpense
            )
        }

        // Daily heatmap (last 28 days)
        val dailyMap = mutableMapOf<LocalDate, Long>()
        scopedEntries.filter { it.kind == TransactionKind.EXPENSE }.forEach { e ->
            val d = IndianFinancialYear.epochMillisToLocalDate(e.timestampMillis)
            dailyMap[d] = dailyMap.getOrDefault(d, 0L) + e.amount.paise
        }

        // Budget usage statuses
        val budgetStatuses = scopedBudgets.map { b ->
            val period = runCatching { BudgetPeriod.valueOf(b.period) }.getOrDefault(BudgetPeriod.MONTHLY)
            val (ps, pe) = when (period) {
                BudgetPeriod.DAILY -> today to today
                BudgetPeriod.WEEKLY -> today.minusDays(6) to today
                BudgetPeriod.MONTHLY -> mStart to mEnd
                BudgetPeriod.ANNUAL -> {
                    val fy = IndianFinancialYear.forDate(today)
                    fy.startDate to fy.endDate
                }
            }
            val psMs = IndianFinancialYear.localDateToStartMillis(ps)
            val peMs = IndianFinancialYear.localDateToEndMillis(pe)
            val spentPaise = scopedEntries
                .filter { it.kind == TransactionKind.EXPENSE && it.timestampMillis in psMs..peMs && it.primaryCategory.equals(b.category, true) }
                .sumOf { it.amount.paise }
            val limit = Money(b.limitPaise)
            val spent = Money(spentPaise)
            val pct = if (limit.isPositive) spent.percentageOf(limit).toInt() else 0
            BudgetStatusItem(b, spent, limit, pct)
        }

        val invCurrent = Money(scopedInvestments.sumOf { (it.quantity * it.currentPricePaise).toLong() })
        val invCost = Money(scopedInvestments.sumOf { (it.quantity * it.avgBuyPricePaise).toLong() })

        val aiReport = if (scopedEntries.isNotEmpty()) {
            SpendingIntelligenceEngine.analyze(scopedAccounts, scopedEntries, today)
        } else null

        val fyStartMonth = java.time.Month.of(core.prefs.fyStartMonth.coerceIn(1, 12))
        val fyLabel = IndianFinancialYear.forDate(today, fyStartMonth).label

        return AlphaUiState(
            ready = true,
            prefs = core.prefs,
            workspaces = core.workspaces,
            activeWorkspaceId = activeWsId,
            activeWorkspaceName = if (combined) "All Workspaces" else (activeWs?.name ?: "Personal"),
            combinedView = combined,
            members = scopedMembers,
            memberNames = memberNames,
            accounts = scopedAccounts,
            accountBalances = accountBalances,
            entries = scopedEntries,
            summary = summary,
            monthlyBars = bars,
            dailySpendHeatmap = dailyMap.mapValues { Money(it.value) },
            budgetStatuses = budgetStatuses,
            goals = scopedGoals,
            bills = scopedBills,
            investments = scopedInvestments,
            investmentCurrentTotal = invCurrent,
            investmentCostTotal = invCost,
            recurringRules = scopedRecurring,
            importBatches = batches,
            learnedMappings = learned,
            aiReport = aiReport,
            fyLabel = fyLabel
        )
    }

    fun clearToast() { _toastMessage.value = null }
    fun postToast(msg: String) { _toastMessage.value = msg }
    fun unlockApp() { _isUnlocked.value = true }

    private fun refreshWidgets() {
        viewModelScope.launch {
            runCatching { AlphaFinanceWidget().updateAll(appContext) }
        }
    }

    // Onboarding & Workspace
    fun completeOnboarding(
        ownerName: String,
        openingCash: Money,
        bankName: String,
        openingBank: Money,
        createFamily: Boolean,
        loadSample: Boolean
    ) = viewModelScope.launch {
        repository.initializeWorkspace(ownerName, openingCash, bankName, openingBank, createFamily, loadSample)
        _isUnlocked.value = true
        refreshWidgets()
        postToast(if (loadSample) "Sample Indian family workspace ready!" else "Alpha Finance workspace ready!")
    }

    fun switchWorkspace(workspaceId: String, combined: Boolean = false) = viewModelScope.launch {
        repository.prefs.setActiveWorkspace(workspaceId, combined)
    }

    fun createFamilyWorkspace(name: String) = viewModelScope.launch {
        val owner = uiState.value.members.firstOrNull()?.name ?: "Me"
        val id = repository.createFamilyWorkspace(name, owner)
        repository.prefs.setActiveWorkspace(id, false)
        postToast("Created family workspace '$name'")
    }

    fun addMember(name: String, role: WorkspaceRole, relationship: String, allowance: Money) = viewModelScope.launch {
        repository.upsertMember(uiState.value.activeWorkspaceId, name, role, relationship, allowance)
        postToast("Added $name (${role.displayName})")
    }

    // Transactions
    fun addExpense(amount: Money, fromAccId: String, category: String, merchant: String, method: PaymentMethod, notes: String, tags: List<String>, memberId: String?) = viewModelScope.launch {
        val wsId = uiState.value.accounts.firstOrNull { it.id == fromAccId }?.workspaceId ?: uiState.value.activeWorkspaceId
        repository.addExpense(wsId, amount, fromAccId, category, merchant, merchant, method, System.currentTimeMillis(), notes = notes, tags = tags, memberId = memberId)
        refreshWidgets()
        postToast("Saved ${amount.formatIndian(false)} expense")
    }

    fun addIncome(amount: Money, toAccId: String, category: String, source: String, method: PaymentMethod, notes: String, memberId: String?) = viewModelScope.launch {
        val wsId = uiState.value.accounts.firstOrNull { it.id == toAccId }?.workspaceId ?: uiState.value.activeWorkspaceId
        repository.addIncome(wsId, amount, toAccId, category, source, source, method, System.currentTimeMillis(), notes = notes, memberId = memberId)
        refreshWidgets()
        postToast("Saved ${amount.formatIndian(false)} income")
    }

    fun addTransfer(amount: Money, fromAccId: String, toAccId: String, kind: TransactionKind, title: String, method: PaymentMethod, notes: String, memberId: String?) = viewModelScope.launch {
        val wsId = uiState.value.accounts.firstOrNull { it.id == fromAccId }?.workspaceId ?: uiState.value.activeWorkspaceId
        repository.addTransfer(wsId, amount, fromAccId, toAccId, kind, title, method, System.currentTimeMillis(), notes, memberId)
        refreshWidgets()
        postToast("${kind.displayName} recorded (no double-counting)")
    }

    fun addSplitExpense(fromAccId: String, title: String, allocations: List<Pair<String, Money>>, method: PaymentMethod) = viewModelScope.launch {
        val wsId = uiState.value.accounts.firstOrNull { it.id == fromAccId }?.workspaceId ?: uiState.value.activeWorkspaceId
        repository.addSplitExpense(wsId, fromAccId, title, title, method, System.currentTimeMillis(), allocations)
        refreshWidgets()
        postToast("Split transaction saved across ${allocations.size} categories")
    }

    fun updateEntry(original: JournalEntry, title: String, merchant: String, category: String, amount: Money, notes: String, tags: List<String>) = viewModelScope.launch {
        repository.updateEntryDetails(original, title, merchant, category, amount, notes, tags)
        refreshWidgets()
        postToast("Transaction updated & audit logged")
    }

    fun recordRefund(original: JournalEntry, refundAmount: Money) = viewModelScope.launch {
        repository.recordRefundForEntry(original, refundAmount)
        refreshWidgets()
        postToast("Refund recorded (${refundAmount.formatIndian(false)})")
    }

    fun reverseEntry(original: JournalEntry, reason: String) = viewModelScope.launch {
        repository.reverseEntry(original, reason)
        refreshWidgets()
        postToast("Reversing journal entry created")
    }

    fun deleteEntry(entryId: String) = viewModelScope.launch {
        repository.deleteEntry(entryId)
        refreshWidgets()
        postToast("Transaction deleted (audit preserved)")
    }

    fun markReconciled(entryId: String) = viewModelScope.launch {
        repository.markReconciled(entryId)
        postToast("Marked reconciled")
    }

    fun observeAudit(entryId: String): Flow<List<AuditLogEntity>> = repository.observeAuditForEntry(entryId)

    // Accounts, Budgets, Goals, Bills, Investments, Recurring
    fun addAccount(name: String, type: AccountType, institution: String, lastFour: String, limit: Money) = viewModelScope.launch {
        repository.upsertAccount(uiState.value.activeWorkspaceId, name, type, institution, lastFour, limit)
        postToast("Account '$name' added")
    }

    fun addBudget(category: String, period: BudgetPeriod, limit: Money) = viewModelScope.launch {
        repository.upsertBudget(uiState.value.activeWorkspaceId, category, period, limit)
        postToast("Budget saved for $category")
    }

    fun deleteBudget(id: String) = viewModelScope.launch { repository.deleteBudget(id) }

    fun addGoal(name: String, target: Money, saved: Money, targetDateMillis: Long) = viewModelScope.launch {
        repository.upsertGoal(uiState.value.activeWorkspaceId, name, target, saved, targetDateMillis)
        postToast("Goal '$name' created")
    }

    fun contributeGoal(goal: SavingsGoalEntity, amount: Money) = viewModelScope.launch {
        repository.contributeToGoal(goal, amount)
        postToast("Added ${amount.formatIndian(false)} to ${goal.name}")
    }

    fun deleteGoal(id: String) = viewModelScope.launch { repository.deleteGoal(id) }

    fun addBill(name: String, category: BillCategory, amount: Money, dueDateMillis: Long, freq: RecurrenceFrequency, counterparty: String) = viewModelScope.launch {
        repository.upsertBill(uiState.value.activeWorkspaceId, name, category, amount, dueDateMillis, freq, counterparty)
        postToast("Bill '$name' added")
    }

    fun toggleBillPaid(id: String, paid: Boolean) = viewModelScope.launch {
        repository.setBillPaid(id, paid)
    }

    fun deleteBill(id: String) = viewModelScope.launch { repository.deleteBill(id) }

    fun addInvestment(name: String, type: InvestmentType, symbol: String, qty: Double, avgBuy: Money, current: Money, rateBps: Int) = viewModelScope.launch {
        repository.upsertInvestment(uiState.value.activeWorkspaceId, name, type, symbol, qty, avgBuy, current, rateBps)
        postToast("Holding '$name' saved")
    }

    fun deleteInvestment(id: String) = viewModelScope.launch { repository.deleteInvestment(id) }

    fun addRecurringRule(title: String, kind: TransactionKind, amount: Money, fromAccId: String, category: String, freq: RecurrenceFrequency) = viewModelScope.launch {
        repository.upsertRecurringRule(uiState.value.activeWorkspaceId, title, kind, amount, fromAccId, category, PaymentMethod.AUTO_DEBIT, freq, System.currentTimeMillis() + 86_400_000L * freq.approximateDays)
        postToast("Recurring rule created")
    }

    fun deleteRecurringRule(id: String) = viewModelScope.launch { repository.deleteRecurringRule(id) }

    // -------------------------------------------------------------------------
    // Intelligent Import & On-Device OCR Processing
    // -------------------------------------------------------------------------
    fun processDocumentUri(uri: Uri, fileName: String, mimeType: String) = viewModelScope.launch {
        _importQueue.value = ImportQueueState(isProcessing = true, fileName = fileName)
        try {
            val bytes = withContext(Dispatchers.IO) {
                appContext.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                    ?: error("Could not open selected file.")
            }
            val learned = uiState.value.learnedMappings
            val lower = fileName.lowercase()
            val parseResult = withContext(Dispatchers.Default) {
                when {
                    lower.endsWith(".csv") || mimeType.contains("csv") ->
                        CsvStatementParser.parse(String(bytes, Charsets.UTF_8), ImportSource.CSV, learned)
                    lower.endsWith(".xlsx") || mimeType.contains("spreadsheet") ->
                        XlsxStatementParser.parse(bytes.inputStream(), learned)
                    lower.endsWith(".pdf") || mimeType.contains("pdf") -> {
                        val embedded = PdfStatementParser.parse(bytes, learned)
                        if (embedded.transactions.isNotEmpty()) embedded
                        else {
                            // Scanned PDF fallback -> local PdfRenderer + ML Kit OCR
                            val ocrText = OnDeviceOcrEngine.recognizeScannedPdf(appContext, bytes)
                            if (ocrText.isNotBlank()) PdfStatementParser.parseExtractedText(ocrText, learned)
                            else embedded
                        }
                    }
                    else -> {
                        // Image: GPay / PhonePe / Paytm screenshot or bill photo
                        val ocrText = OnDeviceOcrEngine.recognizeFromUri(appContext, uri)
                        UpiReceiptOcrParser.parseOcrText(ocrText, learnedMappings = learned)
                    }
                }
            }
            val reconciled = DuplicateDetector.reconcileAgainstLedger(parseResult.transactions, uiState.value.entries)
            _importQueue.value = ImportQueueState(
                isProcessing = false,
                fileName = fileName,
                detectedLabel = parseResult.detectedBankOrApp.ifBlank { parseResult.source.displayName },
                source = parseResult.source,
                warnings = parseResult.warnings,
                reconciliation = reconciled
            )
        } catch (e: Exception) {
            _importQueue.value = ImportQueueState(
                isProcessing = false,
                fileName = fileName,
                warnings = listOf("Import error: ${e.message ?: "Unable to parse document"}")
            )
        }
    }

    fun processBitmapOcr(bitmap: android.graphics.Bitmap, label: String = "Captured Receipt") = viewModelScope.launch {
        _importQueue.value = ImportQueueState(isProcessing = true, fileName = label)
        try {
            val text = OnDeviceOcrEngine.recognizeFromBitmap(bitmap)
            val result = UpiReceiptOcrParser.parseOcrText(text, learnedMappings = uiState.value.learnedMappings)
            val reconciled = DuplicateDetector.reconcileAgainstLedger(result.transactions, uiState.value.entries)
            _importQueue.value = ImportQueueState(
                isProcessing = false,
                fileName = label,
                detectedLabel = result.detectedBankOrApp,
                source = result.source,
                warnings = result.warnings,
                reconciliation = reconciled
            )
        } catch (e: Exception) {
            _importQueue.value = ImportQueueState(isProcessing = false, fileName = label, warnings = listOf("OCR failed: ${e.message}"))
        }
    }

    fun processPastedText(text: String) = viewModelScope.launch {
        _importQueue.value = ImportQueueState(isProcessing = true, fileName = "Pasted Text")
        val result = withContext(Dispatchers.Default) {
            if (text.contains(",") && text.lines().size >= 2) {
                CsvStatementParser.parse(text, ImportSource.CSV, uiState.value.learnedMappings)
            } else {
                UpiReceiptOcrParser.parseOcrText(text, learnedMappings = uiState.value.learnedMappings)
            }
        }
        val reconciled = DuplicateDetector.reconcileAgainstLedger(result.transactions, uiState.value.entries)
        _importQueue.value = ImportQueueState(
            isProcessing = false,
            fileName = "Pasted Text",
            detectedLabel = result.detectedBankOrApp.ifBlank { result.source.displayName },
            source = result.source,
            warnings = result.warnings,
            reconciliation = reconciled
        )
    }

    fun toggleImportItem(itemId: String) {
        val current = _importQueue.value
        val rec = current.reconciliation ?: return
        val updated = rec.items.map { if (it.id == itemId) it.copy(selected = !it.selected) else it }
        _importQueue.value = current.copy(reconciliation = rec.copy(items = updated))
    }

    fun updateImportItemCategory(itemId: String, category: String) {
        val current = _importQueue.value
        val rec = current.reconciliation ?: return
        val updated = rec.items.map { if (it.id == itemId) it.copy(suggestedCategory = category) else it }
        _importQueue.value = current.copy(reconciliation = rec.copy(items = updated))
    }

    fun commitImportQueue(targetBankAccountId: String) = viewModelScope.launch {
        val q = _importQueue.value
        val rec = q.reconciliation ?: return@launch
        val count = repository.commitImportedBatch(
            workspaceId = uiState.value.activeWorkspaceId,
            targetBankAccountId = targetBankAccountId,
            fileName = q.fileName,
            source = q.source,
            items = rec.items,
            totalParsed = rec.items.size,
            duplicateCount = rec.duplicateCount,
            uncertainCount = rec.uncertainCount,
            memberId = uiState.value.members.firstOrNull()?.id
        )
        _importQueue.value = ImportQueueState()
        refreshWidgets()
        postToast("Imported $count transaction(s) into double-entry ledger")
    }

    fun clearImportQueue() { _importQueue.value = ImportQueueState() }

    // -------------------------------------------------------------------------
    // Smart AI Assistant
    // -------------------------------------------------------------------------
    fun askAssistant(query: String) {
        val trimmed = query.trim()
        if (trimmed.isEmpty()) return
        val s = uiState.value
        val upcoming = s.bills.filter { !it.isPaid }.take(6).map { it.name to Money(it.amountPaise) }
        val budgetList = s.budgetStatuses.map { Triple(it.budget.category, it.spent, it.limit) }
        val answer = SmartFinancialAssistant.answer(
            query = trimmed,
            context = AssistantContext(
                workspaceName = s.activeWorkspaceName,
                accounts = s.accounts,
                entries = s.entries,
                memberNames = s.memberNames,
                upcomingBillsSummary = upcoming,
                investmentCurrentTotal = s.investmentCurrentTotal,
                investmentCostTotal = s.investmentCostTotal,
                budgetUsageSummary = budgetList,
                masked = s.prefs.privacyMasked
            )
        )
        _chatMessages.value = _chatMessages.value +
            ChatMessage("u_${System.nanoTime()}", true, trimmed) +
            ChatMessage("a_${System.nanoTime()}", false, answer.body, answer)
    }

    // -------------------------------------------------------------------------
    // Export, Security, Backup & Settings
    // -------------------------------------------------------------------------
    suspend fun exportReport(format: String): File {
        val s = uiState.value
        return repository.exportFile(
            format = format,
            reportData = ExportReportData(
                workspaceName = s.activeWorkspaceName,
                periodLabel = "${IndianFinancialYear.formatMonthYear(LocalDate.now())} (${s.fyLabel})",
                summary = s.summary,
                accountBalances = s.accountBalances,
                entries = s.entries,
                memberNames = s.memberNames
            )
        )
    }

    suspend fun createEncryptedBackup(passphrase: String): File =
        repository.createEncryptedBackup(passphrase)

    suspend fun restoreBackup(uri: Uri, passphrase: String) {
        val bytes = withContext(Dispatchers.IO) {
            appContext.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                ?: error("Could not read backup file.")
        }
        repository.restoreFromEncryptedBackup(bytes, passphrase)
        refreshWidgets()
        postToast("Backup restored successfully!")
    }

    suspend fun verifyAuditIntegrity(): Pair<Boolean, Int> = repository.verifyAuditChainIntegrity()

    fun setThemeMode(mode: AppThemeMode) = viewModelScope.launch { repository.prefs.setThemeMode(mode) }
    fun togglePrivacyMask() = viewModelScope.launch { repository.prefs.setPrivacyMasked(!uiState.value.prefs.privacyMasked) }
    fun setBiometricEnabled(enabled: Boolean) = viewModelScope.launch { repository.prefs.setBiometricEnabled(enabled) }
    fun setFlagSecureEnabled(enabled: Boolean) = viewModelScope.launch { repository.prefs.setFlagSecureEnabled(enabled) }
    fun setFyStartMonth(month: Int) = viewModelScope.launch { repository.prefs.setFyStartMonth(month) }
    fun toggleDashboardCard(cardKey: String) = viewModelScope.launch {
        val cur = uiState.value.prefs.hiddenDashboardCards
        val next = if (cardKey in cur) cur - cardKey else cur + cardKey
        repository.prefs.setHiddenDashboardCards(next)
    }
    fun saveAppPin(pin: String) = viewModelScope.launch {
        repository.prefs.saveAppPin(pin)
        postToast("App PIN enabled")
    }
    fun disableAppPin() = viewModelScope.launch {
        repository.prefs.disableAppPin()
        postToast("App PIN disabled")
    }
    suspend fun verifyPin(pin: String): Boolean = repository.prefs.verifyAppPin(pin)
    fun wipeAllData() = viewModelScope.launch {
        repository.permanentlyDeleteAllData()
        _isUnlocked.value = true
        refreshWidgets()
        postToast("All data permanently erased")
    }
}
