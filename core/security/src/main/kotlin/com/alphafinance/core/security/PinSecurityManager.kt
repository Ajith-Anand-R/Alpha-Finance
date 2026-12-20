package com.alphafinance.core.security

import java.security.MessageDigest
import java.security.SecureRandom
import java.util.Base64
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

/**
 * Cryptographic PIN hashing using PBKDF2-HMAC-SHA256 with random 16-byte salt
 * and constant-time digest verification. Includes brute-force backoff calculation.
 */
object PinSecurityManager {

    private const val ITERATIONS = 120_000
    private const val KEY_BITS = 256
    const val MAX_FREE_ATTEMPTS = 5

    data class PinRecord(val saltBase64: String, val hashBase64: String)

    fun hashPin(pin: String): PinRecord {
        require(pin.length in 4..8 && pin.all { it.isDigit() }) {
            "PIN must be 4 to 8 numeric digits."
        }
        val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val hash = pbkdf2(pin.toCharArray(), salt)
        return PinRecord(
            saltBase64 = Base64.getEncoder().encodeToString(salt),
            hashBase64 = Base64.getEncoder().encodeToString(hash)
        )
    }

    fun verifyPin(candidatePin: String, saltBase64: String, expectedHashBase64: String): Boolean {
        return try {
            val salt = Base64.getDecoder().decode(saltBase64)
            val expected = Base64.getDecoder().decode(expectedHashBase64)
            val actual = pbkdf2(candidatePin.toCharArray(), salt)
            MessageDigest.isEqual(actual, expected)
        } catch (_: Exception) {
            false
        }
    }

    fun lockoutDurationMillis(failedAttempts: Int): Long {
        if (failedAttempts < MAX_FREE_ATTEMPTS) return 0L
        val exponent = (failedAttempts - MAX_FREE_ATTEMPTS).coerceAtMost(5)
        return 30_000L * (1L shl exponent) // 30s, 60s, 120s, 240s, 480s, 960s
    }

    private fun pbkdf2(chars: CharArray, salt: ByteArray): ByteArray {
        val spec = PBEKeySpec(chars, salt, ITERATIONS, KEY_BITS)
        return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
    }
}
