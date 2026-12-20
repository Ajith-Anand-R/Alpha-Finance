package com.alphafinance.app.data

import android.content.Context
import com.alphafinance.core.ai.TransactionCategorizer
import com.alphafinance.core.common.AccountGroup
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.BillCategory
import com.alphafinance.core.common.BudgetPeriod
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.InvestmentType
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.RecurrenceFrequency
import com.alphafinance.core.common.StandardCategories
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.common.WorkspaceRole
import com.alphafinance.core.common.WorkspaceType
import com.alphafinance.core.database.AccountEntity
import com.alphafinance.core.database.AlphaFinanceDao
import com.alphafinance.core.database.AuditLogEntity
import com.alphafinance.core.database.BillDebtEntity
import com.alphafinance.core.database.BudgetEntity
import com.alphafinance.core.database.FamilyMemberEntity
import com.alphafinance.core.database.FullBackupPayload
import com.alphafinance.core.database.ImportBatchEntity
import com.alphafinance.core.database.InvestmentEntity
import com.alphafinance.core.database.JournalEntryEntity
import com.alphafinance.core.database.JournalEntryWithLines
import com.alphafinance.core.database.JournalLineEntity
import com.alphafinance.core.database.MerchantLearningEntity
import com.alphafinance.core.database.RecurringRuleEntity
import com.alphafinance.core.database.SavingsGoalEntity
import com.alphafinance.core.database.WorkspaceEntity
import com.alphafinance.core.export.CsvExporter
import com.alphafinance.core.export.ExportReportData
import com.alphafinance.core.export.PdfReportExporter
import com.alphafinance.core.export.XlsxExporter
import com.alphafinance.core.ledger.AuditRecord
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.JournalLine
import com.alphafinance.core.ledger.LedgerAccount
import com.alphafinance.core.ledger.SplitAllocation
import com.alphafinance.core.parser.ParsedTransaction
import com.alphafinance.core.security.KeystoreCryptoManager
import com.alphafinance.core.security.SecurePrefsStore
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class AlphaRepository @Inject constructor(
    @ApplicationContext private val context: Context,
    private val dao: AlphaFinanceDao,
    val prefs: SecurePrefsStore
) {
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }

    val workspaces: Flow<List<WorkspaceEntity>> = dao.observeWorkspaces()
    val members: Flow<List<FamilyMemberEntity>> = dao.observeAllMembers()
    val accounts: Flow<List<LedgerAccount>> = dao.observeAllAccounts().map { list -> list.map { it.toDomain() } }
    val entries: Flow<List<JournalEntry>> = dao.observeAllEntriesWithLines().map { list -> list.map { it.toDomain() } }
    val budgets: Flow<List<BudgetEntity>> = dao.observeAllBudgets()
    val goals: Flow<List<SavingsGoalEntity>> = dao.observeAllGoals()
    val bills: Flow<List<BillDebtEntity>> = dao.observeAllBills()
    val investments: Flow<List<InvestmentEntity>> = dao.observeAllInvestments()
    val recurringRules: Flow<List<RecurringRuleEntity>> = dao.observeActiveRecurringRules()
    val importBatches: Flow<List<ImportBatchEntity>> = dao.observeImportBatches()
    val learnedMappings: Flow<Map<String, String>> = dao.observeMerchantLearning()
        .map { list -> list.associate { it.normalizedMerchant to it.category } }

    fun observeAuditForEntry(entryId: String): Flow<List<AuditLogEntity>> = dao.observeAuditForEntry(entryId)

    // -------------------------------------------------------------------------
    // Workspace Initialization (Real clean setup + optional sample Indian family)
    // -------------------------------------------------------------------------
    suspend fun initializeWorkspace(
        ownerName: String,
        openingCash: Money,
        primaryBankName: String,
        openingBankBalance: Money,
        createFamilyWorkspace: Boolean,
        loadSampleFamilyData: Boolean
    ): String {
        val now = System.currentTimeMillis()
        val personalId = "ws_personal"
        dao.upsertWorkspace(
            WorkspaceEntity(
                id = personalId,
                name = "Personal",
                type = WorkspaceType.PERSONAL.name,
                createdAt = now,
                updatedAt = now
            )
        )
        val selfMemberId = "mem_self"
        dao.upsertMember(
            FamilyMemberEntity(
                id = selfMemberId,
                workspaceId = personalId,
                name = ownerName.trim().ifBlank { "Me" },
                role = WorkspaceRole.OWNER.name,
                relationship = "Self",
                colorHex = "#0E7C66",
                createdAt = now,
                updatedAt = now
            )
        )
        createStandardAccountsForWorkspace(personalId, includeBankName = primaryBankName.ifBlank { "Primary Bank" })

        val equityId = "${personalId}_acc_equity"
        if (openingCash.isPositive) {
            val e = DoubleEntryEngine.recordOpeningBalance(
                workspaceId = personalId,
                accountId = "${personalId}_acc_cash",
                accountGroup = AccountGroup.ASSET,
                equityAccountId = equityId,
                amount = openingCash,
                title = "Opening Cash in Hand",
                timestampMillis = now
            )
            persistEntryWithAudit(e, "CREATED", selfMemberId, "Opening cash balance set to ${openingCash.formatIndian(false)}")
        }
        if (openingBankBalance.isPositive) {
            val e = DoubleEntryEngine.recordOpeningBalance(
                workspaceId = personalId,
                accountId = "${personalId}_acc_bank",
                accountGroup = AccountGroup.ASSET,
                equityAccountId = equityId,
                amount = openingBankBalance,
                title = "Opening Bank Balance (${primaryBankName.ifBlank { "Primary Bank" }})",
                timestampMillis = now
            )
            persistEntryWithAudit(e, "CREATED", selfMemberId, "Opening bank balance set to ${openingBankBalance.formatIndian(false)}")
        }

        if (createFamilyWorkspace || loadSampleFamilyData) {
            val familyId = "ws_family"
            dao.upsertWorkspace(
                WorkspaceEntity(
                    id = familyId,
                    name = "Family",
                    type = WorkspaceType.FAMILY.name,
                    createdAt = now,
                    updatedAt = now
                )
            )
            createStandardAccountsForWorkspace(familyId, includeBankName = "Joint Family Bank")
            dao.upsertMember(
                FamilyMemberEntity(
                    id = "mem_fam_owner",
                    workspaceId = familyId,
                    name = ownerName.trim().ifBlank { "Me" },
                    role = WorkspaceRole.OWNER.name,
                    relationship = "Owner",
                    colorHex = "#0E7C66",
                    createdAt = now,
                    updatedAt = now
                )
            )
            if (loadSampleFamilyData) {
                seedSampleIndianFamilyData(personalId, familyId, selfMemberId, ownerName.ifBlank { "Aarav" })
            }
        }

        prefs.setActiveWorkspace(personalId, combined = false)
        prefs.setOnboardingCompleted(true)
        return personalId
    }

    suspend fun createFamilyWorkspace(name: String, ownerName: String): String {
        val now = System.currentTimeMillis()
        val id = "ws_fam_${UUID.randomUUID().toString().take(8)}"
        dao.upsertWorkspace(
            WorkspaceEntity(id = id, name = name.trim().ifBlank { "Family" }, type = WorkspaceType.FAMILY.name, createdAt = now, updatedAt = now)
        )
        createStandardAccountsForWorkspace(id, includeBankName = "Family Joint Account")
        dao.upsertMember(
            FamilyMemberEntity(
                id = "mem_${UUID.randomUUID().toString().take(8)}",
                workspaceId = id,
                name = ownerName.ifBlank { "Owner" },
                role = WorkspaceRole.OWNER.name,
                relationship = "Owner",
                colorHex = "#0E7C66",
                createdAt = now,
                updatedAt = now
            )
        )
        return id
    }

    private suspend fun createStandardAccountsForWorkspace(workspaceId: String, includeBankName: String) {
        val now = System.currentTimeMillis()
        val list = mutableListOf(
            AccountEntity("${workspaceId}_acc_cash", workspaceId, "Cash in Hand", AccountType.CASH_IN_HAND.name, "Physical Cash", "", 0L, isDefaultCash = true, isActive = true, updatedAt = now),
            AccountEntity("${workspaceId}_acc_bank", workspaceId, includeBankName, AccountType.BANK_SAVINGS.name, includeBankName, "4821", 0L, false, true, now),
            AccountEntity("${workspaceId}_acc_upi", workspaceId, "UPI / Wallet", AccountType.UPI_WALLET.name, "UPI", "", 0L, false, true, now),
            AccountEntity("${workspaceId}_acc_cc", workspaceId, "Credit Card", AccountType.CREDIT_CARD.name, "Card", "9012", 150_000_00L, false, true, now),
            AccountEntity("${workspaceId}_acc_loan", workspaceId, "Loans / EMIs", AccountType.LOAN.name, "Loan", "", 0L, false, true, now),
            AccountEntity("${workspaceId}_acc_inv", workspaceId, "Investments", AccountType.INVESTMENT.name, "Portfolio", "", 0L, false, true, now),
            AccountEntity("${workspaceId}_acc_lent", workspaceId, "Money Lent", AccountType.RECEIVABLE.name, "Receivables", "", 0L, false, true, now),
            AccountEntity("${workspaceId}_acc_borrowed", workspaceId, "Money Borrowed", AccountType.PAYABLE.name, "Payables", "", 0L, false, true, now),
            AccountEntity("${workspaceId}_acc_equity", workspaceId, "Opening Equity", AccountType.OPENING_EQUITY.name, "System", "", 0L, false, true, now)
        )
        StandardCategories.EXPENSE_CATEGORIES.forEach { cat ->
            list.add(
                AccountEntity(
                    id = categoryAccountId(workspaceId, cat, isIncome = false),
                    workspaceId = workspaceId,
                    name = cat,
                    type = AccountType.EXPENSE_CATEGORY.name,
                    updatedAt = now
                )
            )
        }
        StandardCategories.INCOME_CATEGORIES.forEach { cat ->
            list.add(
                AccountEntity(
                    id = categoryAccountId(workspaceId, cat, isIncome = true),
                    workspaceId = workspaceId,
                    name = cat,
                    type = AccountType.INCOME_CATEGORY.name,
                    updatedAt = now
                )
            )
        }
        dao.upsertAccounts(list)
    }

    fun categoryAccountId(workspaceId: String, category: String, isIncome: Boolean): String {
        val slug = category.lowercase().replace(Regex("[^a-z0-9]+"), "_").trim('_')
        val prefix = if (isIncome) "inc" else "exp"
        return "${workspaceId}_${prefix}_$slug"
    }

    private suspend fun ensureCategoryAccount(workspaceId: String, category: String, isIncome: Boolean): String {
        val id = categoryAccountId(workspaceId, category, isIncome)
        val existing = dao.getAllAccounts().any { it.id == id }
        if (!existing) {
            dao.upsertAccount(
                AccountEntity(
                    id = id,
                    workspaceId = workspaceId,
                    name = category,
                    type = if (isIncome) AccountType.INCOME_CATEGORY.name else AccountType.EXPENSE_CATEGORY.name,
                    updatedAt = System.currentTimeMillis()
                )
            )
        }
        return id
    }

    // -------------------------------------------------------------------------
    // Double-Entry Ledger Operations + Tamper-Evident Audit Chain
    // -------------------------------------------------------------------------
    suspend fun persistEntryWithAudit(
        entry: JournalEntry,
        action: String,
        actorMemberId: String,
        summary: String
    ) {
        DoubleEntryEngine.validateEntry(entry)
        val now = System.currentTimeMillis()
        val entity = entry.toEntity(now)
        val lineEntities = entry.lines.map { it.toEntity() }
        dao.saveBalancedEntry(entity, lineEntities)

        val prev = dao.getLatestAuditLog()?.recordHash ?: DoubleEntryEngine.GENESIS_HASH
        val hash = DoubleEntryEngine.computeAuditHash(prev, entry.id, action, actorMemberId, summary, now)
        dao.insertAuditLog(
            AuditLogEntity(
                id = UUID.randomUUID().toString(),
                entryId = entry.id,
                workspaceId = entry.workspaceId,
                action = action,
                actorMemberId = actorMemberId,
                summary = summary,
                timestampMillis = now,
                previousHash = prev,
                recordHash = hash
            )
        )
    }

    suspend fun addExpense(
        workspaceId: String,
        amount: Money,
        paidFromAccountId: String,
        category: String,
        title: String,
        merchant: String,
        paymentMethod: PaymentMethod,
        timestampMillis: Long,
        referenceId: String = "",
        notes: String = "",
        tags: List<String> = emptyList(),
        memberId: String? = null,
        importSource: ImportSource = ImportSource.MANUAL,
        confidenceScore: Float = 1.0f,
        receiptPath: String? = null
    ) {
        val expAccId = ensureCategoryAccount(workspaceId, category, isIncome = false)
        val entry = DoubleEntryEngine.recordExpense(
            workspaceId = workspaceId,
            amount = amount,
            paidFromAccountId = paidFromAccountId,
            expenseAccountId = expAccId,
            category = category,
            title = title,
            merchant = merchant.ifBlank { title },
            paymentMethod = paymentMethod,
            timestampMillis = timestampMillis,
            referenceId = referenceId,
            notes = notes,
            tags = tags,
            memberId = memberId,
            importSource = importSource,
            confidenceScore = confidenceScore,
            receiptPath = receiptPath
        )
        persistEntryWithAudit(entry, "CREATED", memberId ?: "self", "Expense ${amount.formatIndian(false)} at $merchant [$category]")
        learnMerchantCategory(merchant.ifBlank { title }, category)
    }

    suspend fun addIncome(
        workspaceId: String,
        amount: Money,
        receivedIntoAccountId: String,
        category: String,
        title: String,
        merchant: String,
        paymentMethod: PaymentMethod,
        timestampMillis: Long,
        referenceId: String = "",
        notes: String = "",
        tags: List<String> = emptyList(),
        memberId: String? = null,
        importSource: ImportSource = ImportSource.MANUAL
    ) {
        val incAccId = ensureCategoryAccount(workspaceId, category, isIncome = true)
        val entry = DoubleEntryEngine.recordIncome(
            workspaceId = workspaceId,
            amount = amount,
            receivedIntoAccountId = receivedIntoAccountId,
            incomeAccountId = incAccId,
            category = category,
            title = title,
            merchant = merchant.ifBlank { title },
            paymentMethod = paymentMethod,
            timestampMillis = timestampMillis,
            referenceId = referenceId,
            notes = notes,
            tags = tags,
            memberId = memberId,
            importSource = importSource
        )
        persistEntryWithAudit(entry, "CREATED", memberId ?: "self", "Income ${amount.formatIndian(false)} from $merchant [$category]")
    }

    suspend fun addTransfer(
        workspaceId: String,
        amount: Money,
        fromAccountId: String,
        toAccountId: String,
        kind: TransactionKind,
        title: String,
        paymentMethod: PaymentMethod,
        timestampMillis: Long,
        notes: String = "",
        memberId: String? = null
    ) {
        val entry = DoubleEntryEngine.recordTransfer(
            workspaceId = workspaceId,
            amount = amount,
            fromAccountId = fromAccountId,
            toAccountId = toAccountId,
            kind = kind,
            title = title,
            paymentMethod = paymentMethod,
            timestampMillis = timestampMillis,
            notes = notes,
            memberId = memberId
        )
        persistEntryWithAudit(entry, "CREATED", memberId ?: "self", "${kind.displayName}: ${amount.formatIndian(false)}")
    }

    suspend fun addSplitExpense(
        workspaceId: String,
        paidFromAccountId: String,
        title: String,
        merchant: String,
        paymentMethod: PaymentMethod,
        timestampMillis: Long,
        allocations: List<Pair<String, Money>>, // category to amount
        notes: String = "",
        memberId: String? = null
    ) {
        val splitObjs = allocations.map { (cat, amt) ->
            val accId = ensureCategoryAccount(workspaceId, cat, isIncome = false)
            SplitAllocation(expenseAccountId = accId, category = cat, amount = amt, memberId = memberId)
        }
        val entry = DoubleEntryEngine.recordSplitExpense(
            workspaceId = workspaceId,
            paidFromAccountId = paidFromAccountId,
            splits = splitObjs,
            title = title,
            merchant = merchant,
            paymentMethod = paymentMethod,
            timestampMillis = timestampMillis,
            notes = notes,
            memberId = memberId
        )
        persistEntryWithAudit(entry, "SPLIT", memberId ?: "self", "Split across ${allocations.size} categories totaling ${entry.amount.formatIndian(false)}")
    }

    suspend fun recordRefundForEntry(original: JournalEntry, refundAmount: Money) {
        val paidFromAccountId = original.lines.firstOrNull { it.credit.isPositive }?.accountId ?: return
        val expAccId = ensureCategoryAccount(original.workspaceId, original.primaryCategory, isIncome = false)
        val refund = DoubleEntryEngine.recordRefund(
            workspaceId = original.workspaceId,
            amount = refundAmount,
            refundedToAccountId = paidFromAccountId,
            expenseAccountId = expAccId,
            category = original.primaryCategory,
            title = "Refund: ${original.title}",
            merchant = original.merchant,
            paymentMethod = original.paymentMethod,
            linkedEntryId = original.id,
            memberId = original.memberId
        )
        persistEntryWithAudit(refund, "REFUND", original.memberId ?: "self", "Refund ${refundAmount.formatIndian(false)} for ${original.title}")
    }

    suspend fun reverseEntry(original: JournalEntry, reason: String) {
        val reversal = DoubleEntryEngine.createReversal(original, reason)
        persistEntryWithAudit(reversal, "REVERSED", original.memberId ?: "self", "Reversed '${original.title}': $reason")
    }

    suspend fun updateEntryDetails(
        original: JournalEntry,
        newTitle: String,
        newMerchant: String,
        newCategory: String,
        newAmount: Money,
        newNotes: String,
        newTags: List<String>
    ) {
        val isIncome = original.kind == TransactionKind.INCOME
        val updated = if (original.kind == TransactionKind.EXPENSE || original.kind == TransactionKind.INCOME) {
            val catAccId = ensureCategoryAccount(original.workspaceId, newCategory, isIncome)
            val bankLine = if (isIncome) original.lines.firstOrNull { it.debit.isPositive } else original.lines.firstOrNull { it.credit.isPositive }
            val counterId = bankLine?.accountId ?: catAccId
            val newLines = if (isIncome) {
                listOf(
                    JournalLine("${original.id}_dr", original.id, counterId, debit = newAmount, category = newCategory, memo = newTitle, memberId = original.memberId),
                    JournalLine("${original.id}_cr", original.id, catAccId, credit = newAmount, category = newCategory, memo = newTitle, memberId = original.memberId)
                )
            } else {
                listOf(
                    JournalLine("${original.id}_dr", original.id, catAccId, debit = newAmount, category = newCategory, memo = newTitle, memberId = original.memberId),
                    JournalLine("${original.id}_cr", original.id, counterId, credit = newAmount, category = newCategory, memo = newTitle, memberId = original.memberId)
                )
            }
            original.copy(title = newTitle, merchant = newMerchant, notes = newNotes, tags = newTags, lines = newLines)
        } else {
            original.copy(title = newTitle, merchant = newMerchant, notes = newNotes, tags = newTags)
        }
        persistEntryWithAudit(updated, "EDITED", original.memberId ?: "self", "Edited to '$newTitle' (${newAmount.formatIndian(false)}, $newCategory)")
        if (original.kind == TransactionKind.EXPENSE) learnMerchantCategory(newMerchant, newCategory)
    }

    suspend fun deleteEntry(entryId: String, actorMemberId: String = "self") {
        val now = System.currentTimeMillis()
        dao.softDeleteEntry(entryId, now)
        val prev = dao.getLatestAuditLog()?.recordHash ?: DoubleEntryEngine.GENESIS_HASH
        val hash = DoubleEntryEngine.computeAuditHash(prev, entryId, "DELETED", actorMemberId, "Entry soft-deleted", now)
        dao.insertAuditLog(AuditLogEntity(UUID.randomUUID().toString(), entryId, "", "DELETED", actorMemberId, "Entry soft-deleted", now, prev, hash))
    }

    suspend fun markReconciled(entryId: String) {
        dao.updateReconciliationStatus(entryId, ReconciliationStatus.RECONCILED.name, System.currentTimeMillis())
    }

    suspend fun learnMerchantCategory(merchant: String, category: String) {
        val key = TransactionCategorizer.normalizeMerchantKey(merchant)
        if (key.length < 3 || category.isBlank()) return
        dao.upsertMerchantLearning(MerchantLearningEntity(key, category, 1, System.currentTimeMillis()))
    }

    suspend fun commitImportedBatch(
        workspaceId: String,
        targetBankAccountId: String,
        fileName: String,
        source: ImportSource,
        items: List<ParsedTransaction>,
        totalParsed: Int,
        duplicateCount: Int,
        uncertainCount: Int,
        memberId: String? = null
    ): Int {
        val selected = items.filter { it.selected }
        var imported = 0
        for (item in selected) {
            when (item.detectedKind) {
                TransactionKind.CASH_WITHDRAWAL -> {
                    addTransfer(
                        workspaceId = workspaceId,
                        amount = item.amount,
                        fromAccountId = targetBankAccountId,
                        toAccountId = "${workspaceId}_acc_cash",
                        kind = TransactionKind.CASH_WITHDRAWAL,
                        title = item.merchant.ifBlank { "ATM Cash Withdrawal" },
                        paymentMethod = PaymentMethod.CASH,
                        timestampMillis = item.dateEpochMillis,
                        notes = item.description,
                        memberId = memberId
                    )
                }
                TransactionKind.CASH_DEPOSIT -> {
                    addTransfer(
                        workspaceId = workspaceId,
                        amount = item.amount,
                        fromAccountId = "${workspaceId}_acc_cash",
                        toAccountId = targetBankAccountId,
                        kind = TransactionKind.CASH_DEPOSIT,
                        title = item.merchant.ifBlank { "Cash Deposit" },
                        paymentMethod = PaymentMethod.CASH,
                        timestampMillis = item.dateEpochMillis,
                        notes = item.description,
                        memberId = memberId
                    )
                }
                TransactionKind.CREDIT_CARD_PAYMENT -> {
                    addTransfer(
                        workspaceId = workspaceId,
                        amount = item.amount,
                        fromAccountId = targetBankAccountId,
                        toAccountId = "${workspaceId}_acc_cc",
                        kind = TransactionKind.CREDIT_CARD_PAYMENT,
                        title = item.merchant.ifBlank { "Credit Card Bill Payment" },
                        paymentMethod = item.paymentMethod,
                        timestampMillis = item.dateEpochMillis,
                        notes = item.description,
                        memberId = memberId
                    )
                }
                else -> {
                    if (item.isCredit) {
                        addIncome(
                            workspaceId = workspaceId,
                            amount = item.amount,
                            receivedIntoAccountId = targetBankAccountId,
                            category = item.suggestedCategory,
                            title = item.merchant,
                            merchant = item.merchant,
                            paymentMethod = item.paymentMethod,
                            timestampMillis = item.dateEpochMillis,
                            referenceId = item.referenceId,
                            notes = item.description,
                            memberId = memberId,
                            importSource = item.source
                        )
                    } else {
                        addExpense(
                            workspaceId = workspaceId,
                            amount = item.amount,
                            paidFromAccountId = targetBankAccountId,
                            category = item.suggestedCategory,
                            title = item.merchant,
                            merchant = item.merchant,
                            paymentMethod = item.paymentMethod,
                            timestampMillis = item.dateEpochMillis,
                            referenceId = item.referenceId,
                            notes = item.description,
                            memberId = memberId,
                            importSource = item.source,
                            confidenceScore = item.confidenceScore
                        )
                    }
                }
            }
            imported++
        }
        dao.insertImportBatch(
            ImportBatchEntity(
                id = UUID.randomUUID().toString(),
                workspaceId = workspaceId,
                fileName = fileName,
                source = source.name,
                totalParsed = totalParsed,
                importedCount = imported,
                duplicateCount = duplicateCount,
                uncertainCount = uncertainCount,
                createdAt = System.currentTimeMillis()
            )
        )
        return imported
    }

    // -------------------------------------------------------------------------
    // Accounts, Members, Budgets, Goals, Bills, Investments, Recurring
    // -------------------------------------------------------------------------
    suspend fun upsertAccount(workspaceId: String, name: String, type: AccountType, institution: String, lastFour: String, creditLimit: Money) {
        val now = System.currentTimeMillis()
        dao.upsertAccount(
            AccountEntity(
                id = "${workspaceId}_acc_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                name = name.trim(),
                type = type.name,
                institution = institution.trim(),
                lastFourDigits = lastFour.filter { it.isDigit() }.takeLast(4),
                creditLimitPaise = creditLimit.paise,
                updatedAt = now
            )
        )
    }

    suspend fun upsertMember(workspaceId: String, name: String, role: WorkspaceRole, relationship: String, allowance: Money) {
        val colors = listOf("#0E7C66", "#2563EB", "#9333EA", "#D97706", "#DC2626", "#0891B2")
        val now = System.currentTimeMillis()
        dao.upsertMember(
            FamilyMemberEntity(
                id = "mem_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                name = name.trim(),
                role = role.name,
                relationship = relationship.trim().ifBlank { "Member" },
                colorHex = colors[Math.abs(name.hashCode()) % colors.size],
                monthlyAllowancePaise = allowance.paise,
                createdAt = now,
                updatedAt = now
            )
        )
    }

    suspend fun upsertBudget(workspaceId: String, category: String, period: BudgetPeriod, limit: Money, threshold: Int = 80) {
        dao.upsertBudget(
            BudgetEntity(
                id = "b_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                category = category,
                period = period.name,
                limitPaise = limit.paise,
                alertThresholdPercent = threshold.coerceIn(50, 100),
                updatedAt = System.currentTimeMillis()
            )
        )
    }

    suspend fun deleteBudget(id: String) = dao.deleteBudget(id)

    suspend fun upsertGoal(workspaceId: String, name: String, target: Money, saved: Money, targetDateMillis: Long) {
        dao.upsertGoal(
            SavingsGoalEntity(
                id = "g_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                name = name.trim(),
                targetPaise = target.paise,
                savedPaise = saved.paise,
                targetDateMillis = targetDateMillis,
                updatedAt = System.currentTimeMillis()
            )
        )
    }

    suspend fun contributeToGoal(goal: SavingsGoalEntity, addAmount: Money) {
        dao.upsertGoal(goal.copy(savedPaise = goal.savedPaise + addAmount.paise, updatedAt = System.currentTimeMillis()))
    }

    suspend fun deleteGoal(id: String) = dao.deleteGoal(id)

    suspend fun upsertBill(
        workspaceId: String,
        name: String,
        category: BillCategory,
        amount: Money,
        dueDateMillis: Long,
        frequency: RecurrenceFrequency,
        counterparty: String,
        notes: String = ""
    ) {
        dao.upsertBill(
            BillDebtEntity(
                id = "bill_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                name = name.trim(),
                category = category.name,
                amountPaise = amount.paise,
                dueDateMillis = dueDateMillis,
                frequency = frequency.name,
                counterparty = counterparty.trim(),
                notes = notes.trim(),
                updatedAt = System.currentTimeMillis()
            )
        )
    }

    suspend fun setBillPaid(id: String, paid: Boolean) = dao.setBillPaid(id, paid, System.currentTimeMillis())
    suspend fun deleteBill(id: String) = dao.deleteBill(id)

    suspend fun upsertInvestment(
        workspaceId: String,
        name: String,
        type: InvestmentType,
        symbol: String,
        quantity: Double,
        avgBuyPrice: Money,
        currentPrice: Money,
        interestRateBps: Int = 0
    ) {
        dao.upsertInvestment(
            InvestmentEntity(
                id = "inv_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                name = name.trim(),
                type = type.name,
                symbolOrFolio = symbol.trim(),
                quantity = quantity,
                avgBuyPricePaise = avgBuyPrice.paise,
                currentPricePaise = currentPrice.paise,
                interestRateBps = interestRateBps,
                updatedAt = System.currentTimeMillis()
            )
        )
    }

    suspend fun deleteInvestment(id: String) = dao.deleteInvestment(id)

    suspend fun upsertRecurringRule(
        workspaceId: String,
        title: String,
        kind: TransactionKind,
        amount: Money,
        fromAccountId: String,
        category: String,
        paymentMethod: PaymentMethod,
        frequency: RecurrenceFrequency,
        nextRunMillis: Long
    ) {
        val isInc = kind == TransactionKind.INCOME
        val toId = ensureCategoryAccount(workspaceId, category, isInc)
        dao.upsertRecurringRule(
            RecurringRuleEntity(
                id = "rec_${UUID.randomUUID().toString().take(8)}",
                workspaceId = workspaceId,
                title = title.trim(),
                kind = kind.name,
                amountPaise = amount.paise,
                fromAccountId = fromAccountId,
                toAccountId = toId,
                category = category,
                paymentMethod = paymentMethod.name,
                frequency = frequency.name,
                nextRunMillis = nextRunMillis,
                updatedAt = System.currentTimeMillis()
            )
        )
    }

    suspend fun deleteRecurringRule(id: String) = dao.deleteRecurringRule(id)

    // -------------------------------------------------------------------------
    // Integrity Verification, Export (CSV / XLSX / PDF), Encrypted Backup & Wipe
    // -------------------------------------------------------------------------
    suspend fun verifyAuditChainIntegrity(): Pair<Boolean, Int> {
        val logs = dao.getAllAuditLogs().map {
            AuditRecord(it.id, it.entryId, it.workspaceId, it.action, it.actorMemberId, it.summary, it.timestampMillis, it.previousHash, it.recordHash)
        }
        return DoubleEntryEngine.verifyAuditChain(logs) to logs.size
    }

    suspend fun exportFile(format: String, reportData: ExportReportData): File = withContext(Dispatchers.IO) {
        val dir = File(context.cacheDir, "exports").apply { mkdirs() }
        val ext = format.lowercase()
        val file = File(dir, "AlphaFinance_${System.currentTimeMillis()}.$ext")
        val bytes = when (ext) {
            "csv" -> CsvExporter.exportTransactions(reportData.entries, reportData.memberNames)
            "xlsx" -> XlsxExporter.exportReport(reportData)
            else -> PdfReportExporter.exportReport(reportData)
        }
        file.writeBytes(bytes)
        file
    }

    suspend fun createEncryptedBackup(passphrase: String): File = withContext(Dispatchers.IO) {
        val payload = FullBackupPayload(
            exportedAtMillis = System.currentTimeMillis(),
            workspaces = dao.getAllWorkspaces(),
            members = dao.getAllMembers(),
            accounts = dao.getAllAccounts(),
            entries = dao.getAllEntriesRaw(),
            lines = dao.getAllLinesRaw(),
            auditLogs = dao.getAllAuditLogs(),
            budgets = dao.getAllBudgets(),
            goals = dao.getAllGoals(),
            bills = dao.getAllBills(),
            investments = dao.getAllInvestments(),
            recurringRules = dao.getAllRecurringRules(),
            merchantLearning = dao.getAllMerchantLearning()
        )
        val rawBytes = json.encodeToString(FullBackupPayload.serializer(), payload).toByteArray(Charsets.UTF_8)
        val encrypted = KeystoreCryptoManager.encryptWithPassphrase(rawBytes, passphrase.toCharArray())
        val dir = File(context.filesDir, "backups").apply { mkdirs() }
        val file = File(dir, "AlphaFinance_Backup_${System.currentTimeMillis()}.afbak")
        file.writeBytes(encrypted)
        file
    }

    suspend fun restoreFromEncryptedBackup(archiveBytes: ByteArray, passphrase: String) = withContext(Dispatchers.IO) {
        val decrypted = KeystoreCryptoManager.decryptWithPassphrase(archiveBytes, passphrase.toCharArray())
        val payload = json.decodeFromString(FullBackupPayload.serializer(), String(decrypted, Charsets.UTF_8))
        dao.restoreFromBackup(payload)
        payload.workspaces.firstOrNull()?.let { prefs.setActiveWorkspace(it.id, false) }
    }

    suspend fun permanentlyDeleteAllData() = withContext(Dispatchers.IO) {
        dao.clearAllTablesForRestore()
        File(context.filesDir, "backups").deleteRecursively()
        File(context.filesDir, "receipts").deleteRecursively()
        File(context.cacheDir, "exports").deleteRecursively()
        prefs.clearAll()
    }

    // -------------------------------------------------------------------------
    // Explicit Optional Sample Dataset (Indian Personal & Family Showcase)
    // -------------------------------------------------------------------------
    private suspend fun seedSampleIndianFamilyData(
        personalId: String,
        familyId: String,
        selfMemberId: String,
        ownerName: String
    ) {
        val today = LocalDate.now(ZoneId.of("Asia/Kolkata"))
        fun dayMs(daysAgo: Long): Long = today.minusDays(daysAgo).atStartOfDay(ZoneId.of("Asia/Kolkata")).toInstant().toEpochMilli() + 36_000_000L

        val spouseId = "mem_fam_spouse"
        val parentId = "mem_fam_parent"
        dao.upsertMembers(
            listOf(
                FamilyMemberEntity(spouseId, familyId, "Priya", WorkspaceRole.ADMIN.name, "Spouse", "#2563EB", 35_000_00L, true, dayMs(90), dayMs(90)),
                FamilyMemberEntity(parentId, familyId, "Ramesh (Dad)", WorkspaceRole.VIEWER.name, "Father", "#D97706", 15_000_00L, true, dayMs(90), dayMs(90))
            )
        )

        val pBank = "${personalId}_acc_bank"
        val pCash = "${personalId}_acc_cash"
        val pCc = "${personalId}_acc_cc"
        val fBank = "${familyId}_acc_bank"
        val fCash = "${familyId}_acc_cash"
        val fEq = "${familyId}_acc_equity"

        // Opening family bank & cash
        persistEntryWithAudit(
            DoubleEntryEngine.recordOpeningBalance(familyId, fBank, AccountGroup.ASSET, fEq, Money.fromRupees(2_45_000), "Joint Bank Opening", dayMs(60)),
            "CREATED", "mem_fam_owner", "Family joint opening"
        )
        persistEntryWithAudit(
            DoubleEntryEngine.recordOpeningBalance(familyId, fCash, AccountGroup.ASSET, fEq, Money.fromRupees(12_000), "Home Cash Opening", dayMs(60)),
            "CREATED", "mem_fam_owner", "Home cash opening"
        )

        // Personal income & expenses
        addIncome(personalId, Money.fromRupees(1_15_000), pBank, "Salary", "Monthly Salary", "Tech Corp India", PaymentMethod.NEFT, dayMs(18), "NEFT2026SAL01", memberId = selfMemberId)
        addIncome(personalId, Money.fromRupees(1_15_000), pBank, "Salary", "Monthly Salary", "Tech Corp India", PaymentMethod.NEFT, dayMs(48), "NEFT2026SAL00", memberId = selfMemberId)
        addTransfer(personalId, Money.fromRupees(5_000), pBank, pCash, TransactionKind.CASH_WITHDRAWAL, "ATM Cash Withdrawal", PaymentMethod.CASH, dayMs(12), memberId = selfMemberId)
        addExpense(personalId, Money.fromRupees(680), pCash, "Groceries", "Fresh Vegetables", "Local Sabzi Mandi", PaymentMethod.CASH, dayMs(11), memberId = selfMemberId)
        addExpense(personalId, Money.fromRupees(540), pBank, "Food & Dining", "Swiggy Dinner", "Swiggy", PaymentMethod.UPI, dayMs(2), "UPI412987654", memberId = selfMemberId)
        addExpense(personalId, Money.fromRupees(1_240), pBank, "Food & Dining", "Weekend Biryani", "Zomato", PaymentMethod.UPI, dayMs(5), memberId = selfMemberId)
        addExpense(personalId, Money.fromRupees(649), pCc, "Subscriptions", "Netflix Standard", "Netflix India", PaymentMethod.CARD_CREDIT, dayMs(9), memberId = selfMemberId)
        addExpense(personalId, Money.fromRupees(2_100), pBank, "Fuel & Transport", "Petrol Refill", "IndianOil Pump", PaymentMethod.UPI, dayMs(7), memberId = selfMemberId)
        addExpense(personalId, Money.fromRupees(3_850), pCc, "Shopping", "Amazon Order", "Amazon India", PaymentMethod.CARD_CREDIT, dayMs(4), memberId = selfMemberId)

        // Family shared expenses
        addIncome(familyId, Money.fromRupees(85_000), fBank, "Salary", "Priya Salary Contribution", "FinServe Ltd", PaymentMethod.IMPS, dayMs(16), memberId = spouseId)
        addExpense(familyId, Money.fromRupees(28_000), fBank, "Rent & Housing", "Apartment Rent", "NoBroker Rent", PaymentMethod.UPI, dayMs(15), memberId = "mem_fam_owner")
        addExpense(familyId, Money.fromRupees(6_450), fBank, "Groceries", "Monthly Ration", "DMart Supermart", PaymentMethod.CARD_DEBIT, dayMs(10), memberId = spouseId)
        addExpense(familyId, Money.fromRupees(3_120), fBank, "Utilities & Bills", "Electricity Bill", "BESCOM", PaymentMethod.UPI, dayMs(8), memberId = "mem_fam_owner")
        addExpense(familyId, Money.fromRupees(1_850), fBank, "Healthcare", "Medicines", "Apollo Pharmacy", PaymentMethod.UPI, dayMs(6), memberId = parentId)
        addExpense(familyId, Money.fromRupees(2_400), fCash, "Family & Kids", "School Books", "Landmark Books", PaymentMethod.CASH, dayMs(3), memberId = spouseId)

        // Budgets, Goals, Bills & Investments
        upsertBudget(personalId, "Food & Dining", BudgetPeriod.MONTHLY, Money.fromRupees(5_000))
        upsertBudget(personalId, "Shopping", BudgetPeriod.MONTHLY, Money.fromRupees(6_000))
        upsertBudget(familyId, "Groceries", BudgetPeriod.MONTHLY, Money.fromRupees(12_000))
        upsertGoal(familyId, "Emergency Fund (6 mo)", Money.fromRupees(4_50_000), Money.fromRupees(2_45_000), dayMs(-180))
        upsertGoal(personalId, "Goa Family Trip", Money.fromRupees(80_000), Money.fromRupees(32_000), dayMs(-90))

        upsertBill(familyId, "Home Electricity (BESCOM)", BillCategory.ELECTRICITY, Money.fromRupees(3_100), dayMs(-5), RecurrenceFrequency.MONTHLY, "BESCOM")
        upsertBill(personalId, "Car Loan EMI", BillCategory.EMI, Money.fromRupees(14_500), dayMs(-8), RecurrenceFrequency.MONTHLY, "HDFC Bank")
        upsertBill(personalId, "Netflix Subscription", BillCategory.SUBSCRIPTION, Money.fromRupees(649), dayMs(-20), RecurrenceFrequency.MONTHLY, "Netflix")
        upsertBill(familyId, "Term Insurance Premium", BillCategory.INSURANCE, Money.fromRupees(18_400), dayMs(-35), RecurrenceFrequency.ANNUAL, "HDFC Life")

        upsertInvestment(personalId, "Nifty 50 Index Fund", InvestmentType.MUTUAL_FUND, "UTI Nifty 50", 120.0, Money.fromRupees(145), Money.fromRupees(172))
        upsertInvestment(personalId, "Sovereign Gold Bond", InvestmentType.GOLD, "SGB 2029", 10.0, Money.fromRupees(5_400), Money.fromRupees(7_850), 250)
        upsertInvestment(personalId, "Public Provident Fund", InvestmentType.PPF, "SBI PPF", 1.0, Money.fromRupees(3_20_000), Money.fromRupees(3_68_000), 710)
        upsertInvestment(familyId, "Family Fixed Deposit", InvestmentType.FIXED_DEPOSIT, "ICICI FD", 1.0, Money.fromRupees(2_00_000), Money.fromRupees(2_14_500), 725)
    }

    // -------------------------------------------------------------------------
    // Mappers
    // -------------------------------------------------------------------------
    private fun AccountEntity.toDomain() = LedgerAccount(
        id = id,
        workspaceId = workspaceId,
        name = name,
        type = runCatching { AccountType.valueOf(type) }.getOrDefault(AccountType.OTHER_ASSET),
        institution = institution,
        lastFourDigits = lastFourDigits,
        creditLimit = Money(creditLimitPaise),
        isDefaultCash = isDefaultCash,
        isActive = isActive
    )

    private fun JournalEntryWithLines.toDomain() = JournalEntry(
        id = entry.id,
        workspaceId = entry.workspaceId,
        timestampMillis = entry.timestampMillis,
        kind = runCatching { TransactionKind.valueOf(entry.kind) }.getOrDefault(TransactionKind.EXPENSE),
        title = entry.title,
        merchant = entry.merchant,
        paymentMethod = runCatching { PaymentMethod.valueOf(entry.paymentMethod) }.getOrDefault(PaymentMethod.UPI),
        referenceId = entry.referenceId,
        notes = entry.notes,
        tags = entry.tagsCsv.split(",").filter { it.isNotBlank() },
        memberId = entry.memberId,
        importSource = runCatching { ImportSource.valueOf(entry.importSource) }.getOrDefault(ImportSource.MANUAL),
        reconciliationStatus = runCatching { ReconciliationStatus.valueOf(entry.reconciliationStatus) }.getOrDefault(ReconciliationStatus.PENDING),
        confidenceScore = entry.confidenceScore,
        linkedEntryId = entry.linkedEntryId,
        receiptPath = entry.receiptPath,
        isRecurring = entry.isRecurring,
        isDeleted = entry.isDeleted,
        lines = lines.map {
            JournalLine(it.id, it.entryId, it.accountId, Money(it.debitPaise), Money(it.creditPaise), it.category, it.memo, it.memberId)
        }
    )

    private fun JournalEntry.toEntity(updatedAt: Long) = JournalEntryEntity(
        id = id,
        workspaceId = workspaceId,
        timestampMillis = timestampMillis,
        kind = kind.name,
        title = title,
        merchant = merchant,
        paymentMethod = paymentMethod.name,
        referenceId = referenceId,
        notes = notes,
        tagsCsv = tags.joinToString(","),
        memberId = memberId,
        importSource = importSource.name,
        reconciliationStatus = reconciliationStatus.name,
        confidenceScore = confidenceScore,
        linkedEntryId = linkedEntryId,
        receiptPath = receiptPath,
        isRecurring = isRecurring,
        isDeleted = isDeleted,
        contentFingerprint = DoubleEntryEngine.computeEntryFingerprint(timestampMillis, amount, merchant, referenceId),
        updatedAt = updatedAt,
        syncState = "PENDING_UPLOAD"
    )

    private fun JournalLine.toEntity() = JournalLineEntity(
        id = id,
        entryId = entryId,
        accountId = accountId,
        debitPaise = debit.paise,
        creditPaise = credit.paise,
        category = category,
        memo = memo,
        memberId = memberId
    )
}
