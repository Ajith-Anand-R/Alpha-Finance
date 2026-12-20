package com.alphafinance.app

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import com.alphafinance.app.workers.BillReminderWorker
import com.alphafinance.app.workers.OfflineSyncWorker
import com.alphafinance.app.workers.RecurringTransactionWorker
import dagger.hilt.android.HiltAndroidApp
import java.util.concurrent.TimeUnit

@HiltAndroidApp
class AlphaFinanceApp : Application() {

    override fun onCreate() {
        super.onCreate()
        createNotificationChannels()
        scheduleBackgroundWorkers()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NotificationManager::class.java) ?: return
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_BILLS,
                    "Bills & EMI Reminders",
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply { description = "Alerts for upcoming bills, EMIs, subscriptions and card dues" }
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_BUDGETS,
                    "Budget & Insight Alerts",
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply { description = "Overspending alerts and unusual transaction notifications" }
            )
        }
    }

    private fun scheduleBackgroundWorkers() {
        val wm = WorkManager.getInstance(this)
        val batteryFriendly = Constraints.Builder()
            .setRequiresBatteryNotLow(true)
            .build()

        wm.enqueueUniquePeriodicWork(
            "alpha_recurring_tx",
            ExistingPeriodicWorkPolicy.KEEP,
            PeriodicWorkRequestBuilder<RecurringTransactionWorker>(12, TimeUnit.HOURS)
                .setConstraints(batteryFriendly)
                .build()
        )

        wm.enqueueUniquePeriodicWork(
            "alpha_bill_reminders",
            ExistingPeriodicWorkPolicy.KEEP,
            PeriodicWorkRequestBuilder<BillReminderWorker>(24, TimeUnit.HOURS)
                .setConstraints(batteryFriendly)
                .build()
        )

        wm.enqueueUniquePeriodicWork(
            "alpha_offline_sync",
            ExistingPeriodicWorkPolicy.KEEP,
            PeriodicWorkRequestBuilder<OfflineSyncWorker>(6, TimeUnit.HOURS)
                .setConstraints(
                    Constraints.Builder()
                        .setRequiredNetworkType(NetworkType.CONNECTED)
                        .setRequiresBatteryNotLow(true)
                        .build()
                )
                .build()
        )
    }

    companion object {
        const val CHANNEL_BILLS = "alpha_bills"
        const val CHANNEL_BUDGETS = "alpha_budgets"
    }
}
