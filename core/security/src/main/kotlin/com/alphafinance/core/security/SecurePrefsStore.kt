package com.alphafinance.core.security

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

private val Context.alphaPrefsDataStore by preferencesDataStore(name = "alpha_finance_secure_prefs")

enum class AppThemeMode { SYSTEM, LIGHT, DARK }

data class AppPreferences(
    val onboardingCompleted: Boolean = false,
    val activeWorkspaceId: String = "",
    val combinedView: Boolean = false,
    val themeMode: AppThemeMode = AppThemeMode.SYSTEM,
    val privacyMasked: Boolean = false,
    val biometricEnabled: Boolean = false,
    val pinEnabled: Boolean = false,
    val flagSecureEnabled: Boolean = true,
    val fyStartMonth: Int = 4, // April (Indian FY)
    val autoSyncEnabled: Boolean = false,
    val billRemindersEnabled: Boolean = true,
    val hiddenDashboardCards: Set<String> = emptySet(),
    val failedPinAttempts: Int = 0,
    val lockoutUntilMillis: Long = 0L
)

class SecurePrefsStore(private val context: Context) {

    private object Keys {
        val ONBOARDING_DONE = booleanPreferencesKey("onboarding_done")
        val ACTIVE_WORKSPACE_ID = stringPreferencesKey("active_workspace_id")
        val COMBINED_VIEW = booleanPreferencesKey("combined_view")
        val THEME_MODE = stringPreferencesKey("theme_mode")
        val PRIVACY_MASKED = booleanPreferencesKey("privacy_masked")
        val BIOMETRIC_ENABLED = booleanPreferencesKey("biometric_enabled")
        val PIN_ENABLED = booleanPreferencesKey("pin_enabled")
        val PIN_SALT_ENC = stringPreferencesKey("pin_salt_enc")
        val PIN_HASH_ENC = stringPreferencesKey("pin_hash_enc")
        val FLAG_SECURE = booleanPreferencesKey("flag_secure")
        val FY_START_MONTH = intPreferencesKey("fy_start_month")
        val AUTO_SYNC = booleanPreferencesKey("auto_sync")
        val BILL_REMINDERS = booleanPreferencesKey("bill_reminders")
        val HIDDEN_CARDS = stringPreferencesKey("hidden_cards")
        val FAILED_PIN = intPreferencesKey("failed_pin_attempts")
        val LOCKOUT_UNTIL = longPreferencesKey("lockout_until_ms")
    }

    val preferences: Flow<AppPreferences> = context.alphaPrefsDataStore.data.map { p ->
        AppPreferences(
            onboardingCompleted = p[Keys.ONBOARDING_DONE] ?: false,
            activeWorkspaceId = p[Keys.ACTIVE_WORKSPACE_ID] ?: "",
            combinedView = p[Keys.COMBINED_VIEW] ?: false,
            themeMode = runCatching { AppThemeMode.valueOf(p[Keys.THEME_MODE] ?: "SYSTEM") }
                .getOrDefault(AppThemeMode.SYSTEM),
            privacyMasked = p[Keys.PRIVACY_MASKED] ?: false,
            biometricEnabled = p[Keys.BIOMETRIC_ENABLED] ?: false,
            pinEnabled = p[Keys.PIN_ENABLED] ?: false,
            flagSecureEnabled = p[Keys.FLAG_SECURE] ?: true,
            fyStartMonth = p[Keys.FY_START_MONTH] ?: 4,
            autoSyncEnabled = p[Keys.AUTO_SYNC] ?: false,
            billRemindersEnabled = p[Keys.BILL_REMINDERS] ?: true,
            hiddenDashboardCards = p[Keys.HIDDEN_CARDS]?.split(",")?.filter { it.isNotBlank() }?.toSet() ?: emptySet(),
            failedPinAttempts = p[Keys.FAILED_PIN] ?: 0,
            lockoutUntilMillis = p[Keys.LOCKOUT_UNTIL] ?: 0L
        )
    }

    suspend fun setOnboardingCompleted(done: Boolean) {
        context.alphaPrefsDataStore.edit { it[Keys.ONBOARDING_DONE] = done }
    }

    suspend fun setActiveWorkspace(workspaceId: String, combined: Boolean = false) {
        context.alphaPrefsDataStore.edit {
            it[Keys.ACTIVE_WORKSPACE_ID] = workspaceId
            it[Keys.COMBINED_VIEW] = combined
        }
    }

    suspend fun setThemeMode(mode: AppThemeMode) {
        context.alphaPrefsDataStore.edit { it[Keys.THEME_MODE] = mode.name }
    }

    suspend fun setPrivacyMasked(masked: Boolean) {
        context.alphaPrefsDataStore.edit { it[Keys.PRIVACY_MASKED] = masked }
    }

    suspend fun setBiometricEnabled(enabled: Boolean) {
        context.alphaPrefsDataStore.edit { it[Keys.BIOMETRIC_ENABLED] = enabled }
    }

    suspend fun setFlagSecureEnabled(enabled: Boolean) {
        context.alphaPrefsDataStore.edit { it[Keys.FLAG_SECURE] = enabled }
    }

    suspend fun setFyStartMonth(month: Int) {
        context.alphaPrefsDataStore.edit { it[Keys.FY_START_MONTH] = month.coerceIn(1, 12) }
    }

    suspend fun setAutoSyncEnabled(enabled: Boolean) {
        context.alphaPrefsDataStore.edit { it[Keys.AUTO_SYNC] = enabled }
    }

    suspend fun setBillRemindersEnabled(enabled: Boolean) {
        context.alphaPrefsDataStore.edit { it[Keys.BILL_REMINDERS] = enabled }
    }

    suspend fun setHiddenDashboardCards(hidden: Set<String>) {
        context.alphaPrefsDataStore.edit { it[Keys.HIDDEN_CARDS] = hidden.joinToString(",") }
    }

    suspend fun saveAppPin(pin: String) {
        val record = PinSecurityManager.hashPin(pin)
        val encSalt = KeystoreCryptoManager.encryptString(record.saltBase64)
        val encHash = KeystoreCryptoManager.encryptString(record.hashBase64)
        context.alphaPrefsDataStore.edit {
            it[Keys.PIN_SALT_ENC] = encSalt
            it[Keys.PIN_HASH_ENC] = encHash
            it[Keys.PIN_ENABLED] = true
            it[Keys.FAILED_PIN] = 0
            it[Keys.LOCKOUT_UNTIL] = 0L
        }
    }

    suspend fun disableAppPin() {
        context.alphaPrefsDataStore.edit {
            it.remove(Keys.PIN_SALT_ENC)
            it.remove(Keys.PIN_HASH_ENC)
            it[Keys.PIN_ENABLED] = false
            it[Keys.FAILED_PIN] = 0
            it[Keys.LOCKOUT_UNTIL] = 0L
        }
    }

    suspend fun verifyAppPin(candidate: String): Boolean {
        val p = context.alphaPrefsDataStore.data.first()
        val now = System.currentTimeMillis()
        val lockoutUntil = p[Keys.LOCKOUT_UNTIL] ?: 0L
        if (now < lockoutUntil) return false

        val encSalt = p[Keys.PIN_SALT_ENC] ?: return false
        val encHash = p[Keys.PIN_HASH_ENC] ?: return false
        val salt = runCatching { KeystoreCryptoManager.decryptString(encSalt) }.getOrNull() ?: return false
        val hash = runCatching { KeystoreCryptoManager.decryptString(encHash) }.getOrNull() ?: return false

        val ok = PinSecurityManager.verifyPin(candidate, salt, hash)
        context.alphaPrefsDataStore.edit { prefs ->
            if (ok) {
                prefs[Keys.FAILED_PIN] = 0
                prefs[Keys.LOCKOUT_UNTIL] = 0L
            } else {
                val fails = (prefs[Keys.FAILED_PIN] ?: 0) + 1
                prefs[Keys.FAILED_PIN] = fails
                val lockMs = PinSecurityManager.lockoutDurationMillis(fails)
                if (lockMs > 0L) {
                    prefs[Keys.LOCKOUT_UNTIL] = now + lockMs
                }
            }
        }
        return ok
    }

    suspend fun clearAll() {
        context.alphaPrefsDataStore.edit { it.clear() }
    }
}
