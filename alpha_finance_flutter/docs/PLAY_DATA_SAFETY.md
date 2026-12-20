# Google Play Data Safety & Release Compliance Worksheet

Use this worksheet when filling out the **Data safety** form in Google Play Console.

| Category | Data Type | Collected? | Shared w/ 3rd Parties? | Purpose | Ephemeral / User Control |
|---|---|---|---|---|---|
| Financial info | User payment/transaction records | Only if user enables Supabase cloud sync | No | App functionality (multi-device family sync) | Stored locally by default; deletable anytime |
| Financial info | Account names / last 4 digits only | Only if user enables sync | No | App functionality | Never stores passwords, OTPs, CVVs, or UPI PINs |
| Personal info | Email address | Only if user signs up for Supabase Auth | No | Account management & family invites | Optional (offline mode requires no email) |
| Photos & docs | Receipts, bills, PDFs | No (processed on-device & encrypted locally in Vault) | No | OCR & encrypted Digital Vault | Optional; encrypted at rest (`AFV1`) |
| App info & perf | Crash logs | No third-party crash SDK bundled | No | Local redacted diagnostics only | Zero sensitive financial data logged |

## Pre-Submission Checklist
- [ ] Replace debug signing with real release keystore (`android/key.properties`, never committed).
- [ ] Rotate any Supabase secret keys ever pasted in chat/logs.
- [ ] Execute `supabase/migrations/004_privacy_and_invitations.sql` in Supabase SQL Editor and re-verify `pg_policies`.
- [ ] Host `docs/PRIVACY_POLICY.md` at a public HTTPS URL and link it in Play Console.
- [ ] Configure web-accessible account deletion URL (Play Store requirement for apps supporting account creation).
- [ ] Test on at least one physical low-end Android device (API 24+) and one Android 14/15 device.
- [ ] Upload `build/app/outputs/bundle/release/app-release.aab` (not debug/universal APK) to Google Play Internal Testing first.
