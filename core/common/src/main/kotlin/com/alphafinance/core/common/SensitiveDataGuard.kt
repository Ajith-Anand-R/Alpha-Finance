package com.alphafinance.core.common

/**
 * Guards against accidental storage of banking passwords, OTPs, CVVs, UPI PINs,
 * or full 16-digit payment card numbers anywhere in notes, memos, or imported text.
 */
object SensitiveDataGuard {

    private val OTP_PATTERN = Regex("(?i)\\b(otp|one[ -]?time[ -]?password|verification code)\\s*[:\\-=is]*\\s*\\d{4,8}\\b")
    private val PIN_PATTERN = Regex("(?i)\\b(upi[ -]?pin|atm[ -]?pin|mpin|tpin|card[ -]?pin|cvv|cvc)\\s*[:\\-=is]*\\s*\\d{3,6}\\b")
    private val PASSWORD_PATTERN = Regex("(?i)\\b(password|passwd|netbanking pwd|login pwd)\\s*[:\\-=is]+\\s*\\S{4,}")
    private val CARD_NUMBER_PATTERN = Regex("\\b(?:\\d[ -]?){13,19}\\b")

    data class ValidationResult(
        val hasSensitiveData: Boolean,
        val findings: List<String>,
        val redactedText: String
    )

    fun inspectAndRedact(input: String): ValidationResult {
        if (input.isBlank()) return ValidationResult(false, emptyList(), input)
        val findings = mutableListOf<String>()
        var output = input

        if (OTP_PATTERN.containsMatchIn(output)) {
            findings.add("OTP")
            output = OTP_PATTERN.replace(output) { "${it.groupValues[1]}: [REDACTED]" }
        }
        if (PIN_PATTERN.containsMatchIn(output)) {
            findings.add("PIN/CVV")
            output = PIN_PATTERN.replace(output) { "${it.groupValues[1]}: [REDACTED]" }
        }
        if (PASSWORD_PATTERN.containsMatchIn(output)) {
            findings.add("Password")
            output = PASSWORD_PATTERN.replace(output) { "${it.groupValues[1]}: [REDACTED]" }
        }
        CARD_NUMBER_PATTERN.findAll(output).forEach { match ->
            val digits = match.value.filter { it.isDigit() }
            if (digits.length in 13..19 && passesLuhn(digits)) {
                if ("Card Number" !in findings) findings.add("Card Number")
                val masked = "XXXX-XXXX-XXXX-${digits.takeLast(4)}"
                output = output.replace(match.value, masked)
            }
        }
        return ValidationResult(findings.isNotEmpty(), findings, output)
    }

    fun containsBlockedCredential(input: String): Boolean = inspectAndRedact(input).hasSensitiveData

    fun passesLuhn(digits: String): Boolean {
        if (digits.length < 13 || digits.any { !it.isDigit() }) return false
        var sum = 0
        var doubleDigit = false
        for (i in digits.length - 1 downTo 0) {
            var d = digits[i] - '0'
            if (doubleDigit) {
                d *= 2
                if (d > 9) d -= 9
            }
            sum += d
            doubleDigit = !doubleDigit
        }
        return sum % 10 == 0
    }
}
