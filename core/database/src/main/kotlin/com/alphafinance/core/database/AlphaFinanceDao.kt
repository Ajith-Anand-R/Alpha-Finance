package com.alphafinance.core.database

import androidx.room.Dao
import androidx.room.Embedded
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Relation
import androidx.room.Transaction
import androidx.room.Update
import kotlinx.coroutines.flow.Flow

data class JournalEntryWithLines(
    @Embedded val entry: JournalEntryEntity,
    @Relation(parentColumn = "id", entityColumn = "entryId")
    val lines: List<JournalLineEntity>
)

@Dao
interface AlphaFinanceDao {

    // Workspaces
    @Query("SELECT * FROM workspaces ORDER BY type DESC, createdAt ASC")
    fun observeWorkspaces(): Flow<List<WorkspaceEntity>>

    @Query("SELECT * FROM workspaces")
    suspend fun getAllWorkspaces(): List<WorkspaceEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertWorkspace(workspace: WorkspaceEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertWorkspaces(workspaces: List<WorkspaceEntity>)

    // Members
    @Query("SELECT * FROM family_members WHERE isActive = 1 ORDER BY createdAt ASC")
    fun observeAllMembers(): Flow<List<FamilyMemberEntity>>

    @Query("SELECT * FROM family_members WHERE workspaceId = :workspaceId AND isActive = 1 ORDER BY createdAt ASC")
    fun observeMembersForWorkspace(workspaceId: String): Flow<List<FamilyMemberEntity>>

    @Query("SELECT * FROM family_members")
    suspend fun getAllMembers(): List<FamilyMemberEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertMember(member: FamilyMemberEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertMembers(members: List<FamilyMemberEntity>)

    // Accounts
    @Query("SELECT * FROM accounts WHERE isActive = 1 ORDER BY name ASC")
    fun observeAllAccounts(): Flow<List<AccountEntity>>

    @Query("SELECT * FROM accounts WHERE workspaceId = :workspaceId AND isActive = 1 ORDER BY name ASC")
    fun observeAccountsForWorkspace(workspaceId: String): Flow<List<AccountEntity>>

    @Query("SELECT * FROM accounts")
    suspend fun getAllAccounts(): List<AccountEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertAccount(account: AccountEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertAccounts(accounts: List<AccountEntity>)

    // Journal Entries & Lines
    @Transaction
    @Query("SELECT * FROM journal_entries WHERE isDeleted = 0 ORDER BY timestampMillis DESC")
    fun observeAllEntriesWithLines(): Flow<List<JournalEntryWithLines>>

    @Transaction
    @Query("SELECT * FROM journal_entries WHERE workspaceId = :workspaceId AND isDeleted = 0 ORDER BY timestampMillis DESC")
    fun observeEntriesForWorkspace(workspaceId: String): Flow<List<JournalEntryWithLines>>

    @Query("SELECT * FROM journal_entries")
    suspend fun getAllEntriesRaw(): List<JournalEntryEntity>

    @Query("SELECT * FROM journal_lines")
    suspend fun getAllLinesRaw(): List<JournalLineEntity>

    @Query("SELECT * FROM journal_entries WHERE id = :id LIMIT 1")
    suspend fun getEntryById(id: String): JournalEntryEntity?

    @Query("SELECT * FROM journal_lines WHERE entryId = :entryId")
    suspend fun getLinesForEntry(entryId: String): List<JournalLineEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertEntry(entry: JournalEntryEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLines(lines: List<JournalLineEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertEntries(entries: List<JournalEntryEntity>)

    @Query("DELETE FROM journal_lines WHERE entryId = :entryId")
    suspend fun deleteLinesForEntry(entryId: String)

    @Transaction
    suspend fun saveBalancedEntry(entry: JournalEntryEntity, lines: List<JournalLineEntity>) {
        val dr = lines.sumOf { it.debitPaise }
        val cr = lines.sumOf { it.creditPaise }
        require(lines.size >= 2 && dr > 0L && dr == cr) {
            "Database invariant violation: journal entry must be balanced (dr=$dr, cr=$cr)."
        }
        insertEntry(entry)
        deleteLinesForEntry(entry.id)
        insertLines(lines)
    }

    @Query("UPDATE journal_entries SET isDeleted = 1, updatedAt = :updatedAt, syncState = 'PENDING_UPLOAD' WHERE id = :entryId")
    suspend fun softDeleteEntry(entryId: String, updatedAt: Long)

    @Query("UPDATE journal_entries SET reconciliationStatus = :status, updatedAt = :updatedAt WHERE id = :entryId")
    suspend fun updateReconciliationStatus(entryId: String, status: String, updatedAt: Long)

    @Query("UPDATE journal_entries SET syncState = 'SYNCED' WHERE syncState = 'PENDING_UPLOAD'")
    suspend fun markPendingEntriesSynced(): Int

    @Query("SELECT COUNT(*) FROM journal_entries WHERE syncState = 'PENDING_UPLOAD'")
    suspend fun countPendingSync(): Int

    // Audit Logs (tamper-evident hash chain)
    @Query("SELECT * FROM audit_logs ORDER BY timestampMillis DESC LIMIT 1")
    suspend fun getLatestAuditLog(): AuditLogEntity?

    @Query("SELECT * FROM audit_logs WHERE entryId = :entryId ORDER BY timestampMillis DESC")
    fun observeAuditForEntry(entryId: String): Flow<List<AuditLogEntity>>

    @Query("SELECT * FROM audit_logs ORDER BY timestampMillis ASC")
    suspend fun getAllAuditLogs(): List<AuditLogEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAuditLog(log: AuditLogEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAuditLogs(logs: List<AuditLogEntity>)

    // Budgets
    @Query("SELECT * FROM budgets WHERE isActive = 1 ORDER BY category ASC")
    fun observeAllBudgets(): Flow<List<BudgetEntity>>

    @Query("SELECT * FROM budgets")
    suspend fun getAllBudgets(): List<BudgetEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertBudget(budget: BudgetEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertBudgets(budgets: List<BudgetEntity>)

    @Query("DELETE FROM budgets WHERE id = :id")
    suspend fun deleteBudget(id: String)

    // Savings Goals
    @Query("SELECT * FROM savings_goals ORDER BY targetDateMillis ASC")
    fun observeAllGoals(): Flow<List<SavingsGoalEntity>>

    @Query("SELECT * FROM savings_goals")
    suspend fun getAllGoals(): List<SavingsGoalEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertGoal(goal: SavingsGoalEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertGoals(goals: List<SavingsGoalEntity>)

    @Query("DELETE FROM savings_goals WHERE id = :id")
    suspend fun deleteGoal(id: String)

    // Bills & Debts
    @Query("SELECT * FROM bills_debts ORDER BY isPaid ASC, dueDateMillis ASC")
    fun observeAllBills(): Flow<List<BillDebtEntity>>

    @Query("SELECT * FROM bills_debts")
    suspend fun getAllBills(): List<BillDebtEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertBill(bill: BillDebtEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertBills(bills: List<BillDebtEntity>)

    @Query("UPDATE bills_debts SET isPaid = :paid, updatedAt = :updatedAt WHERE id = :id")
    suspend fun setBillPaid(id: String, paid: Boolean, updatedAt: Long)

    @Query("DELETE FROM bills_debts WHERE id = :id")
    suspend fun deleteBill(id: String)

    // Investments
    @Query("SELECT * FROM investments ORDER BY type ASC, name ASC")
    fun observeAllInvestments(): Flow<List<InvestmentEntity>>

    @Query("SELECT * FROM investments")
    suspend fun getAllInvestments(): List<InvestmentEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertInvestment(investment: InvestmentEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertInvestments(investments: List<InvestmentEntity>)

    @Query("DELETE FROM investments WHERE id = :id")
    suspend fun deleteInvestment(id: String)

    // Recurring Rules
    @Query("SELECT * FROM recurring_rules WHERE isActive = 1 ORDER BY nextRunMillis ASC")
    fun observeActiveRecurringRules(): Flow<List<RecurringRuleEntity>>

    @Query("SELECT * FROM recurring_rules WHERE isActive = 1 AND nextRunMillis <= :nowMillis")
    suspend fun getDueRecurringRules(nowMillis: Long): List<RecurringRuleEntity>

    @Query("SELECT * FROM recurring_rules")
    suspend fun getAllRecurringRules(): List<RecurringRuleEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertRecurringRule(rule: RecurringRuleEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertRecurringRules(rules: List<RecurringRuleEntity>)

    @Query("DELETE FROM recurring_rules WHERE id = :id")
    suspend fun deleteRecurringRule(id: String)

    // Import Batches
    @Query("SELECT * FROM import_batches ORDER BY createdAt DESC LIMIT 20")
    fun observeImportBatches(): Flow<List<ImportBatchEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertImportBatch(batch: ImportBatchEntity)

    // Merchant AI Learning
    @Query("SELECT * FROM merchant_learning")
    fun observeMerchantLearning(): Flow<List<MerchantLearningEntity>>

    @Query("SELECT * FROM merchant_learning")
    suspend fun getAllMerchantLearning(): List<MerchantLearningEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertMerchantLearning(item: MerchantLearningEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertAllMerchantLearning(items: List<MerchantLearningEntity>)

    // Receipts & Conflicts
    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertReceipt(receipt: ReceiptAttachmentEntity)

    @Query("SELECT * FROM sync_conflicts WHERE resolved = 0")
    fun observeUnresolvedConflicts(): Flow<List<SyncConflictEntity>>

    @Update
    suspend fun updateWorkspace(workspace: WorkspaceEntity)

    // Atomic Backup Restore
    @Transaction
    suspend fun restoreFromBackup(payload: FullBackupPayload) {
        clearAllTablesForRestore()
        upsertWorkspaces(payload.workspaces)
        upsertMembers(payload.members)
        upsertAccounts(payload.accounts)
        insertEntries(payload.entries)
        insertLines(payload.lines)
        insertAuditLogs(payload.auditLogs)
        upsertBudgets(payload.budgets)
        upsertGoals(payload.goals)
        upsertBills(payload.bills)
        upsertInvestments(payload.investments)
        upsertRecurringRules(payload.recurringRules)
        upsertAllMerchantLearning(payload.merchantLearning)
    }

    @Query("DELETE FROM receipt_attachments")
    suspend fun deleteAllReceipts()

    @Query("DELETE FROM sync_conflicts")
    suspend fun deleteAllConflicts()

    @Query("DELETE FROM import_batches")
    suspend fun deleteAllImportBatches()

    @Query("DELETE FROM merchant_learning")
    suspend fun deleteAllMerchantLearning()

    @Query("DELETE FROM recurring_rules")
    suspend fun deleteAllRecurringRules()

    @Query("DELETE FROM investments")
    suspend fun deleteAllInvestments()

    @Query("DELETE FROM bills_debts")
    suspend fun deleteAllBills()

    @Query("DELETE FROM savings_goals")
    suspend fun deleteAllGoals()

    @Query("DELETE FROM budgets")
    suspend fun deleteAllBudgets()

    @Query("DELETE FROM audit_logs")
    suspend fun deleteAllAuditLogs()

    @Query("DELETE FROM journal_lines")
    suspend fun deleteAllLines()

    @Query("DELETE FROM journal_entries")
    suspend fun deleteAllEntries()

    @Query("DELETE FROM accounts")
    suspend fun deleteAllAccounts()

    @Query("DELETE FROM family_members")
    suspend fun deleteAllMembers()

    @Query("DELETE FROM workspaces")
    suspend fun deleteAllWorkspaces()

    @Transaction
    suspend fun clearAllTablesForRestore() {
        deleteAllReceipts()
        deleteAllConflicts()
        deleteAllImportBatches()
        deleteAllMerchantLearning()
        deleteAllRecurringRules()
        deleteAllInvestments()
        deleteAllBills()
        deleteAllGoals()
        deleteAllBudgets()
        deleteAllAuditLogs()
        deleteAllLines()
        deleteAllEntries()
        deleteAllAccounts()
        deleteAllMembers()
        deleteAllWorkspaces()
    }
}
