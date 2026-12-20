package com.alphafinance.core.security

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * Hardware-backed Android Keystore AES-256-GCM encryption for sensitive local data,
 * wrapped credentials, and receipt vault metadata. Never stores plaintext keys.
 */
object KeystoreCryptoManager {

    private const val ANDROID_KEYSTORE = "AndroidKeyStore"
    private const val KEY_ALIAS = "alpha_finance_master_aes_key_v1"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"
    private const val GCM_TAG_BITS = 128
    private const val IV_LENGTH_BYTES = 12

    private fun getOrCreateMasterKey(): SecretKey {
        val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = ks.getEntry(KEY_ALIAS, null) as? KeyStore.SecretKeyEntry
        if (existing != null) return existing.secretKey

        val keyGen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)
            .build()
        keyGen.init(spec)
        return keyGen.generateKey()
    }

    fun encryptToBase64(plaintext: ByteArray): String {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateMasterKey())
        val iv = cipher.iv
        val encrypted = cipher.doFinal(plaintext)
        val combined = ByteArray(iv.size + encrypted.size)
        System.arraycopy(iv, 0, combined, 0, iv.size)
        System.arraycopy(encrypted, 0, combined, iv.size, encrypted.size)
        return Base64.encodeToString(combined, Base64.NO_WRAP)
    }

    fun decryptFromBase64(encoded: String): ByteArray {
        val combined = Base64.decode(encoded, Base64.NO_WRAP)
        require(combined.size > IV_LENGTH_BYTES) { "Invalid encrypted payload" }
        val iv = combined.copyOfRange(0, IV_LENGTH_BYTES)
        val ciphertext = combined.copyOfRange(IV_LENGTH_BYTES, combined.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateMasterKey(), GCMParameterSpec(GCM_TAG_BITS, iv))
        return cipher.doFinal(ciphertext)
    }

    fun encryptString(value: String): String = encryptToBase64(value.toByteArray(Charsets.UTF_8))
    fun decryptString(encoded: String): String = String(decryptFromBase64(encoded), Charsets.UTF_8)

    /**
     * Encrypts portable backup archives using a user-supplied passphrase derived via
     * PBKDF2-HMAC-SHA256 (120,000 iterations) + AES-256-GCM.
     */
    fun encryptWithPassphrase(payload: ByteArray, passphrase: CharArray): ByteArray {
        require(passphrase.size >= 6) { "Backup passphrase must be at least 6 characters." }
        val rng = SecureRandom()
        val salt = ByteArray(16).also { rng.nextBytes(it) }
        val iv = ByteArray(IV_LENGTH_BYTES).also { rng.nextBytes(it) }
        val key = deriveAesKey(passphrase, salt)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, key, GCMParameterSpec(GCM_TAG_BITS, iv))
        val ciphertext = cipher.doFinal(payload)

        // Format: "AFBK1" (5 bytes) | salt (16) | iv (12) | ciphertext+tag
        val magic = "AFBK1".toByteArray(Charsets.US_ASCII)
        val out = ByteArray(magic.size + salt.size + iv.size + ciphertext.size)
        var pos = 0
        System.arraycopy(magic, 0, out, pos, magic.size); pos += magic.size
        System.arraycopy(salt, 0, out, pos, salt.size); pos += salt.size
        System.arraycopy(iv, 0, out, pos, iv.size); pos += iv.size
        System.arraycopy(ciphertext, 0, out, pos, ciphertext.size)
        return out
    }

    fun decryptWithPassphrase(archive: ByteArray, passphrase: CharArray): ByteArray {
        require(archive.size > 5 + 16 + IV_LENGTH_BYTES + 16) { "Invalid backup archive." }
        val magic = String(archive.copyOfRange(0, 5), Charsets.US_ASCII)
        require(magic == "AFBK1") { "Unsupported backup file format." }
        val salt = archive.copyOfRange(5, 21)
        val iv = archive.copyOfRange(21, 21 + IV_LENGTH_BYTES)
        val ciphertext = archive.copyOfRange(21 + IV_LENGTH_BYTES, archive.size)
        val key = deriveAesKey(passphrase, salt)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(GCM_TAG_BITS, iv))
        return cipher.doFinal(ciphertext)
    }

    private fun deriveAesKey(passphrase: CharArray, salt: ByteArray): SecretKeySpec {
        val spec = PBEKeySpec(passphrase, salt, 120_000, 256)
        val factory = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
        val bytes = factory.generateSecret(spec).encoded
        return SecretKeySpec(bytes, "AES")
    }
}
