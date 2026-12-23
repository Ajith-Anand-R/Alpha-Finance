//! Pure-Rust port of Alpha Finance `core/ledger` (`DoubleEntryEngine`).

#![forbid(unsafe_code)]

use serde::{Deserialize, Serialize};
use serde_json::Map;
use sha2::{Digest, Sha256};
use std::collections::HashMap;

const GENESIS_HASH: &str = "0000000000000000000000000000000000000000000000000000000000000000";

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
struct LedgerAccount {
    id: String,
    workspace_id: String,
    name: String,
    #[serde(rename = "type")]
    account_type: String,
    #[serde(default)]
    institution: String,
    #[serde(default)]
    last_four_digits: String,
    #[serde(default)]
    credit_limit: i64,
    #[serde(default)]
    is_default_cash: bool,
    #[serde(default = "default_true")]
    is_active: bool,
}

fn default_true() -> bool {
    true
}

fn default_one_f32() -> f32 {
    1.0
}

fn default_upi() -> String {
    "UPI".to_string()
}

fn default_manual() -> String {
    "MANUAL".to_string()
}

fn default_pending() -> String {
    "PENDING".to_string()
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
struct JournalLine {
    id: String,
    entry_id: String,
    account_id: String,
    #[serde(default)]
    debit: i64,
    #[serde(default)]
    credit: i64,
    #[serde(default)]
    category: String,
    #[serde(default)]
    memo: String,
    #[serde(default)]
    member_id: Option<String>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
struct JournalEntry {
    id: String,
    workspace_id: String,
    timestamp_millis: i64,
    kind: String,
    title: String,
    #[serde(default)]
    merchant: String,
    #[serde(default = "default_upi")]
    payment_method: String,
    #[serde(default)]
    reference_id: String,
    #[serde(default)]
    notes: String,
    #[serde(default)]
    tags: Vec<String>,
    #[serde(default)]
    member_id: Option<String>,
    #[serde(default = "default_manual")]
    import_source: String,
    #[serde(default = "default_pending")]
    reconciliation_status: String,
    #[serde(default = "default_one_f32")]
    confidence_score: f32,
    #[serde(default)]
    linked_entry_id: Option<String>,
    #[serde(default)]
    receipt_path: Option<String>,
    #[serde(default)]
    is_recurring: bool,
    #[serde(default)]
    is_deleted: bool,
    lines: Vec<JournalLine>,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct AuditRecord {
    #[allow(dead_code)]
    id: String,
    entry_id: String,
    #[allow(dead_code)]
    workspace_id: String,
    action: String,
    actor_member_id: String,
    summary: String,
    timestamp_millis: i64,
    previous_hash: String,
    record_hash: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum AccountGroup {
    Asset,
    Liability,
    Income,
    Expense,
    Equity,
}

fn account_group(account_type: &str) -> AccountGroup {
    match account_type {
        "BANK_SAVINGS" | "BANK_CURRENT" | "CASH_IN_HAND" | "UPI_WALLET" | "INVESTMENT"
        | "FIXED_DEPOSIT" | "EPF_PPF" | "GOLD_SILVER" | "RECEIVABLE" | "OTHER_ASSET" => {
            AccountGroup::Asset
        }
        "CREDIT_CARD" | "LOAN" | "PAYABLE" => AccountGroup::Liability,
        "INCOME_CATEGORY" => AccountGroup::Income,
        "EXPENSE_CATEGORY" => AccountGroup::Expense,
        _ => AccountGroup::Equity,
    }
}

fn sha256_hex(payload: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(payload.as_bytes());
    let digest = hasher.finalize();
    let mut out = String::with_capacity(digest.len() * 2);
    for b in digest {
        out.push_str(&format!("{b:02x}"));
    }
    out
}

fn json_err(e: impl std::fmt::Display) -> String {
    format!("kotlinx.serialization.json.internal.JsonDecodingException: {e}")
}

fn validate_line(line: &JournalLine) -> Result<(), String> {
    if line.debit < 0 || line.credit < 0 {
        return Err("IllegalArgumentException: Debit/credit must be non-negative".to_string());
    }
    if line.debit > 0 && line.credit > 0 {
        return Err(
            "IllegalArgumentException: Line cannot carry both debit and credit".to_string(),
        );
    }
    if line.debit <= 0 && line.credit <= 0 {
        return Err(
            "IllegalArgumentException: Line must carry a positive debit or credit".to_string(),
        );
    }
    Ok(())
}

fn validate_account_type(s: &str) -> Result<(), String> {
    match s {
        "BANK_SAVINGS" | "BANK_CURRENT" | "CASH_IN_HAND" | "UPI_WALLET" | "INVESTMENT"
        | "FIXED_DEPOSIT" | "EPF_PPF" | "GOLD_SILVER" | "RECEIVABLE" | "OTHER_ASSET"
        | "CREDIT_CARD" | "LOAN" | "PAYABLE" | "INCOME_CATEGORY" | "EXPENSE_CATEGORY"
        | "OPENING_EQUITY" => Ok(()),
        _ => Err(format!(
            "kotlinx.serialization.SerializationException: AccountType does not contain element '{s}'"
        )),
    }
}

fn validate_kind(s: &str) -> Result<(), String> {
    match s {
        "EXPENSE"
        | "INCOME"
        | "TRANSFER"
        | "CASH_WITHDRAWAL"
        | "CASH_DEPOSIT"
        | "CREDIT_CARD_PAYMENT"
        | "REFUND"
        | "REVERSAL"
        | "OPENING_BALANCE"
        | "LOAN_GIVEN"
        | "LOAN_RECEIVED"
        | "BORROWED"
        | "DEBT_REPAYMENT"
        | "INVESTMENT_BUY"
        | "INVESTMENT_SELL" => Ok(()),
        _ => Err(format!(
            "kotlinx.serialization.SerializationException: TransactionKind does not contain element '{s}'"
        )),
    }
}

fn validate_payment_method(s: &str) -> Result<(), String> {
    match s {
        "UPI" | "CASH" | "CARD_CREDIT" | "CARD_DEBIT" | "NET_BANKING" | "NEFT" | "IMPS"
        | "RTGS" | "AUTO_DEBIT" | "CHEQUE" | "WALLET" | "OTHER" => Ok(()),
        _ => Err(format!(
            "kotlinx.serialization.SerializationException: PaymentMethod does not contain element '{s}'"
        )),
    }
}

fn validate_import_source(s: &str) -> Result<(), String> {
    match s {
        "MANUAL" | "CSV" | "EXCEL_XLSX" | "PDF" | "GPAY_SCREENSHOT" | "PHONEPE_SCREENSHOT"
        | "PAYTM_SCREENSHOT" | "BILL_PHOTO" | "SMS_TEXT" => Ok(()),
        _ => Err(format!(
            "kotlinx.serialization.SerializationException: ImportSource does not contain element '{s}'"
        )),
    }
}

fn validate_recon_status(s: &str) -> Result<(), String> {
    match s {
        "PENDING" | "RECONCILED" | "UNCERTAIN" | "DUPLICATE_FLAGGED" => Ok(()),
        _ => Err(format!(
            "kotlinx.serialization.SerializationException: ReconciliationStatus does not contain element '{s}'"
        )),
    }
}

fn validate_entry_enums(entry: &JournalEntry) -> Result<(), String> {
    validate_kind(&entry.kind)?;
    validate_payment_method(&entry.payment_method)?;
    validate_import_source(&entry.import_source)?;
    validate_recon_status(&entry.reconciliation_status)?;
    Ok(())
}

fn validate_entry_inner(entry: &JournalEntry) -> Result<(), String> {
    validate_entry_enums(entry)?;
    for line in &entry.lines {
        validate_line(line)?;
    }
    if entry.lines.len() < 2 {
        return Err(format!(
            "IllegalArgumentException: Journal entry '{}' must have at least 2 posting lines.",
            entry.title
        ));
    }
    let mut debits: i64 = 0;
    let mut credits: i64 = 0;
    for line in &entry.lines {
        debits = debits
            .checked_add(line.debit)
            .ok_or_else(|| "long overflow".to_string())?;
        credits = credits
            .checked_add(line.credit)
            .ok_or_else(|| "long overflow".to_string())?;
    }
    if debits <= 0 {
        return Err(
            "IllegalArgumentException: Journal entry amount must be strictly positive.".to_string(),
        );
    }
    if debits != credits {
        return Err(format!(
            "IllegalArgumentException: Unbalanced journal entry '{}': debits={debits} paise != credits={credits} paise.",
            entry.title
        ));
    }
    Ok(())
}

fn checked_add_map(map: &mut HashMap<String, i64>, key: String, delta: i64) -> Result<(), String> {
    let cur = *map.get(&key).unwrap_or(&0);
    let next = cur
        .checked_add(delta)
        .ok_or_else(|| "long overflow".to_string())?;
    map.insert(key, next);
    Ok(())
}

fn sorted_positive_json(map: HashMap<String, i64>) -> serde_json::Value {
    let mut items: Vec<(String, i64)> = map.into_iter().filter(|(_, v)| *v > 0).collect();
    items.sort_by_key(|a| std::cmp::Reverse(a.1));
    let mut obj = Map::new();
    for (k, v) in items {
        obj.insert(k, serde_json::Value::from(v));
    }
    serde_json::Value::Object(obj)
}

/// Port of `computeAuditHash` (`AlphaLedgerFacade.java:8`).
pub fn compute_audit_hash(
    previous_hash: String,
    entry_id: String,
    action: String,
    actor_member_id: String,
    summary: String,
    timestamp_millis: i64,
) -> Result<String, String> {
    let payload = format!(
        "{previous_hash}|{entry_id}|{action}|{actor_member_id}|{summary}|{timestamp_millis}"
    );
    Ok(sha256_hex(&payload))
}

/// Port of `computeEntryFingerprint` (`AlphaLedgerFacade.java:19`).
pub fn compute_entry_fingerprint(
    timestamp_millis: i64,
    amount_paise: i64,
    merchant: String,
    reference_id: String,
) -> Result<String, String> {
    let day_bucket = timestamp_millis.wrapping_div(86_400_000);
    let norm_merch: String = merchant
        .to_lowercase()
        .chars()
        .filter(|c| c.is_ascii_lowercase() || c.is_ascii_digit())
        .collect();
    let norm_ref: String = reference_id
        .to_lowercase()
        .chars()
        .filter(|c| c.is_ascii_lowercase() || c.is_ascii_digit())
        .collect();
    let raw = if !norm_ref.trim().is_empty() {
        format!("ref:{norm_ref}:{amount_paise}")
    } else {
        format!("fp:{day_bucket}:{amount_paise}:{norm_merch}")
    };
    Ok(sha256_hex(&raw)[..24].to_string())
}

/// Port of `verifyAuditChainJson` (`AlphaLedgerFacade.java:28`).
pub fn verify_audit_chain_json(records_json: String) -> Result<bool, String> {
    let mut records: Vec<AuditRecord> = serde_json::from_str(&records_json).map_err(json_err)?;
    records.sort_by_key(|r| r.timestamp_millis);
    let mut expected_prev = GENESIS_HASH.to_string();
    for r in records {
        if r.previous_hash != expected_prev {
            return Ok(false);
        }
        let recomputed = compute_audit_hash(
            r.previous_hash,
            r.entry_id,
            r.action,
            r.actor_member_id,
            r.summary,
            r.timestamp_millis,
        )?;
        if recomputed != r.record_hash {
            return Ok(false);
        }
        expected_prev = r.record_hash;
    }
    Ok(true)
}

/// Port of `validateEntryJson` (`AlphaLedgerFacade.java:32`).
pub fn validate_entry_json(entry_json: String) -> Result<bool, String> {
    let entry: JournalEntry = serde_json::from_str(&entry_json).map_err(json_err)?;
    validate_entry_inner(&entry)?;
    Ok(true)
}

fn compute_balances_map(
    accounts: &[LedgerAccount],
    entries: &[JournalEntry],
) -> Result<HashMap<String, i64>, String> {
    let account_map: HashMap<&str, &LedgerAccount> =
        accounts.iter().map(|a| (a.id.as_str(), a)).collect();
    let mut raw_net: HashMap<String, i64> = HashMap::new();
    for entry in entries {
        if entry.is_deleted {
            continue;
        }
        for line in &entry.lines {
            let Some(acc) = account_map.get(line.account_id.as_str()) else {
                continue;
            };
            let delta = match account_group(&acc.account_type) {
                AccountGroup::Asset | AccountGroup::Expense => line.debit.wrapping_sub(line.credit),
                AccountGroup::Liability | AccountGroup::Income | AccountGroup::Equity => {
                    line.credit.wrapping_sub(line.debit)
                }
            };
            checked_add_map(&mut raw_net, acc.id.clone(), delta)?;
        }
    }
    Ok(raw_net)
}

/// Port of `computeAccountBalancesJson` (`AlphaLedgerFacade.java:36`).
pub fn compute_account_balances_json(
    accounts_json: String,
    entries_json: String,
) -> Result<String, String> {
    let accounts: Vec<LedgerAccount> = serde_json::from_str(&accounts_json).map_err(json_err)?;
    let entries: Vec<JournalEntry> = serde_json::from_str(&entries_json).map_err(json_err)?;
    for acc in &accounts {
        validate_account_type(&acc.account_type)?;
    }
    for entry in &entries {
        validate_entry_enums(entry)?;
        for line in &entry.lines {
            validate_line(line)?;
        }
    }
    let raw_net = compute_balances_map(&accounts, &entries)?;
    let mut obj = Map::new();
    for acc in &accounts {
        let bal = *raw_net.get(&acc.id).unwrap_or(&0);
        obj.insert(acc.id.clone(), serde_json::Value::from(bal));
    }
    serde_json::to_string(&serde_json::Value::Object(obj)).map_err(|e| e.to_string())
}

/// Port of `summarizeLedgerJson` (`AlphaLedgerFacade.java:40`).
pub fn summarize_ledger_json(
    accounts_json: String,
    entries_json: String,
    period_start_millis: i64,
    period_end_millis: i64,
) -> Result<String, String> {
    let accounts: Vec<LedgerAccount> = serde_json::from_str(&accounts_json).map_err(json_err)?;
    let entries: Vec<JournalEntry> = serde_json::from_str(&entries_json).map_err(json_err)?;
    for acc in &accounts {
        validate_account_type(&acc.account_type)?;
    }
    for entry in &entries {
        validate_entry_enums(entry)?;
        for line in &entry.lines {
            validate_line(line)?;
        }
    }
    let account_map: HashMap<&str, &LedgerAccount> =
        accounts.iter().map(|a| (a.id.as_str(), a)).collect();
    let balances = compute_balances_map(&accounts, &entries)?;

    let mut total_assets: i64 = 0;
    let mut total_liabilities: i64 = 0;
    let mut cash_in_hand: i64 = 0;
    let mut bank_and_upi: i64 = 0;
    let mut credit_card: i64 = 0;
    let mut loans: i64 = 0;
    let mut investments: i64 = 0;
    let mut receivable: i64 = 0;
    let mut payable: i64 = 0;

    for acc in &accounts {
        let bal = *balances.get(&acc.id).unwrap_or(&0);
        match account_group(&acc.account_type) {
            AccountGroup::Asset => {
                total_assets = total_assets
                    .checked_add(bal)
                    .ok_or_else(|| "long overflow".to_string())?;
                match acc.account_type.as_str() {
                    "CASH_IN_HAND" => {
                        cash_in_hand = cash_in_hand
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    "BANK_SAVINGS" | "BANK_CURRENT" | "UPI_WALLET" => {
                        bank_and_upi = bank_and_upi
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    "INVESTMENT" | "FIXED_DEPOSIT" | "EPF_PPF" | "GOLD_SILVER" | "OTHER_ASSET" => {
                        investments = investments
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    "RECEIVABLE" => {
                        receivable = receivable
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    _ => {}
                }
            }
            AccountGroup::Liability => {
                total_liabilities = total_liabilities
                    .checked_add(bal)
                    .ok_or_else(|| "long overflow".to_string())?;
                match acc.account_type.as_str() {
                    "CREDIT_CARD" => {
                        credit_card = credit_card
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    "LOAN" => {
                        loans = loans
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    "PAYABLE" => {
                        payable = payable
                            .checked_add(bal)
                            .ok_or_else(|| "long overflow".to_string())?;
                    }
                    _ => {}
                }
            }
            _ => {}
        }
    }

    let mut period_income: i64 = 0;
    let mut period_expense: i64 = 0;
    let mut exp_by_cat: HashMap<String, i64> = HashMap::new();
    let mut exp_by_member: HashMap<String, i64> = HashMap::new();
    let mut exp_by_merchant: HashMap<String, i64> = HashMap::new();
    let mut inc_by_cat: HashMap<String, i64> = HashMap::new();

    for entry in &entries {
        if entry.is_deleted {
            continue;
        }
        if entry.timestamp_millis < period_start_millis
            || entry.timestamp_millis > period_end_millis
        {
            continue;
        }
        for line in &entry.lines {
            let Some(acc) = account_map.get(line.account_id.as_str()) else {
                continue;
            };
            match account_group(&acc.account_type) {
                AccountGroup::Expense => {
                    let delta = line.debit.wrapping_sub(line.credit);
                    period_expense = period_expense
                        .checked_add(delta)
                        .ok_or_else(|| "long overflow".to_string())?;
                    let cat = if line.category.trim().is_empty() {
                        acc.name.clone()
                    } else {
                        line.category.clone()
                    };
                    checked_add_map(&mut exp_by_cat, cat, delta)?;
                    let mem_key = line
                        .member_id
                        .clone()
                        .or_else(|| entry.member_id.clone())
                        .unwrap_or_else(|| "Self".to_string());
                    checked_add_map(&mut exp_by_member, mem_key, delta)?;
                    let merch_key = if entry.merchant.trim().is_empty() {
                        entry.title.clone()
                    } else {
                        entry.merchant.clone()
                    };
                    checked_add_map(&mut exp_by_merchant, merch_key, delta)?;
                }
                AccountGroup::Income => {
                    let delta = line.credit.wrapping_sub(line.debit);
                    period_income = period_income
                        .checked_add(delta)
                        .ok_or_else(|| "long overflow".to_string())?;
                    let cat = if line.category.trim().is_empty() {
                        acc.name.clone()
                    } else {
                        line.category.clone()
                    };
                    checked_add_map(&mut inc_by_cat, cat, delta)?;
                }
                _ => {}
            }
        }
    }

    let net_savings = period_income.wrapping_sub(period_expense);
    let savings_rate = if period_income > 0 {
        (net_savings as f64 / period_income as f64) * 100.0
    } else {
        0.0
    };

    let summary = serde_json::json!({
        "totalAssets": total_assets,
        "totalLiabilities": total_liabilities,
        "netWorth": total_assets.wrapping_sub(total_liabilities),
        "cashInHand": cash_in_hand,
        "bankAndUpiBalance": bank_and_upi,
        "creditCardOutstanding": credit_card,
        "loansOutstanding": loans,
        "investmentAssets": investments,
        "moneyLentReceivable": receivable,
        "moneyBorrowedPayable": payable,
        "periodIncome": period_income,
        "periodExpense": period_expense,
        "netSavings": net_savings,
        "savingsRatePercent": savings_rate,
        "expenseByCategory": sorted_positive_json(exp_by_cat),
        "expenseByMember": sorted_positive_json(exp_by_member),
        "expenseByMerchant": sorted_positive_json(exp_by_merchant),
        "incomeByCategory": sorted_positive_json(inc_by_cat),
    });
    serde_json::to_string(&summary).map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn audit_hash_and_fingerprint() {
        let h = compute_audit_hash(
            GENESIS_HASH.into(),
            "e1".into(),
            "CREATE".into(),
            "m1".into(),
            "Tea".into(),
            1700000000000,
        )
        .unwrap();
        assert_eq!(h.len(), 64);
        let fp =
            compute_entry_fingerprint(1700000000000, 15000, "Swiggy".into(), "UTR123456".into())
                .unwrap();
        assert_eq!(fp.len(), 24);
    }
}
