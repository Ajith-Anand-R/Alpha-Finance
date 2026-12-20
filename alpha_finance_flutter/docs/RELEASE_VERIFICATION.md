# Release verification

## Live Supabase

The Alpha Finance project is healthy and has `delete-account` version 1 active with gateway JWT verification enabled. The deployed function uses `@supabase/server` for application-level authentication. A live preflight returned HTTP 200. A POST with no user token and a POST with an invalid token both returned HTTP 401. The local source passed Deno type checking with its lockfile frozen. No real account was deleted and no Gemini request was sent.

A read-only schema check confirmed row-level security is enabled on the 12 public tables. This check confirms configuration coverage. Testing the complete policy and synchronization behavior needs two disposable signed-in accounts.

## Release blockers and remaining master requirements

- Exercise account deletion with a disposable signed-in account, including the confirmation guard and the resulting cleanup. Add a verified account deletion flow to the Flutter settings before relying on it for self-service deletion.
- Verify invitations, privacy changes, revocation, cross-device conflicts and account switching with two signed-in Android devices. Session-bound local-cache isolation and revocation while offline need further work.
- Extend import coverage with real anonymized statement layouts. Android Share Sheet intake, voice entry, additional unknown-layout handling and richer payment matching are still open.
- The current analytic screens, reports and local assistant cover supported cases. The full set of chart filters and drill-downs, advanced assistant questions, tailored reports, broader notification automation, Tamil localization and AMOLED polish remain open.
- A production-signed Android build still requires the app's release signing key. Validate the artifacts on at least one Android device before distributing them.

## Automated results

- All 42 Flutter tests passed. The suite covers double-entry accounting, imports, refunds, privacy projections, recovery, exports and UI smoke tests.
- The 100,000-entry fixture took about 104 ms for ledger summarization and 667 ms for financial analysis on the Windows development machine. Android device timings remain unmeasured.
- The debug APK passed Android APK v2 signature verification. Its package is `com.alphafinance.alpha_finance` and its minimum Android API level is 24.
- The QA Android App Bundle passed JAR signature verification. It uses the local debug signing key.
The JAR verifier also reported a self-signed certificate and streaming ZIP layout warnings. Play Console validation remains pending.
