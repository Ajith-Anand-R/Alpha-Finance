package com.alphafinance.core.common

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class CommonCoreTest {

    @Test
    fun moneyFormattingUsesIndianNumbering() {
        assertEquals("₹12,34,567.89", Money(123456789L).formatIndian(showDecimals = true))
        assertEquals("₹1,25,000", Money.fromRupees(125000).formatIndian(showDecimals = false))
        assertEquals("₹1.5L", Money.fromRupees(150000).formatCompact())
        assertEquals("₹2.4Cr", Money.fromRupees(24000000).formatCompact())
        assertEquals("₹ ••••••", Money.fromRupees(50000).formatIndian(masked = true))
    }

    @Test
    fun moneyParsingHandlesRupeeFormatsAndExactPaise() {
        assertEquals(Money(12500050L), Money.parseOrNull("₹1,25,000.50"))
        assertEquals(Money(450000L), Money.parseOrNull("INR 4,500/-"))
        assertEquals(Money(-12575L), Money.parseOrNull("-125.75"))
        assertEquals(Money(-50000L), Money.parseOrNull("500.00 DR"))
        assertEquals(Money(300L), Money(100L) + Money(200L))
    }

    @Test
    fun indianFinancialYearCalculatesAprilToMarchCorrectly() {
        val mar = IndianFinancialYear.forDate(LocalDate.of(2026, 3, 31))
        assertEquals("FY 2025-26", mar.label)
        assertEquals(4, mar.quarterOf(LocalDate.of(2026, 3, 31)))

        val apr = IndianFinancialYear.forDate(LocalDate.of(2026, 4, 1))
        assertEquals("FY 2026-27", apr.label)
        assertEquals(1, apr.quarterOf(LocalDate.of(2026, 4, 1)))
        assertEquals(LocalDate.of(2027, 3, 31), apr.endDate)
    }

    @Test
    fun sensitiveDataGuardRedactsOtpPinPasswordAndCards() {
        val raw = "Note: OTP: 482910 and UPI PIN 1234 and card 4111 1111 1111 1111 and password: mySecretValue"
        val res = SensitiveDataGuard.inspectAndRedact(raw)
        assertTrue(res.hasSensitiveData)
        assertFalse(res.redactedText.contains("482910"))
        assertFalse(res.redactedText.contains("1234"))
        assertFalse(res.redactedText.contains("4111 1111"))
        assertFalse(res.redactedText.contains("mySecretValue"))
        assertTrue(res.redactedText.contains("XXXX-XXXX-XXXX-1111"))
    }
}
