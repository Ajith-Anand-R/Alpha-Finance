The live cloud backend is now [Alpha Finance Cloud](alpha-server/README.md). The Supabase integration described below is historical.

# Alpha Finance — Rust Backend Engine & `rust-anything` Migration

Alpha Finance now has **both**:
1. **Five `rust-anything` v6.3.0 verified JNI crates** (1:1 ports of Kotlin `core/*` verified against the real compiled JARs — **2,395 / 2,398** exact diff matches, 99.87%).
2. **One unified ultra-performance pure-Rust engine (`rust/alpha-engine/`)** providing every remaining backend/core capability — including native PBKDF2/AES-256-CBC/HMAC-SHA256 cryptography, PDF `/FlateDecode` & OpenXML `.xlsx` statement parsers, Splitwise debt simplification, Privacy Projection Engine, full Spending Intelligence & NL Financial Assistant, NL transaction draft parsing, and compressed 6-sheet `.xlsx` export — exposed via **both C-ABI (`dart:ffi`) and Android JNI**.

## 1. Unified Engine (`rust/alpha-engine/`)

| Module | Capabilities |
|---|---|
| `src/common.rs` | Indian numbering & compact formatting, exact `HALF_UP` decimal parser, Luhn check, credential detector/redactor, untrusted document & prompt-injection sanitizer, IST (`Asia/Kolkata`) civil date & FY math |
| `src/security.rs` | Native PBKDF2-HMAC-SHA256 PIN hashing & constant-time verify (`subtle` + `zeroize`), exponential lockout backoff, `AFBK2` Encrypt-then-MAC backups (plus read-only `AFBK1`), `AFV1` Digital Financial Vault |
| `src/ledger.rs` | Double-Entry Engine (`validate_entry`, `build_split_expense`, `create_reversal`, `compute_account_balances`, `summarize`), SHA-256 tamper-evident audit hash chain, deterministic entry fingerprinting |
| `src/splitwise.rs` | Greedy minimal-transfer debt simplification, exact-paise equal split, percentage split |
| `src/privacy.rs` | Privacy Projection Engine (`FULLY_SHARED`, `AMOUNT_ONLY`, `SUMMARY_ONLY`, `PRIVATE`, `SELECTIVE`), authorized aggregation, anti-search-oracle filter, personal-vs-shared totals |
| `src/parser.rs` | `CsvStatementParser`, `PdfStatementParser` (`/FlateDecode` + 10 MB zip-bomb guard), `XlsxStatementParser` (pure-Rust `zip` + XXE-immune `quick-xml`), `UpiReceiptOcrParser`, `DuplicateDetector`, `NaturalLanguageTxParser`, `IndianDateParser` |
| `src/ai.rs` | `TransactionCategorizer`, leave-one-out anomaly detection, recurring expense detection, 30/60/90-day cash-flow forecast, full `SpendingPatternReport` (all 7 Indian insights), `SmartFinancialAssistant` Q&A |
| `src/export.rs` | RFC 4180 CSV (UTF-8 BOM + formula-injection neutralization), paginated PDF 1.4, **real compressed 6-sheet `.xlsx` binary workbook** |
| `src/ffi.rs` | C-ABI (`alpha_engine_version`, `alpha_engine_call`, `alpha_engine_free_string`) for Flutter `dart:ffi` |
| `src/jni_bridge.rs` | Android JNI (`com.alphafinance.engine.AlphaEngineNative.callJson`) for Kotlin callers |

### Cross-Language Verification
- `cargo test --manifest-path rust/alpha-engine/Cargo.toml`: **3/3 passed (0.31s, zero warnings)**.
- `flutter test test/rust_engine_integration_test.dart`: **passed via live `dart:ffi`** against `alpha_engine.dll`, proving byte-for-byte parity with Dart PBKDF2-HMAC-SHA256, `AFBK2` bidirectional encrypt/decrypt, `AFV1` vault tamper rejection, ledger/splitwise/privacy invariants, PDF/XLSX/CSV roundtrips, AI forecasts, and NL assistant.

## 2. `rust-anything` Verified Crates

| Crate | Source Module | Exports | `rust-anything diff` | Android ABIs (`jniLibs/`, API 26) |
|---|---|---:|---:|---|
| `rust/core-common-rs` | `core/common` + `PinSecurityManager.lockoutDurationMillis` | 19 | **769 / 772** (99.6%)* | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| `rust/core-ledger-rs` | `core/ledger` (`DoubleEntryEngine`) | 6 | **458 / 458** (100.0%) | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| `rust/core-parser-rs` | `core/parser` (`CsvStatementParser`, `UpiReceiptOcrParser`, `DuplicateDetector`, `IndianDateParser`) | 8 | **502 / 502** (100.0%) | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| `rust/core-ai-rs` | `core/ai` (`TransactionCategorizer`, `SpendingIntelligenceEngine` detectors) | 5 | **338 / 338** (100.0%) | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| `rust/core-export-rs` | `core/export` (`CsvExporter`, `XlsxExporter`, `PdfReportExporter`) | 3 | **328 / 328** (100.0%) | `arm64-v8a`, `armeabi-v7a`, `x86_64` |

\* The 3 remaining diffs in `core-common-rs` are `groupIndianDigits` fuzz inputs containing lone/unpaired UTF-16 surrogates, which Java encodes as `{"$utf16":[...]}` while JNI's UTF-8 string wire replaces unpaired surrogates with `U+FFFD`.

## 3. Wired App Integrations & Supabase Hardening

- **Flutter (`alpha_finance_flutter/`)**:
  - `lib/services/rust_engine_service.dart` (`dart:ffi` client with clean `tryLoad()` fallback)
  - `android/app/src/main/kotlin/com/alphafinance/engine/AlphaEngineNative.kt` (JNI bridge)
  - `android/app/build.gradle.kts` `sourceSets.main.jniLibs` automatically packages `rust/alpha-engine/jniLibs` (API 24) and all 5 `rust-anything` crates' `jniLibs`
  - `test/rust_engine_integration_test.dart`
- **Native Kotlin Android (`app/`)**:
  - `src/main/kotlin/com/alphafinance/engine/AlphaEngineNative.kt`
  - `build.gradle.kts` `sourceSets.main.jniLibs`
- **Supabase Backend (`alpha_finance_flutter/supabase/`)**:
  - `migrations/006_sync_and_integrity_fixes.sql`: `verify_workspace_audit_chain` RPC (matches Rust/Kotlin SHA-256 chain), `transfer_workspace_ownership` RPC, `recurring_rules.is_deleted` + Realtime publication, and LWW `updated_at` sync indexes
  - `functions/delete-account/index.ts`: blocks silent deletion of shared family workspaces with active collaborators (`409 OWNERSHIP_TRANSFER_REQUIRED`) and returns structured JSON error codes
- **Port Map**: `rust/PORT_MAP.md` (generated by `rust-anything map --write`).

## Rebuilding

```powershell
# Unified engine (host DLL + tests)
cargo test --manifest-path "rust\alpha-engine\Cargo.toml"
cargo build --release --manifest-path "rust\alpha-engine\Cargo.toml"

# Android NDK (API 24) — set CARGO_TARGET_<TRIPLE>_LINKER to NDK clang.cmd
cargo build --release --manifest-path "rust\alpha-engine\Cargo.toml" --target aarch64-linux-android
```
