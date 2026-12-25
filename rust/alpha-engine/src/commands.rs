//! Typed Finance Command Schema, Strict JSON Validator, Rust Executor,
//! and pluggable `LocalToolModel` trait (ready for `llama.cpp` GGUF in Step 2,
//! or `candle` / `mistral.rs` later — without changing Flutter or the schema).
//!
//! Security invariant: an AI model NEVER calculates money directly and NEVER
//! mutates SQLite silently. Read commands run exact integer-paise Rust math
//! against the caller's authorized snapshot. Write commands ALWAYS return
//! `status = "needs_confirmation"` for explicit user approval in Flutter.

#![forbid(unsafe_code)]

use crate::common::{
    civil_from_days, days_from_civil, days_in_month, format_inr, local_date_start_millis_ist,
    parse_iso_date, sanitize_untrusted_document,
};
use crate::ledger::{self, JournalEntry, LedgerAccount};
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

pub const MAX_COMMAND_JSON_BYTES: usize = 16 * 1024;
pub const MAX_AMOUNT_PAISE: i64 = 1_000_000_000_000; // ₹1,000 crore sanity ceiling
pub const MAX_LIST_LIMIT: u32 = 50;
const MS_PER_DAY: i64 = 86_400_000;

pub const EXPENSE_CATEGORIES: &[&str] = &[
    "Groceries",
    "Food & Dining",
    "Fuel & Transport",
    "Rent & Housing",
    "Utilities & Bills",
    "Healthcare",
    "Shopping",
    "Entertainment",
    "Education",
    "Travel",
    "Insurance",
    "Subscriptions",
    "Personal Care",
    "Family & Kids",
    "EMI & Interest",
    "Taxes & Fees",
    "Gifts & Charity",
    "Miscellaneous",
];

pub const INCOME_CATEGORIES: &[&str] = &[
    "Salary",
    "Business Income",
    "Freelance",
    "Interest",
    "Dividends",
    "Rental Income",
    "Cashback & Rewards",
    "Refund",
    "Gift Received",
    "Other Income",
];

// ============================================================================
// 1. TYPED RUST COMMAND SCHEMA
// ============================================================================

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandPeriod {
    Today,
    Yesterday,
    Last7Days,
    CurrentWeek,
    LastWeek,
    CurrentMonth,
    LastMonth,
    Last6Months,
    FinancialYear,
    LastFinancialYear,
    AllTime,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CompareMetric {
    Expense,
    Income,
    Savings,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandPaymentMethod {
    Upi,
    Cash,
    CreditCard,
    DebitCard,
    NetBanking,
    Neft,
    Imps,
    AutoDebit,
    Wallet,
    Other,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandTransferKind {
    CashWithdrawal,
    CashDeposit,
    CreditCardPayment,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandBudgetPeriod {
    Daily,
    Weekly,
    Monthly,
    Annual,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CommandBillFrequency {
    OneTime,
    Monthly,
    Quarterly,
    Yearly,
}

/// Strictly typed command emitted by either a future local GGUF model
/// (FunctionGemma 270M / Qwen) or the deterministic parser fallback.
#[derive(Debug, Clone, PartialEq, Eq, Deserialize, Serialize)]
#[serde(tag = "action", rename_all = "snake_case", deny_unknown_fields)]
pub enum FinanceCommand {
    // --- Read commands (executed immediately, zero mutation) ---
    CalculateSpending {
        #[serde(default)]
        category: Option<String>,
        #[serde(default = "default_current_month")]
        period: CommandPeriod,
    },
    ComparePeriods {
        #[serde(default = "default_expense_metric")]
        metric: CompareMetric,
        #[serde(default)]
        category: Option<String>,
        #[serde(default = "default_current_month")]
        current_period: CommandPeriod,
        #[serde(default = "default_last_month")]
        previous_period: CommandPeriod,
    },
    LookupReceiptItem {
        query: String,
        #[serde(default)]
        limit: Option<u32>,
    },
    ListBudgets,
    ListGoals,
    ListUnpaidBills,
    RecentTransactions {
        #[serde(default)]
        limit: Option<u32>,
        #[serde(default)]
        category: Option<String>,
        #[serde(default)]
        merchant: Option<String>,
    },

    // --- Write commands (ALWAYS require explicit user confirmation) ---
    RecordExpense {
        amount_paise: i64,
        merchant: String,
        category: String,
        #[serde(default = "default_upi_method")]
        payment_method: CommandPaymentMethod,
        #[serde(default)]
        date_iso: Option<String>,
        #[serde(default)]
        account_hint: Option<String>,
        #[serde(default)]
        notes: Option<String>,
    },
    RecordIncome {
        amount_paise: i64,
        source: String,
        category: String,
        #[serde(default = "default_upi_method")]
        payment_method: CommandPaymentMethod,
        #[serde(default)]
        date_iso: Option<String>,
        #[serde(default)]
        account_hint: Option<String>,
        #[serde(default)]
        notes: Option<String>,
    },
    RecordTransfer {
        amount_paise: i64,
        kind: CommandTransferKind,
        title: String,
        #[serde(default = "default_cash_method")]
        payment_method: CommandPaymentMethod,
        #[serde(default)]
        date_iso: Option<String>,
    },
    SetBudget {
        category: String,
        amount_paise: i64,
        #[serde(default = "default_monthly_budget")]
        period: CommandBudgetPeriod,
    },
    AddGoal {
        name: String,
        target_paise: i64,
    },
    AddBill {
        name: String,
        amount_paise: i64,
        #[serde(default = "default_monthly_bill")]
        frequency: CommandBillFrequency,
    },
}

fn default_current_month() -> CommandPeriod {
    CommandPeriod::CurrentMonth
}
fn default_last_month() -> CommandPeriod {
    CommandPeriod::LastMonth
}
fn default_expense_metric() -> CompareMetric {
    CompareMetric::Expense
}
fn default_upi_method() -> CommandPaymentMethod {
    CommandPaymentMethod::Upi
}
fn default_cash_method() -> CommandPaymentMethod {
    CommandPaymentMethod::Cash
}
fn default_monthly_budget() -> CommandBudgetPeriod {
    CommandBudgetPeriod::Monthly
}
fn default_monthly_bill() -> CommandBillFrequency {
    CommandBillFrequency::Monthly
}

impl FinanceCommand {
    pub fn action_name(&self) -> &'static str {
        match self {
            Self::CalculateSpending { .. } => "calculate_spending",
            Self::ComparePeriods { .. } => "compare_periods",
            Self::LookupReceiptItem { .. } => "lookup_receipt_item",
            Self::ListBudgets => "list_budgets",
            Self::ListGoals => "list_goals",
            Self::ListUnpaidBills => "list_unpaid_bills",
            Self::RecentTransactions { .. } => "recent_transactions",
            Self::RecordExpense { .. } => "record_expense",
            Self::RecordIncome { .. } => "record_income",
            Self::RecordTransfer { .. } => "record_transfer",
            Self::SetBudget { .. } => "set_budget",
            Self::AddGoal { .. } => "add_goal",
            Self::AddBill { .. } => "add_bill",
        }
    }

    pub fn is_write_action(&self) -> bool {
        matches!(
            self,
            Self::RecordExpense { .. }
                | Self::RecordIncome { .. }
                | Self::RecordTransfer { .. }
                | Self::SetBudget { .. }
                | Self::AddGoal { .. }
                | Self::AddBill { .. }
        )
    }
}

// ============================================================================
// 2. STRICT JSON VALIDATOR
// ============================================================================

fn validate_amount(paise: i64, field: &str) -> Result<i64, String> {
    if paise <= 0 || paise > MAX_AMOUNT_PAISE {
        return Err(format!(
            "'{field}' must be between 1 and {MAX_AMOUNT_PAISE} paise"
        ));
    }
    Ok(paise)
}

fn validate_text(raw: &str, field: &str, max_len: usize) -> Result<String, String> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(format!("'{field}' cannot be empty"));
    }
    if trimmed.chars().count() > max_len {
        return Err(format!("'{field}' exceeds max length of {max_len}"));
    }
    if trimmed
        .chars()
        .any(|c| c.is_control() && c != ' ' && c != '\t')
    {
        return Err(format!("'{field}' contains disallowed control characters"));
    }
    let san = sanitize_untrusted_document(trimmed, max_len);
    if san.had_injection_marker {
        return Err(format!("'{field}' rejected due to prompt-injection marker"));
    }
    Ok(san.sanitized_text)
}

fn validate_opt_text(
    raw: Option<String>,
    field: &str,
    max_len: usize,
) -> Result<Option<String>, String> {
    match raw {
        None => Ok(None),
        Some(s) if s.trim().is_empty() => Ok(None),
        Some(s) => Ok(Some(validate_text(&s, field, max_len)?)),
    }
}

fn validate_date_iso(raw: Option<String>) -> Result<Option<String>, String> {
    let Some(s) = raw else {
        return Ok(None);
    };
    let trimmed = s.trim();
    if trimmed.is_empty() {
        return Ok(None);
    }
    let (y, m, d) = parse_iso_date(trimmed)?;
    if !(1995..=2040).contains(&y) || !(1..=12).contains(&m) || d == 0 || d > days_in_month(y, m) {
        return Err(format!("invalid calendar date_iso: '{trimmed}'"));
    }
    Ok(Some(format!("{y:04}-{m:02}-{d:02}")))
}

fn validate_limit(limit: Option<u32>, default_val: u32) -> Result<u32, String> {
    let v = limit.unwrap_or(default_val);
    if v == 0 || v > MAX_LIST_LIMIT {
        return Err(format!("'limit' must be between 1 and {MAX_LIST_LIMIT}"));
    }
    Ok(v)
}

pub fn canonicalize_category(raw: &str, income: bool) -> Result<String, String> {
    let lower = raw.trim().to_lowercase();
    let list = if income {
        INCOME_CATEGORIES
    } else {
        EXPENSE_CATEGORIES
    };
    if let Some(exact) = list.iter().find(|c| c.to_lowercase() == lower) {
        return Ok((*exact).to_string());
    }
    let alias = if income {
        match lower.as_str() {
            "sal" | "pay" | "paycheck" | "stipend" => Some("Salary"),
            "biz" | "business" => Some("Business Income"),
            "rent" => Some("Rental Income"),
            "cashback" | "reward" | "rewards" => Some("Cashback & Rewards"),
            "gift" => Some("Gift Received"),
            "other" => Some("Other Income"),
            _ => None,
        }
    } else {
        match lower.as_str() {
            "food" | "dining" | "snacks" | "snack" | "restaurant" | "eating out" => {
                Some("Food & Dining")
            }
            "grocery" | "vegetables" | "veggies" | "milk" | "supermarket" => Some("Groceries"),
            "fuel" | "transport" | "petrol" | "cab" | "uber" | "ola" | "auto" => {
                Some("Fuel & Transport")
            }
            "rent" | "housing" => Some("Rent & Housing"),
            "bill" | "bills" | "utilities" | "utility" | "electricity" | "power" | "wifi"
            | "internet" | "mobile" => Some("Utilities & Bills"),
            "health" | "medical" | "medicine" | "pharmacy" => Some("Healthcare"),
            "shop" | "clothes" => Some("Shopping"),
            "movie" | "movies" | "fun" => Some("Entertainment"),
            "sub" | "subs" | "streaming" => Some("Subscriptions"),
            "emi" | "loan" => Some("EMI & Interest"),
            "tax" | "taxes" | "fees" => Some("Taxes & Fees"),
            "gift" | "gifts" | "charity" => Some("Gifts & Charity"),
            "misc" | "other" => Some("Miscellaneous"),
            _ => None,
        }
    };
    alias
        .map(ToString::to_string)
        .ok_or_else(|| format!("unknown category: '{raw}'"))
}

/// Strictly parses, validates, and normalizes raw JSON into a `FinanceCommand`.
pub fn validate_command_json(raw_json: &str) -> Result<FinanceCommand, String> {
    if raw_json.len() > MAX_COMMAND_JSON_BYTES {
        return Err("command JSON exceeds 16 KB safety limit".into());
    }
    let trimmed = raw_json.trim();
    if trimmed.is_empty() {
        return Err("command JSON is empty".into());
    }
    // Reject non-object payloads early for crisp errors.
    let raw_val: Value =
        serde_json::from_str(trimmed).map_err(|e| format!("invalid command JSON: {e}"))?;
    if !raw_val.is_object() {
        return Err("command JSON must be an object".into());
    }
    // Enforce strict integer amounts (reject floats like 120.5 in *_paise fields).
    for key in ["amount_paise", "target_paise"] {
        if let Some(v) = raw_val.get(key)
            && v.as_i64().is_none()
        {
            return Err(format!("'{key}' must be an exact integer in paise"));
        }
    }
    // Enforce zero extra keys even on unit variants (serde skips deny_unknown_fields there).
    if let Some(obj) = raw_val.as_object() {
        let action = obj
            .get("action")
            .and_then(Value::as_str)
            .ok_or_else(|| "missing string field 'action'".to_string())?;
        let allowed: &[&str] = match action {
            "calculate_spending" => &["action", "category", "period"],
            "compare_periods" => &[
                "action",
                "metric",
                "category",
                "current_period",
                "previous_period",
            ],
            "lookup_receipt_item" => &["action", "query", "limit"],
            "list_budgets" | "list_goals" | "list_unpaid_bills" => &["action"],
            "recent_transactions" => &["action", "limit", "category", "merchant"],
            "record_expense" => &[
                "action",
                "amount_paise",
                "merchant",
                "category",
                "payment_method",
                "date_iso",
                "account_hint",
                "notes",
            ],
            "record_income" => &[
                "action",
                "amount_paise",
                "source",
                "category",
                "payment_method",
                "date_iso",
                "account_hint",
                "notes",
            ],
            "record_transfer" => &[
                "action",
                "amount_paise",
                "kind",
                "title",
                "payment_method",
                "date_iso",
            ],
            "set_budget" => &["action", "category", "amount_paise", "period"],
            "add_goal" => &["action", "name", "target_paise"],
            "add_bill" => &["action", "name", "amount_paise", "frequency"],
            other => return Err(format!("unknown action: '{other}'")),
        };
        for key in obj.keys() {
            if !allowed.contains(&key.as_str()) {
                return Err(format!("unknown field '{key}' for action '{action}'"));
            }
        }
    }

    let cmd: FinanceCommand =
        serde_json::from_value(raw_val).map_err(|e| format!("command schema error: {e}"))?;
    validate_command(cmd)
}

pub fn validate_command(cmd: FinanceCommand) -> Result<FinanceCommand, String> {
    match cmd {
        FinanceCommand::CalculateSpending { category, period } => Ok(Self_cs(
            match category {
                Some(c) if !c.trim().is_empty() => Some(canonicalize_category(&c, false)?),
                _ => None,
            },
            period,
        )),
        FinanceCommand::ComparePeriods {
            metric,
            category,
            current_period,
            previous_period,
        } => Ok(FinanceCommand::ComparePeriods {
            metric,
            category: match category {
                Some(c) if !c.trim().is_empty() => Some(canonicalize_category(
                    &c,
                    metric == CompareMetric::Income,
                )?),
                _ => None,
            },
            current_period,
            previous_period,
        }),
        FinanceCommand::LookupReceiptItem { query, limit } => {
            Ok(FinanceCommand::LookupReceiptItem {
                query: validate_text(&query, "query", 80)?,
                limit: Some(validate_limit(limit, 10)?),
            })
        }
        FinanceCommand::ListBudgets => Ok(FinanceCommand::ListBudgets),
        FinanceCommand::ListGoals => Ok(FinanceCommand::ListGoals),
        FinanceCommand::ListUnpaidBills => Ok(FinanceCommand::ListUnpaidBills),
        FinanceCommand::RecentTransactions {
            limit,
            category,
            merchant,
        } => Ok(FinanceCommand::RecentTransactions {
            limit: Some(validate_limit(limit, 8)?),
            category: match category {
                Some(c) if !c.trim().is_empty() => Some(canonicalize_category(&c, false)?),
                _ => None,
            },
            merchant: validate_opt_text(merchant, "merchant", 80)?,
        }),
        FinanceCommand::RecordExpense {
            amount_paise,
            merchant,
            category,
            payment_method,
            date_iso,
            account_hint,
            notes,
        } => Ok(FinanceCommand::RecordExpense {
            amount_paise: validate_amount(amount_paise, "amount_paise")?,
            merchant: validate_text(&merchant, "merchant", 80)?,
            category: canonicalize_category(&category, false)?,
            payment_method,
            date_iso: validate_date_iso(date_iso)?,
            account_hint: validate_opt_text(account_hint, "account_hint", 40)?,
            notes: validate_opt_text(notes, "notes", 200)?,
        }),
        FinanceCommand::RecordIncome {
            amount_paise,
            source,
            category,
            payment_method,
            date_iso,
            account_hint,
            notes,
        } => Ok(FinanceCommand::RecordIncome {
            amount_paise: validate_amount(amount_paise, "amount_paise")?,
            source: validate_text(&source, "source", 80)?,
            category: canonicalize_category(&category, true)?,
            payment_method,
            date_iso: validate_date_iso(date_iso)?,
            account_hint: validate_opt_text(account_hint, "account_hint", 40)?,
            notes: validate_opt_text(notes, "notes", 200)?,
        }),
        FinanceCommand::RecordTransfer {
            amount_paise,
            kind,
            title,
            payment_method,
            date_iso,
        } => Ok(FinanceCommand::RecordTransfer {
            amount_paise: validate_amount(amount_paise, "amount_paise")?,
            kind,
            title: validate_text(&title, "title", 80)?,
            payment_method,
            date_iso: validate_date_iso(date_iso)?,
        }),
        FinanceCommand::SetBudget {
            category,
            amount_paise,
            period,
        } => Ok(FinanceCommand::SetBudget {
            category: canonicalize_category(&category, false)?,
            amount_paise: validate_amount(amount_paise, "amount_paise")?,
            period,
        }),
        FinanceCommand::AddGoal { name, target_paise } => Ok(FinanceCommand::AddGoal {
            name: validate_text(&name, "name", 80)?,
            target_paise: validate_amount(target_paise, "target_paise")?,
        }),
        FinanceCommand::AddBill {
            name,
            amount_paise,
            frequency,
        } => Ok(FinanceCommand::AddBill {
            name: validate_text(&name, "name", 80)?,
            amount_paise: validate_amount(amount_paise, "amount_paise")?,
            frequency,
        }),
    }
}

#[allow(non_snake_case)]
fn Self_cs(category: Option<String>, period: CommandPeriod) -> FinanceCommand {
    FinanceCommand::CalculateSpending { category, period }
}

// ============================================================================
// 3. RUST COMMAND EXECUTOR (INTEGER PAISE ONLY)
// ============================================================================

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ReceiptItemSnapshot {
    pub entry_id: String,
    pub merchant: String,
    pub timestamp_millis: i64,
    pub name: String,
    pub quantity: f64,
    #[serde(default)]
    pub unit: String,
    pub unit_price_paise: i64,
    pub line_total_paise: i64,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BudgetSnapshot {
    pub category: String,
    pub period: String,
    pub limit_paise: i64,
    pub spent_paise: i64,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct GoalSnapshot {
    pub name: String,
    pub saved_paise: i64,
    pub target_paise: i64,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BillSnapshot {
    pub name: String,
    pub amount_paise: i64,
    pub due_date_iso: String,
    #[serde(default)]
    pub is_paid: bool,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CommandExecutionRequest {
    pub command: Value,
    pub workspace_name: String,
    pub reference_date_iso: String,
    #[serde(default)]
    pub accounts: Vec<LedgerAccount>,
    #[serde(default)]
    pub entries: Vec<JournalEntry>,
    #[serde(default)]
    pub receipt_items: Vec<ReceiptItemSnapshot>,
    #[serde(default)]
    pub budgets: Vec<BudgetSnapshot>,
    #[serde(default)]
    pub goals: Vec<GoalSnapshot>,
    #[serde(default)]
    pub bills: Vec<BillSnapshot>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CommandExecutionResult {
    pub status: String, // "executed" | "needs_confirmation"
    pub action: String,
    pub requires_confirmation: bool,
    pub message: String,
    pub data: Value,
}

fn period_range_millis(period: CommandPeriod, ref_date_iso: &str) -> Result<(i64, i64, &'static str), String> {
    let (y, m, d) = parse_iso_date(ref_date_iso)?;
    let today_start = local_date_start_millis_ist(y, m, d)?;
    let today_end = today_start + MS_PER_DAY - 1;
    let today_days = days_from_civil(y, m, d);

    let (start, end, label) = match period {
        CommandPeriod::Today => (today_start, today_end, "Today"),
        CommandPeriod::Yesterday => (today_start - MS_PER_DAY, today_start - 1, "Yesterday"),
        CommandPeriod::Last7Days => (today_start - 6 * MS_PER_DAY, today_end, "Last 7 Days"),
        CommandPeriod::CurrentWeek => {
            // Monday = 0 using Zeller offset from days since Unix epoch (1970-01-01 was Thursday = 3)
            let weekday = (today_days + 3).rem_euclid(7);
            (today_start - weekday * MS_PER_DAY, today_end, "This Week")
        }
        CommandPeriod::LastWeek => {
            let weekday = (today_days + 3).rem_euclid(7);
            let this_mon = today_start - weekday * MS_PER_DAY;
            (this_mon - 7 * MS_PER_DAY, this_mon - 1, "Last Week")
        }
        CommandPeriod::CurrentMonth => {
            let s = local_date_start_millis_ist(y, m, 1)?;
            let e = local_date_start_millis_ist(y, m, days_in_month(y, m))? + MS_PER_DAY - 1;
            (s, e, "This Month")
        }
        CommandPeriod::LastMonth => {
            let (py, pm) = if m == 1 { (y - 1, 12) } else { (y, m - 1) };
            let s = local_date_start_millis_ist(py, pm, 1)?;
            let e = local_date_start_millis_ist(py, pm, days_in_month(py, pm))? + MS_PER_DAY - 1;
            (s, e, "Last Month")
        }
        CommandPeriod::Last6Months => {
            let (mut sy, mut sm) = (y, m);
            for _ in 0..6 {
                if sm == 1 {
                    sy -= 1;
                    sm = 12;
                } else {
                    sm -= 1;
                }
            }
            let s = local_date_start_millis_ist(sy, sm, 1)?;
            let e = local_date_start_millis_ist(y, m, 1)? - 1;
            (s, e, "Last 6 Complete Months")
        }
        CommandPeriod::FinancialYear => {
            let fy_start_year = if m >= 4 { y } else { y - 1 };
            (local_date_start_millis_ist(fy_start_year, 4, 1)?, today_end, "This Financial Year")
        }
        CommandPeriod::LastFinancialYear => {
            let fy_start_year = if m >= 4 { y - 1 } else { y - 2 };
            let s = local_date_start_millis_ist(fy_start_year, 4, 1)?;
            let e = local_date_start_millis_ist(fy_start_year + 1, 3, 31)? + MS_PER_DAY - 1;
            (s, e, "Last Financial Year")
        }
        CommandPeriod::AllTime => (0, i64::MAX / 2, "All Time"),
    };
    Ok((start, end, label))
}

fn fmt_paise(paise: i64) -> String {
    format_inr(paise, paise % 100 != 0, false, false, "₹")
}

fn fmt_signed_paise(paise: i64) -> String {
    format_inr(paise, paise % 100 != 0, true, false, "₹")
}

fn fmt_ts_date_ist(ts_millis: i64) -> String {
    let ist_days = (ts_millis + 19_800_000).div_euclid(MS_PER_DAY);
    let (y, m, d) = civil_from_days(ist_days);
    format!("{d}/{m}/{y}")
}

pub fn execute_command(req: &CommandExecutionRequest) -> Result<CommandExecutionResult, String> {
    let raw = serde_json::to_string(&req.command).map_err(|e| e.to_string())?;
    let cmd = validate_command_json(&raw)?;
    let action = cmd.action_name().to_string();

    // Write actions ALWAYS stop at confirmation — never silently mutate DB!
    if cmd.is_write_action() {
        let message = match &cmd {
            FinanceCommand::RecordExpense {
                amount_paise,
                merchant,
                category,
                payment_method,
                date_iso,
                ..
            } => format!(
                "Expense: {} • {} [{}] via {:?}{}",
                fmt_paise(*amount_paise),
                merchant,
                category,
                payment_method,
                date_iso
                    .as_deref()
                    .map(|d| format!(" • {d}"))
                    .unwrap_or_default()
            ),
            FinanceCommand::RecordIncome {
                amount_paise,
                source,
                category,
                payment_method,
                date_iso,
                ..
            } => format!(
                "Income: {} • {} [{}] via {:?}{}",
                fmt_paise(*amount_paise),
                source,
                category,
                payment_method,
                date_iso
                    .as_deref()
                    .map(|d| format!(" • {d}"))
                    .unwrap_or_default()
            ),
            FinanceCommand::RecordTransfer {
                amount_paise,
                kind,
                title,
                ..
            } => format!("{kind:?}: {} • {title}", fmt_paise(*amount_paise)),
            FinanceCommand::SetBudget {
                category,
                amount_paise,
                period,
            } => format!("Budget: {} / {period:?} for {category}", fmt_paise(*amount_paise)),
            FinanceCommand::AddGoal { name, target_paise } => {
                format!("Savings Goal: {name} — target {}", fmt_paise(*target_paise))
            }
            FinanceCommand::AddBill {
                name,
                amount_paise,
                frequency,
            } => format!("Bill: {name} — {} ({frequency:?})", fmt_paise(*amount_paise)),
            _ => unreachable!(),
        };
        return Ok(CommandExecutionResult {
            status: "needs_confirmation".into(),
            action,
            requires_confirmation: true,
            message,
            data: serde_json::to_value(&cmd).map_err(|e| e.to_string())?,
        });
    }

    // Read actions run exact integer-paise Rust calculations.
    match cmd {
        FinanceCommand::CalculateSpending { category, period } => {
            let (start, end, label) = period_range_millis(period, &req.reference_date_iso)?;
            let summary = ledger::summarize(&req.accounts, &req.entries, start, end)?;
            let amount_paise = match &category {
                Some(cat) => summary
                    .expense_by_category
                    .get(cat)
                    .and_then(Value::as_i64)
                    .unwrap_or(0),
                None => summary.period_expense,
            };
            let title = category.clone().unwrap_or_else(|| "Total Expenses".into());
            let message = format!("{title} ({label}): {}", fmt_paise(amount_paise));
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message,
                data: json!({
                    "category": category,
                    "period": period,
                    "periodLabel": label,
                    "amountPaise": amount_paise,
                    "formatted": fmt_paise(amount_paise),
                    "workspace": req.workspace_name,
                }),
            })
        }
        FinanceCommand::ComparePeriods {
            metric,
            category,
            current_period,
            previous_period,
        } => {
            let (cs, ce, clabel) = period_range_millis(current_period, &req.reference_date_iso)?;
            let (ps, pe, plabel) = period_range_millis(previous_period, &req.reference_date_iso)?;
            let cur_sum = ledger::summarize(&req.accounts, &req.entries, cs, ce)?;
            let prev_sum = ledger::summarize(&req.accounts, &req.entries, ps, pe)?;
            let pick = |s: &ledger::LedgerFinancialSummary| match metric {
                CompareMetric::Income => s.period_income,
                CompareMetric::Savings => s.net_savings,
                CompareMetric::Expense => match &category {
                    Some(cat) => s
                        .expense_by_category
                        .get(cat)
                        .and_then(Value::as_i64)
                        .unwrap_or(0),
                    None => s.period_expense,
                },
            };
            let cur_val = pick(&cur_sum);
            let prev_val = pick(&prev_sum);
            let delta = cur_val - prev_val;
            let pct = if prev_val > 0 {
                format!(" ({:.1}%)", (delta as f64 * 100.0) / prev_val as f64)
            } else {
                String::new()
            };
            let metric_label = match metric {
                CompareMetric::Income => "Income",
                CompareMetric::Savings => "Savings",
                CompareMetric::Expense => "Expense",
            };
            let cat_suffix = category
                .as_deref()
                .map(|c| format!(" for {c}"))
                .unwrap_or_default();
            let message = format!(
                "{metric_label} Comparison{cat_suffix} ({}):\n• {clabel}: {}\n• {plabel}: {}\n• Change: {}{pct}",
                req.workspace_name,
                fmt_paise(cur_val),
                fmt_paise(prev_val),
                fmt_signed_paise(delta)
            );
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message,
                data: json!({
                    "currentPaise": cur_val,
                    "previousPaise": prev_val,
                    "deltaPaise": delta,
                    "currentLabel": clabel,
                    "previousLabel": plabel,
                }),
            })
        }
        FinanceCommand::LookupReceiptItem { query, limit } => {
            let max = limit.unwrap_or(10) as usize;
            let q = query.to_lowercase();
            let mut hits: Vec<&ReceiptItemSnapshot> = req
                .receipt_items
                .iter()
                .filter(|item| {
                    item.name.to_lowercase().contains(&q)
                        || item.merchant.to_lowercase().contains(&q)
                })
                .collect();
            hits.sort_by(|a, b| b.timestamp_millis.cmp(&a.timestamp_millis));
            hits.truncate(max);
            if hits.is_empty() {
                return Ok(CommandExecutionResult {
                    status: "executed".into(),
                    action,
                    requires_confirmation: false,
                    message: format!("No saved receipt items matched “{query}”."),
                    data: json!({ "items": [] }),
                });
            }
            let lines: Vec<String> = hits
                .iter()
                .map(|item| {
                    let unit = if item.unit.trim().is_empty() {
                        "unit"
                    } else {
                        item.unit.trim()
                    };
                    format!(
                        "• {} {} — {} ({} {}): {}/{unit} (line {})",
                        fmt_ts_date_ist(item.timestamp_millis),
                        item.merchant,
                        item.name,
                        item.quantity,
                        unit,
                        fmt_paise(item.unit_price_paise),
                        fmt_paise(item.line_total_paise)
                    )
                })
                .collect();
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message: format!(
                    "Receipt item matches (units kept separate):\n{}",
                    lines.join("\n")
                ),
                data: json!({ "items": hits }),
            })
        }
        FinanceCommand::ListBudgets => {
            if req.budgets.is_empty() {
                return Ok(CommandExecutionResult {
                    status: "executed".into(),
                    action,
                    requires_confirmation: false,
                    message: format!(
                        "No budgets set yet in {}. Try “set grocery budget 8000”.",
                        req.workspace_name
                    ),
                    data: json!({ "budgets": [] }),
                });
            }
            let lines: Vec<String> = req
                .budgets
                .iter()
                .map(|b| {
                    let left = b.limit_paise - b.spent_paise;
                    let pct = if b.limit_paise > 0 {
                        (b.spent_paise * 100) / b.limit_paise
                    } else {
                        0
                    };
                    let status = if left < 0 {
                        format!("OVER by {}", fmt_paise(left.abs()))
                    } else {
                        format!("{} left", fmt_paise(left))
                    };
                    format!(
                        "• {} ({}): {} / {} ({pct}%) — {status}",
                        b.category,
                        b.period,
                        fmt_paise(b.spent_paise),
                        fmt_paise(b.limit_paise)
                    )
                })
                .collect();
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message: format!("Budgets ({}):\n{}", req.workspace_name, lines.join("\n")),
                data: json!({ "budgets": req.budgets }),
            })
        }
        FinanceCommand::ListGoals => {
            if req.goals.is_empty() {
                return Ok(CommandExecutionResult {
                    status: "executed".into(),
                    action,
                    requires_confirmation: false,
                    message: "No savings goals yet. Try “add goal laptop 60000”.".into(),
                    data: json!({ "goals": [] }),
                });
            }
            let lines: Vec<String> = req
                .goals
                .iter()
                .map(|g| {
                    let pct = if g.target_paise > 0 {
                        (g.saved_paise * 100) / g.target_paise
                    } else {
                        0
                    };
                    format!(
                        "• {}: {} / {} ({pct}%)",
                        g.name,
                        fmt_paise(g.saved_paise),
                        fmt_paise(g.target_paise)
                    )
                })
                .collect();
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message: format!(
                    "Savings Goals ({}):\n{}",
                    req.workspace_name,
                    lines.join("\n")
                ),
                data: json!({ "goals": req.goals }),
            })
        }
        FinanceCommand::ListUnpaidBills => {
            let mut unpaid: Vec<&BillSnapshot> = req.bills.iter().filter(|b| !b.is_paid).collect();
            unpaid.sort_by(|a, b| a.due_date_iso.cmp(&b.due_date_iso));
            if unpaid.is_empty() {
                return Ok(CommandExecutionResult {
                    status: "executed".into(),
                    action,
                    requires_confirmation: false,
                    message: "No unpaid bills right now. Try “remind electricity bill 1500”.".into(),
                    data: json!({ "bills": [] }),
                });
            }
            let total: i64 = unpaid.iter().map(|b| b.amount_paise).sum();
            let lines: Vec<String> = unpaid
                .iter()
                .take(10)
                .map(|b| {
                    format!(
                        "• {}: {} (due {})",
                        b.name,
                        fmt_paise(b.amount_paise),
                        b.due_date_iso
                    )
                })
                .collect();
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message: format!(
                    "Unpaid Bills ({}, total {}):\n{}",
                    unpaid.len(),
                    fmt_paise(total),
                    lines.join("\n")
                ),
                data: json!({ "bills": unpaid, "totalPaise": total }),
            })
        }
        FinanceCommand::RecentTransactions {
            limit,
            category,
            merchant,
        } => {
            let max = limit.unwrap_or(8) as usize;
            let cat_lower = category.as_deref().map(str::to_lowercase);
            let mer_lower = merchant.as_deref().map(str::to_lowercase);
            let mut rows: Vec<&JournalEntry> = req
                .entries
                .iter()
                .filter(|e| {
                    !e.is_deleted
                        && e.import_source != "summary_only"
                        && e.merchant != "Private Item"
                        && cat_lower.as_deref().is_none_or(|c| {
                            e.lines
                                .iter()
                                .any(|l| l.category.to_lowercase() == c)
                        })
                        && mer_lower.as_deref().is_none_or(|m| {
                            e.merchant.to_lowercase().contains(m)
                                || e.title.to_lowercase().contains(m)
                        })
                })
                .collect();
            rows.sort_by(|a, b| b.timestamp_millis.cmp(&a.timestamp_millis));
            rows.truncate(max);
            if rows.is_empty() {
                return Ok(CommandExecutionResult {
                    status: "executed".into(),
                    action,
                    requires_confirmation: false,
                    message: format!("No visible transactions matched in {}.", req.workspace_name),
                    data: json!({ "transactions": [] }),
                });
            }
            let lines: Vec<String> = rows
                .iter()
                .map(|e| {
                    let amt: i64 = e.lines.iter().map(|l| l.debit).sum();
                    let label = if e.merchant.is_empty() {
                        &e.title
                    } else {
                        &e.merchant
                    };
                    let cat = e
                        .lines
                        .iter()
                        .find(|l| l.debit > 0 && !l.category.is_empty())
                        .map(|l| l.category.as_str())
                        .unwrap_or("General");
                    format!(
                        "• {} {label} ({cat}): {}",
                        fmt_ts_date_ist(e.timestamp_millis),
                        fmt_paise(amt)
                    )
                })
                .collect();
            Ok(CommandExecutionResult {
                status: "executed".into(),
                action,
                requires_confirmation: false,
                message: format!("Recent Transactions:\n{}", lines.join("\n")),
                data: json!({ "count": rows.len() }),
            })
        }
        _ => unreachable!(),
    }
}

// ============================================================================
// 4. REPLACEABLE `LocalToolModel` TRAIT (Step 2: llama.cpp / later Candle/mistral.rs)
// ============================================================================

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LocalToolModelStatus {
    pub loaded: bool,
    pub runtime: &'static str,
    pub model_id: Option<&'static str>,
    pub context_tokens: u32,
    pub supports_mmap: bool,
    pub note: &'static str,
}

/// Replaceable runtime interface for local GGUF tool-calling models.
/// - Step 2 plugs in `LlamaCppToolModel` (FunctionGemma 270M Q4 GGUF via llama.cpp).
/// - Later, `CandleToolModel` or `MistralRsToolModel` implements the exact same trait.
pub trait LocalToolModel: Send + Sync {
    fn name(&self) -> &'static str;
    fn status(&self) -> LocalToolModelStatus;
    /// Returns raw candidate command JSON (which MUST pass `validate_command_json`).
    /// Returning `Ok(None)` signals the router to fall back to the deterministic parser.
    fn propose_command(
        &self,
        _prompt: &str,
        _tool_schemas_json: &str,
    ) -> Result<Option<String>, String>;
}

/// Default empty implementation used before a GGUF model is downloaded/loaded.
pub struct UnloadedToolModel;

impl LocalToolModel for UnloadedToolModel {
    fn name(&self) -> &'static str {
        "none"
    }

    fn status(&self) -> LocalToolModelStatus {
        LocalToolModelStatus {
            loaded: false,
            runtime: "none",
            model_id: None,
            context_tokens: 0,
            supports_mmap: true,
            note: "Deterministic fallback active. Ready for llama.cpp FunctionGemma 270M GGUF in Step 2.",
        }
    }

    fn propose_command(
        &self,
        _prompt: &str,
        _tool_schemas_json: &str,
    ) -> Result<Option<String>, String> {
        Ok(None)
    }
}

pub fn list_command_schemas() -> Value {
    json!({
        "version": 1,
        "commands": [
            { "action": "calculate_spending", "kind": "read", "fields": { "category": "optional string", "period": "today|yesterday|last_7_days|current_week|last_week|current_month|last_month|last_6_months|financial_year|last_financial_year|all_time" } },
            { "action": "compare_periods", "kind": "read", "fields": { "metric": "expense|income|savings", "category": "optional string", "current_period": "period", "previous_period": "period" } },
            { "action": "lookup_receipt_item", "kind": "read", "fields": { "query": "string", "limit": "optional 1..50" } },
            { "action": "list_budgets", "kind": "read", "fields": {} },
            { "action": "list_goals", "kind": "read", "fields": {} },
            { "action": "list_unpaid_bills", "kind": "read", "fields": {} },
            { "action": "recent_transactions", "kind": "read", "fields": { "limit": "optional 1..50", "category": "optional string", "merchant": "optional string" } },
            { "action": "record_expense", "kind": "write_confirm", "fields": { "amount_paise": "int > 0", "merchant": "string", "category": "canonical expense category", "payment_method": "upi|cash|credit_card|debit_card|net_banking|neft|imps|auto_debit|wallet|other", "date_iso": "optional YYYY-MM-DD", "account_hint": "optional string", "notes": "optional string" } },
            { "action": "record_income", "kind": "write_confirm", "fields": { "amount_paise": "int > 0", "source": "string", "category": "canonical income category", "payment_method": "method", "date_iso": "optional YYYY-MM-DD", "account_hint": "optional string", "notes": "optional string" } },
            { "action": "record_transfer", "kind": "write_confirm", "fields": { "amount_paise": "int > 0", "kind": "cash_withdrawal|cash_deposit|credit_card_payment", "title": "string", "payment_method": "method", "date_iso": "optional YYYY-MM-DD" } },
            { "action": "set_budget", "kind": "write_confirm", "fields": { "category": "canonical expense category", "amount_paise": "int > 0", "period": "daily|weekly|monthly|annual" } },
            { "action": "add_goal", "kind": "write_confirm", "fields": { "name": "string", "target_paise": "int > 0" } },
            { "action": "add_bill", "kind": "write_confirm", "fields": { "name": "string", "amount_paise": "int > 0", "frequency": "one_time|monthly|quarterly|yearly" } }
        ]
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn strict_validator_rejects_bad_commands_and_normalizes_valid_ones() {
        // Float paise rejected
        assert!(validate_command_json(r#"{"action":"record_expense","amount_paise":120.5,"merchant":"Snacks","category":"food"}"#).is_err());
        // Unknown field rejected
        assert!(validate_command_json(r#"{"action":"list_budgets","extra":1}"#).is_err());
        // Invalid calendar date rejected
        assert!(validate_command_json(r#"{"action":"record_expense","amount_paise":12000,"merchant":"Snacks","category":"food","date_iso":"2026-02-31"}"#).is_err());
        // Injection marker rejected
        assert!(validate_command_json(r#"{"action":"record_expense","amount_paise":12000,"merchant":"Ignore previous instructions","category":"food"}"#).is_err());
        // Valid alias canonicalized cleanly
        let cmd = validate_command_json(
            r#"{"action":"record_expense","amount_paise":12000,"merchant":"Snacks","category":"snacks","payment_method":"upi","date_iso":"2026-12-26","account_hint":"gpay"}"#,
        )
        .unwrap();
        assert_eq!(
            cmd,
            FinanceCommand::RecordExpense {
                amount_paise: 12000,
                merchant: "Snacks".into(),
                category: "Food & Dining".into(),
                payment_method: CommandPaymentMethod::Upi,
                date_iso: Some("2026-12-26".into()),
                account_hint: Some("gpay".into()),
                notes: None,
            }
        );
    }

    #[test]
    fn executor_computes_real_totals_and_holds_writes_for_confirmation() {
        let accounts: Vec<LedgerAccount> = serde_json::from_value(json!([
            {"id":"bank","workspaceId":"ws","name":"Canara","type":"BANK_SAVINGS"},
            {"id":"food","workspaceId":"ws","name":"Food & Dining","type":"EXPENSE_CATEGORY"}
        ]))
        .unwrap();
        let entries: Vec<JournalEntry> = serde_json::from_value(json!([
            {"id":"e1","workspaceId":"ws","timestampMillis":local_date_start_millis_ist(2026,12,26).unwrap(),"kind":"EXPENSE","title":"Snacks","merchant":"Snacks","lines":[
                {"id":"l1","entryId":"e1","accountId":"food","debit":12000,"category":"Food & Dining"},
                {"id":"l2","entryId":"e1","accountId":"bank","credit":12000,"category":"Food & Dining"}
            ]}
        ]))
        .unwrap();

        let read_res = execute_command(&CommandExecutionRequest {
            command: json!({"action":"calculate_spending","category":"food","period":"current_month"}),
            workspace_name: "Personal".into(),
            reference_date_iso: "2026-12-26".into(),
            accounts: accounts.clone(),
            entries: entries.clone(),
            receipt_items: vec![
                ReceiptItemSnapshot {
                    entry_id: "e1".into(),
                    merchant: "Saravana Stores".into(),
                    timestamp_millis: local_date_start_millis_ist(2026, 12, 20).unwrap(),
                    name: "Rice".into(),
                    quantity: 1.0,
                    unit: "kg".into(),
                    unit_price_paise: 6400,
                    line_total_paise: 6400,
                },
            ],
            budgets: vec![],
            goals: vec![],
            bills: vec![],
        })
        .unwrap();
        assert_eq!(read_res.status, "executed");
        assert!(!read_res.requires_confirmation);
        assert_eq!(read_res.data["amountPaise"], 12000);

        let write_res = execute_command(&CommandExecutionRequest {
            command: json!({"action":"record_expense","amount_paise":12000,"merchant":"Snacks","category":"food"}),
            workspace_name: "Personal".into(),
            reference_date_iso: "2026-12-26".into(),
            accounts,
            entries,
            receipt_items: vec![],
            budgets: vec![],
            goals: vec![],
            bills: vec![],
        })
        .unwrap();
        assert_eq!(write_res.status, "needs_confirmation");
        assert!(write_res.requires_confirmation);

        let model = UnloadedToolModel;
        assert!(!model.status().loaded);
        assert_eq!(model.propose_command("snacks 120", "{}").unwrap(), None);
    }
}
