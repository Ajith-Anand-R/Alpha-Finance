package com.alphafinance.core.common

import kotlin.math.abs

/**
 * Formats numbers using the Indian numbering system (lakhs/crores grouping: ##,##,##0.00).
 */
object IndianCurrencyFormatter {

    fun format(
        paise: Long,
        showDecimals: Boolean = true,
        showSign: Boolean = false,
        masked: Boolean = false,
        symbol: String = "₹"
    ): String {
        if (masked) return "$symbol ••••••"
        val isNeg = paise < 0L
        val absPaise = abs(paise)
        val rupees = absPaise / 100L
        val remPaise = absPaise % 100L

        val groupedRupees = groupIndianDigits(rupees.toString())
        val sign = when {
            isNeg -> "-"
            showSign && paise > 0L -> "+"
            else -> ""
        }
        return if (showDecimals) {
            val dec = remPaise.toString().padStart(2, '0')
            "$sign$symbol$groupedRupees.$dec"
        } else {
            val roundedRupees = if (remPaise >= 50L) rupees + 1L else rupees
            "$sign$symbol${groupIndianDigits(roundedRupees.toString())}"
        }
    }

    fun formatCompact(paise: Long, masked: Boolean = false, symbol: String = "₹"): String {
        if (masked) return "$symbol •••"
        val isNeg = paise < 0L
        val absRupees = abs(paise) / 100.0
        val sign = if (isNeg) "-" else ""
        return when {
            absRupees >= 1_00_00_000.0 -> {
                val cr = absRupees / 1_00_00_000.0
                "$sign$symbol${trimTrailingZero(cr)}Cr"
            }
            absRupees >= 1_00_000.0 -> {
                val l = absRupees / 1_00_000.0
                "$sign$symbol${trimTrailingZero(l)}L"
            }
            absRupees >= 1_000.0 -> {
                val k = absRupees / 1_000.0
                "$sign$symbol${trimTrailingZero(k)}K"
            }
            else -> format(paise = paise, showDecimals = false, symbol = symbol)
        }
    }

    fun groupIndianDigits(digits: String): String {
        if (digits.length <= 3) return digits
        val lastThree = digits.takeLast(3)
        var rest = digits.dropLast(3)
        val groups = ArrayDeque<String>()
        while (rest.length > 2) {
            groups.addFirst(rest.takeLast(2))
            rest = rest.dropLast(2)
        }
        if (rest.isNotEmpty()) groups.addFirst(rest)
        return groups.joinToString(",") + "," + lastThree
    }

    private fun trimTrailingZero(value: Double): String {
        val formatted = String.format(java.util.Locale.ENGLISH, "%.2f", value)
        return formatted.trimEnd('0').trimEnd('.')
    }
}
