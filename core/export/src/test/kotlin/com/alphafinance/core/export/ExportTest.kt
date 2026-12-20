package com.alphafinance.core.export

import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.common.Money
import com.alphafinance.core.ledger.AccountBalance
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.LedgerAccount
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class ExportTest {

    @Test
    fun exportsValidCsvPdfAndXlsxWithFormulaInjectionProtection() {
        val bank = LedgerAccount("bank", "ws", "HDFC Bank", AccountType.BANK_SAVINGS)
        val exp = LedgerAccount("exp", "ws", "Groceries", AccountType.EXPENSE_CATEGORY)
        val ts = IndianFinancialYear.localDateToStartMillis(LocalDate.of(2026, 12, 10))
        val tx = DoubleEntryEngine.recordExpense(
            workspaceId = "ws",
            amount = Money.fromRupees(1250),
            paidFromAccountId = bank.id,
            expenseAccountId = exp.id,
            category = "Groceries",
            title = "=SUM(A1:A2) DMart",
            timestampMillis = ts
        )
        val summary = DoubleEntryEngine.summarize(listOf(bank, exp), listOf(tx), ts - 1000, ts + 1000)
        val data = ExportReportData(
            "Personal",
            "Dec 2026",
            summary,
            listOf(AccountBalance(bank, Money.fromRupees(50000))),
            listOf(tx)
        )

        val csv = String(CsvExporter.exportTransactions(listOf(tx)), Charsets.UTF_8)
        assertTrue(csv.contains("'=SUM(A1:A2) DMart")) // neutralized formula injection!
        assertTrue(csv.contains("1250.00"))

        val pdfBytes = PdfReportExporter.exportReport(data)
        assertTrue(String(pdfBytes, Charsets.ISO_8859_1).startsWith("%PDF-1.4"))

        val xlsxBytes = XlsxExporter.exportReport(data)
        assertTrue(xlsxBytes.size > 500)
        assertEquals('P'.code.toByte(), xlsxBytes[0])
        assertEquals('K'.code.toByte(), xlsxBytes[1])
    }
}
