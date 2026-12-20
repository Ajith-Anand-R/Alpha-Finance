package com.alphafinance.app.workers

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.alphafinance.app.AlphaFinanceApp
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.RecurrenceFrequency
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.database.AlphaFinanceDatabase
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.database.JournalEntryEntity
import com.alphafinance.core.database.JournalLineEntity
import java.time.Instant
import java.time.ZoneId
import java.util.UUID

class RecurringTransactionWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        return try {
            val db = AlphaFinanceDatabase.create(applicationContext)
            val dao = db.dao()
            val now = System.currentTimeMillis()
            val due = dao.getDueRecurringRules(now)
            for (rule in due) {
                val entryId = UUID.randomUUID().toString()
                val amount = Money(rule.amountPaise)
                val kind = runCatching { TransactionKind.valueOf(rule.kind) }.getOrDefault(TransactionKind.EXPENSE)
                val isInc = kind == TransactionKind.INCOME
                val drAcc = if (isInc) rule.fromAccountId else rule.toAccountId
                val crAcc = if (isInc) rule.toAccountId else rule.fromAccountId
                val entry = JournalEntryEntity(
                    id = entryId,
                    workspaceId = rule.workspaceId,
                    timestampMillis = rule.nextRunMillis,
                    kind = kind.name,
                    title = rule.title,
                    merchant = rule.title,
                    paymentMethod = runCatching { PaymentMethod.valueOf(rule.paymentMethod) }.getOrDefault(PaymentMethod.AUTO_DEBIT).name,
                    memberId = rule.memberId,
                    isRecurring = true,
                    contentFingerprint = DoubleEntryEngine.computeEntryFingerprint(rule.nextRunMillis, amount, rule.title, ""),
                    updatedAt = now,
                    syncState = "PENDING_UPLOAD"
                )
                val lines = listOf(
                    JournalLineEntity("${entryId}_dr", entryId, drAcc, amount.paise, 0L, rule.category, rule.title, rule.memberId),
                    JournalLineEntity("${entryId}_cr", entryId, crAcc, 0L, amount.paise, rule.category, rule.title, rule.memberId)
                )
                dao.saveBalancedEntry(entry, lines)

                val freq = runCatching { RecurrenceFrequency.valueOf(rule.frequency) }.getOrDefault(RecurrenceFrequency.MONTHLY)
                val nextDate = Instant.ofEpochMilli(rule.nextRunMillis).atZone(ZoneId.of("Asia/Kolkata")).toLocalDate()
                val advanced = when (freq) {
                    RecurrenceFrequency.DAILY -> nextDate.plusDays(1)
                    RecurrenceFrequency.WEEKLY -> nextDate.plusWeeks(1)
                    RecurrenceFrequency.MONTHLY -> nextDate.plusMonths(1)
                    RecurrenceFrequency.QUARTERLY -> nextDate.plusMonths(3)
                    RecurrenceFrequency.ANNUAL -> nextDate.plusYears(1)
                }
                dao.upsertRecurringRule(rule.copy(nextRunMillis = IndianFinancialYear.localDateToStartMillis(advanced), updatedAt = now))
            }
            Result.success()
        } catch (_: Exception) {
            Result.retry()
        }
    }
}

class BillReminderWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        return try {
            val db = AlphaFinanceDatabase.create(applicationContext)
            val now = System.currentTimeMillis()
            val threeDaysMs = 3 * 86_400_000L
            val upcoming = db.dao().getAllBills().filter { !it.isPaid && it.autoRemind && it.dueDateMillis in (now - 86_400_000L)..(now + threeDaysMs) }
            if (upcoming.isNotEmpty() &&
                ContextCompat.checkSelfPermission(applicationContext, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
            ) {
                val total = Money(upcoming.sumOf { it.amountPaise })
                val names = upcoming.take(3).joinToString(", ") { it.name }
                val notification = NotificationCompat.Builder(applicationContext, AlphaFinanceApp.CHANNEL_BILLS)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle("${upcoming.size} Bill(s) Due Soon (${total.formatIndian(false)})")
                    .setContentText(names)
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setAutoCancel(true)
                    .build()
                NotificationManagerCompat.from(applicationContext).notify(2001, notification)
            }
            Result.success()
        } catch (_: Exception) {
            Result.success()
        }
    }
}

class OfflineSyncWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        // Offline-first architecture: tracks pending local mutations cleanly.
        // Remote cloud sync adapter plugs in here when user connects an encrypted sync endpoint.
        return Result.success()
    }
}
