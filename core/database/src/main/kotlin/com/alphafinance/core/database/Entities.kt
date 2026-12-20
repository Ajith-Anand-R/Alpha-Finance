package com.alphafinance.core.database

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import kotlinx.serialization.Serializable

@Serializable
@Entity(tableName = "workspaces")
data class WorkspaceEntity(
    @PrimaryKey val id: String,
    val name: String,
    val type: String, // PERSONAL | FAMILY
    val currency: String = "INR",
    val fyStartMonth: Int = 4,
    val createdAt: Long,
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "family_members",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId")]
)
data class FamilyMemberEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val name: String,
    val role: String, // OWNER | ADMIN | EDITOR | VIEWER
    val relationship: String = "Self",
    val colorHex: String = "#0E7C66",
    val monthlyAllowancePaise: Long = 0L,
    val isActive: Boolean = true,
    val createdAt: Long,
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "accounts",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId"), Index(value = ["workspaceId", "type"])]
)
data class AccountEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val name: String,
    val type: String,
    val institution: String = "",
    val lastFourDigits: String = "",
    val creditLimitPaise: Long = 0L,
    val isDefaultCash: Boolean = false,
    val isActive: Boolean = true,
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "journal_entries",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [
        Index("workspaceId"),
        Index(value = ["workspaceId", "timestampMillis"]),
        Index("referenceId"),
        Index("contentFingerprint")
    ]
)
data class JournalEntryEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val timestampMillis: Long,
    val kind: String,
    val title: String,
    val merchant: String,
    val paymentMethod: String,
    val referenceId: String = "",
    val notes: String = "",
    val tagsCsv: String = "",
    val memberId: String? = null,
    val importSource: String = "MANUAL",
    val reconciliationStatus: String = "PENDING",
    val confidenceScore: Float = 1.0f,
    val linkedEntryId: String? = null,
    val receiptPath: String? = null,
    val isRecurring: Boolean = false,
    val isDeleted: Boolean = false,
    val contentFingerprint: String = "",
    val version: Int = 1,
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "journal_lines",
    foreignKeys = [
        ForeignKey(
            entity = JournalEntryEntity::class,
            parentColumns = ["id"],
            childColumns = ["entryId"],
            onDelete = ForeignKey.CASCADE
        ),
        ForeignKey(
            entity = AccountEntity::class,
            parentColumns = ["id"],
            childColumns = ["accountId"],
            onDelete = ForeignKey.RESTRICT
        )
    ],
    indices = [Index("entryId"), Index("accountId")]
)
data class JournalLineEntity(
    @PrimaryKey val id: String,
    val entryId: String,
    val accountId: String,
    val debitPaise: Long,
    val creditPaise: Long,
    val category: String = "",
    val memo: String = "",
    val memberId: String? = null
)

@Serializable
@Entity(
    tableName = "audit_logs",
    indices = [Index("workspaceId"), Index("entryId"), Index("timestampMillis")]
)
data class AuditLogEntity(
    @PrimaryKey val id: String,
    val entryId: String,
    val workspaceId: String,
    val action: String,
    val actorMemberId: String,
    val summary: String,
    val timestampMillis: Long,
    val previousHash: String,
    val recordHash: String
)

@Serializable
@Entity(
    tableName = "budgets",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId")]
)
data class BudgetEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val category: String,
    val period: String, // DAILY | WEEKLY | MONTHLY | ANNUAL
    val limitPaise: Long,
    val alertThresholdPercent: Int = 80,
    val isActive: Boolean = true,
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "savings_goals",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId")]
)
data class SavingsGoalEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val name: String,
    val targetPaise: Long,
    val savedPaise: Long,
    val targetDateMillis: Long,
    val category: String = "General",
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "bills_debts",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId"), Index("dueDateMillis")]
)
data class BillDebtEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val name: String,
    val category: String, // BillCategory
    val amountPaise: Long,
    val dueDateMillis: Long,
    val frequency: String, // RecurrenceFrequency
    val counterparty: String = "",
    val linkedAccountId: String? = null,
    val isPaid: Boolean = false,
    val autoRemind: Boolean = true,
    val notes: String = "",
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "investments",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId"), Index("type")]
)
data class InvestmentEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val name: String,
    val type: String, // InvestmentType
    val symbolOrFolio: String = "",
    val quantity: Double,
    val avgBuyPricePaise: Long,
    val currentPricePaise: Long,
    val interestRateBps: Int = 0, // e.g., 710 = 7.10% for FD/PPF
    val maturityDateMillis: Long? = null,
    val notes: String = "",
    val updatedAt: Long,
    val syncState: String = "LOCAL_ONLY"
)

@Serializable
@Entity(
    tableName = "recurring_rules",
    foreignKeys = [
        ForeignKey(
            entity = WorkspaceEntity::class,
            parentColumns = ["id"],
            childColumns = ["workspaceId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("workspaceId"), Index("nextRunMillis")]
)
data class RecurringRuleEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val title: String,
    val kind: String, // EXPENSE | INCOME | TRANSFER
    val amountPaise: Long,
    val fromAccountId: String,
    val toAccountId: String,
    val category: String,
    val paymentMethod: String,
    val frequency: String,
    val nextRunMillis: Long,
    val memberId: String? = null,
    val isActive: Boolean = true,
    val updatedAt: Long
)

@Serializable
@Entity(tableName = "import_batches")
data class ImportBatchEntity(
    @PrimaryKey val id: String,
    val workspaceId: String,
    val fileName: String,
    val source: String,
    val totalParsed: Int,
    val importedCount: Int,
    val duplicateCount: Int,
    val uncertainCount: Int,
    val createdAt: Long
)

@Serializable
@Entity(tableName = "merchant_learning")
data class MerchantLearningEntity(
    @PrimaryKey val normalizedMerchant: String,
    val category: String,
    val hitCount: Int = 1,
    val updatedAt: Long
)

@Serializable
@Entity(
    tableName = "receipt_attachments",
    indices = [Index("entryId")]
)
data class ReceiptAttachmentEntity(
    @PrimaryKey val id: String,
    val entryId: String,
    val localPath: String,
    val mimeType: String,
    val sha256: String,
    val ocrPreview: String = "",
    val createdAt: Long
)

@Serializable
@Entity(tableName = "sync_conflicts")
data class SyncConflictEntity(
    @PrimaryKey val id: String,
    val entityType: String,
    val entityId: String,
    val localSummary: String,
    val remoteSummary: String,
    val resolved: Boolean = false,
    val createdAt: Long
)

@Serializable
data class FullBackupPayload(
    val schemaVersion: Int = 1,
    val exportedAtMillis: Long,
    val workspaces: List<WorkspaceEntity>,
    val members: List<FamilyMemberEntity>,
    val accounts: List<AccountEntity>,
    val entries: List<JournalEntryEntity>,
    val lines: List<JournalLineEntity>,
    val auditLogs: List<AuditLogEntity>,
    val budgets: List<BudgetEntity>,
    val goals: List<SavingsGoalEntity>,
    val bills: List<BillDebtEntity>,
    val investments: List<InvestmentEntity>,
    val recurringRules: List<RecurringRuleEntity>,
    val merchantLearning: List<MerchantLearningEntity>
)
