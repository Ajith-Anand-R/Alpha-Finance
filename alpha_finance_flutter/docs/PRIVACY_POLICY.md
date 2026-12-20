# Alpha Finance — Privacy Policy (Draft for Legal Review)

**Last Updated:** 20 December 2026  
**Application:** Alpha Finance (`com.alphafinance.alpha_finance`)

> Note: This document is an engineering draft aligned with privacy-first architecture and India's Digital Personal Data Protection (DPDP) Act 2023 principles. It is **not** legal advice or regulatory certification. Have counsel review before public Play Store publication.

## 1. Core Privacy Principle
Alpha Finance is **offline-first** and processes sensitive financial documents (bank statements, UPI screenshots, receipts, bills) **locally on your device** using on-device OCR (Google ML Kit) and deterministic parsers.

**We never ask for or store:** banking passwords, net-banking PINs, UPI PINs, OTPs, CVVs, or full card numbers. Sensitive numeric strings detected in notes are automatically redacted.

## 2. Data Stored Locally on Your Device
- Double-entry accounts, transactions, budgets, goals, bills, EMIs, investments, and Splitwise balances in SQLite (`alpha_finance.sqlite`).
- Encrypted Digital Financial Vault documents (`AFV1`: AES-256-CBC + HMAC-SHA256) with keys protected by Android Keystore via `flutter_secure_storage`.
- Optional 4–8 digit App PIN stored only as a salted PBKDF2-HMAC-SHA256 hash (20,000 iterations).
- Tamper-evident SHA-256 hash-chained audit logs.

## 3. Optional Cloud Synchronization (Supabase)
- Disabled until you explicitly create an account and sign in.
- Transmitted exclusively over **HTTPS/TLS** (`usesCleartextTraffic="false"`).
- Protected by PostgreSQL Row-Level Security (RLS) so `PRIVATE` and unshared `SELECTIVE` records are inaccessible even to household `OWNER`/`ADMIN` accounts.
- You can revoke all cloud sessions globally (**Revoke Devices**) at any time.

## 4. Optional Cloud AI (Google Gemini)
- **Disabled by default.** Requires both entering your own Gemini API key **and** explicitly enabling **Cloud AI Consent**.
- When enabled, only sanitized, privacy-filtered financial summaries (never raw bank PDFs, receipts, OTPs, or `PRIVATE` records) are sent to the Gemini API.

## 5. Permissions Used
- `CAMERA`: Scanning receipts, bills, and vault documents.
- `USE_BIOMETRIC`: Optional local fingerprint/face unlock.
- `POST_NOTIFICATIONS`: Bill/EMI due reminders and budget alerts.
- `INTERNET`: Optional Supabase family sync and opt-in Gemini queries.

## 6. User Rights (Export, Retention & Permanent Deletion)
- **Export:** Full portable JSON/encrypted `.afbak` backup, CSV, PDF, and 6-sheet Excel `.xlsx` reports.
- **Permanent Deletion:** One-tap **Permanently Wipe All Local Data** in **Hub → Security** removes all local SQLite records, preferences, and secure storage keys. Cloud account deletion requests are processed via Supabase Auth deletion.
