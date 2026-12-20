# Alpha Finance — Operations, Disaster Recovery & Cost Estimate

## 1. Monthly Infrastructure Cost Model (Documented Assumptions)

Assumptions per active user/month:
- ~150 journal entries (~1.5 KB JSON row + ~2 lines = ~300 KB/yr per user in Postgres)
- On-device ML Kit OCR & local deterministic statement parsing = **₹0 / $0**
- Local `AFV1` encrypted Digital Vault (stored on-device, zero cloud object storage fees) = **₹0 / $0**
- On-device AI financial intelligence engine (rule-based + statistical forecasting + NL parser) = **₹0 / $0**
- Optional Gemini Flash API (only if user opts in with own key; ~20 queries/mo × ~1,000 tokens ≈ ~20k tokens)

| Household Size | Supabase Plan | DB Storage (1 yr) | Auth / Realtime | OCR & AI Cost | Est. Monthly Infra Cost |
|---|---|---|---|---|---|
| **1 member** | Free Tier (500 MB DB, 50K MAU) | ~0.3 MB | Included | ₹0 local (optional BYO key) | **₹0 ($0/mo)** |
| **5 members** | Free Tier | ~1.5 MB | Included | ₹0 local | **₹0 ($0/mo)** |
| **10 members** | Free Tier | ~3.0 MB | Included | ₹0 local | **₹0 ($0/mo)** |
| **Scale (10,000 households)** | Supabase Pro ($25/mo, 8 GB DB) | ~3–6 GB | Included | ₹0 local | **~₹2,100 ($25/mo)** total (~₹0.21/household) |

Current plan limits and inactivity rules are available in [Supabase pricing](https://supabase.com/pricing).

## 2. Backup & Disaster Recovery Procedure
1. **Local Encrypted Backup (`AFBK2`)**:
   - **Hub → Security → Export `.afbak`** using a passphrase (≥6 chars).
   - Format: `PBKDF2-HMAC-SHA256` (50,000 iterations, random 16B salt) + `AES-256-CBC` + `HMAC-SHA256` Encrypt-then-MAC.
2. **Atomic Restore**:
   - **Hub → Security → Restore `.afbak`** verifies HMAC integrity **and** validates double-entry balance (`ΣDebits == ΣCredits`) for every journal entry *before* wiping live SQLite in a single transaction.
3. **Database Schema Upgrades**:
   - Current Drift schema version: **v5** (local authenticated member mapping).
   - Local upgrades preserve historical records. Version 5 adds an identity field and populates it when membership sync succeeds.
   - Run `dart run build_runner build` whenever modifying `app_database.dart`.

## 3. Troubleshooting Runbook
- **Supabase Sync Deferred / Offline**: App queues writes locally (`syncState = 'PENDING_UPLOAD'`) and retries with exponential backoff via `syncWithRetry`. No transactions are lost.
- **Forgotten PIN**: Use biometric unlock if enabled, or restore from an encrypted `.afbak` backup after wiping local data.
- **Vault Decrypt Error**: Indicates either a tampered `.afv` blob or changed Keystore key (e.g., OS factory reset). Re-import from source document.
- **Audit Chain Warning**: Run **Hub → Security → Verify SHA-256 Audit Chain** to inspect integrity across all `audit_logs` rows.
