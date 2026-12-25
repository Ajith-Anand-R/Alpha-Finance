//! Unified operation dispatcher shared by both C-ABI (`dart:ffi`) and Android JNI.
//! Every request returns a JSON envelope: `{"ok": <value>}` or `{"error": <message>}`.

#![forbid(unsafe_code)]

use base64::{Engine as _, engine::general_purpose::STANDARD as B64};
use serde_json::{Value, json};
use std::collections::{BTreeMap, HashMap};

use crate::{ai, commands, common, export, ledger, parser, privacy, security, splitwise};

pub const ENGINE_VERSION: &str = "1.0.0";

fn req_str<'a>(v: &'a Value, k: &str) -> Result<&'a str, String> {
    v.get(k)
        .and_then(Value::as_str)
        .ok_or_else(|| format!("missing string field '{k}'"))
}

fn req_i64(v: &Value, k: &str) -> Result<i64, String> {
    v.get(k)
        .and_then(Value::as_i64)
        .ok_or_else(|| format!("missing integer field '{k}'"))
}

fn req_bool(v: &Value, k: &str) -> bool {
    v.get(k).and_then(Value::as_bool).unwrap_or(false)
}

fn parse_field<T: serde::de::DeserializeOwned>(v: &Value, k: &str) -> Result<T, String> {
    let inner = v
        .get(k)
        .cloned()
        .ok_or_else(|| format!("missing field '{k}'"))?;
    serde_json::from_value(inner).map_err(|e| format!("invalid field '{k}': {e}"))
}

fn opt_map_ss(v: &Value, k: &str) -> BTreeMap<String, String> {
    v.get(k)
        .cloned()
        .and_then(|x| serde_json::from_value(x).ok())
        .unwrap_or_default()
}

pub fn call_op(op: &str, payload_json: &str) -> Result<Value, String> {
    let v: Value = if payload_json.trim().is_empty() {
        Value::Object(serde_json::Map::new())
    } else {
        serde_json::from_str(payload_json).map_err(|e| format!("invalid JSON payload: {e}"))?
    };

    match op {
        "version" => Ok(json!({
            "version": ENGINE_VERSION,
            "engine": "alpha-engine-rs",
            "allocator": "rusty_alloc",
            "capabilities": [
                "common", "security", "ledger", "splitwise",
                "privacy", "parser", "ai", "commands", "export"
            ]
        })),

        // --- common ---
        "format_inr" => Ok(Value::String(common::format_inr(
            req_i64(&v, "paise")?,
            v.get("showDecimals")
                .and_then(Value::as_bool)
                .unwrap_or(true),
            req_bool(&v, "showSign"),
            req_bool(&v, "masked"),
            v.get("symbol").and_then(Value::as_str).unwrap_or("₹"),
        ))),
        "format_inr_compact" => Ok(Value::String(common::format_inr_compact(
            req_i64(&v, "paise")?,
            req_bool(&v, "masked"),
            v.get("symbol").and_then(Value::as_str).unwrap_or("₹"),
        ))),
        "parse_money_paise" => Ok(match common::parse_money_paise(req_str(&v, "raw")?) {
            Some(p) => Value::from(p),
            None => Value::Null,
        }),
        "passes_luhn" => Ok(Value::Bool(common::passes_luhn(req_str(&v, "digits")?))),
        "inspect_and_redact" => {
            let res = common::inspect_and_redact(req_str(&v, "input")?);
            serde_json::to_value(res).map_err(|e| e.to_string())
        }
        "sanitize_document" => {
            let max_len = v.get("maxLen").and_then(Value::as_u64).unwrap_or(12_000) as usize;
            let res = common::sanitize_untrusted_document(req_str(&v, "input")?, max_len);
            serde_json::to_value(res).map_err(|e| e.to_string())
        }

        // --- security (native PBKDF2 + AES-256-CBC + HMAC-SHA256) ---
        "pin_lockout_ms" => Ok(Value::from(security::pin_lockout_duration_millis(req_i64(
            &v,
            "failedAttempts",
        )?))),
        "hash_pin" => {
            let iters = v
                .get("iterations")
                .and_then(Value::as_u64)
                .map(|x| x as u32);
            let rec = security::hash_pin(req_str(&v, "pin")?, iters)?;
            serde_json::to_value(rec).map_err(|e| e.to_string())
        }
        "hash_pin_with_salt" => {
            let iters =
                v.get("iterations")
                    .and_then(Value::as_u64)
                    .unwrap_or(u64::from(security::DEFAULT_PIN_ITERATIONS)) as u32;
            Ok(Value::String(security::hash_pin_with_salt(
                req_str(&v, "pin")?,
                req_str(&v, "salt")?,
                iters,
            )?))
        }
        "verify_pin" => {
            let iters = v
                .get("iterations")
                .and_then(Value::as_u64)
                .map(|x| x as u32);
            Ok(Value::Bool(security::verify_pin(
                req_str(&v, "candidate")?,
                req_str(&v, "salt")?,
                req_str(&v, "expectedHash")?,
                iters,
            )))
        }
        "encrypt_afbk2" => {
            let iters = v
                .get("iterations")
                .and_then(Value::as_u64)
                .map(|x| x as u32);
            Ok(Value::String(security::encrypt_afbk2(
                req_str(&v, "plaintext")?,
                req_str(&v, "passphrase")?,
                iters,
            )?))
        }
        "decrypt_afbk2" => Ok(Value::String(security::decrypt_afbk2(
            req_str(&v, "archive")?,
            req_str(&v, "passphrase")?,
        )?)),
        "encrypt_afv1" => {
            let out = security::encrypt_afv1_b64(
                req_str(&v, "plainBase64")?,
                req_str(&v, "masterKeyBase64")?,
            )?;
            serde_json::to_value(out).map_err(|e| e.to_string())
        }
        "decrypt_afv1" => {
            let exp_sha = v.get("expectedSha256").and_then(Value::as_str);
            Ok(Value::String(security::decrypt_afv1_b64(
                req_str(&v, "blobBase64")?,
                req_str(&v, "masterKeyBase64")?,
                exp_sha,
            )?))
        }

        // --- ledger ---
        "validate_entry" => {
            let entry: ledger::JournalEntry = parse_field(&v, "entry")?;
            ledger::validate_entry(&entry)?;
            Ok(Value::Bool(true))
        }
        "build_split_expense" => {
            let entry = ledger::build_split_expense(
                req_str(&v, "entryId")?.to_string(),
                req_str(&v, "workspaceId")?.to_string(),
                req_str(&v, "paidFromAccountId")?.to_string(),
                parse_field(&v, "splits")?,
                req_str(&v, "title")?.to_string(),
                v.get("merchant")
                    .and_then(Value::as_str)
                    .unwrap_or("")
                    .to_string(),
                v.get("paymentMethod")
                    .and_then(Value::as_str)
                    .unwrap_or("UPI")
                    .to_string(),
                req_i64(&v, "timestampMillis")?,
                v.get("notes")
                    .and_then(Value::as_str)
                    .unwrap_or("")
                    .to_string(),
                v.get("memberId")
                    .and_then(Value::as_str)
                    .map(str::to_string),
            )?;
            serde_json::to_value(entry).map_err(|e| e.to_string())
        }
        "create_reversal" => {
            let orig: ledger::JournalEntry = parse_field(&v, "original")?;
            let rev = ledger::create_reversal(
                &orig,
                req_str(&v, "reversalId")?.to_string(),
                v.get("reason")
                    .and_then(Value::as_str)
                    .unwrap_or("Reversed")
                    .to_string(),
                req_i64(&v, "timestampMillis")?,
            )?;
            serde_json::to_value(rev).map_err(|e| e.to_string())
        }
        "compute_balances" => {
            let accounts: Vec<ledger::LedgerAccount> = parse_field(&v, "accounts")?;
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            Ok(Value::Object(ledger::compute_account_balances(
                &accounts, &entries,
            )?))
        }
        "summarize_ledger" => {
            let accounts: Vec<ledger::LedgerAccount> = parse_field(&v, "accounts")?;
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let sum = ledger::summarize(
                &accounts,
                &entries,
                req_i64(&v, "periodStartMillis")?,
                req_i64(&v, "periodEndMillis")?,
            )?;
            serde_json::to_value(sum).map_err(|e| e.to_string())
        }
        "compute_audit_hash" => Ok(Value::String(ledger::compute_audit_hash(
            req_str(&v, "previousHash")?,
            req_str(&v, "entryId")?,
            req_str(&v, "action")?,
            req_str(&v, "actorMemberId")?,
            req_str(&v, "summary")?,
            req_i64(&v, "timestampMillis")?,
        ))),
        "verify_audit_chain" => {
            let records: Vec<ledger::AuditRecord> = parse_field(&v, "records")?;
            Ok(Value::Bool(ledger::verify_audit_chain(&records)))
        }
        "entry_fingerprint" => Ok(Value::String(ledger::compute_entry_fingerprint(
            req_i64(&v, "timestampMillis")?,
            req_i64(&v, "amountPaise")?,
            v.get("merchant").and_then(Value::as_str).unwrap_or(""),
            v.get("referenceId").and_then(Value::as_str).unwrap_or(""),
        ))),

        // --- splitwise ---
        "splitwise_compute" => {
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let members: Vec<String> = parse_field(&v, "memberIds")?;
            serde_json::to_value(splitwise::compute(&entries, &members)).map_err(|e| e.to_string())
        }
        "splitwise_equal_split" => {
            let members: Vec<String> = parse_field(&v, "memberIds")?;
            serde_json::to_value(splitwise::equal_split(req_i64(&v, "totalPaise")?, &members))
                .map_err(|e| e.to_string())
        }
        "splitwise_percentage_split" => {
            let pcts: BTreeMap<String, f64> = parse_field(&v, "percentages")?;
            serde_json::to_value(splitwise::percentage_split(
                req_i64(&v, "totalPaise")?,
                &pcts,
            ))
            .map_err(|e| e.to_string())
        }
        "splitwise_simplify" => {
            let net: BTreeMap<String, i64> = parse_field(&v, "netByMember")?;
            serde_json::to_value(splitwise::simplify_debts(&net)).map_err(|e| e.to_string())
        }

        // --- privacy ---
        "privacy_project" => {
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let entry_meta: HashMap<String, privacy::PrivacyMeta> = v
                .get("entryMeta")
                .cloned()
                .and_then(|x| serde_json::from_value(x).ok())
                .unwrap_or_default();
            let account_meta: HashMap<String, privacy::PrivacyMeta> = v
                .get("accountMeta")
                .cloned()
                .and_then(|x| serde_json::from_value(x).ok())
                .unwrap_or_default();
            let res = privacy::project_entries(
                req_str(&v, "viewerMemberId")?,
                &entries,
                &entry_meta,
                &account_meta,
                req_bool(&v, "isPersonalWorkspace"),
            );
            serde_json::to_value(res).map_err(|e| e.to_string())
        }
        "privacy_summarize" => {
            let accounts: Vec<ledger::LedgerAccount> = parse_field(&v, "accounts")?;
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let entry_meta: HashMap<String, privacy::PrivacyMeta> = v
                .get("entryMeta")
                .cloned()
                .and_then(|x| serde_json::from_value(x).ok())
                .unwrap_or_default();
            let account_meta: HashMap<String, privacy::PrivacyMeta> = v
                .get("accountMeta")
                .cloned()
                .and_then(|x| serde_json::from_value(x).ok())
                .unwrap_or_default();
            let res = privacy::summarize_authorized(
                req_str(&v, "viewerMemberId")?,
                &accounts,
                &entries,
                &entry_meta,
                &account_meta,
                req_bool(&v, "isPersonalWorkspace"),
                req_i64(&v, "periodStartMillis")?,
                req_i64(&v, "periodEndMillis")?,
            )?;
            serde_json::to_value(res).map_err(|e| e.to_string())
        }
        "privacy_split_totals" => {
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let entry_meta: HashMap<String, privacy::PrivacyMeta> = v
                .get("entryMeta")
                .cloned()
                .and_then(|x| serde_json::from_value(x).ok())
                .unwrap_or_default();
            let res = privacy::split_personal_vs_shared(
                &entries,
                &entry_meta,
                req_i64(&v, "periodStartMillis")?,
                req_i64(&v, "periodEndMillis")?,
            );
            serde_json::to_value(res).map_err(|e| e.to_string())
        }

        // --- parser (CSV / PDF / XLSX / OCR / Dedup / NL) ---
        "parse_csv" => {
            let learned = opt_map_ss(&v, "learnedMappings");
            let src = v.get("source").and_then(Value::as_str).unwrap_or("CSV");
            serde_json::to_value(parser::parse_csv_statement(
                req_str(&v, "csv")?,
                src,
                &learned,
            ))
            .map_err(|e| e.to_string())
        }
        "parse_pdf_base64" => {
            let bytes = B64
                .decode(req_str(&v, "pdfBase64")?)
                .map_err(|e| format!("Invalid PDF base64: {e}"))?;
            let learned = opt_map_ss(&v, "learnedMappings");
            serde_json::to_value(parser::parse_pdf_statement(&bytes, &learned))
                .map_err(|e| e.to_string())
        }
        "parse_xlsx_base64" => {
            let bytes = B64
                .decode(req_str(&v, "xlsxBase64")?)
                .map_err(|e| format!("Invalid XLSX base64: {e}"))?;
            let learned = opt_map_ss(&v, "learnedMappings");
            serde_json::to_value(parser::parse_xlsx_statement(&bytes, &learned)?)
                .map_err(|e| e.to_string())
        }
        "parse_ocr" => {
            let learned = opt_map_ss(&v, "learnedMappings");
            let res = parser::parse_upi_receipt_ocr(
                req_str(&v, "text")?,
                v.get("sourceHint").and_then(Value::as_str),
                &learned,
                v.get("fallbackDateIso")
                    .and_then(Value::as_str)
                    .unwrap_or("2026-04-01"),
            )?;
            serde_json::to_value(res).map_err(|e| e.to_string())
        }
        "reconcile_duplicates" => {
            let cands: Vec<parser::ParsedTransaction> = parse_field(&v, "candidates")?;
            let existing: Vec<ledger::JournalEntry> = parse_field(&v, "existingEntries")?;
            serde_json::to_value(parser::reconcile_against_ledger(cands, &existing))
                .map_err(|e| e.to_string())
        }
        "parse_nl_tx" => {
            let learned = opt_map_ss(&v, "learnedMappings");
            let draft = parser::parse_nl_transaction(
                req_str(&v, "query")?,
                v.get("referenceDateIso")
                    .and_then(Value::as_str)
                    .unwrap_or("2026-04-01"),
                &learned,
            );
            serde_json::to_value(draft).map_err(|e| e.to_string())
        }

        // --- ai ---
        "categorize" => {
            let learned = opt_map_ss(&v, "learnedMappings");
            let pred = ai::categorize(req_str(&v, "text")?, req_bool(&v, "isIncome"), &learned);
            serde_json::to_value(pred).map_err(|e| e.to_string())
        }
        "detect_kind" => Ok(Value::String(
            ai::detect_transaction_kind(req_str(&v, "text")?, req_bool(&v, "isCredit")).to_string(),
        )),
        "detect_anomalies" => {
            let expenses: Vec<ledger::JournalEntry> = parse_field(&v, "expenses")?;
            serde_json::to_value(ai::detect_anomalies(&expenses)).map_err(|e| e.to_string())
        }
        "detect_recurring" => {
            let expenses: Vec<ledger::JournalEntry> = parse_field(&v, "expenses")?;
            let ref_date = req_str(&v, "referenceDateIso")?;
            serde_json::to_value(ai::detect_recurring(&expenses, ref_date)?)
                .map_err(|e| e.to_string())
        }
        "analyze_spending" => {
            let accounts: Vec<ledger::LedgerAccount> = parse_field(&v, "accounts")?;
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let ref_date = req_str(&v, "referenceDateIso")?;
            serde_json::to_value(ai::analyze_spending(&accounts, &entries, ref_date)?)
                .map_err(|e| e.to_string())
        }
        "assistant_answer" => {
            let req: ai::AssistantRequest =
                serde_json::from_value(v).map_err(|e| format!("invalid assistant request: {e}"))?;
            serde_json::to_value(ai::assistant_answer(&req)?).map_err(|e| e.to_string())
        }

        // --- structured commands & LocalToolModel (Step 1) ---
        "validate_command" => {
            let raw = req_str(&v, "commandJson")?;
            serde_json::to_value(commands::validate_command_json(raw)?).map_err(|e| e.to_string())
        }
        "execute_command" => {
            let req: commands::CommandExecutionRequest =
                serde_json::from_value(v).map_err(|e| format!("invalid command request: {e}"))?;
            serde_json::to_value(commands::execute_command(&req)?).map_err(|e| e.to_string())
        }
        "list_command_schemas" => Ok(commands::list_command_schemas()),
        "local_tool_model_status" => {
            let model = commands::UnloadedToolModel;
            serde_json::to_value(commands::LocalToolModel::status(&model))
                .map_err(|e| e.to_string())
        }

        // --- export (CSV / PDF / real 6-sheet XLSX bytes) ---
        "export_csv" => {
            let entries: Vec<ledger::JournalEntry> = parse_field(&v, "entries")?;
            let members = opt_map_ss(&v, "memberNames");
            Ok(Value::String(export::export_csv(&entries, &members)))
        }
        "export_pdf_base64" => {
            let req: export::WorkbookRequest =
                serde_json::from_value(v).map_err(|e| format!("invalid export request: {e}"))?;
            Ok(Value::String(B64.encode(export::export_pdf_bytes(&req))))
        }
        "export_xlsx_base64" => {
            let req: export::WorkbookRequest =
                serde_json::from_value(v).map_err(|e| format!("invalid export request: {e}"))?;
            Ok(Value::String(B64.encode(export::export_xlsx_bytes(&req)?)))
        }

        _ => Err(format!("unknown operation: '{op}'")),
    }
}

pub fn call_json_envelope(op: &str, payload_json: &str) -> String {
    let result =
        std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| call_op(op, payload_json)));
    match result {
        Ok(Ok(val)) => json!({ "ok": val }).to_string(),
        Ok(Err(err)) => json!({ "error": err }).to_string(),
        Err(_) => json!({ "error": "internal Rust panic" }).to_string(),
    }
}
