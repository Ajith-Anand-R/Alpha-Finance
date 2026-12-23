//! Complete high-speed statement & receipt parsing engine in pure Rust:
//! - CsvStatementParser (Indian bank headers, quotes, CR/DR, UTR extraction)
//! - PdfStatementParser (real `/FlateDecode` zlib inflate with 10 MB zip-bomb guard + `Tj`/`TJ`)
//! - XlsxStatementParser (real pure-Rust `zip` + `quick-xml` XXE-safe OpenXML parser)
//! - UpiReceiptOcrParser (GPay / PhonePe / Paytm / GST Invoice / SMS)
//! - DuplicateDetector (exact UTR + fuzzy Jaccard ±2d + in-batch dedup)
//! - NaturalLanguageTxParser (Indian English deterministic draft parser)
//! - IndianDateParser (24 date formats + Excel serial dates)

#![forbid(unsafe_code)]

use crate::ai::{categorize, detect_transaction_kind};
use crate::common::{
    civil_from_days, days_from_civil, days_in_month, inspect_and_redact,
    local_date_start_millis_ist, parse_money_paise, sanitize_untrusted_document, take_utf16,
};
use crate::ledger::JournalEntry;
use flate2::read::ZlibDecoder;
use quick_xml::Reader;
use quick_xml::events::Event;
use regex::Regex;
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, HashSet};
use std::io::{Cursor, Read};
use std::sync::OnceLock;
use zip::ZipArchive;

const MS_PER_DAY: i64 = 86_400_000;
const MAX_PDF_INFLATE_BYTES: u64 = 10_000_000;
const MAX_XLSX_ENTRY_BYTES: u64 = 15_000_000;

fn compile(re: &'static OnceLock<Regex>, pat: &str) -> &'static Regex {
    re.get_or_init(|| Regex::new(pat).unwrap_or_else(|_| Regex::new("a^").expect("static regex")))
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ParsedTransaction {
    pub id: String,
    pub date_epoch_millis: i64,
    pub amount_paise: i64,
    pub is_credit: bool,
    pub detected_kind: String,
    pub merchant: String,
    pub description: String,
    pub suggested_category: String,
    pub payment_method: String,
    #[serde(default)]
    pub reference_id: String,
    pub source: String,
    pub confidence_score: f64,
    #[serde(default)]
    pub uncertain_fields: Vec<String>,
    #[serde(default = "default_pending")]
    pub status: String,
    #[serde(default)]
    pub duplicate_of_entry_id: Option<String>,
    #[serde(default)]
    pub duplicate_reason: Option<String>,
    #[serde(default)]
    pub raw_snippet: String,
    #[serde(default = "default_true")]
    pub selected: bool,
}

fn default_pending() -> String {
    "PENDING".to_string()
}
fn default_true() -> bool {
    true
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct DocumentParseResult {
    pub source: String,
    pub transactions: Vec<ParsedTransaction>,
    pub warnings: Vec<String>,
    pub detected_bank_or_app: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ReconciliationSummary {
    pub items: Vec<ParsedTransaction>,
    pub unique_count: usize,
    pub duplicate_count: usize,
    pub uncertain_count: usize,
    pub reconciled_pair_count: usize,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct NaturalLanguageTxDraft {
    pub kind: String,
    pub amount_paise: i64,
    pub merchant: String,
    pub category: String,
    pub payment_method: String,
    pub date_iso: String,
    pub raw_query: String,
    pub confidence: f64,
}

fn parse_month_name(s: &str) -> Option<u32> {
    match s.to_ascii_lowercase().as_str() {
        "jan" | "january" => Some(1),
        "feb" | "february" => Some(2),
        "mar" | "march" => Some(3),
        "apr" | "april" => Some(4),
        "may" => Some(5),
        "jun" | "june" => Some(6),
        "jul" | "july" => Some(7),
        "aug" | "august" => Some(8),
        "sep" | "september" => Some(9),
        "oct" | "october" => Some(10),
        "nov" | "november" => Some(11),
        "dec" | "december" => Some(12),
        _ => None,
    }
}

fn valid_date(y: i64, m: u32, d: u32) -> Option<(i64, u32, u32)> {
    let fy = if y < 100 { y + 2000 } else { y };
    if !(1995..=2040).contains(&fy) || !(1..=12).contains(&m) {
        return None;
    }
    if d < 1 || d > days_in_month(fy, m) {
        return None;
    }
    Some((fy, m, d))
}

pub fn parse_indian_date(raw: &str) -> Option<(i64, u32, u32)> {
    static PREFIX_RE: OnceLock<Regex> = OnceLock::new();
    static TIME_RE: OnceLock<Regex> = OnceLock::new();
    static DMY_RE: OnceLock<Regex> = OnceLock::new();
    static YMD_RE: OnceLock<Regex> = OnceLock::new();
    static DMONY_RE: OnceLock<Regex> = OnceLock::new();
    static MONDY_RE: OnceLock<Regex> = OnceLock::new();

    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return None;
    }
    let c1 = compile(&PREFIX_RE, r"(?i)(on|date|txn|at)\s*[:\-]\s*").replace_all(trimmed, "");
    let cleaned = compile(&TIME_RE, r"(?i)\s+\d{1,2}:\d{2}(:\d{2})?(\s*(am|pm))?.*$")
        .replace(&c1, "")
        .trim()
        .to_string();

    if let Ok(serial) = cleaned.parse::<f64>()
        && (30_000.0..=65_000.0).contains(&serial)
    {
        return Some(civil_from_days(
            days_from_civil(1899, 12, 30) + serial as i64,
        ));
    }
    if let Some(c) =
        compile(&DMY_RE, r"^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2}|\d{4})$").captures(&cleaned)
    {
        let d = c[1].parse().ok()?;
        let m = c[2].parse().ok()?;
        let y = c[3].parse().ok()?;
        if let Some(dt) = valid_date(y, m, d) {
            return Some(dt);
        }
    }
    if let Some(c) = compile(&YMD_RE, r"^(\d{4})[/\-](\d{1,2})[/\-](\d{1,2})$").captures(&cleaned) {
        let y = c[1].parse().ok()?;
        let m = c[2].parse().ok()?;
        let d = c[3].parse().ok()?;
        if let Some(dt) = valid_date(y, m, d) {
            return Some(dt);
        }
    }
    if let Some(c) = compile(
        &DMONY_RE,
        r"^(\d{1,2})[\s\-]([A-Za-z]+),?[\s\-](\d{2}|\d{4})$",
    )
    .captures(&cleaned)
    {
        let d = c[1].parse().ok()?;
        let m = parse_month_name(&c[2])?;
        let y = c[3].parse().ok()?;
        if let Some(dt) = valid_date(y, m, d) {
            return Some(dt);
        }
    }
    if let Some(c) = compile(&MONDY_RE, r"^([A-Za-z]+)\s+(\d{1,2}),\s+(\d{4})$").captures(&cleaned)
    {
        let m = parse_month_name(&c[1])?;
        let d = c[2].parse().ok()?;
        let y = c[3].parse().ok()?;
        if let Some(dt) = valid_date(y, m, d) {
            return Some(dt);
        }
    }
    None
}

pub fn extract_first_date(text: &str) -> Option<(i64, u32, u32)> {
    static R1: OnceLock<Regex> = OnceLock::new();
    static R2: OnceLock<Regex> = OnceLock::new();
    static R3: OnceLock<Regex> = OnceLock::new();
    static R4: OnceLock<Regex> = OnceLock::new();
    let res = [
        compile(&R1, r"\b\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}\b"),
        compile(&R2, r"\b\d{4}[/\-]\d{1,2}[/\-]\d{1,2}\b"),
        compile(&R3, r"\b\d{1,2}[\s\-][A-Za-z]{3,9},?[\s\-]\d{2,4}\b"),
        compile(&R4, r"\b[A-Za-z]{3,9}\s+\d{1,2},\s+\d{4}\b"),
    ];
    for re in res {
        for m in re.find_iter(text) {
            if let Some(dt) = parse_indian_date(m.as_str()) {
                return Some(dt);
            }
        }
    }
    None
}

pub fn parse_csv_rows(csv: &str) -> Vec<Vec<String>> {
    let chars: Vec<char> = csv.chars().collect();
    let mut rows = Vec::new();
    let mut row = Vec::new();
    let mut field = String::new();
    let mut in_quotes = false;
    let mut i = 0;
    while i < chars.len() {
        let ch = chars[i];
        if ch == '"' {
            if in_quotes && i + 1 < chars.len() && chars[i + 1] == '"' {
                field.push('"');
                i += 1;
            } else {
                in_quotes = !in_quotes;
            }
        } else if ch == ',' && !in_quotes {
            row.push(field.trim().to_string());
            field.clear();
        } else if (ch == '\n' || ch == '\r') && !in_quotes {
            if ch == '\r' && i + 1 < chars.len() && chars[i + 1] == '\n' {
                i += 1;
            }
            row.push(field.trim().to_string());
            field.clear();
            if row.iter().any(|s| !s.is_empty()) {
                rows.push(std::mem::take(&mut row));
            } else {
                row.clear();
            }
        } else {
            field.push(ch);
        }
        i += 1;
    }
    if !field.is_empty() || !row.is_empty() {
        row.push(field.trim().to_string());
        if row.iter().any(|s| !s.is_empty()) {
            rows.push(row);
        }
    }
    rows
}

fn detect_bank_name(text: &str) -> &'static str {
    let l = text.to_lowercase();
    if l.contains("hdfc") {
        "HDFC Bank"
    } else if l.contains("icici") {
        "ICICI Bank"
    } else if l.contains("state bank") || l.contains("sbi") {
        "State Bank of India"
    } else if l.contains("axis") {
        "Axis Bank"
    } else if l.contains("kotak") {
        "Kotak Mahindra Bank"
    } else if l.contains("punjab national") || l.contains("pnb") {
        "Punjab National Bank"
    } else if l.contains("bank of baroda") || l.contains("bob") {
        "Bank of Baroda"
    } else if l.contains("yes bank") {
        "Yes Bank"
    } else if l.contains("idfc") {
        "IDFC First Bank"
    } else if l.contains("indusind") {
        "IndusInd Bank"
    } else {
        ""
    }
}

fn detect_payment_method(desc: &str) -> &'static str {
    let l = desc.to_lowercase();
    if l.contains("upi") || l.contains("@ok") || l.contains("@ybl") || l.contains("@ibl") {
        "UPI"
    } else if l.contains("neft") {
        "NEFT"
    } else if l.contains("imps") {
        "IMPS"
    } else if l.contains("rtgs") {
        "RTGS"
    } else if l.contains("atm")
        || l.contains("cwdr")
        || l.contains("cash wdl")
        || l.contains("cash deposit")
    {
        "CASH"
    } else if l.contains("nach")
        || l.contains("ecs")
        || l.contains("auto debit")
        || l.contains("autopay")
    {
        "AUTO_DEBIT"
    } else if l.contains("credit card") || l.contains("cc ") {
        "CARD_CREDIT"
    } else if l.contains("pos") || l.contains("debit card") {
        "CARD_DEBIT"
    } else if l.contains("chq") || l.contains("cheque") {
        "CHEQUE"
    } else if l.contains("paytm") || l.contains("wallet") {
        "WALLET"
    } else {
        "NET_BANKING"
    }
}

fn extract_utr(desc: &str) -> String {
    static R1: OnceLock<Regex> = OnceLock::new();
    static R2: OnceLock<Regex> = OnceLock::new();
    static R3: OnceLock<Regex> = OnceLock::new();
    for re in [
        compile(
            &R1,
            r"(?i)(?:utr|rrn|ref(?:erence)?(?:\s*no)?|upi\s*(?:ref|txn\s*id))\s*[:\-#/ ]*([A-Za-z0-9]{8,24})",
        ),
        compile(&R2, r"UPI/\d{9,14}"),
        compile(&R3, r"\b\d{12}\b"),
    ] {
        if let Some(c) = re.captures(desc) {
            let v = c
                .get(1)
                .filter(|m| !m.as_str().trim().is_empty())
                .map(|m| m.as_str())
                .unwrap_or_else(|| c.get(0).map(|m| m.as_str()).unwrap_or(""));
            return v.strip_prefix("UPI/").unwrap_or(v).to_string();
        }
    }
    String::new()
}

fn extract_clean_merchant(desc: &str) -> String {
    static DIG: OnceLock<Regex> = OnceLock::new();
    static KW: OnceLock<Regex> = OnceLock::new();
    static NUM: OnceLock<Regex> = OnceLock::new();
    static WS: OnceLock<Regex> = OnceLock::new();
    if desc.as_bytes().len() >= 3 && desc.as_bytes()[..3].eq_ignore_ascii_case(b"upi") {
        let parts: Vec<&str> = desc.split(['/', '-', '|']).collect();
        if parts.len() >= 3 {
            for p in parts {
                let t = p.trim();
                let u = t.encode_utf16().count();
                if (3..=32).contains(&u)
                    && !t.eq_ignore_ascii_case("upi")
                    && !t.eq_ignore_ascii_case("dr")
                    && !t.eq_ignore_ascii_case("cr")
                    && !compile(&DIG, r"^\d+$").is_match(t)
                    && !t.contains('@')
                {
                    return t.to_string();
                }
            }
        }
    }
    let s1 = compile(
        &KW,
        r"(?i)\b(upi|imps|neft|rtgs|pos|p2m|p2a|dr|cr|ref|utr|txn|payment)\b",
    )
    .replace_all(desc, " ");
    let s2 = compile(&NUM, r"\b\d{8,}\b").replace_all(&s1, " ");
    let s3 = compile(&WS, r"\s+").replace_all(&s2, " ");
    take_utf16(s3.trim(), 40)
}

struct ColumnMap {
    date_idx: usize,
    desc_idx: usize,
    ref_idx: Option<usize>,
    debit_idx: Option<usize>,
    credit_idx: Option<usize>,
    amount_idx: Option<usize>,
    type_idx: Option<usize>,
}

fn detect_columns(row: &[String]) -> Option<ColumnMap> {
    static NA: OnceLock<Regex> = OnceLock::new();
    let na = compile(&NA, r"[^a-z0-9 ]");
    let norm: Vec<String> = row
        .iter()
        .map(|s| na.replace_all(s.to_lowercase().trim(), " ").into_owned())
        .collect();
    let date_idx = norm
        .iter()
        .position(|s| s.contains("date") && !s.contains("value"))
        .or_else(|| norm.iter().position(|s| s.contains("date")))?;
    let desc_idx = norm.iter().position(|s| {
        s.contains("narration")
            || s.contains("description")
            || s.contains("particular")
            || s.contains("remark")
            || s.contains("details")
            || s.contains("merchant")
    })?;
    let ref_idx = norm.iter().position(|s| {
        s.contains("ref")
            || s.contains("utr")
            || s.contains("chq")
            || s.contains("cheque")
            || s.contains("txn id")
    });
    let debit_idx = norm.iter().position(|s| {
        s.contains("debit") || s.contains("withdrawal") || s == "dr" || s.contains("paid out")
    });
    let credit_idx = norm.iter().position(|s| {
        s.contains("credit") || s.contains("deposit") || s == "cr" || s.contains("paid in")
    });
    let amount_idx = norm.iter().position(|s| {
        s == "amount"
            || s.contains("transaction amount")
            || s.contains("txn amount")
            || s.contains("inr")
    });
    let type_idx = norm
        .iter()
        .position(|s| s.contains("type") || s == "dr cr" || s == "cr dr" || s == "d c");
    if debit_idx.is_none() && credit_idx.is_none() && amount_idx.is_none() {
        return None;
    }
    Some(ColumnMap {
        date_idx,
        desc_idx,
        ref_idx,
        debit_idx,
        credit_idx,
        amount_idx,
        type_idx,
    })
}

pub fn parse_tabular_rows(
    rows: &[Vec<String>],
    source: &str,
    learned: &BTreeMap<String, String>,
) -> DocumentParseResult {
    let blob = rows
        .iter()
        .take(15)
        .flat_map(|r| r.iter().map(String::as_str))
        .collect::<Vec<_>>()
        .join(" ");
    let bank = detect_bank_name(&blob);
    let mut header = None;
    for (i, r) in rows.iter().take(30).enumerate() {
        if let Some(m) = detect_columns(r) {
            header = Some((i, m));
            break;
        }
    }
    let Some((h_idx, map)) = header else {
        return DocumentParseResult {
            source: source.to_string(),
            transactions: Vec::new(),
            warnings: vec![
                "Could not detect Date/Amount/Narration columns in the statement.".to_string(),
            ],
            detected_bank_or_app: bank.to_string(),
        };
    };

    let mut txs = Vec::new();
    let mut skipped = 0usize;
    for row in &rows[h_idx + 1..] {
        if row.iter().all(|s| s.trim().is_empty()) {
            continue;
        }
        let Some((y, m, d)) =
            parse_indian_date(row.get(map.date_idx).map(String::as_str).unwrap_or(""))
        else {
            skipped += 1;
            continue;
        };
        let raw_desc = row.get(map.desc_idx).map(|s| s.trim()).unwrap_or("");
        if raw_desc.eq_ignore_ascii_case("opening balance")
            || raw_desc.eq_ignore_ascii_case("closing balance")
        {
            continue;
        }
        let safe_desc =
            inspect_and_redact(&sanitize_untrusted_document(raw_desc, 500).sanitized_text)
                .redacted_text;
        let amount_dir = if map.debit_idx.is_some() || map.credit_idx.is_some() {
            let dr = map
                .debit_idx
                .and_then(|i| row.get(i))
                .and_then(|s| parse_money_paise(s))
                .map(i64::wrapping_abs);
            let cr = map
                .credit_idx
                .and_then(|i| row.get(i))
                .and_then(|s| parse_money_paise(s))
                .map(i64::wrapping_abs);
            if let Some(v) = dr
                && v > 0
            {
                Some((v, false))
            } else if let Some(v) = cr
                && v > 0
            {
                Some((v, true))
            } else {
                None
            }
        } else {
            map.amount_idx.and_then(|i| row.get(i)).and_then(|raw_amt| {
                let p = parse_money_paise(raw_amt)?;
                let rb = raw_amt.trim().as_bytes();
                let ts = map
                    .type_idx
                    .and_then(|i| row.get(i))
                    .map(|s| s.to_lowercase())
                    .unwrap_or_default();
                let is_cr = (rb.len() >= 2 && rb[rb.len() - 2..].eq_ignore_ascii_case(b"cr"))
                    || ts.contains("cr")
                    || ts.trim() == "c"
                    || ts.contains("credit");
                Some((p.wrapping_abs(), is_cr))
            })
        };
        let Some((amount, is_credit)) = amount_dir else {
            skipped += 1;
            continue;
        };
        if amount <= 0 {
            skipped += 1;
            continue;
        }
        let merchant = extract_clean_merchant(&safe_desc);
        let ref_id = map
            .ref_idx
            .and_then(|i| row.get(i))
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| extract_utr(&safe_desc));
        let pred = categorize(&safe_desc, is_credit, learned);
        let mut uncertain = Vec::new();
        if pred.confidence < 0.6 {
            uncertain.push("category".to_string());
        }
        if merchant.encode_utf16().count() < 2 {
            uncertain.push("merchant".to_string());
        }
        let conf = (0.45
            + if !ref_id.is_empty() { 0.2 } else { 0.05 }
            + if merchant.encode_utf16().count() >= 3 {
                0.15
            } else {
                0.0
            }
            + pred.confidence * 0.2)
            .clamp(0.35, 0.99);
        let date_ms = local_date_start_millis_ist(y, m, d).unwrap_or(0);
        txs.push(ParsedTransaction {
            id: format!("tx_{}", txs.len()),
            date_epoch_millis: date_ms,
            amount_paise: amount,
            is_credit,
            detected_kind: detect_transaction_kind(&safe_desc, is_credit).to_string(),
            merchant: if merchant.is_empty() {
                take_utf16(&safe_desc, 40)
            } else {
                merchant
            },
            description: safe_desc,
            suggested_category: pred.category,
            payment_method: detect_payment_method(raw_desc).to_string(),
            reference_id: ref_id,
            source: source.to_string(),
            confidence_score: conf,
            status: if uncertain.is_empty() {
                "PENDING"
            } else {
                "UNCERTAIN"
            }
            .to_string(),
            uncertain_fields: uncertain,
            duplicate_of_entry_id: None,
            duplicate_reason: None,
            raw_snippet: take_utf16(&row.join(" | "), 180),
            selected: true,
        });
    }
    let warnings = if skipped > 0 {
        vec![format!("Skipped {skipped} non-transaction/summary row(s).")]
    } else {
        Vec::new()
    };
    DocumentParseResult {
        source: source.to_string(),
        transactions: txs,
        warnings,
        detected_bank_or_app: bank.to_string(),
    }
}

pub fn parse_csv_statement(
    csv: &str,
    source: &str,
    learned: &BTreeMap<String, String>,
) -> DocumentParseResult {
    let clean = csv.strip_prefix('\u{FEFF}').unwrap_or(csv);
    let rows = parse_csv_rows(clean);
    if rows.is_empty() {
        return DocumentParseResult {
            source: source.to_string(),
            transactions: Vec::new(),
            warnings: vec!["File is empty.".to_string()],
            detected_bank_or_app: String::new(),
        };
    }
    parse_tabular_rows(&rows, source, learned)
}

fn unescape_pdf_str(s: &str) -> String {
    s.replace("\\(", "(")
        .replace("\\)", ")")
        .replace("\\\\", "\\")
        .replace("\\n", " ")
        .replace("\\r", " ")
        .replace("\\t", " ")
}

/// Pure-Rust PDF `/FlateDecode` text extractor with 10 MB zip-bomb protection.
pub fn extract_pdf_text(pdf_bytes: &[u8]) -> String {
    static BRK: OnceLock<Regex> = OnceLock::new();
    static TJ_LIT: OnceLock<Regex> = OnceLock::new();
    static TJ_ARR: OnceLock<Regex> = OnceLock::new();
    static INNER: OnceLock<Regex> = OnceLock::new();

    let content: String = pdf_bytes.iter().map(|&b| b as char).collect();
    let mut out = String::new();
    let mut pos = 0usize;

    while let Some(rel) = content[pos..].find("stream") {
        let stream_idx = pos + rel;
        let mut start = stream_idx + 6;
        if pdf_bytes.get(start) == Some(&b'\r') {
            start += 1;
        }
        if pdf_bytes.get(start) == Some(&b'\n') {
            start += 1;
        }
        let Some(end_rel) = content[start..].find("endstream") else {
            break;
        };
        let mut end = start + end_rel;
        while end > start && (pdf_bytes[end - 1] == b'\n' || pdf_bytes[end - 1] == b'\r') {
            end -= 1;
        }
        let dict_start = stream_idx.saturating_sub(300);
        let dict = &content[dict_start..stream_idx];
        let slice = &pdf_bytes[start..end];
        let decoded = if dict.contains("FlateDecode") {
            let mut dec = ZlibDecoder::new(slice).take(MAX_PDF_INFLATE_BYTES);
            let mut buf = Vec::new();
            if dec.read_to_end(&mut buf).is_ok() {
                buf.into_iter().map(|b| b as char).collect::<String>()
            } else {
                String::new()
            }
        } else {
            slice.iter().map(|&b| b as char).collect::<String>()
        };

        if decoded.contains("BT") || decoded.contains("Tj") || decoded.contains("TJ") {
            for chunk in compile(&BRK, r"(Td|TD|T\*|Tm)").split(&decoded) {
                let mut line = String::new();
                for c in
                    compile(&TJ_LIT, r"\(([^()\\]*(?:\\.[^()\\]*)*)\)\s*Tj").captures_iter(chunk)
                {
                    line.push_str(&unescape_pdf_str(&c[1]));
                    line.push(' ');
                }
                for c in compile(&TJ_ARR, r"(?s)\[(.*?)\]\s*TJ").captures_iter(chunk) {
                    for inner in
                        compile(&INNER, r"\(([^()\\]*(?:\\.[^()\\]*)*)\)").captures_iter(&c[1])
                    {
                        line.push_str(&unescape_pdf_str(&inner[1]));
                    }
                    line.push(' ');
                }
                let trimmed = line.split_whitespace().collect::<Vec<_>>().join(" ");
                if !trimmed.is_empty() {
                    out.push_str(&trimmed);
                    out.push('\n');
                }
            }
        }
        pos = start + end_rel + 9;
    }
    out
}

pub fn parse_pdf_statement(
    pdf_bytes: &[u8],
    learned: &BTreeMap<String, String>,
) -> DocumentParseResult {
    static AMT_RE: OnceLock<Regex> = OnceLock::new();
    static CR_RE: OnceLock<Regex> = OnceLock::new();
    static DR_RE: OnceLock<Regex> = OnceLock::new();

    let text = extract_pdf_text(pdf_bytes);
    if text.trim().is_empty() {
        return DocumentParseResult {
            source: "PDF".to_string(),
            transactions: Vec::new(),
            warnings: vec!["No embedded text layer found. This may be a scanned/encrypted PDF — try OCR scan mode.".to_string()],
            detected_bank_or_app: String::new(),
        };
    }

    let bank = detect_bank_name(&take_utf16(&text, 1000));
    let amt_re = compile(
        &AMT_RE,
        r"(?:₹|Rs\.?|INR)?\s*([\d,]+\.\d{2})(?:\s*(CR|DR|Cr|Dr))?",
    );
    let cr_re = compile(
        &CR_RE,
        r"(?i)\b(cr|credit|credited|deposit|salary|refund)\b",
    );
    let dr_re = compile(&DR_RE, r"(?i)\b(dr|debit|debited|paid|withdrawal)\b");
    let mut txs = Vec::new();

    for line in text.lines().map(str::trim).filter(|l| l.len() >= 8) {
        let Some((y, m, d)) = extract_first_date(line) else {
            continue;
        };
        let amts: Vec<_> = amt_re.captures_iter(line).collect();
        if amts.is_empty() {
            continue;
        }
        let safe_line = inspect_and_redact(&sanitize_untrusted_document(line, 500).sanitized_text)
            .redacted_text;
        let is_credit = cr_re.is_match(&safe_line) && !dr_re.is_match(&safe_line);
        let picked = if amts.len() >= 2 {
            &amts[amts.len() - 2]
        } else {
            &amts[amts.len() - 1]
        };
        let Some(amount) = parse_money_paise(&picked[1]).filter(|&v| v > 0) else {
            continue;
        };
        let merchant = extract_clean_merchant(&safe_line);
        let ref_id = extract_utr(&safe_line);
        let pred = categorize(&safe_line, is_credit, learned);
        let mut uncertain = Vec::new();
        if amts.len() >= 2 {
            uncertain.push("amount".to_string());
        }
        if pred.confidence < 0.6 {
            uncertain.push("category".to_string());
        }
        let date_ms = local_date_start_millis_ist(y, m, d).unwrap_or(0);
        txs.push(ParsedTransaction {
            id: format!("tx_{}", txs.len()),
            date_epoch_millis: date_ms,
            amount_paise: amount,
            is_credit,
            detected_kind: detect_transaction_kind(&safe_line, is_credit).to_string(),
            merchant: if merchant.is_empty() {
                "Bank Entry".to_string()
            } else {
                merchant
            },
            description: safe_line.clone(),
            suggested_category: pred.category,
            payment_method: detect_payment_method(&safe_line).to_string(),
            reference_id: ref_id,
            source: "PDF".to_string(),
            confidence_score: if uncertain.is_empty() { 0.84 } else { 0.62 },
            status: if uncertain.is_empty() {
                "PENDING"
            } else {
                "UNCERTAIN"
            }
            .to_string(),
            uncertain_fields: uncertain,
            duplicate_of_entry_id: None,
            duplicate_reason: None,
            raw_snippet: take_utf16(&safe_line, 180),
            selected: true,
        });
    }
    let warnings = if txs.is_empty() {
        vec!["Text extracted, but no structured transaction lines matched. Try CSV/XLSX or OCR scan.".to_string()]
    } else {
        Vec::new()
    };
    DocumentParseResult {
        source: "PDF".to_string(),
        transactions: txs,
        warnings,
        detected_bank_or_app: bank.to_string(),
    }
}

fn col_ref_to_idx(r: &str) -> Option<usize> {
    let letters: String = r.chars().take_while(|c| c.is_ascii_alphabetic()).collect();
    if letters.is_empty() {
        return None;
    }
    let mut idx = 0usize;
    for b in letters.bytes() {
        idx = idx * 26 + usize::from(b.to_ascii_uppercase() - b'A' + 1);
    }
    Some(idx - 1)
}

fn parse_xlsx_shared_strings(xml: &[u8]) -> Vec<String> {
    let mut reader = Reader::from_reader(xml);
    reader.config_mut().trim_text(false);
    let mut strings = Vec::new();
    let mut in_si = false;
    let mut in_t = false;
    let mut current = String::new();
    let mut buf = Vec::new();
    while let Ok(ev) = reader.read_event_into(&mut buf) {
        match ev {
            Event::Start(e) if e.local_name().as_ref() == b"si" => {
                in_si = true;
                current.clear();
            }
            Event::Start(e) if in_si && e.local_name().as_ref() == b"t" => in_t = true,
            Event::Text(t) if in_t => {
                if let Ok(s) = t.unescape() {
                    current.push_str(&s);
                }
            }
            Event::End(e) if e.local_name().as_ref() == b"t" => in_t = false,
            Event::End(e) if e.local_name().as_ref() == b"si" => {
                in_si = false;
                strings.push(std::mem::take(&mut current));
            }
            Event::Eof => break,
            _ => {}
        }
        buf.clear();
    }
    strings
}

fn parse_xlsx_sheet_rows(xml: &[u8], shared: &[String]) -> Vec<Vec<String>> {
    let mut reader = Reader::from_reader(xml);
    reader.config_mut().trim_text(true);
    let mut rows = Vec::new();
    let mut row_cells: BTreeMap<usize, String> = BTreeMap::new();
    let mut in_row = false;
    let mut cur_col = 0usize;
    let mut cur_type = String::new();
    let mut in_v = false;
    let mut in_t = false;
    let mut val = String::new();
    let mut cell_seq = 0usize;
    let mut buf = Vec::new();

    while let Ok(ev) = reader.read_event_into(&mut buf) {
        match ev {
            Event::Start(e) if e.local_name().as_ref() == b"row" => {
                in_row = true;
                row_cells.clear();
                cell_seq = 0;
            }
            Event::Start(e) if in_row && e.local_name().as_ref() == b"c" => {
                cur_col = cell_seq;
                cur_type.clear();
                val.clear();
                for attr in e.attributes().flatten() {
                    match attr.key.local_name().as_ref() {
                        b"r" => {
                            if let Ok(s) = std::str::from_utf8(&attr.value)
                                && let Some(i) = col_ref_to_idx(s)
                            {
                                cur_col = i;
                            }
                        }
                        b"t" => {
                            if let Ok(s) = std::str::from_utf8(&attr.value) {
                                cur_type = s.to_string();
                            }
                        }
                        _ => {}
                    }
                }
                cell_seq += 1;
            }
            Event::Start(e) if in_row && e.local_name().as_ref() == b"v" => in_v = true,
            Event::Start(e) if in_row && e.local_name().as_ref() == b"t" => in_t = true,
            Event::Text(t) if in_v || in_t => {
                if let Ok(s) = t.unescape() {
                    val.push_str(&s);
                }
            }
            Event::End(e) if e.local_name().as_ref() == b"v" => in_v = false,
            Event::End(e) if e.local_name().as_ref() == b"t" => in_t = false,
            Event::End(e) if in_row && e.local_name().as_ref() == b"c" => {
                let resolved = if cur_type == "s" {
                    val.trim()
                        .parse::<usize>()
                        .ok()
                        .and_then(|i| shared.get(i).cloned())
                        .unwrap_or_default()
                } else {
                    val.clone()
                };
                row_cells.insert(cur_col, resolved.trim().to_string());
            }
            Event::End(e) if e.local_name().as_ref() == b"row" => {
                in_row = false;
                if let Some((&max_c, _)) = row_cells.iter().next_back() {
                    let line: Vec<String> = (0..=max_c)
                        .map(|i| row_cells.get(&i).cloned().unwrap_or_default())
                        .collect();
                    if line.iter().any(|s| !s.is_empty()) {
                        rows.push(line);
                    }
                }
            }
            Event::Eof => break,
            _ => {}
        }
        buf.clear();
    }
    rows
}

/// Pure-Rust OpenXML `.xlsx` bank statement parser (zero external XML DOM / XXE immune).
pub fn parse_xlsx_statement(
    xlsx_bytes: &[u8],
    learned: &BTreeMap<String, String>,
) -> Result<DocumentParseResult, String> {
    let mut archive = ZipArchive::new(Cursor::new(xlsx_bytes))
        .map_err(|e| format!("Invalid .xlsx archive: {e}"))?;
    let mut shared_xml = None;
    let mut first_sheet_name: Option<String> = None;

    for i in 0..archive.len() {
        let f = archive
            .by_index(i)
            .map_err(|e| format!("XLSX entry error: {e}"))?;
        let name = f.name().to_string();
        if name == "xl/sharedStrings.xml" {
            let mut buf = Vec::new();
            f.take(MAX_XLSX_ENTRY_BYTES)
                .read_to_end(&mut buf)
                .map_err(|e| e.to_string())?;
            shared_xml = Some(buf);
        } else if name.starts_with("xl/worksheets/sheet") && name.ends_with(".xml") {
            if first_sheet_name.as_ref().is_none_or(|cur| name < *cur) {
                first_sheet_name = Some(name);
            }
        }
    }
    let Some(sheet_name) = first_sheet_name else {
        return Ok(DocumentParseResult {
            source: "EXCEL_XLSX".to_string(),
            transactions: Vec::new(),
            warnings: vec!["No worksheet found inside .xlsx archive.".to_string()],
            detected_bank_or_app: String::new(),
        });
    };
    let mut sheet_xml = Vec::new();
    archive
        .by_name(&sheet_name)
        .map_err(|e| e.to_string())?
        .take(MAX_XLSX_ENTRY_BYTES)
        .read_to_end(&mut sheet_xml)
        .map_err(|e| e.to_string())?;
    let shared = shared_xml
        .map(|b| parse_xlsx_shared_strings(&b))
        .unwrap_or_default();
    let rows = parse_xlsx_sheet_rows(&sheet_xml, &shared);
    Ok(parse_tabular_rows(&rows, "EXCEL_XLSX", learned))
}

pub fn detect_ocr_source(text: &str) -> &'static str {
    let l = text.to_lowercase();
    if l.contains("google pay")
        || l.contains("google transaction id")
        || l.contains("gpay")
        || l.contains("@ok")
    {
        "GPAY_SCREENSHOT"
    } else if l.contains("phonepe")
        || l.contains("utr:")
        || (l.contains("debited from") && l.contains("transaction successful"))
    {
        "PHONEPE_SCREENSHOT"
    } else if l.contains("paytm") || (l.contains("order id") && l.contains("upi ref")) {
        "PAYTM_SCREENSHOT"
    } else if l.contains("gstin")
        || l.contains("tax invoice")
        || l.contains("grand total")
        || l.contains("subtotal")
        || l.contains("cgst")
        || l.contains("sgst")
        || l.contains("bill no")
    {
        "BILL_PHOTO"
    } else if l.contains("a/c")
        || l.contains("acct")
        || l.contains("debited by")
        || l.contains("credited with")
    {
        "SMS_TEXT"
    } else {
        "BILL_PHOTO"
    }
}

pub fn parse_upi_receipt_ocr(
    raw_text: &str,
    source_hint: Option<&str>,
    learned: &BTreeMap<String, String>,
    fallback_date_iso: &str,
) -> Result<DocumentParseResult, String> {
    static TOT_RE: OnceLock<Regex> = OnceLock::new();
    static CURR_RE: OnceLock<Regex> = OnceLock::new();
    static FB_RE: OnceLock<Regex> = OnceLock::new();
    static CR_RE: OnceLock<Regex> = OnceLock::new();
    static DR_RE: OnceLock<Regex> = OnceLock::new();

    let safe = inspect_and_redact(&sanitize_untrusted_document(raw_text, 12_000).sanitized_text)
        .redacted_text;
    let src = source_hint
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| detect_ocr_source(&safe));
    if safe.trim().is_empty() {
        return Ok(DocumentParseResult {
            source: src.to_string(),
            transactions: Vec::new(),
            warnings: vec!["No readable text detected.".to_string()],
            detected_bank_or_app: String::new(),
        });
    }
    let amt_opt = if src == "BILL_PHOTO" {
        compile(&TOT_RE, r"(?i)(?:grand\s*total|net\s*payable|amount\s*payable|total\s*amount|invoice\s*total|total)\s*[:\-=₹rs.\s]*([\d,]+(?:\.\d{1,2})?)")
            .captures_iter(&safe)
            .filter_map(|c| parse_money_paise(&c[1]))
            .filter(|&v| v > 0)
            .max()
    } else {
        None
    }
    .or_else(|| {
        let vals: Vec<i64> = compile(&CURR_RE, r"(?i)(?:₹|Rs\.?|INR)\s*([\d,]+(?:\.\d{1,2})?)")
            .captures_iter(&safe)
            .filter_map(|c| parse_money_paise(&c[1]))
            .filter(|&v| (100..=10_000_000_000).contains(&v))
            .collect();
        if src == "BILL_PHOTO" { vals.into_iter().max() } else { vals.into_iter().next() }
    })
    .or_else(|| {
        compile(&FB_RE, r"(?m)^\s*([\d,]+\.\d{2})\s*$")
            .captures_iter(&safe)
            .filter_map(|c| parse_money_paise(&c[1]))
            .filter(|&v| v > 0)
            .max()
    });

    let Some(amount) = amt_opt else {
        return Ok(DocumentParseResult {
            source: src.to_string(),
            transactions: Vec::new(),
            warnings: vec!["Could not confidently detect a transaction amount.".to_string()],
            detected_bank_or_app: src.to_string(),
        });
    };

    let is_credit = compile(&CR_RE, r"(?i)\b(received from|credited|money received|payment received|refund received|deposited)\b").is_match(&safe)
        && !compile(&DR_RE, r"(?i)\b(paid to|sent to|debited from|payment to|grand total|total payable|net amount)\b").is_match(&safe);
    let fb = crate::common::parse_iso_date(fallback_date_iso)?;
    let (y, m, d) = extract_first_date(&safe).unwrap_or(fb);
    let lines: Vec<String> = safe
        .lines()
        .map(|l| l.trim().to_string())
        .filter(|l| !l.is_empty())
        .collect();
    let merchant = lines
        .iter()
        .find(|l| l.len() >= 3 && !l.contains('₹') && !l.to_lowercase().contains("tax invoice"))
        .map(|l| take_utf16(l, 42))
        .unwrap_or_else(|| "Unknown Merchant".to_string());
    let pred = categorize(
        &format!(
            "{merchant} {}",
            lines.iter().take(5).cloned().collect::<Vec<_>>().join(" ")
        ),
        is_credit,
        learned,
    );
    let ref_id = extract_utr(&safe);
    let pm = if src.ends_with("SCREENSHOT") {
        "UPI"
    } else {
        detect_payment_method(&safe)
    };

    Ok(DocumentParseResult {
        source: src.to_string(),
        detected_bank_or_app: src.to_string(),
        warnings: Vec::new(),
        transactions: vec![ParsedTransaction {
            id: "tx_0".to_string(),
            date_epoch_millis: local_date_start_millis_ist(y, m, d).unwrap_or(0),
            amount_paise: amount,
            is_credit,
            detected_kind: detect_transaction_kind(&format!("{merchant} {safe}"), is_credit)
                .to_string(),
            merchant: merchant.clone(),
            description: format!("Imported from {src}: {merchant}"),
            suggested_category: pred.category,
            payment_method: pm.to_string(),
            reference_id: ref_id,
            source: src.to_string(),
            confidence_score: pred.confidence,
            uncertain_fields: Vec::new(),
            status: "PENDING".to_string(),
            duplicate_of_entry_id: None,
            duplicate_reason: None,
            raw_snippet: take_utf16(&safe.replace('\n', " "), 200),
            selected: true,
        }],
    })
}

fn tokenize_merchant(raw: &str) -> HashSet<String> {
    static NA: OnceLock<Regex> = OnceLock::new();
    let lower = raw.to_lowercase();
    let cleaned = compile(&NA, r"[^a-z0-9 ]").replace_all(&lower, " ");
    let stops = ["upi", "paid", "to", "from", "the", "pvt", "ltd", "india"];
    cleaned
        .split_whitespace()
        .filter(|t| t.len() >= 2 && !stops.contains(t))
        .map(str::to_string)
        .collect()
}

pub fn merchant_similarity(a: &str, b: &str) -> f64 {
    let ta = tokenize_merchant(a);
    let tb = tokenize_merchant(b);
    if ta.is_empty() || tb.is_empty() {
        return 0.0;
    }
    let inter = ta.intersection(&tb).count() as f64;
    let union = ta.union(&tb).count() as f64;
    if union > 0.0 { inter / union } else { 0.0 }
}

pub fn reconcile_against_ledger(
    candidates: Vec<ParsedTransaction>,
    existing: &[JournalEntry],
) -> ReconciliationSummary {
    let active: Vec<&JournalEntry> = existing.iter().filter(|e| !e.is_deleted).collect();
    let mut seen: Vec<ParsedTransaction> = Vec::new();
    let mut dup_count = 0usize;
    let mut uncertain_count = 0usize;
    let mut reconciled_count = 0usize;
    let mut out = Vec::with_capacity(candidates.len());

    for mut item in candidates {
        if item.reference_id.len() >= 6
            && let Some(e) = active.iter().find(|e| {
                !e.reference_id.is_empty()
                    && e.reference_id.eq_ignore_ascii_case(&item.reference_id)
            })
        {
            dup_count += 1;
            reconciled_count += 1;
            item.status = "DUPLICATE_FLAGGED".to_string();
            item.duplicate_of_entry_id = Some(e.id.clone());
            item.duplicate_reason = Some(format!(
                "Exact UTR/Ref match ({}) with '{}'",
                item.reference_id, e.title
            ));
            item.selected = false;
            out.push(item);
            continue;
        }
        if let Some(e) = active.iter().find(|e| {
            let m = if e.merchant.is_empty() {
                &e.title
            } else {
                &e.merchant
            };
            e.amount_paise() == item.amount_paise
                && (e.timestamp_millis - item.date_epoch_millis).abs() <= 2 * MS_PER_DAY
                && (merchant_similarity(m, &item.merchant) >= 0.45
                    || e.payment_method == item.payment_method)
        }) {
            dup_count += 1;
            reconciled_count += 1;
            item.status = "DUPLICATE_FLAGGED".to_string();
            item.duplicate_of_entry_id = Some(e.id.clone());
            item.duplicate_reason = Some(format!("Same amount & date (±2d) as '{}'", e.title));
            item.selected = false;
            out.push(item);
            continue;
        }
        if let Some(prev) = seen.iter().find(|p| {
            (item.reference_id.len() >= 6
                && p.reference_id.eq_ignore_ascii_case(&item.reference_id))
                || (p.amount_paise == item.amount_paise
                    && p.is_credit == item.is_credit
                    && (p.date_epoch_millis - item.date_epoch_millis).abs() <= MS_PER_DAY
                    && merchant_similarity(&p.merchant, &item.merchant) >= 0.6)
        }) {
            dup_count += 1;
            item.status = "DUPLICATE_FLAGGED".to_string();
            item.duplicate_of_entry_id = Some(prev.id.clone());
            item.duplicate_reason = Some("Duplicate within this import batch".to_string());
            item.selected = false;
            out.push(item);
            continue;
        }
        seen.push(item.clone());
        if !item.uncertain_fields.is_empty() || item.confidence_score < 0.7 {
            uncertain_count += 1;
            item.status = "UNCERTAIN".to_string();
        }
        out.push(item);
    }

    let unique = out.len() - dup_count;
    ReconciliationSummary {
        items: out,
        unique_count: unique,
        duplicate_count: dup_count,
        uncertain_count,
        reconciled_pair_count: reconciled_count,
    }
}

/// Deterministic Indian-English natural-language transaction draft parser.
pub fn parse_nl_transaction(
    query: &str,
    reference_date_iso: &str,
    learned: &BTreeMap<String, String>,
) -> Option<NaturalLanguageTxDraft> {
    static VERB_RE: OnceLock<Regex> = OnceLock::new();
    static AMT_CURR: OnceLock<Regex> = OnceLock::new();
    static AMT_NUM: OnceLock<Regex> = OnceLock::new();
    static ON_FOR: OnceLock<Regex> = OnceLock::new();

    let trimmed = query.trim();
    if !compile(
        &VERB_RE,
        r"(?i)^(?:please\s+)?(?:i\s+)?(spent|spend|paid|pay|bought|buy|add|log|record|received|got|earned|withdrew|withdraw|deposited|deposit)\b",
    )
    .is_match(trimmed)
    {
        return None;
    }
    let lower = trimmed.to_lowercase();
    let amt_m = compile(&AMT_CURR, r"(?i)(?:₹|rs\.?|inr)\s*([\d,]+(?:\.\d{1,2})?)")
        .captures(trimmed)
        .or_else(|| compile(&AMT_NUM, r"\b([\d,]{2,}(?:\.\d{1,2})?)\b").captures(trimmed))?;
    let amount = parse_money_paise(&amt_m[1]).filter(|&v| v > 0)?;

    let kind = if lower.contains("withdrew")
        || lower.contains("withdraw")
        || (lower.contains("atm") && lower.contains("cash"))
    {
        "CASH_WITHDRAWAL"
    } else if lower.contains("deposit") {
        "CASH_DEPOSIT"
    } else if lower.contains("credit card bill") || lower.contains("card bill") {
        "CREDIT_CARD_PAYMENT"
    } else if lower.contains("received")
        || lower.contains("earned")
        || lower.contains("salary")
        || lower.contains("got ")
    {
        "INCOME"
    } else {
        "EXPENSE"
    };

    let method = if lower.contains("cash") {
        "CASH"
    } else if lower.contains("credit card") || lower.contains("cc") {
        "CARD_CREDIT"
    } else if lower.contains("debit card") {
        "CARD_DEBIT"
    } else if lower.contains("neft") {
        "NEFT"
    } else if lower.contains("imps") {
        "IMPS"
    } else if lower.contains("bank") {
        if kind == "INCOME" { "NEFT" } else { "UPI" }
    } else if kind == "CASH_WITHDRAWAL" || kind == "CASH_DEPOSIT" {
        "CASH"
    } else {
        "UPI"
    };

    let (ry, rm, rd) = crate::common::parse_iso_date(reference_date_iso).ok()?;
    let (dy, dm, dd) = if lower.contains("yesterday") {
        civil_from_days(days_from_civil(ry, rm, rd) - 1)
    } else {
        (ry, rm, rd)
    };

    let merchant = compile(
        &ON_FOR,
        r"(?i)\b(?:on|for|at|from|to)\s+([A-Za-z0-9 &\-]{2,32}?)(?:\s+(?:using|via|with|by|in|on|today|yesterday|from|upi|cash|credit|debit|card|bank|atm)\b|$)",
    )
    .captures(trimmed)
    .map(|c| c[1].trim().to_string())
    .unwrap_or_else(|| {
        if kind == "CASH_WITHDRAWAL" { "ATM Withdrawal" }
        else if kind == "INCOME" { "Income" }
        else { "Expense" }
        .to_string()
    });
    let mut m_chars = merchant.chars();
    let cap_merchant = match m_chars.next() {
        Some(f) => format!("{}{}", f.to_uppercase(), m_chars.as_str()),
        None => "Expense".to_string(),
    };
    let pred = if kind == "CASH_WITHDRAWAL" {
        ("ATM Withdrawal".to_string(), 0.96)
    } else {
        let p = categorize(
            &format!("{cap_merchant} {trimmed}"),
            kind == "INCOME",
            learned,
        );
        (p.category, p.confidence)
    };
    let conf = (0.55
        + if amt_m[0].contains('₹') { 0.15 } else { 0.05 }
        + if cap_merchant.len() >= 3 { 0.15 } else { 0.0 }
        + pred.1 * 0.15)
        .clamp(0.45, 0.98);

    Some(NaturalLanguageTxDraft {
        kind: kind.to_string(),
        amount_paise: amount,
        merchant: cap_merchant,
        category: pred.0,
        payment_method: method.to_string(),
        date_iso: crate::common::fmt_iso_date(dy, dm, dd),
        raw_query: trimmed.to_string(),
        confidence: conf,
    })
}
