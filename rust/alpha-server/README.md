# Alpha Finance Cloud

Rust service using Axum, SQLx and SQLite. SQLite runs on the Alpha Cloud host with WAL journaling, full synchronization and foreign keys. Passwords use Argon2id. Sessions and recovery codes are stored as SHA-256 hashes.

## Deployment

The live Alpha Cloud application is `cb0f064f0e`, listening on loopback port 9102. Its cloud-protected health endpoint is [health](https://hostel-lawyers-asus-defeat.trycloudflare.com/hosted/cb0f064f0e/api/alpha-finance/v1/health). Sign in to Alpha Cloud before opening it.

The deployment uses the private `alpha-finance-bootstrap-v5.py` and `alpha-finance-server-v5` files in CloudHub. The bootstrap verifies the binary SHA-256 and copies it into the service user's private home directory. It starts the server with its database in `~/.alpha-finance/finance.db` and daily SQLite backups in `~/.alpha-finance/backups`. Backups retain seven daily copies on the same host. Copy backups to a separate encrypted device for disaster recovery.

Build and test locally with

```powershell
cargo test --locked --manifest-path rust/alpha-server/Cargo.toml
cargo build --locked --release --manifest-path rust/alpha-server/Cargo.toml
```

Set `DATABASE_URL`, `BIND_ADDR` and optionally `BACKUP_DIR` when running the binary. The default bind address is loopback. For ARM64 Linux, build for `aarch64-unknown-linux-musl` with a compatible linker. The Windows cross-link helper in `build-tools` uses Zig via the Python `ziglang` package. Build from a path without spaces if the linker cannot handle response-file quoting. Update the bootstrap's binary name and SHA-256 for every release.

## Client and access

The Flutter client defaults to the Finance-specific Cloud gateway. Override the origin and gateway path with `ALPHA_CLOUD_ORIGIN` and `ALPHA_CLOUD_GATEWAY_PATH` Dart defines. Connect the host on the sign-in screen, then sign in to the separate Finance account. The gateway currently allows Cloud administrators and the Cloud account `Ajith`. Other Cloud accounts require an explicit gateway allowlist update. Do not share the host administrator password.

The generic hosted proxy remains administrator-only. Alpha Cloud's `/api/finance/v1/` gateway forwards only the allowlisted Finance endpoints to the Finance service. Authenticated POST requests carry the Finance access token in the HTTPS JSON body. The host session cookie and CSRF token are stored in platform secure storage by the native Flutter client.

## Migration and recovery

The 24 December 2026 Supabase snapshot contained one OAuth-only user, two workspaces, one membership and 35 accounts. The creator was added as owner of the workspace with no membership. All source rows were archived in `legacy_archive`; the financial records were also imported into the application tables. Other source tables and storage objects were empty. Supabase was left intact.

The original user must connect the cloud host, select **Claim migrated account**, and enter their original email, the one-time claim code from the local `C:\\Users\\ajith\\alpha-finance-build\\claim-code.txt` file, and a new Finance password. Save the new recovery code shown by the app. The claim code is consumed when used. Delete the local claim-code file afterward.

The importer accepts an optional `ALPHA_MIGRATION_KEY` only on an empty database. The deployed service has no migration key configured, so the import endpoint is disabled. It is not a continuous replication service. Stop writes to the old app and reconcile any changes since the snapshot before retiring Supabase.

Workspace privacy is enforced by the service. Private and unshared selective records are withheld. Amount-only records are redacted for other members. Summary-only records are withheld individually and contribute to shared monthly totals. Invitations are one-time codes with a 24-hour expiry and can be revoked by their owner using the code. Cloud sync is explicit or scheduled by the client and does not provide realtime subscriptions.

For a fresh import, `tools/prepare_snapshot.py INPUT.json OUTPUT.json` prepares the current source schema. It refuses nonempty tables without a mapping. The input and output contain private financial data and should be removed after verified import. The import endpoint requires the one-time key in the JSON body and returns claim codes. Keep those codes private.
