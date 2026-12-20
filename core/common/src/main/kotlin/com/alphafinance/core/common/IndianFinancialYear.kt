package com.alphafinance.core.common

import java.time.Instant
import java.time.LocalDate
import java.time.Month
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.Locale

/**
 * Indian Financial Year (1 April – 31 March) utilities.
 */
data class IndianFinancialYear(
    val startYear: Int,
    val startMonth: Month = Month.APRIL
) {
    val endYear: Int get() = startYear + 1
    val label: String get() = "FY $startYear-${(endYear % 100).toString().padStart(2, '0')}"
    val startDate: LocalDate get() = LocalDate.of(startYear, startMonth, 1)
    val endDate: LocalDate get() = startDate.plusYears(1).minusDays(1)

    fun quarterOf(date: LocalDate): Int {
        val monthsFromStart = ((date.year - startYear) * 12) + (date.monthValue - startMonth.value)
        return (monthsFromStart / 3).coerceIn(0, 3) + 1
    }

    fun quarterRange(quarter: Int): Pair<LocalDate, LocalDate> {
        require(quarter in 1..4) { "Quarter must be 1..4" }
        val qStart = startDate.plusMonths(((quarter - 1) * 3).toLong())
        val qEnd = qStart.plusMonths(3).minusDays(1)
        return qStart to qEnd
    }

    fun contains(date: LocalDate): Boolean = !date.isBefore(startDate) && !date.isAfter(endDate)

    companion object {
        val INDIA_ZONE: ZoneId = ZoneId.of("Asia/Kolkata")
        private val DISPLAY_DATE = DateTimeFormatter.ofPattern("dd MMM yyyy", Locale.ENGLISH)
        private val SHORT_DATE = DateTimeFormatter.ofPattern("dd MMM", Locale.ENGLISH)
        private val MONTH_YEAR = DateTimeFormatter.ofPattern("MMM yyyy", Locale.ENGLISH)

        fun forDate(date: LocalDate, startMonth: Month = Month.APRIL): IndianFinancialYear {
            val year = if (date.monthValue >= startMonth.value) date.year else date.year - 1
            return IndianFinancialYear(year, startMonth)
        }

        fun current(zone: ZoneId = INDIA_ZONE): IndianFinancialYear =
            forDate(LocalDate.now(zone))

        fun epochMillisToLocalDate(epochMillis: Long, zone: ZoneId = INDIA_ZONE): LocalDate =
            Instant.ofEpochMilli(epochMillis).atZone(zone).toLocalDate()

        fun localDateToStartMillis(date: LocalDate, zone: ZoneId = INDIA_ZONE): Long =
            date.atStartOfDay(zone).toInstant().toEpochMilli()

        fun localDateToEndMillis(date: LocalDate, zone: ZoneId = INDIA_ZONE): Long =
            date.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli() - 1L

        fun formatDisplayDate(date: LocalDate): String = date.format(DISPLAY_DATE)
        fun formatShortDate(date: LocalDate): String = date.format(SHORT_DATE)
        fun formatMonthYear(date: LocalDate): String = date.format(MONTH_YEAR)

        fun monthName(date: LocalDate): String =
            date.month.getDisplayName(TextStyle.FULL, Locale.ENGLISH)

        fun currentMonthRange(reference: LocalDate = LocalDate.now(INDIA_ZONE)): Pair<LocalDate, LocalDate> {
            val start = reference.withDayOfMonth(1)
            val end = reference.withDayOfMonth(reference.lengthOfMonth())
            return start to end
        }

        fun previousMonthRange(reference: LocalDate = LocalDate.now(INDIA_ZONE)): Pair<LocalDate, LocalDate> {
            val prev = reference.minusMonths(1)
            return currentMonthRange(prev)
        }
    }
}
