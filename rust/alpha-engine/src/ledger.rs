//! Double-Entry Accounting Engine enforcing strict `sum(debits) == sum(credits)`
//! in exact integer paise, plus SHA-256 tamper-evident audit hash chain.

#![forbid(unsafe_code)]

use crate::common::{inspect_and_redact, sha256_hex};
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};
use std::collections::HashMap;

pub const GENESIS_HASH: &str = "0000000000000000000000000000000000000000000000000000000000000000";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AccountGroup {
    Asset,
    Liability,
    Income,
    Expense,
    Equity,
}

pub fn account_group(account_type: &str) -> AccountGroup {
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

pub fn kind_display_name(kind: &str) -> &'static str {
    match kind {
        "EXPENSE" => "Expense",
        "INCOME" => "Income",
        "TRANSFER" => "Internal Transfer",
        "CASH_WITHDRAWAL" => "ATM Withdrawal",
        "CASH_DEPOSIT" => "Cash Deposit",
        "CREDIT_CARD_PAYMENT" => "Card Bill Payment",
        "REFUND" => "Refund",
        "REVERSAL" => "Reversal",
        "OPENING_BALANCE" => "Opening Balance",
        "LOAN_GIVEN" => "Money Lent",
        "LOAN_RECEIVED" => "Loan Repaid",
        "BORROWED" => "Money Borrowed",
        "DEBT_REPAYMENT" => "Debt Repayment",
        "INVESTMENT_BUY" => "Investment Buy",
        "INVESTMENT_SELL" => "Investment Sell",
        _ => "Expense",
    }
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
pub struct LedgerAccount {
    pub id: String,
    pub workspace_id: String,
    pub name: String,
    #[serde(rename = "type")]
    pub account_type: String,
    #[serde(default)]
    pub institution: String,
    #[serde(default)]
    pub last_four_digits: String,
    #[serde(default)]
    pub credit_limit: i64,
    #[serde(default)]
    pub is_default_cash: bool,
    #[serde(default = "default_true")]
    pub is_active: bool,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct JournalLine {
    pub id: String,
    pub entry_id: String,
    pub account_id: String,
    #[serde(default)]
    pub debit: i64,
    #[serde(default)]
    pub credit: i64,
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub memo: String,
    #[serde(default)]
    pub member_id: Option<String>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct JournalEntry {
    pub id: String,
    pub workspace_id: String,
    pub timestamp_millis: i64,
    pub kind: String,
    pub title: String,
    #[serde(default)]
    pub merchant: String,
    #[serde(default = "default_upi")]
    pub payment_method: String,
    #[serde(default)]
    pub reference_id: String,
    #[serde(default)]
    pub notes: String,
    #[serde(default)]
    pub tags: Vec<String>,
    #[serde(default)]
    pub member_id: Option<String>,
    #[serde(default = "default_manual")]
    pub import_source: String,
    #[serde(default = "default_pending")]
    pub reconciliation_status: String,
    #[serde(default = "default_one_f32")]
    pub confidence_score: f32,
    #[serde(default)]
    pub linked_entry_id: Option<String>,
    #[serde(default)]
    pub receipt_path: Option<String>,
    #[serde(default)]
    pub is_recurring: bool,
    #[serde(default)]
    pub is_deleted: bool,
    pub lines: Vec<JournalLine>,
}

impl JournalEntry {
    pub fn amount_paise(&self) -> i64 {
        self.lines.iter().map(|l| l.debit).sum()
    }

    pub fn primary_category(&self) -> String {
        for l in &self.lines {
            if !l.category.trim().is_empty() {
                return l.category.clone();
            }
        }
        kind_display_name(&self.kind).to_string()
    }
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AuditRecord {
    pub id: String,
    pub entry_id: String,
    #[serde(default)]
    pub workspace_id: String,
    pub action: String,
    pub actor_member_id: String,
    pub summary: String,
    pub timestamp_millis: i64,
    pub previous_hash: String,
    pub record_hash: String,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AccountBalance {
    pub account: LedgerAccount,
    pub balance: i64,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SplitAllocation {
    pub expense_account_id: String,
    pub category: String,
    pub amount_paise: i64,
    #[serde(default)]
    pub memo: String,
    #[serde(default)]
    pub member_id: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerFinancialSummary {
    pub total_assets: i64,
    pub total_liabilities: i64,
    pub net_worth: i64,
    pub cash_in_hand: i64,
    pub bank_and_upi_balance: i64,
    pub credit_card_outstanding: i64,
    pub loans_outstanding: i64,
    pub investment_assets: i64,
    pub money_lent_receivable: i64,
    pub money_borrowed_payable: i64,
    pub period_income: i64,
    pub period_expense: i64,
    pub net_savings: i64,
    pub savings_rate_percent: f64,
    pub expense_by_category: Map<String, Value>,
    pub expense_by_member: Map<String, Value>,
    pub expense_by_merchant: Map<String, Value>,
    pub income_by_category: Map<String, Value>,
}

pub fn validate_line(line: &JournalLine) -> Result<(), String> {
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

pub fn validate_entry(entry: &JournalEntry) -> Result<(), String> {
    for l in &entry.lines {
        validate_line(l)?;
    }
    if entry.lines.len() < 2 {
        return Err(format!(
            "IllegalArgumentException: Journal entry '{}' must have at least 2 posting lines.",
            entry.title
        ));
    }
    let mut debits: i64 = 0;
    let mut credits: i64 = 0;
    for l in &entry.lines {
        debits = debits
            .checked_add(l.debit)
            .ok_or_else(|| "ArithmeticException: long overflow".to_string())?;
        credits = credits
            .checked_add(l.credit)
            .ok_or_else(|| "ArithmeticException: long overflow".to_string())?;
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

pub fn build_split_expense(
    entry_id: String,
    workspace_id: String,
    paid_from_account_id: String,
    splits: Vec<SplitAllocation>,
    title: String,
    merchant: String,
    payment_method: String,
    timestamp_millis: i64,
    notes: String,
    member_id: Option<String>,
) -> Result<JournalEntry, String> {
    if splits.is_empty() {
        return Err(
            "IllegalArgumentException: Split expense requires at least one allocation.".to_string(),
        );
    }
    let mut total: i64 = 0;
    let mut lines = Vec::with_capacity(splits.len() + 1);
    for (idx, s) in splits.into_iter().enumerate() {
        if s.amount_paise <= 0 {
            return Err(
                "IllegalArgumentException: All split amounts must be positive.".to_string(),
            );
        }
        total = total
            .checked_add(s.amount_paise)
            .ok_or_else(|| "ArithmeticException: long overflow".to_string())?;
        lines.push(JournalLine {
            id: format!("{entry_id}_dr_{idx}"),
            entry_id: entry_id.clone(),
            account_id: s.expense_account_id,
            debit: s.amount_paise,
            credit: 0,
            category: s.category,
            memo: if s.memo.trim().is_empty() {
                title.clone()
            } else {
                s.memo
            },
            member_id: s.member_id.or_else(|| member_id.clone()),
        });
    }
    let first_cat = lines[0].category.clone();
    lines.push(JournalLine {
        id: format!("{entry_id}_cr"),
        entry_id: entry_id.clone(),
        account_id: paid_from_account_id,
        debit: 0,
        credit: total,
        category: first_cat,
        memo: title.clone(),
        member_id: member_id.clone(),
    });
    let safe_notes = inspect_and_redact(&notes).redacted_text;
    let entry = JournalEntry {
        id: entry_id,
        workspace_id,
        timestamp_millis,
        kind: "EXPENSE".to_string(),
        title: title.trim().to_string(),
        merchant: merchant.trim().to_string(),
        payment_method,
        reference_id: String::new(),
        notes: safe_notes,
        tags: Vec::new(),
        member_id,
        import_source: "MANUAL".to_string(),
        reconciliation_status: "PENDING".to_string(),
        confidence_score: 1.0,
        linked_entry_id: None,
        receipt_path: None,
        is_recurring: false,
        is_deleted: false,
        lines,
    };
    validate_entry(&entry)?;
    Ok(entry)
}

pub fn create_reversal(
    original: &JournalEntry,
    reversal_id: String,
    reason: String,
    timestamp_millis: i64,
) -> Result<JournalEntry, String> {
    let reversed_lines: Vec<JournalLine> = original
        .lines
        .iter()
        .enumerate()
        .map(|(idx, l)| JournalLine {
            id: format!("{reversal_id}_rev_{idx}"),
            entry_id: reversal_id.clone(),
            account_id: l.account_id.clone(),
            debit: l.credit,
            credit: l.debit,
            category: l.category.clone(),
            memo: format!("Reversal: {}", l.memo),
            member_id: l.member_id.clone(),
        })
        .collect();
    let entry = JournalEntry {
        id: reversal_id,
        workspace_id: original.workspace_id.clone(),
        timestamp_millis,
        kind: "REVERSAL".to_string(),
        title: format!("Reversal: {}", original.title),
        merchant: original.merchant.clone(),
        payment_method: original.payment_method.clone(),
        reference_id: original.reference_id.clone(),
        notes: inspect_and_redact(&reason).redacted_text,
        tags: Vec::new(),
        member_id: original.member_id.clone(),
        import_source: original.import_source.clone(),
        reconciliation_status: "RECONCILED".to_string(),
        confidence_score: 1.0,
        linked_entry_id: Some(original.id.clone()),
        receipt_path: None,
        is_recurring: false,
        is_deleted: false,
        lines: reversed_lines,
    };
    validate_entry(&entry)?;
    Ok(entry)
}

fn checked_add_map(map: &mut HashMap<String, i64>, key: String, delta: i64) -> Result<(), String> {
    let next = map
        .get(&key)
        .copied()
        .unwrap_or(0)
        .checked_add(delta)
        .ok_or_else(|| "ArithmeticException: long overflow".to_string())?;
    map.insert(key, next);
    Ok(())
}

fn sorted_positive_json(map: HashMap<String, i64>) -> Map<String, Value> {
    let mut items: Vec<(String, i64)> = map.into_iter().filter(|(_, v)| *v > 0).collect();
    items.sort_by_key(|a| std::cmp::Reverse(a.1));
    let mut obj = Map::new();
    for (k, v) in items {
        obj.insert(k, Value::from(v));
    }
    obj
}

pub fn compute_account_balances(
    accounts: &[LedgerAccount],
    entries: &[JournalEntry],
) -> Result<Map<String, Value>, String> {
    let account_map: HashMap<&str, &LedgerAccount> =
        accounts.iter().map(|a| (a.id.as_str(), a)).collect();
    let mut raw: HashMap<String, i64> = HashMap::new();
    for entry in entries {
        if entry.is_deleted {
            continue;
        }
        for line in &entry.lines {
            validate_line(line)?;
            let Some(acc) = account_map.get(line.account_id.as_str()) else {
                continue;
            };
            let delta = match account_group(&acc.account_type) {
                AccountGroup::Asset | AccountGroup::Expense => line.debit.wrapping_sub(line.credit),
                AccountGroup::Liability | AccountGroup::Income | AccountGroup::Equity => {
                    line.credit.wrapping_sub(line.debit)
                }
            };
            checked_add_map(&mut raw, acc.id.clone(), delta)?;
        }
    }
    let mut out = Map::new();
    for acc in accounts {
        out.insert(acc.id.clone(), Value::from(*raw.get(&acc.id).unwrap_or(&0)));
    }
    Ok(out)
}

pub fn summarize(
    accounts: &[LedgerAccount],
    entries: &[JournalEntry],
    period_start_millis: i64,
    period_end_millis: i64,
) -> Result<LedgerFinancialSummary, String> {
    let account_map: HashMap<&str, &LedgerAccount> =
        accounts.iter().map(|a| (a.id.as_str(), a)).collect();
    let bals = compute_account_balances(accounts, entries)?;

    let mut total_assets = 0i64;
    let mut total_liabilities = 0i64;
    let mut cash_in_hand = 0i64;
    let mut bank_and_upi = 0i64;
    let mut credit_card = 0i64;
    let mut loans = 0i64;
    let mut investments = 0i64;
    let mut receivable = 0i64;
    let mut payable = 0i64;

    for acc in accounts {
        let bal = bals.get(&acc.id).and_then(Value::as_i64).unwrap_or(0);
        match account_group(&acc.account_type) {
            AccountGroup::Asset => {
                total_assets = total_assets.saturating_add(bal);
                match acc.account_type.as_str() {
                    "CASH_IN_HAND" => cash_in_hand = cash_in_hand.saturating_add(bal),
                    "BANK_SAVINGS" | "BANK_CURRENT" | "UPI_WALLET" => {
                        bank_and_upi = bank_and_upi.saturating_add(bal)
                    }
                    "INVESTMENT" | "FIXED_DEPOSIT" | "EPF_PPF" | "GOLD_SILVER" | "OTHER_ASSET" => {
                        investments = investments.saturating_add(bal)
                    }
                    "RECEIVABLE" => receivable = receivable.saturating_add(bal),
                    _ => {}
                }
            }
            AccountGroup::Liability => {
                total_liabilities = total_liabilities.saturating_add(bal);
                match acc.account_type.as_str() {
                    "CREDIT_CARD" => credit_card = credit_card.saturating_add(bal),
                    "LOAN" => loans = loans.saturating_add(bal),
                    "PAYABLE" => payable = payable.saturating_add(bal),
                    _ => {}
                }
            }
            _ => {}
        }
    }

    let mut period_income = 0i64;
    let mut period_expense = 0i64;
    let mut exp_by_cat = HashMap::new();
    let mut exp_by_member = HashMap::new();
    let mut exp_by_merchant = HashMap::new();
    let mut inc_by_cat = HashMap::new();

    for entry in entries {
        if entry.is_deleted
            || entry.timestamp_millis < period_start_millis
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
                    period_expense = period_expense.saturating_add(delta);
                    let cat = if line.category.trim().is_empty() {
                        acc.name.clone()
                    } else {
                        line.category.clone()
                    };
                    checked_add_map(&mut exp_by_cat, cat, delta)?;
                    let mem = line
                        .member_id
                        .clone()
                        .or_else(|| entry.member_id.clone())
                        .unwrap_or_else(|| "Self".to_string());
                    checked_add_map(&mut exp_by_member, mem, delta)?;
                    let merch = if entry.merchant.trim().is_empty() {
                        entry.title.clone()
                    } else {
                        entry.merchant.clone()
                    };
                    checked_add_map(&mut exp_by_merchant, merch, delta)?;
                }
                AccountGroup::Income => {
                    let delta = line.credit.wrapping_sub(line.debit);
                    period_income = period_income.saturating_add(delta);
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

    let net_savings = period_income.saturating_sub(period_expense);
    let savings_rate = if period_income > 0 {
        (net_savings as f64 / period_income as f64) * 100.0
    } else {
        0.0
    };

    Ok(LedgerFinancialSummary {
        total_assets,
        total_liabilities,
        net_worth: total_assets.saturating_sub(total_liabilities),
        cash_in_hand,
        bank_and_upi_balance: bank_and_upi,
        credit_card_outstanding: credit_card,
        loans_outstanding: loans,
        investment_assets: investments,
        money_lent_receivable: receivable,
        money_borrowed_payable: payable,
        period_income,
        period_expense,
        net_savings,
        savings_rate_percent: savings_rate,
        expense_by_category: sorted_positive_json(exp_by_cat),
        expense_by_member: sorted_positive_json(exp_by_member),
        expense_by_merchant: sorted_positive_json(exp_by_merchant),
        income_by_category: sorted_positive_json(inc_by_cat),
    })
}

pub fn compute_audit_hash(
    previous_hash: &str,
    entry_id: &str,
    action: &str,
    actor_member_id: &str,
    summary: &str,
    timestamp_millis: i64,
) -> String {
    let payload = format!(
        "{previous_hash}|{entry_id}|{action}|{actor_member_id}|{summary}|{timestamp_millis}"
    );
    sha256_hex(payload.as_bytes())
}

pub fn verify_audit_chain(records: &[AuditRecord]) -> bool {
    let mut sorted: Vec<&AuditRecord> = records.iter().collect();
    sorted.sort_by_key(|r| r.timestamp_millis);
    let mut expected_prev = GENESIS_HASH.to_string();
    for r in sorted {
        if r.previous_hash != expected_prev {
            return false;
        }
        let recomputed = compute_audit_hash(
            &r.previous_hash,
            &r.entry_id,
            &r.action,
            &r.actor_member_id,
            &r.summary,
            r.timestamp_millis,
        );
        if recomputed != r.record_hash {
            return false;
        }
        expected_prev = r.record_hash.clone();
    }
    true
}

pub fn compute_entry_fingerprint(
    timestamp_millis: i64,
    amount_paise: i64,
    merchant: &str,
    reference_id: &str,
) -> String {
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
    sha256_hex(raw.as_bytes())[..24].to_string()
}
