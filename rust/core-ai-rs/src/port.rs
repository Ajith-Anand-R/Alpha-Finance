//! Pure-Rust port of Alpha Finance `core/ai`
//! (`TransactionCategorizer`, `SpendingIntelligenceEngine` anomaly & recurring detectors).

#![forbid(unsafe_code)]

use regex::Regex;
use serde::Deserialize;
use serde_json::json;
use std::collections::{BTreeMap, HashMap};
use std::sync::OnceLock;

const IST_OFFSET_MS: i64 = 19_800_000;
const MS_PER_DAY: i64 = 86_400_000;

const EXPENSE_RULES: &[(&str, &[&str])] = &[
    (
        "Groceries",
        &[
            "blinkit",
            "zepto",
            "instamart",
            "bigbasket",
            "bbdaily",
            "dmart",
            "d-mart",
            "reliance smart",
            "reliance fresh",
            "more supermarket",
            "spencer",
            "jiomart",
            "nature's basket",
            "star bazaar",
            "grocery",
            "groceries",
            "supermarket",
            "kirana",
            "vegetable",
            "vegetables",
            "fruits",
            "milk",
            "dairy",
            "mother dairy",
            "amul",
            "country delight",
        ],
    ),
    (
        "Food & Dining",
        &[
            "swiggy",
            "zomato",
            "dominos",
            "domino's",
            "pizza hut",
            "mcdonalds",
            "mcdonald",
            "kfc",
            "burger king",
            "subway",
            "starbucks",
            "cafe coffee day",
            "ccd",
            "barista",
            "chai point",
            "haldiram",
            "bikanervala",
            "saravana bhavan",
            "barbeque nation",
            "restaurant",
            "cafe",
            "bakery",
            "biryani",
            "dining",
            "food",
            "eatclub",
            "box8",
            "faasos",
        ],
    ),
    (
        "Fuel & Transport",
        &[
            "uber",
            "ola",
            "rapido",
            "namma yatri",
            "blusmart",
            "indianoil",
            "indian oil",
            "iocl",
            "bharat petroleum",
            "bpcl",
            "hpcl",
            "hindustan petroleum",
            "shell",
            "petrol",
            "diesel",
            "fuel",
            "fastag",
            "metro",
            "dmrc",
            "bmrc",
            "auto",
            "cab",
            "toll",
            "parking",
            "redbus",
            "abhibus",
        ],
    ),
    (
        "Rent & Housing",
        &[
            "rent",
            "nobroker",
            "magicbricks",
            "housing.com",
            "nestaway",
            "mygate",
            "society",
            "maintenance",
            "landlord",
            "pg rent",
            "hostel",
            "deposit",
            "brokerage",
            "urban company",
            "urbanclap",
            "plumber",
            "electrician",
            "carpenter",
            "furniture",
            "ikea",
            "pepperfry",
        ],
    ),
    (
        "Utilities & Bills",
        &[
            "bescom",
            "msedcl",
            "tata power",
            "adani electricity",
            "bses",
            "tneb",
            "cesc",
            "electricity",
            "power bill",
            "water bill",
            "bwssb",
            "indane",
            "hp gas",
            "bharat gas",
            "mahanagar gas",
            "igl",
            "gas cylinder",
            "jio",
            "airtel",
            "vodafone",
            "vi ",
            "bsnl",
            "act fibernet",
            "hathway",
            "broadband",
            "wifi",
            "recharge",
            "postpaid",
            "prepaid",
            "dth",
            "tata play",
            "dish tv",
            "cred bill",
            "bharat billpay",
            "bbps",
        ],
    ),
    (
        "Healthcare",
        &[
            "apollo",
            "1mg",
            "tata 1mg",
            "pharmeasy",
            "netmeds",
            "medplus",
            "practo",
            "max hospital",
            "fortis",
            "manipal",
            "aiims",
            "narayana",
            "clinic",
            "hospital",
            "doctor",
            "pharmacy",
            "chemist",
            "medical",
            "medicine",
            "diagnostics",
            "lal path",
            "thyrocare",
            "dental",
            "opticals",
            "lenskart",
            "lab test",
            "health check",
        ],
    ),
    (
        "Shopping",
        &[
            "amazon",
            "flipkart",
            "myntra",
            "ajio",
            "nykaa",
            "meesho",
            "tatacliq",
            "croma",
            "reliance digital",
            "vijay sales",
            "decathlon",
            "zara",
            "h&m",
            "westside",
            "pantaloons",
            "shoppers stop",
            "lifestyle",
            "max fashion",
            "zudio",
            "firstcry",
            "mall",
            "apparel",
            "electronics",
            "clothing",
            "shopping",
        ],
    ),
    (
        "Entertainment",
        &[
            "bookmyshow",
            "pvr",
            "inox",
            "cinepolis",
            "movie",
            "cinema",
            "concert",
            "event",
            "gaming",
            "steam",
            "playstation",
            "xbox",
            "bowling",
            "amusement",
            "wonderla",
        ],
    ),
    (
        "Subscriptions",
        &[
            "netflix",
            "prime video",
            "amazon prime",
            "hotstar",
            "disney+",
            "jiocinema",
            "sonyliv",
            "zee5",
            "spotify",
            "youtube premium",
            "apple music",
            "icloud",
            "google one",
            "chatgpt",
            "openai",
            "microsoft 365",
            "adobe",
            "notion",
            "linkedin premium",
            "subscription",
            "membership",
        ],
    ),
    (
        "Travel",
        &[
            "irctc",
            "makemytrip",
            "mmt",
            "goibibo",
            "cleartrip",
            "yatra",
            "easemytrip",
            "ixigo",
            "indigo",
            "air india",
            "vistara",
            "akasa",
            "spicejet",
            "flight",
            "hotel",
            "oyo",
            "airbnb",
            "treebo",
            "fabhotel",
            "railway",
            "train ticket",
            "visa",
            "forex",
        ],
    ),
    (
        "Education",
        &[
            "school",
            "college",
            "university",
            "tuition",
            "coaching",
            "fees",
            "byju",
            "unacademy",
            "coursera",
            "udemy",
            "upgrad",
            "books",
            "stationery",
            "exam fee",
            "kindergarten",
        ],
    ),
    (
        "Insurance",
        &[
            "lic",
            "hdfc life",
            "icici prudential",
            "sbi life",
            "max life",
            "bajaj allianz",
            "hdfc ergo",
            "icici lombard",
            "star health",
            "care health",
            "acko",
            "digit",
            "policybazaar",
            "insurance",
            "premium",
            "term plan",
            "mediclaim",
        ],
    ),
    (
        "Personal Care",
        &[
            "salon",
            "barber",
            "haircut",
            "spa",
            "looks",
            "naturals",
            "lakme",
            "cult.fit",
            "cultfit",
            "gym",
            "fitness",
            "yoga",
            "cosmetics",
            "skincare",
            "grooming",
            "laundry",
            "dry clean",
        ],
    ),
    (
        "Family & Kids",
        &[
            "baby",
            "diaper",
            "pampers",
            "toys",
            "hamleys",
            "school bus",
            "daycare",
            "allowance",
            "parents",
            "family support",
            "home transfer",
        ],
    ),
    (
        "EMI & Interest",
        &[
            "emi",
            "loan repayment",
            "home loan",
            "car loan",
            "personal loan",
            "bajaj finserv",
            "interest charge",
            "finance charge",
            "late fee",
            "nach",
            "ecs",
        ],
    ),
    (
        "Taxes & Fees",
        &[
            "income tax",
            "gst",
            "advance tax",
            "tds",
            "challan",
            "nsdl",
            "municipal tax",
            "property tax",
            "bank charges",
            "sms charge",
            "annual fee",
            "processing fee",
            "stamp duty",
            "penalty",
            "convenience fee",
        ],
    ),
    (
        "Gifts & Charity",
        &[
            "gift",
            "donation",
            "charity",
            "temple",
            "mandir",
            "church",
            "mosque",
            "ngo",
            "giveindia",
            "ketto",
            "milaap",
            "wedding",
            "festival",
            "diwali",
            "birthday",
        ],
    ),
];

const INCOME_RULES: &[(&str, &[&str])] = &[
    (
        "Salary",
        &[
            "salary",
            "payroll",
            "stipend",
            "sal cr",
            "wages",
            "monthly pay",
            "bonus",
        ],
    ),
    (
        "Business Income",
        &[
            "invoice",
            "client payment",
            "settlement",
            "razorpay",
            "stripe",
            "payout",
            "business",
        ],
    ),
    (
        "Freelance",
        &[
            "freelance",
            "consulting",
            "retainer",
            "project fee",
            "honorarium",
        ],
    ),
    (
        "Interest",
        &[
            "interest",
            "int.pd",
            "int pd",
            "sbint",
            "fd int",
            "savings interest",
            "rd interest",
        ],
    ),
    ("Dividends", &["dividend", "div cr", "ach div"]),
    (
        "Rental Income",
        &["rent received", "tenant", "lease credit"],
    ),
    (
        "Cashback & Rewards",
        &[
            "cashback",
            "reward",
            "scratch card",
            "points redeemed",
            "supercoin",
        ],
    ),
    (
        "Refund",
        &["refund", "reversal", "rev-", "return credit", "chargeback"],
    ),
    (
        "Gift Received",
        &["gift received", "shagun", "birthday gift"],
    ),
];

const TRANSFER_KEYWORDS: &[&str] = &[
    "self transfer",
    "own account",
    "internal transfer",
    "sweep",
    "neft own",
    "imps self",
    "fund transfer to self",
    "to self",
    "wallet topup",
    "add money",
];
const ATM_KEYWORDS: &[&str] = &[
    "atm",
    "cwdr",
    "cash wdl",
    "cash withdrawal",
    "nfs/",
    "atm wdl",
    "atm cash",
    "cardless cash",
];
const CC_BILL_KEYWORDS: &[&str] = &[
    "credit card bill",
    "cc bill",
    "cred club",
    "billpay cc",
    "card payment",
    "autopay cc",
    "hdfc credit card",
    "icici credit card",
    "sbi card",
    "axis credit card",
    "amex payment",
];
const INVESTMENT_KEYWORDS: &[&str] = &[
    "zerodha",
    "groww",
    "upstox",
    "angel one",
    "kuvera",
    "coin by zerodha",
    "iccl",
    "bse star",
    "sip",
    "mutual fund",
    "ppf",
    "epf",
    "nps",
    "sovereign gold",
    "sgb",
    "fixed deposit",
    "fd create",
];

fn merchant_strip_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"(?i)(upi|paytm|gpay|phonepe|okaxis|okicici|okhdfcbank|oksbi|ybl|ibl|axl|pvt|ltd|private|limited|india)")
            .unwrap()
    })
}

fn non_alnum_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"[^a-z0-9 ]").unwrap())
}

fn ws_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"\s+").unwrap())
}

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
    id: String,
    timestamp_millis: i64,
    kind: String,
    title: String,
    #[serde(default)]
    merchant: String,
    #[serde(default = "default_upi")]
    payment_method: String,
    #[serde(default = "default_manual")]
    import_source: String,
    #[serde(default = "default_pending")]
    reconciliation_status: String,
    lines: Vec<JournalLine>,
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

impl JournalEntry {
    fn amount_paise(&self) -> i64 {
        self.lines.iter().map(|l| l.debit).sum()
    }

    fn primary_category(&self) -> String {
        for l in &self.lines {
            if !l.category.trim().is_empty() {
                return l.category.clone();
            }
        }
        kind_display_name(&self.kind).to_string()
    }
}

fn kind_display_name(kind: &str) -> &'static str {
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

fn json_err(e: impl std::fmt::Display) -> String {
    format!("kotlinx.serialization.json.internal.JsonDecodingException: {e}")
}

fn validate_line_invariants(entries: &[JournalEntry]) -> Result<(), String> {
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
            e.import_source.as_str(),
            "MANUAL"
                | "CSV"
                | "EXCEL_XLSX"
                | "PDF"
                | "GPAY_SCREENSHOT"
                | "PHONEPE_SCREENSHOT"
                | "PAYTM_SCREENSHOT"
                | "BILL_PHOTO"
                | "SMS_TEXT"
        ) {
            return Err(format!(
                "kotlinx.serialization.SerializationException: ImportSource does not contain element '{}'",
                e.import_source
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
                return Err(
                    "IllegalArgumentException: Debit/credit must be non-negative".to_string(),
                );
            }
            if l.debit > 0 && l.credit > 0 {
                return Err(
                    "IllegalArgumentException: Line cannot carry both debit and credit".to_string(),
                );
            }
            if l.debit <= 0 && l.credit <= 0 {
                return Err(
                    "IllegalArgumentException: Line must carry a positive debit or credit"
                        .to_string(),
                );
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

fn days_from_civil(y: i64, m: u32, d: u32) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = (y - era * 400) as u64;
    let mp = if m > 2 { m - 3 } else { m + 9 } as u64;
    let doy = (153 * mp + 2) / 5 + d as u64 - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe as i64 - 719_468
}

fn is_leap(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
}

fn days_in_month(y: i64, m: u32) -> u32 {
    match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 => {
            if is_leap(y) {
                29
            } else {
                28
            }
        }
        _ => 30,
    }
}

fn add_months_clamped(y: i64, m: u32, d: u32, delta: i64) -> (i64, u32, u32) {
    let total = y * 12 + (m as i64 - 1) + delta;
    let ny = total.div_euclid(12);
    let nm = (total.rem_euclid(12) + 1) as u32;
    let nd = d.min(days_in_month(ny, nm));
    (ny, nm, nd)
}

fn fmt_iso_date(y: i64, m: u32, d: u32) -> String {
    format!("{y:04}-{m:02}-{d:02}")
}

fn parse_iso_date(s: &str) -> Result<(i64, u32, u32), String> {
    let parts: Vec<&str> = s.trim().split('-').collect();
    if parts.len() != 3 {
        return Err(format!("Text '{s}' could not be parsed"));
    }
    let y: i64 = parts[0]
        .parse()
        .map_err(|_| format!("Invalid year in '{s}'"))?;
    let m: u32 = parts[1]
        .parse()
        .map_err(|_| format!("Invalid month in '{s}'"))?;
    let d: u32 = parts[2]
        .parse()
        .map_err(|_| format!("Invalid day in '{s}'"))?;
    if !(1..=12).contains(&m) || d < 1 || d > days_in_month(y, m) {
        return Err(format!("Invalid date '{s}'"));
    }
    Ok((y, m, d))
}

fn epoch_ms_to_ist_days(ms: i64) -> i64 {
    ms.wrapping_add(IST_OFFSET_MS).div_euclid(MS_PER_DAY)
}

/// Port of `normalizeMerchantKey` (`AlphaAiFacade.java:8`).
pub fn normalize_merchant_key(raw: String) -> Result<String, String> {
    let lower = raw.to_lowercase();
    let s1 = merchant_strip_re().replace_all(&lower, " ");
    let s2 = non_alnum_re().replace_all(&s1, " ");
    let s3 = ws_re().replace_all(&s2, " ");
    Ok(s3.trim().to_string())
}

/// Port of `detectTransactionKind` (`AlphaAiFacade.java:12`).
pub fn detect_transaction_kind(text: String, is_credit: bool) -> Result<String, String> {
    let lower = text.to_lowercase();
    if ATM_KEYWORDS.iter().any(|k| lower.contains(k)) {
        return Ok("CASH_WITHDRAWAL".to_string());
    }
    if CC_BILL_KEYWORDS.iter().any(|k| lower.contains(k)) {
        return Ok("CREDIT_CARD_PAYMENT".to_string());
    }
    if !is_credit && INVESTMENT_KEYWORDS.iter().any(|k| lower.contains(k)) {
        return Ok("INVESTMENT_BUY".to_string());
    }
    if TRANSFER_KEYWORDS.iter().any(|k| lower.contains(k)) {
        return Ok("TRANSFER".to_string());
    }
    if is_credit && (lower.contains("refund") || lower.contains("reversal")) {
        return Ok("REFUND".to_string());
    }
    if lower.contains("cash deposit") || lower.contains("cdm") || lower.contains("cdep") {
        return Ok("CASH_DEPOSIT".to_string());
    }
    Ok(if is_credit { "INCOME" } else { "EXPENSE" }.to_string())
}

/// Port of `categorizeJson` (`AlphaAiFacade.java:16`).
pub fn categorize_json(
    merchant_or_description: String,
    is_income: bool,
    learned_mappings_json: String,
) -> Result<String, String> {
    let learned: BTreeMap<String, String> = if learned_mappings_json.trim().is_empty() {
        BTreeMap::new()
    } else {
        serde_json::from_str(&learned_mappings_json).map_err(json_err)?
    };

    let lower = merchant_or_description.to_lowercase().trim().to_string();
    if lower.is_empty() {
        return Ok(json!({
            "category": if is_income { "Other Income" } else { "Miscellaneous" },
            "confidence": 0.2_f32 as f64,
            "matchedRule": "default",
            "isIncome": is_income,
        })
        .to_string());
    }

    let normalized_key = normalize_merchant_key(lower.clone())?;
    if let Some(val) = learned.get(&normalized_key) {
        return Ok(json!({
            "category": val,
            "confidence": 0.98_f32 as f64,
            "matchedRule": format!("learned:{normalized_key}"),
            "isIncome": is_income,
        })
        .to_string());
    }
    // Note: preserve insertion order in JSON for partial match
    let learned_ordered: serde_json::Map<String, serde_json::Value> =
        if learned_mappings_json.trim().is_empty() {
            serde_json::Map::new()
        } else {
            serde_json::from_str(&learned_mappings_json).map_err(|e| e.to_string())?
        };
    for (k, v) in &learned_ordered {
        if let Some(vs) = v.as_str()
            && k.encode_utf16().count() >= 3
            && (normalized_key.contains(k.as_str()) || lower.contains(k.as_str()))
        {
            return Ok(json!({
                "category": vs,
                "confidence": 0.92_f32 as f64,
                "matchedRule": format!("learned_partial:{k}"),
                "isIncome": is_income,
            })
            .to_string());
        }
    }

    let rules = if is_income {
        INCOME_RULES
    } else {
        EXPENSE_RULES
    };
    let mut best_category: Option<&str> = None;
    let mut best_score: i32 = 0;
    let mut best_keyword = "";

    for (cat, keywords) in rules {
        let mut score: i32 = 0;
        let mut matched_kw = "";
        for kw in *keywords {
            if lower.contains(kw) {
                let weight = if kw.len() >= 6 { 3 } else { 2 };
                if weight > score {
                    score = weight;
                    matched_kw = kw;
                } else {
                    score += 1;
                }
            }
        }
        if score > best_score {
            best_score = score;
            best_category = Some(cat);
            best_keyword = matched_kw;
        }
    }

    if let Some(cat) = best_category {
        let conf = (0.72_f32 + (best_score.min(5) as f32 * 0.05_f32)).min(0.96_f32);
        return Ok(json!({
            "category": cat,
            "confidence": f64::from(conf),
            "matchedRule": format!("keyword:{best_keyword}"),
            "isIncome": is_income,
        })
        .to_string());
    }

    Ok(json!({
        "category": if is_income { "Other Income" } else { "Miscellaneous" },
        "confidence": 0.35_f32 as f64,
        "matchedRule": "fallback",
        "isIncome": is_income,
    })
    .to_string())
}

/// Port of `detectAnomaliesJson` (`AlphaAiFacade.java:20`).
pub fn detect_anomalies_json(expenses_json: String) -> Result<String, String> {
    let expenses: Vec<JournalEntry> = serde_json::from_str(&expenses_json).map_err(json_err)?;
    validate_line_invariants(&expenses)?;

    let mut order: Vec<String> = Vec::new();
    let mut by_cat: HashMap<String, Vec<&JournalEntry>> = HashMap::new();
    for e in &expenses {
        let cat = e.primary_category();
        if !by_cat.contains_key(&cat) {
            order.push(cat.clone());
        }
        by_cat.entry(cat).or_default().push(e);
    }

    struct Alert {
        entry_id: String,
        title: String,
        merchant: String,
        category: String,
        amount_paise: i64,
        category_avg_paise: i64,
        ratio: f64,
        reason: String,
        timestamp_millis: i64,
    }
    let mut alerts: Vec<Alert> = Vec::new();

    for cat in order {
        let cat_entries = &by_cat[&cat];
        if cat_entries.len() < 3 {
            continue;
        }
        let mut sorted: Vec<i64> = cat_entries.iter().map(|e| e.amount_paise()).collect();
        sorted.sort();
        let median = sorted[sorted.len() / 2] as f64;

        for entry in cat_entries {
            let others: Vec<f64> = cat_entries
                .iter()
                .filter(|o| o.id != entry.id)
                .map(|o| o.amount_paise() as f64)
                .collect();
            let loo_mean = others.iter().sum::<f64>() / others.len() as f64;
            let loo_var = others
                .iter()
                .map(|x| (x - loo_mean) * (x - loo_mean))
                .sum::<f64>()
                / others.len() as f64;
            let loo_std = loo_var.sqrt();
            let baseline = if median > 0.0 {
                loo_mean.min(median * 1.25)
            } else {
                loo_mean
            };
            let threshold = (baseline * 2.5).max(loo_mean + 2.5 * loo_std);
            let amt = entry.amount_paise();
            if (amt as f64) > threshold && amt >= 50_000 {
                let ratio = if loo_mean > 0.0 {
                    amt as f64 / loo_mean
                } else {
                    1.0
                };
                alerts.push(Alert {
                    entry_id: entry.id.clone(),
                    title: entry.title.clone(),
                    merchant: if entry.merchant.trim().is_empty() {
                        entry.title.clone()
                    } else {
                        entry.merchant.clone()
                    },
                    category: cat.clone(),
                    amount_paise: amt,
                    category_avg_paise: loo_mean as i64,
                    ratio,
                    reason: format!("{ratio:.1}x your usual {cat} spend"),
                    timestamp_millis: entry.timestamp_millis,
                });
            }
        }
    }

    alerts.sort_by(|a, b| b.ratio.total_cmp(&a.ratio));
    alerts.truncate(10);
    let out: Vec<serde_json::Value> = alerts
        .into_iter()
        .map(|a| {
            json!({
                "entryId": a.entry_id,
                "title": a.title,
                "merchant": a.merchant,
                "category": a.category,
                "amountPaise": a.amount_paise,
                "categoryAveragePaise": a.category_avg_paise,
                "ratioToAverage": a.ratio,
                "reason": a.reason,
                "timestampMillis": a.timestamp_millis,
            })
        })
        .collect();
    serde_json::to_string(&out).map_err(|e| e.to_string())
}

/// Port of `detectRecurringJson` (`AlphaAiFacade.java:24`).
pub fn detect_recurring_json(
    expenses_json: String,
    reference_date_iso: String,
) -> Result<String, String> {
    let expenses: Vec<JournalEntry> = serde_json::from_str(&expenses_json).map_err(json_err)?;
    validate_line_invariants(&expenses)?;
    let (ry, rm, rd) = parse_iso_date(&reference_date_iso)?;
    let ref_days = days_from_civil(ry, rm, rd);

    let mut order: Vec<String> = Vec::new();
    let mut grouped: HashMap<String, Vec<&JournalEntry>> = HashMap::new();
    for e in &expenses {
        let base = if e.merchant.trim().is_empty() {
            &e.title
        } else {
            &e.merchant
        };
        let key = normalize_merchant_key(base.clone())?;
        if key.len() < 2 {
            continue;
        }
        if !grouped.contains_key(&key) {
            order.push(key.clone());
        }
        grouped.entry(key).or_default().push(e);
    }

    struct Rec {
        merchant: String,
        category: String,
        avg_paise: i64,
        frequency: &'static str,
        count: usize,
        last_date: String,
        next_date: String,
        annual_paise: i64,
    }
    let mut detected: Vec<Rec> = Vec::new();

    for key in order {
        let mut list = grouped.remove(&key).unwrap();
        if list.len() < 2 {
            continue;
        }
        list.sort_by_key(|e| e.timestamp_millis);
        let avg_paise =
            (list.iter().map(|e| e.amount_paise() as f64).sum::<f64>() / list.len() as f64) as i64;
        if avg_paise <= 0 {
            continue;
        }
        let consistent = list
            .iter()
            .all(|e| ((e.amount_paise() - avg_paise).abs() as f64) / (avg_paise as f64) <= 0.12);
        if !consistent {
            continue;
        }
        let date_days: Vec<i64> = list
            .iter()
            .map(|e| epoch_ms_to_ist_days(e.timestamp_millis))
            .collect();
        let intervals: Vec<i64> = date_days
            .windows(2)
            .map(|w| w[1] - w[0])
            .filter(|&d| d > 0)
            .collect();
        if intervals.is_empty() {
            continue;
        }
        let avg_interval = intervals.iter().sum::<i64>() as f64 / intervals.len() as f64;
        let (freq, mult): (&'static str, i64) = if (5.0..=9.0).contains(&avg_interval) {
            ("WEEKLY", 52)
        } else if (25.0..=35.0).contains(&avg_interval) {
            ("MONTHLY", 12)
        } else if (80.0..=105.0).contains(&avg_interval) {
            ("QUARTERLY", 4)
        } else if (340.0..=390.0).contains(&avg_interval) {
            ("ANNUAL", 1)
        } else {
            continue;
        };

        let last_d = *date_days.last().unwrap();
        let (ly, lm, ld) = civil_from_days(last_d);
        let step = |y: i64, m: u32, d: u32| -> (i64, u32, u32) {
            match freq {
                "WEEKLY" => civil_from_days(days_from_civil(y, m, d) + 7),
                "MONTHLY" => add_months_clamped(y, m, d, 1),
                "QUARTERLY" => add_months_clamped(y, m, d, 3),
                "ANNUAL" => add_months_clamped(y, m, d, 12),
                _ => civil_from_days(days_from_civil(y, m, d) + 1),
            }
        };
        let (mut ny, mut nm, mut nd) = step(ly, lm, ld);
        while days_from_civil(ny, nm, nd) < ref_days {
            (ny, nm, nd) = step(ny, nm, nd);
        }
        let last_entry = list.last().unwrap();
        detected.push(Rec {
            merchant: if last_entry.merchant.trim().is_empty() {
                last_entry.title.clone()
            } else {
                last_entry.merchant.clone()
            },
            category: last_entry.primary_category(),
            avg_paise,
            frequency: freq,
            count: list.len(),
            last_date: fmt_iso_date(ly, lm, ld),
            next_date: fmt_iso_date(ny, nm, nd),
            annual_paise: avg_paise * mult,
        });
    }

    detected.sort_by_key(|a| std::cmp::Reverse(a.annual_paise));
    let out: Vec<serde_json::Value> = detected
        .into_iter()
        .map(|r| {
            json!({
                "merchant": r.merchant,
                "category": r.category,
                "averageAmountPaise": r.avg_paise,
                "frequency": r.frequency,
                "occurrenceCount": r.count,
                "lastDate": r.last_date,
                "nextExpectedDate": r.next_date,
                "annualizedCostPaise": r.annual_paise,
            })
        })
        .collect();
    serde_json::to_string(&out).map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn categorizes_indian_merchants() {
        let res: serde_json::Value = serde_json::from_str(
            &categorize_json("SWIGGY ORDER".into(), false, "".into()).unwrap(),
        )
        .unwrap();
        assert_eq!(res["category"], "Food & Dining");
        assert_eq!(
            detect_transaction_kind("ATM WDL HDFC".into(), false).unwrap(),
            "CASH_WITHDRAWAL"
        );
    }
}
