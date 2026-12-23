//! Pure-Rust port of Alpha Finance `core/export`
//! (`CsvExporter`, `XlsxExporter` OpenXML parts, `PdfReportExporter` PDF 1.4).

#![forbid(unsafe_code)]

use serde::Deserialize;
use serde_json::{Map, Value};
use std::collections::BTreeMap;

const IST_OFFSET_MS: i64 = 19_800_000;
const MS_PER_DAY: i64 = 86_400_000;
const SHORT_MONTHS: [&str; 12] = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];

const CONTENT_TYPES_XML: &str = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>"#;

const ROOT_RELS_XML: &str = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>"#;

const WORKBOOK_XML: &str = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Summary" sheetId="1" r:id="rId1"/>
    <sheet name="Transactions" sheetId="2" r:id="rId2"/>
    <sheet name="Accounts" sheetId="3" r:id="rId3"/>
  </sheets>
</workbook>"#;

const WORKBOOK_RELS_XML: &str = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>
</Relationships>"#;

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct JournalLine {
    #[serde(default)]
    debit: i64,
    #[serde(default)]
    credit: i64,
    #[serde(default)]
    category: String,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct JournalEntry {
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
    #[serde(default = "default_pending")]
    reconciliation_status: String,
    #[serde(default)]
    is_deleted: bool,
    lines: Vec<JournalLine>,
}

fn default_upi() -> String {
    "UPI".to_string()
}
fn default_pending() -> String {
    "PENDING".to_string()
}

impl JournalEntry {
    fn amount_paise(&self) -> i64 {
        self.lines.iter().map(|l| l.debit).sum()
    }
    fn primary_category(&self) -> &str {
        for l in &self.lines {
            if !l.category.trim().is_empty() {
                return &l.category;
            }
        }
        kind_display(&self.kind)
    }
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct LedgerAccount {
    name: String,
    #[serde(rename = "type")]
    account_type: String,
    #[serde(default)]
    institution: String,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct AccountBalance {
    account: LedgerAccount,
    balance: i64,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct Summary {
    total_assets: i64,
    total_liabilities: i64,
    net_worth: i64,
    cash_in_hand: i64,
    bank_and_upi_balance: i64,
    credit_card_outstanding: i64,
    investment_assets: i64,
    period_income: i64,
    period_expense: i64,
    net_savings: i64,
    savings_rate_percent: f64,
    expense_by_category: Map<String, Value>,
}

fn kind_display(k: &str) -> &str {
    match k {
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
        _ => k,
    }
}

fn method_display(m: &str) -> &str {
    match m {
        "UPI" => "UPI",
        "CASH" => "Cash",
        "CARD_CREDIT" => "Credit Card",
        "CARD_DEBIT" => "Debit Card",
        "NET_BANKING" => "Net Banking",
        "NEFT" => "NEFT",
        "IMPS" => "IMPS",
        "RTGS" => "RTGS",
        "AUTO_DEBIT" => "Auto Debit / NACH",
        "CHEQUE" => "Cheque",
        "WALLET" => "Wallet",
        "OTHER" => "Other",
        _ => m,
    }
}

fn status_display(s: &str) -> &str {
    match s {
        "PENDING" => "Pending",
        "RECONCILED" => "Reconciled",
        "UNCERTAIN" => "Needs Review",
        "DUPLICATE_FLAGGED" => "Possible Duplicate",
        _ => s,
    }
}

fn account_type_display(t: &str) -> (&str, &str) {
    match t {
        "BANK_SAVINGS" => ("Savings Bank", "ASSET"),
        "BANK_CURRENT" => ("Current Bank", "ASSET"),
        "CASH_IN_HAND" => ("Cash in Hand", "ASSET"),
        "UPI_WALLET" => ("UPI / Wallet", "ASSET"),
        "INVESTMENT" => ("Investment", "ASSET"),
        "FIXED_DEPOSIT" => ("Fixed Deposit", "ASSET"),
        "EPF_PPF" => ("EPF / PPF", "ASSET"),
        "GOLD_SILVER" => ("Gold / Silver", "ASSET"),
        "RECEIVABLE" => ("Money Lent", "ASSET"),
        "OTHER_ASSET" => ("Other Asset", "ASSET"),
        "CREDIT_CARD" => ("Credit Card", "LIABILITY"),
        "LOAN" => ("Loan / EMI", "LIABILITY"),
        "PAYABLE" => ("Money Borrowed", "LIABILITY"),
        "INCOME_CATEGORY" => ("Income", "INCOME"),
        "EXPENSE_CATEGORY" => ("Expense", "EXPENSE"),
        _ => ("Opening Equity", "EQUITY"),
    }
}

fn json_err(e: impl std::fmt::Display) -> String {
    format!("kotlinx.serialization.json.internal.JsonDecodingException: {e}")
}

fn validate_entries(entries: &[JournalEntry]) -> Result<(), String> {
    for e in entries {
        if !matches!(
            e.kind.as_str(),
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
                | "INVESTMENT_SELL"
        ) {
            return Err(format!(
                "kotlinx.serialization.SerializationException: TransactionKind does not contain element '{}'",
                e.kind
            ));
        }
        if !matches!(
            e.payment_method.as_str(),
            "UPI"
                | "CASH"
                | "CARD_CREDIT"
                | "CARD_DEBIT"
                | "NET_BANKING"
                | "NEFT"
                | "IMPS"
                | "RTGS"
                | "AUTO_DEBIT"
                | "CHEQUE"
                | "WALLET"
                | "OTHER"
        ) {
            return Err(format!(
                "kotlinx.serialization.SerializationException: PaymentMethod does not contain element '{}'",
                e.payment_method
            ));
        }
        if !matches!(
            e.reconciliation_status.as_str(),
            "PENDING" | "RECONCILED" | "UNCERTAIN" | "DUPLICATE_FLAGGED"
        ) {
            return Err(format!(
                "kotlinx.serialization.SerializationException: ReconciliationStatus does not contain element '{}'",
                e.reconciliation_status
            ));
        }
        for l in &e.lines {
            if l.debit < 0 || l.credit < 0 {
                return Err("Debit/credit must be non-negative".to_string());
            }
            if l.debit > 0 && l.credit > 0 {
                return Err("Line cannot carry both debit and credit".to_string());
            }
            if l.debit <= 0 && l.credit <= 0 {
                return Err("Line must carry a positive debit or credit".to_string());
            }
        }
    }
    Ok(())
}

fn civil_from_days(z: i64) -> (i64, u32, u32) {
    let z = z + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = (z - era * 146_097) as u64;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe as i64 + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = if m <= 2 { y + 1 } else { y };
    (y, m as u32, d as u32)
}

fn format_display_date(epoch_millis: i64) -> String {
    let days = epoch_millis
        .wrapping_add(IST_OFFSET_MS)
        .div_euclid(MS_PER_DAY);
    let (y, m, d) = civil_from_days(days);
    format!("{d:02} {} {y:04}", SHORT_MONTHS[(m - 1) as usize])
}

fn paise_plain(paise: i64) -> String {
    let neg = paise < 0;
    let abs = paise.wrapping_abs();
    let rupees = abs / 100;
    let rem = abs % 100;
    if neg {
        format!("-{rupees}.{rem:02}")
    } else {
        format!("{rupees}.{rem:02}")
    }
}

fn group_indian_digits(digits: &str) -> String {
    let units: Vec<u16> = digits.encode_utf16().collect();
    if units.len() <= 3 {
        return digits.to_string();
    }
    let last_three = &units[units.len() - 3..];
    let mut rest_len = units.len() - 3;
    let mut groups: Vec<&[u16]> = Vec::new();
    while rest_len > 2 {
        groups.push(&units[rest_len - 2..rest_len]);
        rest_len -= 2;
    }
    if rest_len > 0 {
        groups.push(&units[..rest_len]);
    }
    let mut out = Vec::new();
    for (i, g) in groups.iter().rev().enumerate() {
        if i > 0 {
            out.push(b',' as u16);
        }
        out.extend_from_slice(g);
    }
    out.push(b',' as u16);
    out.extend_from_slice(last_three);
    String::from_utf16_lossy(&out)
}

fn inr_ascii(paise: i64) -> String {
    let neg = paise < 0;
    let abs = paise.wrapping_abs();
    let rupees = abs / 100;
    let rem = abs % 100;
    let sign = if neg { "-" } else { "" };
    format!(
        "{sign}Rs.{}.{rem:02}",
        group_indian_digits(&rupees.to_string())
    )
}

fn escape_csv(value: &str) -> String {
    let neutralized = if value.starts_with(['=', '+', '@']) {
        format!("'{value}")
    } else {
        value.to_string()
    };
    if neutralized.contains([',', '"', '\n', '\r']) {
        format!("\"{}\"", neutralized.replace('"', "\"\""))
    } else {
        neutralized
    }
}

fn escape_xml(s: &str) -> String {
    s.replace('&', "&amp;")
        .replace('<', "&lt;")
        .replace('>', "&gt;")
        .replace('"', "&quot;")
        .replace('\'', "&apos;")
}

fn escape_pdf(s: &str) -> String {
    let mut out = String::new();
    for ch in s.chars() {
        let code = ch as u32;
        if (32..=126).contains(&code) {
            match ch {
                '\\' => out.push_str("\\\\"),
                '(' => out.push_str("\\("),
                ')' => out.push_str("\\)"),
                _ => out.push(ch),
            }
        }
    }
    out
}

fn col_letter(index: usize) -> String {
    let mut n = index as i64;
    let mut chars = Vec::new();
    while n >= 0 {
        chars.push((b'A' + (n % 26) as u8) as char);
        n = (n / 26) - 1;
    }
    chars.into_iter().rev().collect()
}

fn take_utf16(s: &str, max_units: usize) -> String {
    let mut out = String::new();
    let mut count = 0usize;
    for ch in s.chars() {
        let u = ch.len_utf16();
        if count + u > max_units {
            break;
        }
        out.push(ch);
        count += u;
    }
    out
}

fn pad_end_utf16(s: &str, target: usize) -> String {
    let cur = s.encode_utf16().count();
    if cur >= target {
        s.to_string()
    } else {
        format!("{s}{}", " ".repeat(target - cur))
    }
}

fn pad_start_utf16(s: &str, target: usize) -> String {
    let cur = s.encode_utf16().count();
    if cur >= target {
        s.to_string()
    } else {
        format!("{}{s}", " ".repeat(target - cur))
    }
}

/// Port of `exportTransactionsCsv` (`AlphaExportFacade.java:8`).
pub fn export_transactions_csv(
    entries_json: String,
    member_names_json: String,
) -> Result<String, String> {
    let mut entries: Vec<JournalEntry> = serde_json::from_str(&entries_json).map_err(json_err)?;
    validate_entries(&entries)?;
    let member_names: BTreeMap<String, String> = if member_names_json.trim().is_empty() {
        BTreeMap::new()
    } else {
        serde_json::from_str(&member_names_json).map_err(json_err)?
    };

    entries.retain(|e| !e.is_deleted);
    entries.sort_by_key(|a| std::cmp::Reverse(a.timestamp_millis));

    let mut out = String::from(
        "\u{FEFF}Date,Type,Title,Merchant,Category,Payment Method,Amount (INR),Reference/UTR,Member,Status,Tags,Notes\n",
    );
    for e in &entries {
        let date_str = format_display_date(e.timestamp_millis);
        let member = e
            .member_id
            .as_deref()
            .map(|id| member_names.get(id).map(|s| s.as_str()).unwrap_or(id))
            .unwrap_or("Self");
        let amount_str = paise_plain(e.amount_paise());
        let tags_str = e.tags.join("; ");
        let cols = [
            date_str.as_str(),
            kind_display(&e.kind),
            e.title.as_str(),
            e.merchant.as_str(),
            e.primary_category(),
            method_display(&e.payment_method),
            amount_str.as_str(),
            e.reference_id.as_str(),
            member,
            status_display(&e.reconciliation_status),
            tags_str.as_str(),
            e.notes.as_str(),
        ];
        for (i, c) in cols.iter().enumerate() {
            if i > 0 {
                out.push(',');
            }
            out.push_str(&escape_csv(c));
        }
        out.push('\n');
    }
    Ok(out)
}

fn validate_account_balances(balances: &[AccountBalance]) -> Result<(), String> {
    for b in balances {
        if !matches!(
            b.account.account_type.as_str(),
            "BANK_SAVINGS"
                | "BANK_CURRENT"
                | "CASH_IN_HAND"
                | "UPI_WALLET"
                | "INVESTMENT"
                | "FIXED_DEPOSIT"
                | "EPF_PPF"
                | "GOLD_SILVER"
                | "RECEIVABLE"
                | "OTHER_ASSET"
                | "CREDIT_CARD"
                | "LOAN"
                | "PAYABLE"
                | "INCOME_CATEGORY"
                | "EXPENSE_CATEGORY"
                | "OPENING_EQUITY"
        ) {
            return Err(format!(
                "kotlinx.serialization.SerializationException: AccountType does not contain element '{}'",
                b.account.account_type
            ));
        }
    }
    Ok(())
}

/// Port of `exportReportPdf` (`AlphaExportFacade.java:12`).
pub fn export_report_pdf(
    workspace_name: String,
    period_label: String,
    summary_json: String,
    account_balances_json: String,
    entries_json: String,
    member_names_json: String,
) -> Result<String, String> {
    let summary: Summary = serde_json::from_str(&summary_json).map_err(json_err)?;
    let balances: Vec<AccountBalance> =
        serde_json::from_str(&account_balances_json).map_err(json_err)?;
    validate_account_balances(&balances)?;
    let mut entries: Vec<JournalEntry> = serde_json::from_str(&entries_json).map_err(json_err)?;
    validate_entries(&entries)?;
    let _members: BTreeMap<String, String> = if member_names_json.trim().is_empty() {
        BTreeMap::new()
    } else {
        serde_json::from_str(&member_names_json).map_err(json_err)?
    };

    let mut lines: Vec<String> = Vec::new();
    lines.push("ALPHA FINANCE - FINANCIAL REPORT".to_string());
    lines.push(format!(
        "Workspace: {workspace_name}   |   Period: {period_label}"
    ));
    lines.push(
        "==========================================================================".to_string(),
    );
    lines.push("SUMMARY (INR)".to_string());
    lines.push(format!(
        "  Net Worth:         {}",
        inr_ascii(summary.net_worth)
    ));
    lines.push(format!(
        "  Total Assets:      {}",
        inr_ascii(summary.total_assets)
    ));
    lines.push(format!(
        "  Total Liabilities: {}",
        inr_ascii(summary.total_liabilities)
    ));
    lines.push(format!(
        "  Cash in Hand:      {}",
        inr_ascii(summary.cash_in_hand)
    ));
    lines.push(format!(
        "  Bank & UPI:        {}",
        inr_ascii(summary.bank_and_upi_balance)
    ));
    lines.push(format!(
        "  Credit Card Dues:  {}",
        inr_ascii(summary.credit_card_outstanding)
    ));
    lines.push(format!(
        "  Income (Period):   {}",
        inr_ascii(summary.period_income)
    ));
    lines.push(format!(
        "  Expenses (Period): {}",
        inr_ascii(summary.period_expense)
    ));
    lines.push(format!(
        "  Net Savings:       {} ({}%)",
        inr_ascii(summary.net_savings),
        summary.savings_rate_percent as i64
    ));
    lines.push(
        "--------------------------------------------------------------------------".to_string(),
    );
    lines.push("TOP EXPENSE CATEGORIES".to_string());
    if summary.expense_by_category.is_empty() {
        lines.push("  (No expenses recorded in this period)".to_string());
    } else {
        for (cat, amt_val) in summary.expense_by_category.iter().take(10) {
            let paise = amt_val.as_i64().unwrap_or(0);
            lines.push(format!(
                "  {} {}",
                pad_end_utf16(cat, 28),
                pad_start_utf16(&inr_ascii(paise), 16)
            ));
        }
    }
    lines.push(
        "--------------------------------------------------------------------------".to_string(),
    );
    lines.push("DATE        | TYPE       | MERCHANT / TITLE           | AMOUNT (INR)".to_string());
    lines.push(
        "--------------------------------------------------------------------------".to_string(),
    );

    entries.retain(|e| !e.is_deleted);
    entries.sort_by_key(|a| std::cmp::Reverse(a.timestamp_millis));
    for e in &entries {
        let d = format_display_date(e.timestamp_millis);
        let t = pad_end_utf16(&take_utf16(kind_display(&e.kind), 10), 10);
        let m_src = if e.merchant.trim().is_empty() {
            &e.title
        } else {
            &e.merchant
        };
        let title = pad_end_utf16(&take_utf16(m_src, 26), 26);
        let amt = pad_start_utf16(&inr_ascii(e.amount_paise()), 14);
        lines.push(format!("{d} | {t} | {title} | {amt}"));
    }

    let pages: Vec<&[String]> = if lines.is_empty() {
        Vec::new()
    } else {
        lines.chunks(48).collect()
    };
    let owned_pages: Vec<Vec<String>> = if pages.is_empty() {
        vec![vec!["Empty Report".to_string()]]
    } else {
        pages.into_iter().map(|c| c.to_vec()).collect()
    };

    let mut objects: Vec<String> = vec![
        String::new(),
        String::new(),
        "<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>".to_string(),
    ];
    let mut page_obj_ids = Vec::new();
    for page_lines in &owned_pages {
        let mut content = String::from("BT\n/F1 9 Tf\n40 780 Td\n14 TL\n");
        for line in page_lines {
            content.push('(');
            content.push_str(&escape_pdf(line));
            content.push_str(") Tj T*\n");
        }
        content.push_str("ET");
        let content_len = content.chars().count();
        let content_id = objects.len() + 1;
        objects.push(format!(
            "<< /Length {content_len} >>\nstream\n{content}\nendstream"
        ));
        let page_id = objects.len() + 1;
        page_obj_ids.push(page_id);
        objects.push(format!(
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R >> >> /Contents {content_id} 0 R >>"
        ));
    }
    objects[0] = "<< /Type /Catalog /Pages 2 0 R >>".to_string();
    let kids = page_obj_ids
        .iter()
        .map(|id| format!("{id} 0 R"))
        .collect::<Vec<_>>()
        .join(" ");
    objects[1] = format!(
        "<< /Type /Pages /Kids [{kids}] /Count {} >>",
        page_obj_ids.len()
    );

    let mut out = String::from("%PDF-1.4\n");
    let mut offsets = vec![0usize; objects.len() + 1];
    for (idx, obj) in objects.iter().enumerate() {
        let obj_id = idx + 1;
        offsets[obj_id] = out.len();
        out.push_str(&format!("{obj_id} 0 obj\n{obj}\nendobj\n"));
    }
    let xref_pos = out.len();
    out.push_str(&format!("xref\n0 {}\n", objects.len() + 1));
    out.push_str("0000000000 65535 f \n");
    for offset in &offsets[1..] {
        out.push_str(&format!("{offset:010} 00000 n \n"));
    }
    out.push_str(&format!(
        "trailer\n<< /Size {} /Root 1 0 R >>\nstartxref\n{xref_pos}\n%%EOF\n",
        objects.len() + 1
    ));
    Ok(out)
}

fn build_sheet_xml(rows: &[Vec<String>]) -> String {
    let mut sb = String::from(
        r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>"#,
    );
    for (r_idx, row) in rows.iter().enumerate() {
        let r_num = r_idx + 1;
        sb.push_str(&format!(r#"<row r="{r_num}">"#));
        for (c_idx, raw) in row.iter().enumerate() {
            let cell_ref = format!("{}{r_num}", col_letter(c_idx));
            let safe_val = if raw.starts_with(['=', '+', '@']) {
                format!("'{raw}")
            } else {
                raw.clone()
            };
            let as_num = safe_val.parse::<f64>().ok().filter(|v| v.is_finite());
            if let Some(_n) = as_num
                && (!safe_val.starts_with('0') || safe_val == "0" || safe_val == "0.00")
            {
                sb.push_str(&format!(r#"<c r="{cell_ref}"><v>{safe_val}</v></c>"#));
            } else {
                sb.push_str(&format!(
                    r#"<c r="{cell_ref}" t="inlineStr"><is><t>{}</t></is></c>"#,
                    escape_xml(&safe_val)
                ));
            }
        }
        sb.push_str("</row>");
    }
    sb.push_str("</sheetData></worksheet>");
    sb
}

/// Port of `exportReportXlsxXmlJson` (`AlphaExportFacade.java:25`).
pub fn export_report_xlsx_xml_json(
    workspace_name: String,
    period_label: String,
    summary_json: String,
    account_balances_json: String,
    entries_json: String,
    member_names_json: String,
) -> Result<String, String> {
    let summary: Summary = serde_json::from_str(&summary_json).map_err(json_err)?;
    let balances: Vec<AccountBalance> =
        serde_json::from_str(&account_balances_json).map_err(json_err)?;
    validate_account_balances(&balances)?;
    let mut entries: Vec<JournalEntry> = serde_json::from_str(&entries_json).map_err(json_err)?;
    validate_entries(&entries)?;
    let member_names: BTreeMap<String, String> = if member_names_json.trim().is_empty() {
        BTreeMap::new()
    } else {
        serde_json::from_str(&member_names_json).map_err(json_err)?
    };

    let summary_rows = vec![
        vec!["Alpha Finance Financial Report".to_string(), workspace_name],
        vec!["Period".to_string(), period_label],
        vec![String::new(), String::new()],
        vec!["Metric".to_string(), "Amount (INR)".to_string()],
        vec!["Net Worth".to_string(), paise_plain(summary.net_worth)],
        vec![
            "Total Assets".to_string(),
            paise_plain(summary.total_assets),
        ],
        vec![
            "Total Liabilities".to_string(),
            paise_plain(summary.total_liabilities),
        ],
        vec![
            "Cash in Hand".to_string(),
            paise_plain(summary.cash_in_hand),
        ],
        vec![
            "Bank & UPI Balance".to_string(),
            paise_plain(summary.bank_and_upi_balance),
        ],
        vec![
            "Credit Card Dues".to_string(),
            paise_plain(summary.credit_card_outstanding),
        ],
        vec![
            "Investments".to_string(),
            paise_plain(summary.investment_assets),
        ],
        vec![
            "Period Income".to_string(),
            paise_plain(summary.period_income),
        ],
        vec![
            "Period Expenses".to_string(),
            paise_plain(summary.period_expense),
        ],
        vec!["Net Savings".to_string(), paise_plain(summary.net_savings)],
        vec![
            "Savings Rate (%)".to_string(),
            format!("{:.1}", summary.savings_rate_percent),
        ],
    ];

    entries.retain(|e| !e.is_deleted);
    entries.sort_by_key(|a| std::cmp::Reverse(a.timestamp_millis));
    let mut tx_rows = vec![
        vec![
            "Date",
            "Type",
            "Title",
            "Merchant",
            "Category",
            "Method",
            "Amount (INR)",
            "Reference",
            "Member",
            "Status",
            "Notes",
        ]
        .into_iter()
        .map(str::to_string)
        .collect::<Vec<_>>(),
    ];
    for e in &entries {
        let member = e
            .member_id
            .as_deref()
            .map(|id| member_names.get(id).map(|s| s.as_str()).unwrap_or(id))
            .unwrap_or("Self");
        tx_rows.push(vec![
            format_display_date(e.timestamp_millis),
            kind_display(&e.kind).to_string(),
            e.title.clone(),
            e.merchant.clone(),
            e.primary_category().to_string(),
            method_display(&e.payment_method).to_string(),
            paise_plain(e.amount_paise()),
            e.reference_id.clone(),
            member.to_string(),
            status_display(&e.reconciliation_status).to_string(),
            e.notes.clone(),
        ]);
    }

    let mut acc_rows = vec![
        vec!["Account", "Type", "Group", "Institution", "Balance (INR)"]
            .into_iter()
            .map(str::to_string)
            .collect::<Vec<_>>(),
    ];
    for ab in &balances {
        let (t_disp, grp) = account_type_display(&ab.account.account_type);
        acc_rows.push(vec![
            ab.account.name.clone(),
            t_disp.to_string(),
            grp.to_string(),
            ab.account.institution.clone(),
            paise_plain(ab.balance),
        ]);
    }

    let mut parts = Map::new();
    parts.insert(
        "[Content_Types].xml".to_string(),
        Value::String(CONTENT_TYPES_XML.to_string()),
    );
    parts.insert(
        "_rels/.rels".to_string(),
        Value::String(ROOT_RELS_XML.to_string()),
    );
    parts.insert(
        "xl/workbook.xml".to_string(),
        Value::String(WORKBOOK_XML.to_string()),
    );
    parts.insert(
        "xl/_rels/workbook.xml.rels".to_string(),
        Value::String(WORKBOOK_RELS_XML.to_string()),
    );
    parts.insert(
        "xl/worksheets/sheet1.xml".to_string(),
        Value::String(build_sheet_xml(&summary_rows)),
    );
    parts.insert(
        "xl/worksheets/sheet2.xml".to_string(),
        Value::String(build_sheet_xml(&tx_rows)),
    );
    parts.insert(
        "xl/worksheets/sheet3.xml".to_string(),
        Value::String(build_sheet_xml(&acc_rows)),
    );

    serde_json::to_string(&Value::Object(parts)).map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn csv_bom_and_formula_neutralization() {
        assert_eq!(escape_csv("=SUM(A1)"), "'=SUM(A1)");
        assert_eq!(escape_csv("a,b"), "\"a,b\"");
        assert_eq!(col_letter(0), "A");
        assert_eq!(col_letter(26), "AA");
    }
}
