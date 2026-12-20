package com.alphafinance.core.common

import kotlinx.serialization.Serializable
import java.math.BigDecimal
import java.math.RoundingMode
import kotlin.math.abs

/**
 * Exact monetary amount stored in integer paise (1 INR = 100 paise).
 * Eliminates IEEE-754 floating-point drift across all ledger, tax, budget,
 * and reconciliation arithmetic.
 */
@JvmInline
@Serializable
value class Money(val paise: Long) : Comparable<Money> {

    operator fun plus(other: Money): Money = Money(Math.addExact(paise, other.paise))

    operator fun minus(other: Money): Money = Money(Math.subtractExact(paise, other.paise))

    operator fun unaryMinus(): Money = Money(Math.negateExact(paise))

    operator fun times(factor: Long): Money = Money(Math.multiplyExact(paise, factor))

    fun abs(): Money = Money(abs(paise))

    val isZero: Boolean get() = paise == 0L
    val isPositive: Boolean get() = paise > 0L
    val isNegative: Boolean get() = paise < 0L

    fun toRupeesBigDecimal(): BigDecimal =
        BigDecimal.valueOf(paise, 2)

    fun toRupeesDouble(): Double = paise / 100.0

    fun percentageOf(total: Money): Double {
        if (total.paise == 0L) return 0.0
        return (paise.toDouble() / total.paise.toDouble()) * 100.0
    }

    fun formatIndian(
        showDecimals: Boolean = paise % 100L != 0L,
        showSign: Boolean = false,
        masked: Boolean = false,
        symbol: String = "₹"
    ): String = IndianCurrencyFormatter.format(
        paise = paise,
        showDecimals = showDecimals,
        showSign = showSign,
        masked = masked,
        symbol = symbol
    )

    fun formatCompact(masked: Boolean = false, symbol: String = "₹"): String =
        IndianCurrencyFormatter.formatCompact(paise = paise, masked = masked, symbol = symbol)

    override fun compareTo(other: Money): Int = paise.compareTo(other.paise)

    companion object {
        val ZERO = Money(0L)

        fun fromRupees(rupees: Long): Money = Money(Math.multiplyExact(rupees, 100L))

        fun fromRupees(rupees: BigDecimal): Money =
            Money(rupees.setScale(2, RoundingMode.HALF_UP).movePointRight(2).longValueExact())

        fun fromRupees(rupees: Double): Money {
            require(rupees.isFinite()) { "Amount must be finite" }
            return fromRupees(BigDecimal.valueOf(rupees))
        }

        /**
         * Parses user or document strings like "₹1,25,000.50", "INR 4,500", "-1250.75", "12,345/-", "500.00 Cr".
         */
        fun parseOrNull(raw: String?): Money? {
            if (raw.isNullOrBlank()) return null
            val trimmed = raw.trim()
            val negative = trimmed.startsWith("-") ||
                (trimmed.startsWith("(") && trimmed.endsWith(")")) ||
                trimmed.endsWith("DR", ignoreCase = true)
            val cleaned = trimmed
                .replace(Regex("(?i)(rs\\.?|inr|₹|/\\-?|cr|dr|debited|credited|\\s|\\(|\\)|,)"), "")
                .removePrefix("+")
                .removePrefix("-")
            if (cleaned.isEmpty() || cleaned == ".") return null
            return try {
                val bd = BigDecimal(cleaned).setScale(2, RoundingMode.HALF_UP)
                val value = fromRupees(bd)
                if (negative && value.paise > 0) -value else value
            } catch (_: Exception) {
                null
            }
        }
    }
}

fun Collection<Money>.sumMoney(): Money {
    var total = 0L
    for (item in this) {
        total = Math.addExact(total, item.paise)
    }
    return Money(total)
}
