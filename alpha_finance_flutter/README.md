# Alpha Finance

Alpha Finance is an Android-first household ledger built with Flutter, Drift/SQLite and Supabase. Transaction amounts are stored in integer paise. The ledger, on-device ML Kit OCR and supported assistant queries work without Gemini.

## Run and build

Use a Flutter SDK, Android SDK and a JDK compatible with the Android project. The app targets Android devices running API 24 or newer.

```powershell
flutter pub get
flutter test
flutter run
flutter build apk --debug
flutter build appbundle --release
```

Copy `android/key.properties.example` to `android/key.properties` and configure a production signing key before distributing a release bundle. The Gradle project uses the debug key when local release signing is absent.

## Set up the family

1. Sign in with an individual email account on each phone and confirm the email if prompted. Continue offline for a local-only ledger.
2. Complete onboarding and enter the starting balances as of the day tracking begins.
3. Create a family workspace in the Hub. Open its invite controls and share the code privately with the intended family member.
4. The invited member signs in, opens the Hub's join controls, and enters the invitation code. Sync on both devices and confirm the shared workspace appears before entering real records.
5. Use the transaction or account visibility settings when an item should stay private. Export an encrypted backup before changing devices.

## Configure Supabase

The app defaults to the Alpha Finance project. For another environment, set the public project URL and publishable key through Dart defines. Keep server keys and deployment tokens outside Flutter builds.

```powershell
flutter run --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_REPLACE_ME
```

For a fresh environment, review the ordered SQL files in `supabase/migrations` and apply them using a supported Supabase migration workflow. The live Alpha Finance project already has Supabase-managed migration history. Compare its schema and migration history before applying local files to that project.

Use `supabase start` and `supabase functions serve delete-account` for local Supabase development. For a hosted deployment, authenticate the CLI and run the following from this directory. Hosted Supabase provides the Edge Function environment. The function needs no Gemini secret. [Supabase Edge Function environment variables](https://supabase.com/docs/guides/functions/secrets)

```powershell
supabase functions deploy delete-account --project-ref PROJECT_REF
```

Keep JWT verification enabled. Test a preflight request and an unauthenticated POST first. Use an isolated test account to verify the signed-in confirmation path. Sending the confirmation value `DELETE` with a valid user session permanently deletes that account.

## Data model

| Area | Local and backend records |
| --- | --- |
| Household access | Workspaces, members and invitations define who belongs to a household. The local membership cache links a member to the signed-in Supabase identity. |
| Accounting | Accounts classify asset, liability, income, expense and equity balances. Each journal entry has balanced debit and credit lines. Transfers, including cash deposits and card repayments, move balances without adding expenses. |
| Planning | Budgets, savings goals, bills, recurring rules and investments are separate from the transaction journal. |
| Privacy | Record visibility and ownership drive the local projection and server-side access controls. The sync service reads redacted account, journal and investment views. |
| Local operations | Import batches, merchant mappings, audit records and vault documents support corrections, recovery and offline use. |

## Local intelligence and recovery

ML Kit performs OCR on the Android device. Flutter runs the finance engine directly with no model download, specialized accelerator or Gemini API subscription. The optional general-explanation feature uses a user-supplied Gemini key only when enabled and explicitly requested with `Ask Gemini:`.

For backup, recovery and operating costs, see [Operations and costs](docs/OPERATIONS_AND_COSTS.md). For rollout status and validation limits, see [Release verification](docs/RELEASE_VERIFICATION.md).
