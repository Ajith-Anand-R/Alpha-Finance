package com.alphafinance.core.database

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(
    entities = [
        WorkspaceEntity::class,
        FamilyMemberEntity::class,
        AccountEntity::class,
        JournalEntryEntity::class,
        JournalLineEntity::class,
        AuditLogEntity::class,
        BudgetEntity::class,
        SavingsGoalEntity::class,
        BillDebtEntity::class,
        InvestmentEntity::class,
        RecurringRuleEntity::class,
        ImportBatchEntity::class,
        MerchantLearningEntity::class,
        ReceiptAttachmentEntity::class,
        SyncConflictEntity::class
    ],
    version = 1,
    exportSchema = true
)
abstract class AlphaFinanceDatabase : RoomDatabase() {
    abstract fun dao(): AlphaFinanceDao

    companion object {
        const val DB_NAME = "alpha_finance.db"

        fun create(context: Context): AlphaFinanceDatabase =
            Room.databaseBuilder(
                context.applicationContext,
                AlphaFinanceDatabase::class.java,
                DB_NAME
            )
                .setJournalMode(JournalMode.WRITE_AHEAD_LOGGING)
                .build()
    }
}
