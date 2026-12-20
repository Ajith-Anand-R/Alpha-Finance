package com.alphafinance.core.parser

import com.alphafinance.core.common.AccountType
import com.alphafinance.core.common.ImportSource
import com.alphafinance.core.common.Money
import com.alphafinance.core.common.PaymentMethod
import com.alphafinance.core.common.ReconciliationStatus
import com.alphafinance.core.common.TransactionKind
import com.alphafinance.core.ledger.DoubleEntryEngine
import com.alphafinance.core.ledger.LedgerAccount
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class ParserTest {

    @Test
    fun parsesIndianBankCsvWithAtmAndUpiDetection() {
        val csv = """
            HDFC Bank Statement
            Date,Narration,Chq./Ref.No.,Debit Amt,Credit Amt
            10/12/2026,UPI/432198765432/SWIGGY/swiggy@okicici,432198765432,540.00,
            11/12/2026,ATM WDL CWDR/HDFC/KORAMANGALA,ATM998123,5000.00,
            12/12/2026,NEFT CR SALARY TECH CORP INDIA,NEFT202612,,115000.00
        """.trimIndent()

        val result = CsvStatementParser.parse(csv)
        assertEquals("HDFC Bank", result.detectedBankOrApp)
        assertEquals(3, result.transactions.size)

        val swiggy = result.transactions[0]
        assertEquals(Money.fromRupees(540), swiggy.amount)
        assertEquals("Food & Dining", swiggy.suggestedCategory)
        assertEquals(PaymentMethod.UPI, swiggy.paymentMethod)

        val atm = result.transactions[1]
        assertEquals(TransactionKind.CASH_WITHDRAWAL, atm.detectedKind)

        val sal = result.transactions[2]
        assertTrue(sal.isCredit)
        assertEquals("Salary", sal.suggestedCategory)
    }

    @Test
    fun parsesGooglePayAndPhonePeAndBillOcrText() {
        val gpayText = """
            Google Pay
            Paid to Blinkit
            ₹845.50
            Completed
            14 Dec 2026, 7:15 PM
            UPI transaction ID: 634819273645
        """.trimIndent()
        val gpay = UpiReceiptOcrParser.parseOcrText(gpayText).transactions.single()
        assertEquals(ImportSource.GPAY_SCREENSHOT, gpay.source)
        assertEquals(Money(84550L), gpay.amount)
        assertEquals("Groceries", gpay.suggestedCategory)
        assertEquals("634819273645", gpay.referenceId)

        val billText = """
            DMart Supermarket Pvt Ltd
            GSTIN: 29AABCA1234F1Z5
            Date: 15/12/2026
            Subtotal: 1200.00
            CGST: 30.00
            SGST: 30.00
            Grand Total: ₹1,260.00
        """.trimIndent()
        val bill = UpiReceiptOcrParser.parseOcrText(billText).transactions.single()
        assertEquals(ImportSource.BILL_PHOTO, bill.source)
        assertEquals(Money.fromRupees(1260), bill.amount)
        assertEquals("Groceries", bill.suggestedCategory)
    }

    @Test
    fun duplicateDetectorFlagsCrossSourceUtrMatch() {
        val bank = LedgerAccount("bank", "ws", "Bank", AccountType.BANK_SAVINGS)
        val exp = LedgerAccount("exp", "ws", "Food", AccountType.EXPENSE_CATEGORY)
        val ts = com.alphafinance.core.common.IndianFinancialYear.localDateToStartMillis(LocalDate.of(2026, 12, 14))
        val existing = DoubleEntryEngine.recordExpense(
            workspaceId = "ws",
            amount = Money.fromRupees(540),
            paidFromAccountId = bank.id,
            expenseAccountId = exp.id,
            category = "Food & Dining",
            title = "Swiggy",
            referenceId = "432198765432",
            timestampMillis = ts,
            importSource = ImportSource.GPAY_SCREENSHOT
        )
        val csv = """
            Date,Narration,Ref No,Debit,Credit
            14/12/2026,UPI/432198765432/SWIGGY,432198765432,540.00,
        """.trimIndent()
        val parsed = CsvStatementParser.parse(csv).transactions
        val reconciled = DuplicateDetector.reconcileAgainstLedger(parsed, listOf(existing))
        assertEquals(1, reconciled.duplicateCount)
        assertEquals(ReconciliationStatus.DUPLICATE_FLAGGED, reconciled.items.single().status)
    }
}
