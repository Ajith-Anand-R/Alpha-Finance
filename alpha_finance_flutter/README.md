# Alpha Finance

Alpha Finance is an Android-first household ledger built with Flutter, Drift/SQLite and the Rust Alpha Cloud service. Transaction amounts are stored in integer paise. The ledger, on-device ML Kit OCR and supported assistant queries work without Gemini.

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

1. Connect an authorized Alpha Cloud host account, then sign in with an individual Finance account on each phone. Continue offline for a local-only ledger.
2. Complete onboarding and enter the starting balances as of the day tracking begins.
3. Create a family workspace in the Hub. Open its invite controls and share the code privately with the intended family member.
4. The invited member signs in, opens the Hub's join controls, and enters the invitation code. Sync on both devices and confirm the shared workspace appears before entering real records.
5. Use the transaction or account visibility settings when an item should stay private. Export an encrypted backup before changing devices.

## Alpha Cloud

The client defaults to the deployed Alpha Cloud Finance gateway. Override its HTTPS origin and gateway path with `ALPHA_CLOUD_ORIGIN` and `ALPHA_CLOUD_GATEWAY_PATH` Dart defines.

Existing users should select **Claim migrated account** after connecting the host. Use the original email and the one-time migration claim code. Save the recovery code displayed after claiming. The legacy SQL in `supabase/` is retained for reference.

See [the Rust service deployment and migration guide](../rust/alpha-server/README.md) for access requirements, backups and migration limits.

## Data model

| Area | Local and backend records |
| --- | --- |
| Household access | Workspaces, members and invitations define who belongs to a household. The local membership cache links a member to the signed-in Finance identity. |
| Accounting | Accounts classify asset, liability, income, expense and equity balances. Each journal entry has balanced debit and credit lines. Transfers, including cash deposits and card repayments, move balances without adding expenses. |
| Planning | Budgets, savings goals, bills, recurring rules and investments are separate from the transaction journal. |
| Privacy | Record visibility and ownership drive the local projection and server-side access controls. Private and unshared selective records are withheld from other members. |
| Local operations | Import batches, merchant mappings, audit records and vault documents support corrections, recovery and offline use. |

## Local intelligence and recovery

ML Kit performs OCR on the Android device. Flutter runs the finance engine directly with no model download, specialized accelerator or Gemini API subscription. The optional general-explanation feature uses a user-supplied Gemini key only when enabled and explicitly requested with `Ask Gemini:`.

For backup, recovery and operating costs, see [Operations and costs](docs/OPERATIONS_AND_COSTS.md). For rollout status and validation limits, see [Release verification](docs/RELEASE_VERIFICATION.md).
