package com.alphafinance.app.widget

import android.content.Context
import android.content.Intent
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import androidx.compose.ui.graphics.Color
import com.alphafinance.app.MainActivity
import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.database.AlphaFinanceDatabase
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.JournalLine
import com.alphafinance.core.ledger.LedgerAccount
import com.alphafinance.core.common.TransactionKind
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Live Android Home Screen Glance Widget showing real double-entry Net Worth,
 * Cash in Hand, and Current Month Spend.
 */
class AlphaFinanceWidget : GlanceAppWidget() {

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val (netWorth, cashInHand, monthSpend) = loadSnapshot(context)
        val launchIntent = Intent(context, MainActivity::class.java)

        provideContent {
            Column(
                modifier = GlanceModifier
                    .fillMaxSize()
                    .background(ColorProvider(Color(0xFF0B2F2B)))
                    .cornerRadius(20.dp)
                    .padding(14.dp)
                    .clickable(actionStartActivity(launchIntent)),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "ALPHA FINANCE",
                        style = TextStyle(
                            color = ColorProvider(Color(0xFF7BE3C6)),
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold
                        )
                    )
                    Spacer(modifier = GlanceModifier.defaultWeight())
                    Text(
                        text = IndianFinancialYear.current().label,
                        style = TextStyle(
                            color = ColorProvider(Color(0xFFD6EAE4)),
                            fontSize = 10.sp
                        )
                    )
                }
                Spacer(modifier = GlanceModifier.height(6.dp))
                Text(
                    text = netWorth.formatCompact(),
                    style = TextStyle(
                        color = ColorProvider(Color.White),
                        fontSize = 24.sp,
                        fontWeight = FontWeight.Bold
                    )
                )
                Text(
                    text = "Net Worth",
                    style = TextStyle(color = ColorProvider(Color(0xFFBCE1D6)), fontSize = 11.sp)
                )
                Spacer(modifier = GlanceModifier.height(8.dp))
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    Column {
                        Text(
                            text = cashInHand.formatIndian(false),
                            style = TextStyle(color = ColorProvider(Color(0xFF7BE3C6)), fontSize = 13.sp, fontWeight = FontWeight.Bold)
                        )
                        Text(
                            text = "Cash in Hand",
                            style = TextStyle(color = ColorProvider(Color(0xFFBCE1D6)), fontSize = 10.sp)
                        )
                    }
                    Spacer(modifier = GlanceModifier.defaultWeight())
                    Column(horizontalAlignment = Alignment.End) {
                        Text(
                            text = monthSpend.formatIndian(false),
                            style = TextStyle(color = ColorProvider(Color(0xFFF6C453)), fontSize = 13.sp, fontWeight = FontWeight.Bold)
                        )
                        Text(
                            text = "Spent This Month",
                            style = TextStyle(color = ColorProvider(Color(0xFFBCE1D6)), fontSize = 10.sp)
                        )
                    }
                }
            }
        }
    }

    private suspend fun loadSnapshot(context: Context): Triple<Money, Money, Money> = withContext(Dispatchers.IO) {
        try {
            val db = AlphaFinanceDatabase.create(context)
            val dao = db.dao()
            val accounts = dao.getAllAccounts().map {
                LedgerAccount(
                    id = it.id,
                    workspaceId = it.workspaceId,
                    name = it.name,
                    type = runCatching { AccountType.valueOf(it.type) }.getOrDefault(AccountType.OTHER_ASSET)
                )
            }
            val linesByEntry = dao.getAllLinesRaw().groupBy { it.entryId }
            val entries = dao.getAllEntriesRaw().filter { !it.isDeleted }.map { e ->
                JournalEntry(
                    id = e.id,
                    workspaceId = e.workspaceId,
                    timestampMillis = e.timestampMillis,
                    kind = runCatching { TransactionKind.valueOf(e.kind) }.getOrDefault(TransactionKind.EXPENSE),
                    title = e.title,
                    merchant = e.merchant,
                    lines = linesByEntry[e.id].orEmpty().map {
                        JournalLine(it.id, it.entryId, it.accountId, Money(it.debitPaise), Money(it.creditPaise), it.category, it.memo, it.memberId)
                    }
                )
            }
            val (s, e) = IndianFinancialYear.currentMonthRange()
            val summary = DoubleEntryEngine.summarize(
                accounts,
                entries,
                IndianFinancialYear.localDateToStartMillis(s),
                IndianFinancialYear.localDateToEndMillis(e)
            )
            Triple(summary.netWorth, summary.cashInHand, summary.periodExpense)
        } catch (_: Exception) {
            Triple(Money.ZERO, Money.ZERO, Money.ZERO)
        }
    }
}

class AlphaFinanceWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = AlphaFinanceWidget()
}
