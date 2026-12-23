//! Complete on-device AI Financial Intelligence Engine:
//! - Indian-context TransactionCategorizer (learned overrides + dictionary scoring)
//! - Leave-one-out Anomaly Detection
//! - Recurring Expense & Subscription Detection
//! - 30 / 60 / 90 Day Cash-Flow Forecasting
//! - Full SpendingPatternReport with all 7 actionable Indian savings insights
//! - SmartFinancialAssistant natural-language Q&A directly over double-entry ledger

#![forbid(unsafe_code)]

use crate::common::{
    add_months_clamped, civil_from_days, days_from_civil, days_in_month, epoch_millis_to_ist_date,
    epoch_millis_to_ist_days, fmt_iso_date, format_inr, format_inr_compact, format_month_year,
    format_short_date, local_date_end_millis_ist, local_date_start_millis_ist, parse_iso_date,
};
use crate::ledger::{JournalEntry, LedgerAccount, LedgerFinancialSummary, summarize};
use regex::Regex;
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, HashMap};
use std::sync::OnceLock;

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

fn compile(re: &'static OnceLock<Regex>, pat: &str) -> &'static Regex {
    re.get_or_init(|| Regex::new(pat).unwrap_or_else(|_| Regex::new("a^").expect("static regex")))
}

pub fn normalize_merchant_key(raw: &str) -> String {
    static STRIP: OnceLock<Regex> = OnceLock::new();
    static NA: OnceLock<Regex> = OnceLock::new();
    static WS: OnceLock<Regex> = OnceLock::new();
    let lower = raw.to_lowercase();
    let s1 = compile(
        &STRIP,
        r"(?i)(upi|paytm|gpay|phonepe|okaxis|okicici|okhdfcbank|oksbi|ybl|ibl|axl|pvt|ltd|private|limited|india)",
    )
    .replace_all(&lower, " ");
    let s2 = compile(&NA, r"[^a-z0-9 ]").replace_all(&s1, " ");
    let s3 = compile(&WS, r"\s+").replace_all(&s2, " ");
    s3.trim().to_string()
}

pub fn detect_transaction_kind(text: &str, is_credit: bool) -> &'static str {
    let lower = text.to_lowercase();
    if [
        "atm",
        "cwdr",
        "cash wdl",
        "cash withdrawal",
        "nfs/",
        "atm wdl",
        "atm cash",
        "cardless cash",
    ]
    .iter()
    .any(|k| lower.contains(k))
    {
        return "CASH_WITHDRAWAL";
    }
    if [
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
    ]
    .iter()
    .any(|k| lower.contains(k))
    {
        return "CREDIT_CARD_PAYMENT";
    }
    if !is_credit
        && [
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
        ]
        .iter()
        .any(|k| lower.contains(k))
    {
        return "INVESTMENT_BUY";
    }
    if [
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
    ]
    .iter()
    .any(|k| lower.contains(k))
    {
        return "TRANSFER";
    }
    if is_credit && (lower.contains("refund") || lower.contains("reversal")) {
        return "REFUND";
    }
    if lower.contains("cash deposit") || lower.contains("cdm") || lower.contains("cdep") {
        return "CASH_DEPOSIT";
    }
    if is_credit { "INCOME" } else { "EXPENSE" }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CategoryPrediction {
    pub category: String,
    pub confidence: f64,
    pub matched_rule: String,
    pub is_income: bool,
}

pub fn categorize(
    merchant_or_desc: &str,
    is_income: bool,
    learned: &BTreeMap<String, String>,
) -> CategoryPrediction {
    let lower = merchant_or_desc.to_lowercase().trim().to_string();
    if lower.is_empty() {
        return CategoryPrediction {
            category: if is_income {
                "Other Income"
            } else {
                "Miscellaneous"
            }
            .to_string(),
            confidence: 0.2,
            matched_rule: "default".to_string(),
            is_income,
        };
    }
    let norm = normalize_merchant_key(&lower);
    if let Some(v) = learned.get(&norm) {
        return CategoryPrediction {
            category: v.clone(),
            confidence: 0.98,
            matched_rule: format!("learned:{norm}"),
            is_income,
        };
    }
    for (k, v) in learned {
        if k.encode_utf16().count() >= 3
            && (norm.contains(k.as_str()) || lower.contains(k.as_str()))
        {
            return CategoryPrediction {
                category: v.clone(),
                confidence: 0.92,
                matched_rule: format!("learned_partial:{k}"),
                is_income,
            };
        }
    }
    let rules = if is_income {
        INCOME_RULES
    } else {
        EXPENSE_RULES
    };
    let mut best_cat: Option<&str> = None;
    let mut best_score = 0i32;
    let mut best_kw = "";
    for (cat, kws) in rules {
        let mut score = 0i32;
        let mut mk = "";
        for kw in *kws {
            if lower.contains(kw) {
                let w = if kw.len() >= 6 { 3 } else { 2 };
                if w > score {
                    score = w;
                    mk = kw;
                } else {
                    score += 1;
                }
            }
        }
        if score > best_score {
            best_score = score;
            best_cat = Some(cat);
            best_kw = mk;
        }
    }
    if let Some(cat) = best_cat {
        let conf = (0.72 + (best_score.min(5) as f64 * 0.05)).min(0.96);
        return CategoryPrediction {
            category: cat.to_string(),
            confidence: conf,
            matched_rule: format!("keyword:{best_kw}"),
            is_income,
        };
    }
    CategoryPrediction {
        category: if is_income {
            "Other Income"
        } else {
            "Miscellaneous"
        }
        .to_string(),
        confidence: 0.35,
        matched_rule: "fallback".to_string(),
        is_income,
    }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct UnusualTransactionAlert {
    pub entry_id: String,
    pub title: String,
    pub merchant: String,
    pub category: String,
    pub amount_paise: i64,
    pub category_average_paise: i64,
    pub ratio_to_average: f64,
    pub reason: String,
    pub timestamp_millis: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct DetectedRecurringExpense {
    pub merchant: String,
    pub category: String,
    pub average_amount_paise: i64,
    pub frequency: String,
    pub occurrence_count: usize,
    pub last_date: String,
    pub next_expected_date: String,
    pub annualized_cost_paise: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CashFlowForecastPoint {
    pub horizon_days: i64,
    pub projected_income_paise: i64,
    pub projected_expense_paise: i64,
    pub projected_net_change_paise: i64,
    pub projected_liquid_balance_paise: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct FinancialInsight {
    pub id: String,
    pub title: String,
    pub description: String,
    pub category: String,
    pub severity: String,
    pub potential_savings_paise: Option<i64>,
    pub action_label: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SpendingPatternReport {
    pub weekday_average_paise: i64,
    pub weekend_average_paise: i64,
    pub highest_spend_day: Option<String>,
    pub top_category: Option<String>,
    pub top_category_share_percent: f64,
    pub mom_change_percent: Option<f64>,
    pub unusual_transactions: Vec<UnusualTransactionAlert>,
    pub recurring_expenses: Vec<DetectedRecurringExpense>,
    pub forecasts: Vec<CashFlowForecastPoint>,
    pub insights: Vec<FinancialInsight>,
}

pub fn detect_anomalies(expenses: &[JournalEntry]) -> Vec<UnusualTransactionAlert> {
    let mut order = Vec::new();
    let mut by_cat: HashMap<String, Vec<&JournalEntry>> = HashMap::new();
    for e in expenses {
        let cat = e.primary_category();
        if !by_cat.contains_key(&cat) {
            order.push(cat.clone());
        }
        by_cat.entry(cat).or_default().push(e);
    }
    let mut alerts = Vec::new();
    for cat in order {
        let list = &by_cat[&cat];
        if list.len() < 3 {
            continue;
        }
        let mut sorted: Vec<i64> = list.iter().map(|e| e.amount_paise()).collect();
        sorted.sort();
        let median = sorted[sorted.len() / 2] as f64;
        for entry in list {
            let others: Vec<f64> = list
                .iter()
                .filter(|o| o.id != entry.id)
                .map(|o| o.amount_paise() as f64)
                .collect();
            if others.is_empty() {
                continue;
            }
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
                alerts.push(UnusualTransactionAlert {
                    entry_id: entry.id.clone(),
                    title: entry.title.clone(),
                    merchant: if entry.merchant.trim().is_empty() {
                        entry.title.clone()
                    } else {
                        entry.merchant.clone()
                    },
                    category: cat.clone(),
                    amount_paise: amt,
                    category_average_paise: loo_mean as i64,
                    ratio_to_average: ratio,
                    reason: format!("{ratio:.1}x your usual {cat} spend"),
                    timestamp_millis: entry.timestamp_millis,
                });
            }
        }
    }
    alerts.sort_by(|a, b| b.ratio_to_average.total_cmp(&a.ratio_to_average));
    alerts.truncate(10);
    alerts
}

pub fn detect_recurring(
    expenses: &[JournalEntry],
    reference_date_iso: &str,
) -> Result<Vec<DetectedRecurringExpense>, String> {
    let (ry, rm, rd) = parse_iso_date(reference_date_iso)?;
    let ref_days = days_from_civil(ry, rm, rd);

    let mut order = Vec::new();
    let mut grouped: HashMap<String, Vec<&JournalEntry>> = HashMap::new();
    for e in expenses {
        let base = if e.merchant.trim().is_empty() {
            &e.title
        } else {
            &e.merchant
        };
        let key = normalize_merchant_key(base);
        if key.len() < 2 {
            continue;
        }
        if !grouped.contains_key(&key) {
            order.push(key.clone());
        }
        grouped.entry(key).or_default().push(e);
    }

    let mut detected = Vec::new();
    for key in order {
        let Some(mut list) = grouped.remove(&key) else {
            continue;
        };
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
            .map(|e| epoch_millis_to_ist_days(e.timestamp_millis))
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
        let (freq, mult): (&str, i64) = if (5.0..=9.0).contains(&avg_interval) {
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

        let last_d = date_days[date_days.len() - 1];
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
        let last_e = list[list.len() - 1];
        detected.push(DetectedRecurringExpense {
            merchant: if last_e.merchant.trim().is_empty() {
                last_e.title.clone()
            } else {
                last_e.merchant.clone()
            },
            category: last_e.primary_category(),
            average_amount_paise: avg_paise,
            frequency: freq.to_string(),
            occurrence_count: list.len(),
            last_date: fmt_iso_date(ly, lm, ld),
            next_expected_date: fmt_iso_date(ny, nm, nd),
            annualized_cost_paise: avg_paise * mult,
        });
    }
    detected.sort_by_key(|a| std::cmp::Reverse(a.annualized_cost_paise));
    Ok(detected)
}

/// Day-of-week index matching ISO weekday (0=Monday .. 6=Sunday) from days since 1970-01-01 (Thursday=3).
fn day_of_week_iso(days_since_epoch: i64) -> u8 {
    (days_since_epoch + 3).rem_euclid(7) as u8
}

fn dow_name(idx: u8) -> &'static str {
    match idx {
        0 => "MONDAY",
        1 => "TUESDAY",
        2 => "WEDNESDAY",
        3 => "THURSDAY",
        4 => "FRIDAY",
        5 => "SATURDAY",
        _ => "SUNDAY",
    }
}

pub fn forecast_cash_flow(
    current_liquid_paise: i64,
    expenses: &[JournalEntry],
    incomes: &[JournalEntry],
    recurring: &[DetectedRecurringExpense],
    ref_days: i64,
) -> Vec<CashFlowForecastPoint> {
    let (wy, wm, wd) = civil_from_days(ref_days - 89);
    let win_start_ms = local_date_start_millis_ist(wy, wm, wd).unwrap_or(0);
    let rec_exp: Vec<&JournalEntry> = expenses
        .iter()
        .filter(|e| e.timestamp_millis >= win_start_ms)
        .collect();
    let rec_inc: Vec<&JournalEntry> = incomes
        .iter()
        .filter(|e| e.timestamp_millis >= win_start_ms)
        .collect();

    let active_days = if rec_exp.is_empty() {
        30.0
    } else {
        let min_ms = rec_exp
            .iter()
            .map(|e| e.timestamp_millis)
            .min()
            .unwrap_or(0);
        let earliest = epoch_millis_to_ist_days(min_ms);
        (ref_days - earliest).clamp(1, 90) as f64
    };
    let daily_exp = rec_exp.iter().map(|e| e.amount_paise()).sum::<i64>() as f64 / active_days;
    let monthly_inc = if !rec_inc.is_empty() {
        let min_ms = rec_inc
            .iter()
            .map(|e| e.timestamp_millis)
            .min()
            .unwrap_or(0);
        let earliest = epoch_millis_to_ist_days(min_ms);
        let days = (ref_days - earliest).clamp(30, 90) as f64;
        (rec_inc.iter().map(|e| e.amount_paise()).sum::<i64>() as f64 / days) * 30.0
    } else {
        0.0
    };
    let monthly_rec_paise: i64 = recurring.iter().map(|r| r.annualized_cost_paise / 12).sum();

    [30i64, 60, 90]
        .into_iter()
        .map(|days| {
            let months = days as f64 / 30.0;
            let proj_inc = (monthly_inc * months) as i64;
            let base_exp = (daily_exp * days as f64) as i64;
            let rec_floor = (monthly_rec_paise as f64 * months) as i64;
            let proj_exp = base_exp.max(rec_floor);
            let net = proj_inc - proj_exp;
            CashFlowForecastPoint {
                horizon_days: days,
                projected_income_paise: proj_inc,
                projected_expense_paise: proj_exp,
                projected_net_change_paise: net,
                projected_liquid_balance_paise: current_liquid_paise + net,
            }
        })
        .collect()
}

fn month_bounds_ist(y: i64, m: u32) -> Result<(i64, i64), String> {
    let dim = days_in_month(y, m);
    Ok((
        local_date_start_millis_ist(y, m, 1)?,
        local_date_end_millis_ist(y, m, dim)?,
    ))
}

fn build_insights(
    cur: &LedgerFinancialSummary,
    prev: &LedgerFinancialSummary,
    accounts: &[LedgerAccount],
    expenses: &[JournalEntry],
    anomalies: &[UnusualTransactionAlert],
    recurring: &[DetectedRecurringExpense],
    cur_start_ms: i64,
    cur_end_ms: i64,
) -> Vec<FinancialInsight> {
    let mut insights = Vec::new();
    let fmt = |p: i64| format_inr(p, false, false, false, "₹");

    if cur.period_income > 0 {
        let sr = cur.savings_rate_percent;
        if sr >= 30.0 {
            insights.push(FinancialInsight {
                id: "savings_strong".to_string(),
                title: format!("Strong {}% Savings Rate", sr as i64),
                description: format!(
                    "You saved {} this month, well above the 20% benchmark. Consider channeling surplus into SIPs or PPF.",
                    fmt(cur.net_savings)
                ),
                category: "Savings".to_string(),
                severity: "POSITIVE".to_string(),
                potential_savings_paise: None,
                action_label: "View Investments".to_string(),
            });
        } else if (0.0..20.0).contains(&sr) {
            insights.push(FinancialInsight {
                id: "savings_low".to_string(),
                title: "Savings Rate Below 20% Target".to_string(),
                description: format!(
                    "Current savings rate is {}% ({}). Trimming top discretionary categories can boost your wealth faster.",
                    sr as i64,
                    fmt(cur.net_savings)
                ),
                category: "Savings".to_string(),
                severity: "WARNING".to_string(),
                potential_savings_paise: Some((cur.period_expense as f64 * 0.12) as i64),
                action_label: "Review Budgets".to_string(),
            });
        } else if sr < 0.0 {
            insights.push(FinancialInsight {
                id: "deficit_alert".to_string(),
                title: "Spending Exceeds Income This Month".to_string(),
                description: format!(
                    "Outflows exceed inflows by {}. Pause non-essential purchases to stabilize cash flow.",
                    fmt(-cur.net_savings)
                ),
                category: "Cash Flow".to_string(),
                severity: "CRITICAL".to_string(),
                potential_savings_paise: None,
                action_label: "Audit Expenses".to_string(),
            });
        }
    }

    let food_orders: Vec<&JournalEntry> = expenses
        .iter()
        .filter(|e| {
            e.timestamp_millis >= cur_start_ms
                && e.timestamp_millis <= cur_end_ms
                && e.primary_category().eq_ignore_ascii_case("Food & Dining")
        })
        .collect();
    if food_orders.len() >= 8 {
        let total_food: i64 = food_orders.iter().map(|e| e.amount_paise()).sum();
        let saveable = (total_food as f64 * 0.4) as i64;
        insights.push(FinancialInsight {
            id: "food_freq".to_string(),
            title: format!("{} Food & Dining Orders This Month", food_orders.len()),
            description: format!(
                "Frequent dining/delivery totals {}. Cutting orders by 40% could save ~{}/month.",
                fmt(total_food),
                fmt(saveable)
            ),
            category: "Food & Dining".to_string(),
            severity: "WARNING".to_string(),
            potential_savings_paise: Some(saveable),
            action_label: "Set Food Budget".to_string(),
        });
    }

    let subs: Vec<&DetectedRecurringExpense> = recurring
        .iter()
        .filter(|r| r.category.eq_ignore_ascii_case("Subscriptions"))
        .collect();
    if subs.len() >= 2 {
        let annual: i64 = subs.iter().map(|s| s.annualized_cost_paise).sum();
        insights.push(FinancialInsight {
            id: "sub_audit".to_string(),
            title: format!("{} Active Recurring Subscriptions Detected", subs.len()),
            description: format!(
                "Estimated annual cost is {}. Review unused OTT/app memberships to plug silent leaks.",
                fmt(annual)
            ),
            category: "Subscriptions".to_string(),
            severity: "INFO".to_string(),
            potential_savings_paise: Some(annual / 4),
            action_label: "Audit Bills".to_string(),
        });
    }

    for (cat, cur_v) in &cur.expense_by_category {
        let Some(prev_p) = prev
            .expense_by_category
            .get(cat)
            .and_then(serde_json::Value::as_i64)
        else {
            continue;
        };
        let cur_p = cur_v.as_i64().unwrap_or(0);
        if prev_p >= 100_000 && cur_p > (prev_p as f64 * 1.35) as i64 {
            let pct = (((cur_p - prev_p) as f64 / prev_p as f64) * 100.0) as i64;
            insights.push(FinancialInsight {
                id: format!("spike_{cat}"),
                title: format!("{cat} Up {pct}% vs Last Month"),
                description: format!("Spent {} vs {} last month.", fmt(cur_p), fmt(prev_p)),
                category: cat.clone(),
                severity: "WARNING".to_string(),
                potential_savings_paise: Some(cur_p - prev_p),
                action_label: String::new(),
            });
        }
    }

    let liquid = cur.cash_in_hand + cur.bank_and_upi_balance;
    let burn = if prev.period_expense > 0 {
        prev.period_expense
    } else {
        cur.period_expense
    };
    if burn > 0 {
        let months = liquid as f64 / burn as f64;
        if months < 3.0 {
            insights.push(FinancialInsight {
                id: "emergency_low".to_string(),
                title: format!("Emergency Runway: {months:.1} Months"),
                description: format!(
                    "Liquid cash + bank ({}) covers less than 3 months of expenses. Aim for 6 months in savings/FD/liquid funds.",
                    format_inr_compact(liquid, false, "₹")
                ),
                category: "Safety Net".to_string(),
                severity: "WARNING".to_string(),
                potential_savings_paise: None,
                action_label: "Create Goal".to_string(),
            });
        } else if months >= 6.0 {
            insights.push(FinancialInsight {
                id: "emergency_ok".to_string(),
                title: format!("Healthy {months:.1}-Month Emergency Fund"),
                description: "Your liquid reserves comfortably meet the 6-month safety guideline."
                    .to_string(),
                category: "Safety Net".to_string(),
                severity: "POSITIVE".to_string(),
                potential_savings_paise: None,
                action_label: String::new(),
            });
        }
    }

    let total_limit: i64 = accounts
        .iter()
        .filter(|a| a.account_type == "CREDIT_CARD" && a.credit_limit > 0)
        .map(|a| a.credit_limit)
        .sum();
    if total_limit > 0 && cur.credit_card_outstanding > 0 {
        let util = (cur.credit_card_outstanding as f64 / total_limit as f64) * 100.0;
        if util >= 30.0 {
            insights.push(FinancialInsight {
                id: "cc_util".to_string(),
                title: format!("Credit Utilization at {}%", util as i64),
                description: format!(
                    "Keeping card utilization under 30% helps maintain a strong CIBIL score. Consider paying {} before statement close.",
                    fmt(cur.credit_card_outstanding)
                ),
                category: "Credit Health".to_string(),
                severity: if util >= 70.0 { "CRITICAL" } else { "WARNING" }.to_string(),
                potential_savings_paise: None,
                action_label: String::new(),
            });
        }
    }

    if let Some(a) = anomalies.first() {
        insights.push(FinancialInsight {
            id: format!("anomaly_{}", a.entry_id),
            title: format!("Unusual Spend: {}", a.merchant),
            description: format!(
                "{} ({}). Verify this entry isn't a duplicate or billing error.",
                fmt(a.amount_paise),
                a.reason
            ),
            category: a.category.clone(),
            severity: "WARNING".to_string(),
            potential_savings_paise: None,
            action_label: "Inspect".to_string(),
        });
    }

    insights.truncate(8);
    insights
}

pub fn analyze_spending(
    accounts: &[LedgerAccount],
    entries: &[JournalEntry],
    reference_date_iso: &str,
) -> Result<SpendingPatternReport, String> {
    let (ry, rm, rd) = parse_iso_date(reference_date_iso)?;
    let ref_days = days_from_civil(ry, rm, rd);
    let (py, pm, _) = add_months_clamped(ry, rm, 1, -1);

    let (cur_start_ms, cur_end_ms) = month_bounds_ist(ry, rm)?;
    let (prev_start_ms, prev_end_ms) = month_bounds_ist(py, pm)?;

    let active: Vec<JournalEntry> = entries.iter().filter(|e| !e.is_deleted).cloned().collect();
    let expenses: Vec<JournalEntry> = active
        .iter()
        .filter(|e| e.kind == "EXPENSE")
        .cloned()
        .collect();
    let incomes: Vec<JournalEntry> = active
        .iter()
        .filter(|e| e.kind == "INCOME")
        .cloned()
        .collect();

    let cur_sum = summarize(accounts, &active, cur_start_ms, cur_end_ms)?;
    let prev_sum = summarize(accounts, &active, prev_start_ms, prev_end_ms)?;

    let mut spend_by_day: HashMap<i64, i64> = HashMap::new();
    for e in &expenses {
        let day = epoch_millis_to_ist_days(e.timestamp_millis);
        *spend_by_day.entry(day).or_insert(0) += e.amount_paise();
    }
    let mut by_dow: [Vec<i64>; 7] = Default::default();
    for (day, total) in spend_by_day {
        by_dow[day_of_week_iso(day) as usize].push(total);
    }
    let weekday_vals: Vec<i64> = by_dow[0..5].iter().flatten().copied().collect();
    let weekend_vals: Vec<i64> = by_dow[5..7].iter().flatten().copied().collect();
    let avg = |vals: &[i64]| -> i64 {
        if vals.is_empty() {
            0
        } else {
            (vals.iter().sum::<i64>() as f64 / vals.len() as f64) as i64
        }
    };
    let highest_dow = (0u8..7)
        .filter(|&i| !by_dow[i as usize].is_empty())
        .max_by(|&a, &b| avg(&by_dow[a as usize]).cmp(&avg(&by_dow[b as usize])))
        .map(|i| dow_name(i).to_string());

    let (top_cat, top_share) = if let Some((k, v)) = cur_sum.expense_by_category.iter().next() {
        let p = v.as_i64().unwrap_or(0);
        let share = if cur_sum.period_expense > 0 {
            (p as f64 / cur_sum.period_expense as f64) * 100.0
        } else {
            0.0
        };
        (Some(k.clone()), share)
    } else {
        (None, 0.0)
    };

    let mom = if prev_sum.period_expense > 0 {
        Some(
            ((cur_sum.period_expense - prev_sum.period_expense) as f64
                / prev_sum.period_expense as f64)
                * 100.0,
        )
    } else {
        None
    };

    let anomalies = detect_anomalies(&expenses);
    let recurring = detect_recurring(&expenses, reference_date_iso)?;
    let forecasts = forecast_cash_flow(
        cur_sum.cash_in_hand + cur_sum.bank_and_upi_balance,
        &expenses,
        &incomes,
        &recurring,
        ref_days,
    );
    let insights = build_insights(
        &cur_sum,
        &prev_sum,
        accounts,
        &expenses,
        &anomalies,
        &recurring,
        cur_start_ms,
        cur_end_ms,
    );

    Ok(SpendingPatternReport {
        weekday_average_paise: avg(&weekday_vals),
        weekend_average_paise: avg(&weekend_vals),
        highest_spend_day: highest_dow,
        top_category: top_cat,
        top_category_share_percent: top_share,
        mom_change_percent: mom,
        unusual_transactions: anomalies,
        recurring_expenses: recurring,
        forecasts,
        insights,
    })
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AssistantRequest {
    pub query: String,
    pub workspace_name: String,
    pub accounts: Vec<LedgerAccount>,
    pub entries: Vec<JournalEntry>,
    #[serde(default)]
    pub member_names: BTreeMap<String, String>,
    #[serde(default)]
    pub investment_current_paise: i64,
    #[serde(default)]
    pub investment_cost_paise: i64,
    #[serde(default)]
    pub masked: bool,
    pub reference_date_iso: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AssistantAnswer {
    pub headline: String,
    pub body: String,
    pub metrics: Vec<(String, String)>,
    pub suggested_follow_ups: Vec<String>,
}

pub fn assistant_answer(req: &AssistantRequest) -> Result<AssistantAnswer, String> {
    let q = req.query.to_lowercase().trim().to_string();
    let (ry, rm, rd) = parse_iso_date(&req.reference_date_iso)?;
    let (start_ms, end_ms, period_label) = if q.contains("today") {
        (
            local_date_start_millis_ist(ry, rm, rd)?,
            local_date_end_millis_ist(ry, rm, rd)?,
            "Today".to_string(),
        )
    } else if q.contains("last month") {
        let (py, pm, _) = add_months_clamped(ry, rm, 1, -1);
        let (s, e) = month_bounds_ist(py, pm)?;
        (s, e, format_month_year(s))
    } else if q.contains("this year") || q.contains("financial year") || q.contains("fy") {
        let fy_y = if rm >= 4 { ry } else { ry - 1 };
        (
            local_date_start_millis_ist(fy_y, 4, 1)?,
            local_date_end_millis_ist(fy_y + 1, 3, 31)?,
            format!("FY {fy_y}-{:02}", (fy_y + 1) % 100),
        )
    } else {
        let (s, e) = month_bounds_ist(ry, rm)?;
        (s, e, format_month_year(s))
    };

    let sum = summarize(&req.accounts, &req.entries, start_ms, end_ms)?;
    let report = analyze_spending(&req.accounts, &req.entries, &req.reference_date_iso)?;
    let fmt = |p: i64| format_inr(p, false, false, req.masked, "₹");

    if q.contains("cash")
        && (q.contains("how much")
            || q.contains("balance")
            || q.contains("have")
            || q.contains("hand"))
    {
        let liquid = sum.cash_in_hand + sum.bank_and_upi_balance;
        return Ok(AssistantAnswer {
            headline: format!("Cash in Hand: {}", fmt(sum.cash_in_hand)),
            body: "Exact double-entry cash-in-hand accounting for opening cash, cash income, ATM withdrawals, deposits, and cash expenses.".to_string(),
            metrics: vec![
                ("Cash in Hand".into(), fmt(sum.cash_in_hand)),
                ("Bank & UPI Balance".into(), fmt(sum.bank_and_upi_balance)),
                ("Total Liquid Cash".into(), fmt(liquid)),
            ],
            suggested_follow_ups: vec!["What is my net worth?".into(), "Forecast my balance next month".into()],
        });
    }

    if q.contains("net worth") || (q.contains("assets") && q.contains("liabilit")) {
        let inv = if req.investment_current_paise > 0 {
            req.investment_current_paise
        } else {
            sum.investment_assets
        };
        return Ok(AssistantAnswer {
            headline: format!("Net Worth: {}", fmt(sum.net_worth)),
            body: format!(
                "Calculated live from all active Asset and Liability accounts in {}.",
                req.workspace_name
            ),
            metrics: vec![
                ("Total Assets".into(), fmt(sum.total_assets)),
                ("Total Liabilities".into(), fmt(sum.total_liabilities)),
                ("Bank & UPI".into(), fmt(sum.bank_and_upi_balance)),
                ("Cash in Hand".into(), fmt(sum.cash_in_hand)),
                ("Investments".into(), fmt(inv)),
                ("Card Dues".into(), fmt(sum.credit_card_outstanding)),
            ],
            suggested_follow_ups: vec![
                "How are my investments performing?".into(),
                "Where am I wasting money?".into(),
            ],
        });
    }

    if q.contains("forecast")
        || q.contains("predict")
        || q.contains("next month")
        || q.contains("projection")
    {
        let f30 = report.forecasts.iter().find(|f| f.horizon_days == 30);
        let f90 = report.forecasts.iter().find(|f| f.horizon_days == 90);
        let body = if let (Some(a), Some(b)) = (f30, f90) {
            format!(
                "Based on your last 90 days of income, recurring bills, and discretionary burn rate:\n• In 30 days: Projected liquid balance {} (net {}).\n• In 90 days: Projected liquid balance {} (net {}).",
                fmt(a.projected_liquid_balance_paise),
                fmt(a.projected_net_change_paise),
                fmt(b.projected_liquid_balance_paise),
                fmt(b.projected_net_change_paise)
            )
        } else {
            "Need more transaction history to build a cash-flow projection.".to_string()
        };
        return Ok(AssistantAnswer {
            headline: format!(
                "30-Day Balance Forecast: {}",
                f30.map(|f| fmt(f.projected_liquid_balance_paise))
                    .unwrap_or_else(|| "N/A".to_string())
            ),
            body,
            metrics: f30
                .map(|f| {
                    vec![
                        ("30d Income".into(), fmt(f.projected_income_paise)),
                        ("30d Expense".into(), fmt(f.projected_expense_paise)),
                    ]
                })
                .unwrap_or_default(),
            suggested_follow_ups: vec![
                "Where am I wasting money?".into(),
                "How much cash do I have?".into(),
            ],
        });
    }

    if q.contains("biggest") || q.contains("largest") || q.contains("top expense") {
        let mut top: Vec<&JournalEntry> = req
            .entries
            .iter()
            .filter(|e| {
                !e.is_deleted
                    && e.kind == "EXPENSE"
                    && e.timestamp_millis >= start_ms
                    && e.timestamp_millis <= end_ms
            })
            .collect();
        top.sort_by_key(|a| std::cmp::Reverse(a.amount_paise()));
        top.truncate(5);
        let body = if top.is_empty() {
            format!("No expenses found for {period_label}.")
        } else {
            top.iter()
                .map(|e| {
                    let m = if e.merchant.trim().is_empty() {
                        &e.title
                    } else {
                        &e.merchant
                    };
                    format!(
                        "• {m} ({}): {} [{}]",
                        format_short_date(e.timestamp_millis),
                        fmt(e.amount_paise()),
                        e.primary_category()
                    )
                })
                .collect::<Vec<_>>()
                .join("\n")
        };
        return Ok(AssistantAnswer {
            headline: format!("Top Expenses ({period_label})"),
            body,
            metrics: top
                .iter()
                .take(3)
                .map(|e| {
                    let m = if e.merchant.trim().is_empty() {
                        &e.title
                    } else {
                        &e.merchant
                    };
                    (m.clone(), fmt(e.amount_paise()))
                })
                .collect(),
            suggested_follow_ups: vec!["Compare income vs expenses".into()],
        });
    }

    if q.contains("wast") || q.contains("unnecessary") || q.contains("leak") || q.contains("cut") {
        let warnings: Vec<&FinancialInsight> = report
            .insights
            .iter()
            .filter(|i| {
                i.severity == "WARNING"
                    || i.severity == "CRITICAL"
                    || i.potential_savings_paise.is_some()
            })
            .collect();
        let total_save: i64 = warnings
            .iter()
            .filter_map(|i| i.potential_savings_paise)
            .sum();
        let body = if warnings.is_empty() {
            format!("No sharp leaks flagged right now for {period_label}!")
        } else {
            format!(
                "I spotted {} optimization opportunities:\n{}",
                warnings.len(),
                warnings
                    .iter()
                    .take(4)
                    .map(|i| format!("• {}: {}", i.title, i.description))
                    .collect::<Vec<_>>()
                    .join("\n")
            )
        };
        return Ok(AssistantAnswer {
            headline: if total_save > 0 {
                format!("Potential Savings: {}", fmt(total_save))
            } else {
                format!("Spending Leak Audit ({period_label})")
            },
            body,
            metrics: if total_save > 0 {
                vec![("Est. Saveable".into(), fmt(total_save))]
            } else {
                vec![]
            },
            suggested_follow_ups: vec![
                "Show my biggest expenses".into(),
                "Forecast my balance next month".into(),
            ],
        });
    }

    let _ = epoch_millis_to_ist_date(start_ms);
    let top_cats = sum
        .expense_by_category
        .iter()
        .take(4)
        .map(|(c, v)| {
            let p = v.as_i64().unwrap_or(0);
            let pct = if sum.period_expense > 0 {
                (p as f64 / sum.period_expense as f64 * 100.0) as i64
            } else {
                0
            };
            format!("• {c}: {} ({pct}%)", fmt(p))
        })
        .collect::<Vec<_>>()
        .join("\n");
    Ok(AssistantAnswer {
        headline: format!("Spent {} ({period_label})", fmt(sum.period_expense)),
        body: if top_cats.is_empty() {
            format!("No expenses recorded for {period_label} yet.")
        } else {
            format!("Across {}:\n{top_cats}", req.workspace_name)
        },
        metrics: vec![
            ("Expenses".into(), fmt(sum.period_expense)),
            ("Income".into(), fmt(sum.period_income)),
            ("Savings".into(), fmt(sum.net_savings)),
            ("Cash in Hand".into(), fmt(sum.cash_in_hand)),
        ],
        suggested_follow_ups: vec![
            "Where am I wasting money?".into(),
            "What is my net worth?".into(),
            "Forecast my balance next month".into(),
        ],
    })
}
