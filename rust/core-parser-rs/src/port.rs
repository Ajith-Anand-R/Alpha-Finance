//! Pure-Rust port of Alpha Finance `core/parser`
//! (`DuplicateDetector`, `IndianDateParser`, `CsvStatementParser`, `UpiReceiptOcrParser`).

#![forbid(unsafe_code)]

use regex::Regex;
use serde::{Deserialize, Serialize};
use serde_json::json;
use std::collections::{BTreeMap, HashSet};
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

fn otp_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(
            r"(?i)\b(otp|one[ -]?time[ -]?password|verification code)\s*[:\-=is]*\s*\d{4,8}\b",
        )
        .unwrap()
    })
}
fn pin_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"(?i)\b(upi[ -]?pin|atm[ -]?pin|mpin|tpin|card[ -]?pin|cvv|cvc)\s*[:\-=is]*\s*\d{3,6}\b")
            .unwrap()
    })
}
fn pwd_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"(?i)\b(password|passwd|netbanking pwd|login pwd)\s*[:\-=is]+\s*\S{4,}")
            .unwrap()
    })
}
fn card_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"\b(?:\d[ -]?){13,19}\b").unwrap())
}

fn passes_luhn(digits: &str) -> bool {
    let bytes = digits.as_bytes();
    if bytes.len() < 13 || bytes.iter().any(|b| !b.is_ascii_digit()) {
        return false;
    }
    let mut sum = 0i32;
    let mut dbl = false;
    for &b in bytes.iter().rev() {
        let mut d = i32::from(b - b'0');
        if dbl {
            d *= 2;
            if d > 9 {
                d -= 9;
            }
        }
        sum += d;
        dbl = !dbl;
    }
    sum % 10 == 0
}

fn redact_sensitive(input: &str) -> String {
    if input.trim().is_empty() {
        return input.to_string();
    }
    let mut out = otp_re().replace_all(input, "$1: [REDACTED]").into_owned();
    out = pin_re().replace_all(&out, "$1: [REDACTED]").into_owned();
    out = pwd_re().replace_all(&out, "$1: [REDACTED]").into_owned();
    let snap = out.clone();
    for m in card_re().find_iter(&snap) {
        let digits: String = m.as_str().chars().filter(|c| c.is_ascii_digit()).collect();
        if (13..=19).contains(&digits.len()) && passes_luhn(&digits) {
            let masked = format!("XXXX-XXXX-XXXX-{}", &digits[digits.len() - 4..]);
            out = out.replace(m.as_str(), &masked);
        }
    }
    out
}

fn parse_decimal_to_paise(s: &str) -> Option<i64> {
    let bytes = s.as_bytes();
    if bytes.is_empty() {
        return None;
    }
    let mut idx = 0;
    let mut neg = false;
    if bytes[idx] == b'-' {
        neg = true;
        idx += 1;
    } else if bytes[idx] == b'+' {
        idx += 1;
    }
    let mut all = Vec::new();
    let mut frac_len = 0i64;
    let mut seen_dot = false;
    let mut exp_part = 0i64;
    let mut has_digit = false;
    while idx < bytes.len() {
        let b = bytes[idx];
        if b.is_ascii_digit() {
            has_digit = true;
            all.push(b - b'0');
            if seen_dot {
                frac_len += 1;
            }
            idx += 1;
        } else if b == b'.' && !seen_dot {
            seen_dot = true;
            idx += 1;
        } else if b == b'e' || b == b'E' {
            exp_part = std::str::from_utf8(&bytes[idx + 1..]).ok()?.parse().ok()?;
            break;
        } else {
            return None;
        }
    }
    if !has_digit {
        return None;
    }
    let scale = frac_len.checked_sub(exp_part)?;
    let shift = 2i64.checked_sub(scale)?;
    let val: u128 = if shift >= 0 {
        let first_nz = all.iter().position(|&d| d != 0).unwrap_or(all.len());
        if first_nz == all.len() {
            return Some(0);
        }
        let mut acc = 0u128;
        for &d in &all[first_nz..] {
            acc = acc.checked_mul(10)?.checked_add(u128::from(d))?;
        }
        for _ in 0..shift {
            acc = acc.checked_mul(10)?;
        }
        acc
    } else {
        let cut = usize::try_from(-shift).ok()?;
        if cut > all.len() {
            return Some(0);
        }
        let keep = all.len() - cut;
        let mut acc = 0u128;
        for &d in &all[..keep] {
            acc = acc.checked_mul(10)?.checked_add(u128::from(d))?;
        }
        if all[keep] >= 5 {
            acc = acc.checked_add(1)?;
        }
        acc
    };
    if neg {
        if val == (i64::MAX as u128) + 1 {
            Some(i64::MIN)
        } else if val <= i64::MAX as u128 {
            Some(-(val as i64))
        } else {
            None
        }
    } else if val <= i64::MAX as u128 {
        Some(val as i64)
    } else {
        None
    }
}

fn parse_money_paise_opt(raw: &str) -> Option<i64> {
    static STRIP_RE: OnceLock<Regex> = OnceLock::new();
    let re = STRIP_RE.get_or_init(|| {
        Regex::new(r"(?i)(rs\.?|inr|₹|/\-?|cr|dr|debited|credited|\s|\(|\)|,)").unwrap()
    });
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return None;
    }
    let tb = trimmed.as_bytes();
    let neg = trimmed.starts_with('-')
        || (trimmed.starts_with('(') && trimmed.ends_with(')'))
        || (tb.len() >= 2 && tb[tb.len() - 2..].eq_ignore_ascii_case(b"dr"));
    let stripped = re.replace_all(trimmed, "");
    let s = stripped.strip_prefix('+').unwrap_or(&stripped);
    let cleaned = s.strip_prefix('-').unwrap_or(s);
    if cleaned.is_empty() || cleaned == "." {
        return None;
    }
    let v = parse_decimal_to_paise(cleaned)?;
    Some(if neg && v > 0 { v.wrapping_neg() } else { v })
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
        _ => 0,
    }
}

fn local_date_start_millis_ist(y: i64, m: u32, d: u32) -> i64 {
    days_from_civil(y, m, d) * MS_PER_DAY - IST_OFFSET_MS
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

fn make_valid_date(y: i64, m: u32, d: u32) -> Option<(i64, u32, u32)> {
    let fixed_y = if y < 100 { y + 2000 } else { y };
    if !(1995..=2040).contains(&fixed_y) || !(1..=12).contains(&m) {
        return None;
    }
    if d < 1 || d > days_in_month(fixed_y, m) {
        return None;
    }
    Some((fixed_y, m, d))
}

fn parse_indian_date_tuple(raw: &str) -> Option<(i64, u32, u32)> {
    static PREFIX_RE: OnceLock<Regex> = OnceLock::new();
    static TIME_RE: OnceLock<Regex> = OnceLock::new();
    static DMY_RE: OnceLock<Regex> = OnceLock::new();
    static YMD_RE: OnceLock<Regex> = OnceLock::new();
    static D_MON_Y_RE: OnceLock<Regex> = OnceLock::new();
    static MON_D_Y_RE: OnceLock<Regex> = OnceLock::new();

    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return None;
    }
    let pfx = PREFIX_RE.get_or_init(|| Regex::new(r"(?i)(on|date|txn|at)\s*[:\-]\s*").unwrap());
    let tm = TIME_RE
        .get_or_init(|| Regex::new(r"(?i)\s+\d{1,2}:\d{2}(:\d{2})?(\s*(am|pm))?.*$").unwrap());
    let c1 = pfx.replace_all(trimmed, "");
    let cleaned = tm.replace(&c1, "").trim().to_string();

    if let Ok(serial) = cleaned.parse::<f64>()
        && (30_000.0..=65_000.0).contains(&serial)
    {
        let epoch_1899 = days_from_civil(1899, 12, 30);
        return Some(civil_from_days(epoch_1899 + serial as i64));
    }

    let dmy = DMY_RE
        .get_or_init(|| Regex::new(r"^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2}|\d{4})$").unwrap());
    if let Some(c) = dmy.captures(&cleaned) {
        let d: u32 = c[1].parse().ok()?;
        let m: u32 = c[2].parse().ok()?;
        let y: i64 = c[3].parse().ok()?;
        if let Some(dt) = make_valid_date(y, m, d) {
            return Some(dt);
        }
    }

    let ymd = YMD_RE.get_or_init(|| Regex::new(r"^(\d{4})[/\-](\d{1,2})[/\-](\d{1,2})$").unwrap());
    if let Some(c) = ymd.captures(&cleaned) {
        let y: i64 = c[1].parse().ok()?;
        let m: u32 = c[2].parse().ok()?;
        let d: u32 = c[3].parse().ok()?;
        if let Some(dt) = make_valid_date(y, m, d) {
            return Some(dt);
        }
    }

    let dmony = D_MON_Y_RE
        .get_or_init(|| Regex::new(r"^(\d{1,2})[\s\-]([A-Za-z]+),?[\s\-](\d{2}|\d{4})$").unwrap());
    if let Some(c) = dmony.captures(&cleaned) {
        let d: u32 = c[1].parse().ok()?;
        let m = parse_month_name(&c[2])?;
        let y: i64 = c[3].parse().ok()?;
        if let Some(dt) = make_valid_date(y, m, d) {
            return Some(dt);
        }
    }

    let mondy =
        MON_D_Y_RE.get_or_init(|| Regex::new(r"^([A-Za-z]+)\s+(\d{1,2}),\s+(\d{4})$").unwrap());
    if let Some(c) = mondy.captures(&cleaned) {
        let m = parse_month_name(&c[1])?;
        let d: u32 = c[2].parse().ok()?;
        let y: i64 = c[3].parse().ok()?;
        if let Some(dt) = make_valid_date(y, m, d) {
            return Some(dt);
        }
    }

    None
}

fn tokenize_merchant(raw: &str) -> HashSet<String> {
    static NON_ALNUM: OnceLock<Regex> = OnceLock::new();
    static WS: OnceLock<Regex> = OnceLock::new();
    let na = NON_ALNUM.get_or_init(|| Regex::new(r"[^a-z0-9 ]").unwrap());
    let ws = WS.get_or_init(|| Regex::new(r"\s+").unwrap());
    let lower = raw.to_lowercase();
    let cleaned = na.replace_all(&lower, " ");
    let stops = ["upi", "paid", "to", "from", "the", "pvt", "ltd", "india"];
    ws.split(&cleaned)
        .filter(|t| t.len() >= 2 && !stops.contains(t))
        .map(|s| s.to_string())
        .collect()
}

/// Port of `merchantSimilarity` (`AlphaParserFacade.java:8`).
pub fn merchant_similarity(a: String, b: String) -> Result<f64, String> {
    let tok_a = tokenize_merchant(&a);
    let tok_b = tokenize_merchant(&b);
    if tok_a.is_empty() || tok_b.is_empty() {
        return Ok(0.0);
    }
    let inter = tok_a.intersection(&tok_b).count() as f64;
    let union = tok_a.union(&tok_b).count() as f64;
    Ok(if union > 0.0 { inter / union } else { 0.0 })
}

/// Port of `detectOcrSource` (`AlphaParserFacade.java:12`).
pub fn detect_ocr_source(text: String) -> Result<String, String> {
    let l = text.to_lowercase();
    let src = if l.contains("google pay")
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
    };
    Ok(src.to_string())
}

/// Port of `parseIndianDate` (`AlphaParserFacade.java:16`).
pub fn parse_indian_date(raw: String) -> Result<String, String> {
    Ok(match parse_indian_date_tuple(&raw) {
        Some((y, m, d)) => format!("{y:04}-{m:02}-{d:02}"),
        None => String::new(),
    })
}

fn extract_first_date_tuple(text: &str) -> Option<(i64, u32, u32)> {
    static RES: OnceLock<[Regex; 4]> = OnceLock::new();
    let res = RES.get_or_init(|| {
        [
            Regex::new(r"\b\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}\b").unwrap(),
            Regex::new(r"\b\d{4}[/\-]\d{1,2}[/\-]\d{1,2}\b").unwrap(),
            Regex::new(r"\b\d{1,2}[\s\-][A-Za-z]{3,9},?[\s\-]\d{2,4}\b").unwrap(),
            Regex::new(r"\b[A-Za-z]{3,9}\s+\d{1,2},\s+\d{4}\b").unwrap(),
        ]
    });
    for re in res {
        for m in re.find_iter(text) {
            if let Some(dt) = parse_indian_date_tuple(m.as_str()) {
                return Some(dt);
            }
        }
    }
    None
}

/// Port of `extractFirstIndianDate` (`AlphaParserFacade.java:20`).
pub fn extract_first_indian_date(text: String) -> Result<String, String> {
    Ok(match extract_first_date_tuple(&text) {
        Some((y, m, d)) => format!("{y:04}-{m:02}-{d:02}"),
        None => String::new(),
    })
}

fn parse_csv_rows_vec(csv: &str) -> Vec<Vec<String>> {
    let chars: Vec<char> = csv.chars().collect();
    let mut rows: Vec<Vec<String>> = Vec::new();
    let mut current_row: Vec<String> = Vec::new();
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
            current_row.push(field.trim().to_string());
            field.clear();
        } else if (ch == '\n' || ch == '\r') && !in_quotes {
            if ch == '\r' && i + 1 < chars.len() && chars[i + 1] == '\n' {
                i += 1;
            }
            current_row.push(field.trim().to_string());
            field.clear();
            if current_row.iter().any(|s| !s.is_empty()) {
                rows.push(std::mem::take(&mut current_row));
            } else {
                current_row.clear();
            }
        } else {
            field.push(ch);
        }
        i += 1;
    }
    if !field.is_empty() || !current_row.is_empty() {
        current_row.push(field.trim().to_string());
        if current_row.iter().any(|s| !s.is_empty()) {
            rows.push(current_row);
        }
    }
    rows
}

/// Port of `parseCsvRowsJson` (`AlphaParserFacade.java:24`).
pub fn parse_csv_rows_json(csv: String) -> Result<String, String> {
    let rows = parse_csv_rows_vec(&csv);
    serde_json::to_string(&rows).map_err(|e| e.to_string())
}

fn source_display_name(src: &str) -> &'static str {
    match src {
        "MANUAL" => "Manual",
        "CSV" => "Bank CSV",
        "EXCEL_XLSX" => "Excel Statement",
        "PDF" => "PDF Statement",
        "GPAY_SCREENSHOT" => "Google Pay",
        "PHONEPE_SCREENSHOT" => "PhonePe",
        "PAYTM_SCREENSHOT" => "Paytm",
        "BILL_PHOTO" => "Bill / Receipt Photo",
        "SMS_TEXT" => "SMS / Alert Text",
        _ => "Bank CSV",
    }
}

fn json_err(e: impl std::fmt::Display) -> String {
    format!("kotlinx.serialization.json.internal.JsonDecodingException: {e}")
}

fn valid_import_source(src: &str) -> Result<(), String> {
    match src {
        "MANUAL" | "CSV" | "EXCEL_XLSX" | "PDF" | "GPAY_SCREENSHOT" | "PHONEPE_SCREENSHOT"
        | "PAYTM_SCREENSHOT" | "BILL_PHOTO" | "SMS_TEXT" => Ok(()),
        _ => Err(format!(
            "IllegalArgumentException: No enum constant com.alphafinance.core.common.ImportSource.{src}"
        )),
    }
}

fn detect_bank_name(header_text: &str) -> &'static str {
    let l = header_text.to_lowercase();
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

fn normalize_merchant_key(raw: &str) -> String {
    static STRIP: OnceLock<Regex> = OnceLock::new();
    static NA: OnceLock<Regex> = OnceLock::new();
    static WS: OnceLock<Regex> = OnceLock::new();
    let lower = raw.to_lowercase();
    let s1 = STRIP
        .get_or_init(|| {
            Regex::new(r"(?i)(upi|paytm|gpay|phonepe|okaxis|okicici|okhdfcbank|oksbi|ybl|ibl|axl|pvt|ltd|private|limited|india)")
                .unwrap()
        })
        .replace_all(&lower, " ");
    let s2 = NA
        .get_or_init(|| Regex::new(r"[^a-z0-9 ]").unwrap())
        .replace_all(&s1, " ");
    let s3 = WS
        .get_or_init(|| Regex::new(r"\s+").unwrap())
        .replace_all(&s2, " ");
    s3.trim().to_string()
}

fn detect_transaction_kind(text: &str, is_credit: bool) -> &'static str {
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

fn categorize(
    merchant_or_desc: &str,
    is_income: bool,
    learned: &BTreeMap<String, String>,
) -> (String, f32) {
    let lower = merchant_or_desc.to_lowercase().trim().to_string();
    if lower.is_empty() {
        return (
            if is_income {
                "Other Income"
            } else {
                "Miscellaneous"
            }
            .to_string(),
            0.2,
        );
    }
    let norm = normalize_merchant_key(&lower);
    if let Some(v) = learned.get(&norm) {
        return (v.clone(), 0.98);
    }
    for (k, v) in learned {
        if k.encode_utf16().count() >= 3
            && (norm.contains(k.as_str()) || lower.contains(k.as_str()))
        {
            return (v.clone(), 0.92);
        }
    }
    let rules = if is_income {
        INCOME_RULES
    } else {
        EXPENSE_RULES
    };
    let mut best_cat: Option<&str> = None;
    let mut best_score = 0i32;
    for (cat, kws) in rules {
        let mut score = 0i32;
        for kw in *kws {
            if lower.contains(kw) {
                let w = if kw.len() >= 6 { 3 } else { 2 };
                if w > score {
                    score = w;
                } else {
                    score += 1;
                }
            }
        }
        if score > best_score {
            best_score = score;
            best_cat = Some(cat);
        }
    }
    if let Some(cat) = best_cat {
        let conf = (0.72_f32 + (best_score.min(5) as f32 * 0.05_f32)).min(0.96_f32);
        return (cat.to_string(), conf);
    }
    (
        if is_income {
            "Other Income"
        } else {
            "Miscellaneous"
        }
        .to_string(),
        0.35,
    )
}

fn extract_utr_from_text(desc: &str) -> String {
    static RES: OnceLock<[Regex; 3]> = OnceLock::new();
    let res = RES.get_or_init(|| {
        [
            Regex::new(r"(?i)(?:utr|rrn|ref(?:erence)?(?:\s*no)?|upi\s*(?:ref|txn\s*id))\s*[:\-#/ ]*([A-Za-z0-9]{8,24})").unwrap(),
            Regex::new(r"UPI/\d{9,14}").unwrap(),
            Regex::new(r"\b\d{12}\b").unwrap(),
        ]
    });
    for re in res {
        if let Some(c) = re.captures(desc) {
            let v = c
                .get(1)
                .filter(|m| !m.as_str().trim().is_empty())
                .map(|m| m.as_str())
                .unwrap_or_else(|| c.get(0).unwrap().as_str());
            return v.strip_prefix("UPI/").unwrap_or(v).to_string();
        }
    }
    String::new()
}

fn extract_clean_merchant(desc: &str) -> String {
    static DIGITS: OnceLock<Regex> = OnceLock::new();
    static CLEAN_KW: OnceLock<Regex> = OnceLock::new();
    static LONG_NUM: OnceLock<Regex> = OnceLock::new();
    static WS: OnceLock<Regex> = OnceLock::new();
    let dig = DIGITS.get_or_init(|| Regex::new(r"^\d+$").unwrap());
    let db = desc.as_bytes();
    if db.len() >= 3 && db[..3].eq_ignore_ascii_case(b"upi") {
        let parts: Vec<&str> = desc.split(['/', '-', '|']).collect();
        if parts.len() >= 3 {
            for part in parts {
                let t = part.trim();
                let u16_len = t.encode_utf16().count();
                if (3..=32).contains(&u16_len)
                    && !t.eq_ignore_ascii_case("upi")
                    && !t.eq_ignore_ascii_case("dr")
                    && !t.eq_ignore_ascii_case("cr")
                    && !dig.is_match(t)
                    && !t.contains('@')
                {
                    return t.to_string();
                }
            }
        }
    }
    let s1 = CLEAN_KW
        .get_or_init(|| {
            Regex::new(r"(?i)\b(upi|imps|neft|rtgs|pos|p2m|p2a|dr|cr|ref|utr|txn|payment)\b")
                .unwrap()
        })
        .replace_all(desc, " ");
    let s2 = LONG_NUM
        .get_or_init(|| Regex::new(r"\b\d{8,}\b").unwrap())
        .replace_all(&s1, " ");
    let s3 = WS
        .get_or_init(|| Regex::new(r"\s+").unwrap())
        .replace_all(&s2, " ");
    let trimmed = s3.trim();
    take_utf16(trimmed, 40)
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

fn serialize_f32_shortest<S: serde::Serializer>(val: &f32, s: S) -> Result<S::Ok, S::Error> {
    let mut text = format!("{val}");
    if !text.contains('.') && !text.contains('e') && !text.contains('E') {
        text.push_str(".0");
    }
    let num: serde_json::Number = text.parse().map_err(serde::ser::Error::custom)?;
    serde::Serialize::serialize(&num, s)
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
struct ParsedTransaction {
    id: String,
    date_epoch_millis: i64,
    amount: i64,
    is_credit: bool,
    detected_kind: String,
    merchant: String,
    description: String,
    suggested_category: String,
    payment_method: String,
    #[serde(default)]
    reference_id: String,
    source: String,
    #[serde(serialize_with = "serialize_f32_shortest")]
    confidence_score: f32,
    #[serde(default)]
    uncertain_fields: Vec<String>,
    #[serde(default = "default_pending")]
    status: String,
    #[serde(default)]
    duplicate_of_entry_id: Option<String>,
    #[serde(default)]
    duplicate_reason: Option<String>,
    #[serde(default)]
    raw_snippet: String,
    #[serde(default = "default_true")]
    selected: bool,
}

fn default_pending() -> String {
    "PENDING".to_string()
}
fn default_true() -> bool {
    true
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct JournalLineMin {
    #[serde(default)]
    debit: i64,
    #[serde(default)]
    credit: i64,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
struct JournalEntryMin {
    id: String,
    timestamp_millis: i64,
    kind: String,
    title: String,
    #[serde(default)]
    merchant: String,
    #[serde(default = "default_upi")]
    payment_method: String,
    #[serde(default)]
    reference_id: String,
    #[serde(default = "default_manual")]
    import_source: String,
    #[serde(default = "default_pending")]
    reconciliation_status: String,
    #[serde(default)]
    is_deleted: bool,
    lines: Vec<JournalLineMin>,
}

fn default_upi() -> String {
    "UPI".to_string()
}
fn default_manual() -> String {
    "MANUAL".to_string()
}

impl JournalEntryMin {
    fn amount_paise(&self) -> i64 {
        self.lines.iter().map(|l| l.debit).sum()
    }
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
    let na = NA.get_or_init(|| Regex::new(r"[^a-z0-9 ]").unwrap());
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

fn extract_amount_and_dir(row: &[String], map: &ColumnMap) -> Option<(i64, bool)> {
    if map.debit_idx.is_some() || map.credit_idx.is_some() {
        let dr = map
            .debit_idx
            .and_then(|i| row.get(i))
            .and_then(|s| parse_money_paise_opt(s))
            .map(i64::wrapping_abs);
        let cr = map
            .credit_idx
            .and_then(|i| row.get(i))
            .and_then(|s| parse_money_paise_opt(s))
            .map(i64::wrapping_abs);
        if let Some(d) = dr
            && d > 0
        {
            return Some((d, false));
        }
        if let Some(c) = cr
            && c > 0
        {
            return Some((c, true));
        }
    }
    let raw_amt = map.amount_idx.and_then(|i| row.get(i))?.trim();
    let parsed = parse_money_paise_opt(raw_amt)?;
    let type_str = map
        .type_idx
        .and_then(|i| row.get(i))
        .map(|s| s.to_lowercase().trim().to_string())
        .unwrap_or_default();
    let rb = raw_amt.as_bytes();
    let ends_cr = rb.len() >= 2 && rb[rb.len() - 2..].eq_ignore_ascii_case(b"cr");
    let ends_dr = rb.len() >= 2 && rb[rb.len() - 2..].eq_ignore_ascii_case(b"dr");
    let is_credit = if ends_cr
        || type_str.contains("cr")
        || type_str == "c"
        || type_str.contains("credit")
    {
        true
    } else if ends_dr || type_str.contains("dr") || type_str == "d" || type_str.contains("debit") {
        false
    } else {
        false
    };
    Some((parsed.wrapping_abs(), is_credit))
}

/// Port of `parseCsvStatementJson` (`AlphaParserFacade.java:28`).
pub fn parse_csv_statement_json(
    csv: String,
    source_name: String,
    learned_mappings_json: String,
) -> Result<String, String> {
    valid_import_source(&source_name)?;
    let learned: BTreeMap<String, String> = if learned_mappings_json.trim().is_empty() {
        BTreeMap::new()
    } else {
        serde_json::from_str(&learned_mappings_json).map_err(json_err)?
    };
    let cleaned = csv.strip_prefix('\u{FEFF}').unwrap_or(&csv);
    let rows = parse_csv_rows_vec(cleaned);
    if rows.is_empty() {
        return Ok(json!({
            "source": source_name,
            "detectedBankOrApp": "",
            "warnings": ["File is empty."],
            "transactions": [],
        })
        .to_string());
    }

    let header_blob = rows
        .iter()
        .take(15)
        .flat_map(|r| r.iter().map(|s| s.as_str()))
        .collect::<Vec<_>>()
        .join(" ");
    let detected_bank = detect_bank_name(&header_blob);

    let mut header_idx: Option<usize> = None;
    let mut col_map: Option<ColumnMap> = None;
    for (i, row) in rows.iter().take(30).enumerate() {
        if let Some(m) = detect_columns(row) {
            header_idx = Some(i);
            col_map = Some(m);
            break;
        }
    }

    let (Some(h_idx), Some(map)) = (header_idx, col_map) else {
        return Ok(json!({
            "source": source_name,
            "detectedBankOrApp": detected_bank,
            "warnings": ["Could not detect Date/Amount/Narration columns in the statement."],
            "transactions": [],
        })
        .to_string());
    };

    let mut txs: Vec<ParsedTransaction> = Vec::new();
    let mut skipped = 0usize;

    for row in &rows[h_idx + 1..] {
        if row.iter().all(|s| s.trim().is_empty()) {
            continue;
        }
        let raw_date = row.get(map.date_idx).map(|s| s.trim()).unwrap_or("");
        let Some((y, m, d)) = parse_indian_date_tuple(raw_date) else {
            skipped += 1;
            continue;
        };
        let raw_desc = row.get(map.desc_idx).map(|s| s.trim()).unwrap_or("");
        if raw_desc.eq_ignore_ascii_case("opening balance")
            || raw_desc.eq_ignore_ascii_case("closing balance")
        {
            continue;
        }
        let safe_desc = redact_sensitive(raw_desc);
        let raw_ref = map
            .ref_idx
            .and_then(|i| row.get(i))
            .map(|s| s.trim())
            .unwrap_or("");
        let Some((amount, is_credit)) = extract_amount_and_dir(row, &map) else {
            skipped += 1;
            continue;
        };
        if amount <= 0 {
            skipped += 1;
            continue;
        }
        let merchant = extract_clean_merchant(&safe_desc);
        let reference_id = if !raw_ref.is_empty() {
            raw_ref.to_string()
        } else {
            extract_utr_from_text(&safe_desc)
        };
        let payment_method = detect_payment_method(&safe_desc);
        let detected_kind = detect_transaction_kind(&safe_desc, is_credit);
        let (cat, pred_conf) = categorize(&safe_desc, is_credit, &learned);

        let mut uncertain = Vec::new();
        if pred_conf < 0.6 {
            uncertain.push("category".to_string());
        }
        if merchant.encode_utf16().count() < 2 {
            uncertain.push("merchant".to_string());
        }
        let overall = (0.45_f32
            + if !reference_id.trim().is_empty() {
                0.2_f32
            } else {
                0.05_f32
            }
            + if merchant.encode_utf16().count() >= 3 {
                0.15_f32
            } else {
                0.0_f32
            }
            + pred_conf * 0.2_f32)
            .clamp(0.35_f32, 0.99_f32);

        let tx_id = format!("tx_{}", txs.len());
        txs.push(ParsedTransaction {
            id: tx_id,
            date_epoch_millis: local_date_start_millis_ist(y, m, d),
            amount,
            is_credit,
            detected_kind: detected_kind.to_string(),
            merchant: if merchant.trim().is_empty() {
                take_utf16(&safe_desc, 40)
            } else {
                merchant
            },
            description: safe_desc,
            suggested_category: cat,
            payment_method: payment_method.to_string(),
            reference_id,
            source: source_name.clone(),
            confidence_score: overall,
            status: if uncertain.is_empty() {
                "PENDING".to_string()
            } else {
                "UNCERTAIN".to_string()
            },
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

    Ok(json!({
        "source": source_name,
        "detectedBankOrApp": detected_bank,
        "warnings": warnings,
        "transactions": txs,
    })
    .to_string())
}

fn ocr_app_label(src: &str) -> &'static str {
    match src {
        "GPAY_SCREENSHOT" => "Google Pay",
        "PHONEPE_SCREENSHOT" => "PhonePe",
        "PAYTM_SCREENSHOT" => "Paytm",
        "SMS_TEXT" => "Bank / UPI Alert",
        "BILL_PHOTO" => "Bill / Receipt",
        _ => source_display_name(src),
    }
}

fn extract_best_ocr_amount(text: &str, src: &str) -> Option<i64> {
    static TOTAL_RE: OnceLock<Regex> = OnceLock::new();
    static CURR_RE: OnceLock<Regex> = OnceLock::new();
    static FALLBACK_RE: OnceLock<Regex> = OnceLock::new();

    if src == "BILL_PHOTO" {
        let re = TOTAL_RE.get_or_init(|| {
            Regex::new(r"(?i)(?:grand\s*total|net\s*payable|amount\s*payable|total\s*amount|invoice\s*total|total)\s*[:\-=₹rs.\s]*([\d,]+(?:\.\d{1,2})?)").unwrap()
        });
        let vals: Vec<i64> = re
            .captures_iter(text)
            .filter_map(|c| parse_money_paise_opt(&c[1]))
            .filter(|&v| v > 0)
            .collect();
        if let Some(m) = vals.into_iter().max() {
            return Some(m);
        }
    }

    let curr_re = CURR_RE
        .get_or_init(|| Regex::new(r"(?i)(?:₹|Rs\.?|INR)\s*([\d,]+(?:\.\d{1,2})?)").unwrap());
    let curr_vals: Vec<i64> = curr_re
        .captures_iter(text)
        .filter_map(|c| parse_money_paise_opt(&c[1]))
        .filter(|&v| (100..=10_000_000_000).contains(&v))
        .collect();
    if !curr_vals.is_empty() {
        return if src == "BILL_PHOTO" {
            curr_vals.into_iter().max()
        } else {
            curr_vals.into_iter().next()
        };
    }

    let fb_re = FALLBACK_RE.get_or_init(|| Regex::new(r"(?m)^\s*([\d,]+\.\d{2})\s*$").unwrap());
    fb_re
        .captures_iter(text)
        .filter_map(|c| parse_money_paise_opt(&c[1]))
        .filter(|&v| v > 0)
        .max()
}

fn clean_merchant_line(raw: &str) -> String {
    static RE: OnceLock<Regex> = OnceLock::new();
    static WS: OnceLock<Regex> = OnceLock::new();
    let s1 = RE
        .get_or_init(|| Regex::new(r"(?i)(verified|bank|completed|successful|paid|@\w+)").unwrap())
        .replace_all(raw, "");
    let s2 = WS
        .get_or_init(|| Regex::new(r"\s+").unwrap())
        .replace_all(&s1, " ");
    let t = take_utf16(s2.trim(), 42);
    if t.trim().is_empty() {
        "Unknown Merchant".to_string()
    } else {
        t
    }
}

fn extract_ocr_merchant(lines: &[String], src: &str, is_credit: bool) -> String {
    static CREDIT_RE: OnceLock<Regex> = OnceLock::new();
    static DEBIT_RE: OnceLock<Regex> = OnceLock::new();
    static BILL_SKIP_RE: OnceLock<Regex> = OnceLock::new();
    static SMS_AT_RE: OnceLock<Regex> = OnceLock::new();

    let label_re = if is_credit {
        CREDIT_RE.get_or_init(|| {
            Regex::new(r"(?i)(?:from|received from|sender)\s*[:\-]?\s*(.+)").unwrap()
        })
    } else {
        DEBIT_RE.get_or_init(|| {
            Regex::new(r"(?i)(?:paid to|sent to|payment to|merchant|payee|to)\s*[:\-]?\s*(.+)")
                .unwrap()
        })
    };
    for (i, line) in lines.iter().enumerate() {
        if let Some(c) = label_re.captures(line) {
            let cand = c[1].trim();
            let len = cand.encode_utf16().count();
            if (2..=48).contains(&len)
                && !cand.starts_with('₹')
                && !cand.eq_ignore_ascii_case("you")
            {
                return clean_merchant_line(cand);
            }
            if let Some(next) = lines.get(i + 1) {
                let nt = next.trim();
                let nlen = nt.encode_utf16().count();
                if (2..=48).contains(&nlen) && !nt.starts_with('₹') {
                    return clean_merchant_line(nt);
                }
            }
        }
    }
    if src == "BILL_PHOTO" {
        let skip = BILL_SKIP_RE.get_or_init(|| {
            Regex::new(r"(?i)(tax invoice|receipt|bill|gstin|phone|tel|date|original)").unwrap()
        });
        for l in lines {
            let len = l.encode_utf16().count();
            if (3..=45).contains(&len)
                && !skip.is_match(l)
                && l.chars().filter(|c| c.is_alphabetic()).count() >= 3
            {
                return clean_merchant_line(l);
            }
        }
    }
    let full = lines.join(" ");
    let sms = SMS_AT_RE.get_or_init(|| {
        Regex::new(
            r"(?i)\b(?:at|to|info:)\s+([A-Za-z0-9 &.'\-]{3,35})\s+(?:on|ref|via|avl|upi|bal)",
        )
        .unwrap()
    });
    if let Some(c) = sms.captures(&full) {
        return clean_merchant_line(&c[1]);
    }
    "Unknown Merchant".to_string()
}

fn extract_ocr_ref_id(text: &str) -> String {
    static RES: OnceLock<[Regex; 6]> = OnceLock::new();
    let res = RES.get_or_init(|| {
        [
            Regex::new(r"(?i)upi\s*transaction\s*id\s*[:\-]?\s*([A-Za-z0-9]{8,24})").unwrap(),
            Regex::new(r"(?i)upi\s*ref(?:erence)?\s*(?:no\.?|id)?\s*[:\-]?\s*([A-Za-z0-9]{8,24})")
                .unwrap(),
            Regex::new(r"(?i)google\s*transaction\s*id\s*[:\-]?\s*([A-Za-z0-9\-_]{8,28})").unwrap(),
            Regex::new(r"(?i)utr\s*(?:no\.?)?\s*[:\-]?\s*([A-Za-z0-9]{10,22})").unwrap(),
            Regex::new(r"(?i)transaction\s*id\s*[:\-]?\s*([A-Za-z0-9]{8,24})").unwrap(),
            Regex::new(r"(?i)order\s*id\s*[:\-]?\s*([A-Za-z0-9\-]{8,24})").unwrap(),
        ]
    });
    for re in res {
        if let Some(c) = re.captures(text) {
            return c[1].trim().to_string();
        }
    }
    String::new()
}

/// Port of `parseUpiReceiptOcrJson` (`AlphaParserFacade.java:32`).
pub fn parse_upi_receipt_ocr_json(
    raw_text: String,
    source_hint: String,
    learned_mappings_json: String,
    fallback_date_iso: String,
) -> Result<String, String> {
    static CREDIT_RE: OnceLock<Regex> = OnceLock::new();
    static DEBIT_RE: OnceLock<Regex> = OnceLock::new();
    static GST_RE: OnceLock<Regex> = OnceLock::new();

    if !source_hint.is_empty() {
        valid_import_source(&source_hint)?;
    }
    let learned: BTreeMap<String, String> = if learned_mappings_json.trim().is_empty() {
        BTreeMap::new()
    } else {
        serde_json::from_str(&learned_mappings_json).map_err(json_err)?
    };
    let fb = parse_indian_date_tuple(&fallback_date_iso).ok_or_else(|| {
        format!("DateTimeParseException: Text '{fallback_date_iso}' could not be parsed")
    })?;

    let safe_text = redact_sensitive(&raw_text);
    if safe_text.trim().is_empty() {
        let src = if source_hint.is_empty() {
            "BILL_PHOTO"
        } else {
            source_hint.as_str()
        };
        return Ok(json!({
            "source": src,
            "detectedBankOrApp": "",
            "warnings": ["No readable text detected."],
            "transactions": [],
        })
        .to_string());
    }

    let detected_source = if source_hint.is_empty() {
        detect_ocr_source(safe_text.clone())?
    } else {
        source_hint
    };
    let app_label = ocr_app_label(&detected_source);
    let lines: Vec<String> = safe_text
        .lines()
        .map(|l| l.trim().to_string())
        .filter(|l| !l.is_empty())
        .collect();

    let Some(amount) = extract_best_ocr_amount(&safe_text, &detected_source) else {
        return Ok(json!({
            "source": detected_source,
            "detectedBankOrApp": app_label,
            "warnings": ["Could not confidently detect a transaction amount. Please verify the image or enter manually."],
            "transactions": [],
        })
        .to_string());
    };
    if amount <= 0 {
        return Ok(json!({
            "source": detected_source,
            "detectedBankOrApp": app_label,
            "warnings": ["Could not confidently detect a transaction amount. Please verify the image or enter manually."],
            "transactions": [],
        })
        .to_string());
    }

    let cr_re = CREDIT_RE.get_or_init(|| {
        Regex::new(r"(?i)\b(received from|credited|money received|payment received|refund received|deposited)\b").unwrap()
    });
    let dr_re = DEBIT_RE.get_or_init(|| {
        Regex::new(r"(?i)\b(paid to|sent to|debited from|payment to|grand total|total payable|net amount)\b").unwrap()
    });
    let is_credit = cr_re.is_match(&safe_text) && !dr_re.is_match(&safe_text);

    let extracted_date = extract_first_date_tuple(&safe_text);
    let (y, m, d) = extracted_date.unwrap_or(fb);
    let merchant = extract_ocr_merchant(&lines, &detected_source, is_credit);
    let ref_id = extract_ocr_ref_id(&safe_text);
    let payment_method = match detected_source.as_str() {
        "GPAY_SCREENSHOT" | "PHONEPE_SCREENSHOT" | "PAYTM_SCREENSHOT" => "UPI",
        "BILL_PHOTO" => {
            let pm = detect_payment_method(&safe_text);
            if pm != "NET_BANKING" { pm } else { "CASH" }
        }
        _ => detect_payment_method(&safe_text),
    };
    let kind = detect_transaction_kind(&format!("{merchant} {safe_text}"), is_credit);
    let top5 = lines.iter().take(5).cloned().collect::<Vec<_>>().join(" ");
    let (cat, pred_conf) = categorize(&format!("{merchant} {top5}"), is_credit, &learned);

    let mut uncertain = Vec::new();
    if extracted_date.is_none() {
        uncertain.push("date".to_string());
    }
    if merchant.eq_ignore_ascii_case("Unknown Merchant") {
        uncertain.push("merchant".to_string());
    }
    if pred_conf < 0.6 {
        uncertain.push("category".to_string());
    }
    if detected_source != "BILL_PHOTO" && ref_id.trim().is_empty() {
        uncertain.push("referenceId".to_string());
    }

    let conf = (0.35_f32
        + 0.25_f32
        + if extracted_date.is_some() {
            0.15_f32
        } else {
            0.0_f32
        }
        + if !ref_id.trim().is_empty() {
            0.12_f32
        } else {
            0.0_f32
        }
        + if !merchant.eq_ignore_ascii_case("Unknown Merchant") {
            0.10_f32
        } else {
            0.0_f32
        }
        + pred_conf * 0.08_f32)
        .clamp(0.35_f32, 0.99_f32);

    let gst_re = GST_RE.get_or_init(|| Regex::new(r"(?i)gstin\s*[:\-]?\s*([0-9A-Z]{15})").unwrap());
    let suffix = gst_re
        .captures(&safe_text)
        .map(|c| format!(" (GSTIN: {})", &c[1]))
        .unwrap_or_default();
    let desc = format!(
        "Imported from {}: {merchant}{suffix}",
        source_display_name(&detected_source)
    );

    let tx = ParsedTransaction {
        id: "tx_0".to_string(),
        date_epoch_millis: local_date_start_millis_ist(y, m, d),
        amount,
        is_credit,
        detected_kind: kind.to_string(),
        merchant,
        description: desc,
        suggested_category: cat,
        payment_method: payment_method.to_string(),
        reference_id: ref_id,
        source: detected_source.clone(),
        confidence_score: conf,
        status: if uncertain.is_empty() {
            "PENDING".to_string()
        } else {
            "UNCERTAIN".to_string()
        },
        uncertain_fields: uncertain,
        duplicate_of_entry_id: None,
        duplicate_reason: None,
        raw_snippet: take_utf16(&safe_text.replace('\n', " "), 200),
        selected: true,
    };

    Ok(json!({
        "source": detected_source,
        "detectedBankOrApp": app_label,
        "warnings": [],
        "transactions": [tx],
    })
    .to_string())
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

fn validate_recon_status(s: &str) -> Result<(), String> {
    match s {
        "PENDING" | "RECONCILED" | "UNCERTAIN" | "DUPLICATE_FLAGGED" => Ok(()),
        _ => Err(format!(
            "kotlinx.serialization.SerializationException: ReconciliationStatus does not contain element '{s}'"
        )),
    }
}

/// Port of `reconcileAgainstLedgerJson` (`AlphaParserFacade.java:41`).
pub fn reconcile_against_ledger_json(
    candidates_json: String,
    existing_entries_json: String,
) -> Result<String, String> {
    let candidates: Vec<ParsedTransaction> =
        serde_json::from_str(&candidates_json).map_err(json_err)?;
    let existing: Vec<JournalEntryMin> =
        serde_json::from_str(&existing_entries_json).map_err(json_err)?;
    for c in &candidates {
        if !matches!(
            c.source.as_str(),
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
                c.source
            ));
        }
        validate_kind(&c.detected_kind)?;
        validate_payment_method(&c.payment_method)?;
        validate_recon_status(&c.status)?;
    }
    for e in &existing {
        validate_kind(&e.kind)?;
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
        validate_payment_method(&e.payment_method)?;
        validate_recon_status(&e.reconciliation_status)?;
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
    let active_existing: Vec<&JournalEntryMin> =
        existing.iter().filter(|e| !e.is_deleted).collect();

    let mut seen_in_batch: Vec<ParsedTransaction> = Vec::new();
    let mut dup_count = 0usize;
    let mut uncertain_count = 0usize;
    let mut reconciled_count = 0usize;
    let mut processed: Vec<ParsedTransaction> = Vec::with_capacity(candidates.len());

    for item in candidates {
        if item.reference_id.len() >= 6
            && let Some(exact) = active_existing.iter().find(|e| {
                !e.reference_id.trim().is_empty()
                    && e.reference_id.eq_ignore_ascii_case(&item.reference_id)
            })
        {
            dup_count += 1;
            reconciled_count += 1;
            let mut copy = item;
            copy.status = "DUPLICATE_FLAGGED".to_string();
            copy.duplicate_of_entry_id = Some(exact.id.clone());
            copy.duplicate_reason = Some(format!(
                "Exact UTR/Ref match ({}) with '{}'",
                copy.reference_id, exact.title
            ));
            copy.selected = false;
            processed.push(copy);
            continue;
        }

        if let Some(fuzzy) = active_existing.iter().find(|e| {
            let merch = if e.merchant.trim().is_empty() {
                &e.title
            } else {
                &e.merchant
            };
            e.amount_paise() == item.amount
                && (e.timestamp_millis - item.date_epoch_millis).abs() <= 2 * MS_PER_DAY
                && (merchant_similarity(merch.clone(), item.merchant.clone()).unwrap_or(0.0)
                    >= 0.45
                    || e.payment_method == item.payment_method)
        }) {
            dup_count += 1;
            reconciled_count += 1;
            let is_cross = fuzzy.import_source != item.source;
            let mut copy = item;
            copy.status = "DUPLICATE_FLAGGED".to_string();
            copy.duplicate_of_entry_id = Some(fuzzy.id.clone());
            copy.duplicate_reason = Some(if is_cross {
                format!(
                    "Cross-source match with {} entry '{}'",
                    source_display_name(&fuzzy.import_source),
                    fuzzy.title
                )
            } else {
                format!("Same amount & date (±2d) as '{}'", fuzzy.title)
            });
            copy.selected = false;
            processed.push(copy);
            continue;
        }

        if let Some(batch_dup) = seen_in_batch.iter().find(|prev| {
            (item.reference_id.len() >= 6
                && prev.reference_id.eq_ignore_ascii_case(&item.reference_id))
                || (prev.amount == item.amount
                    && prev.is_credit == item.is_credit
                    && (prev.date_epoch_millis - item.date_epoch_millis).abs() <= MS_PER_DAY
                    && merchant_similarity(prev.merchant.clone(), item.merchant.clone())
                        .unwrap_or(0.0)
                        >= 0.6)
        }) {
            dup_count += 1;
            let mut copy = item;
            copy.status = "DUPLICATE_FLAGGED".to_string();
            copy.duplicate_of_entry_id = Some(batch_dup.id.clone());
            copy.duplicate_reason = Some("Duplicate within this import batch".to_string());
            copy.selected = false;
            processed.push(copy);
            continue;
        }

        seen_in_batch.push(item.clone());
        let mut out = item;
        if !out.uncertain_fields.is_empty() || out.confidence_score < 0.7 {
            uncertain_count += 1;
            out.status = "UNCERTAIN".to_string();
        }
        processed.push(out);
    }

    let unique_count = processed.len() - dup_count;
    Ok(json!({
        "items": processed,
        "uniqueCount": unique_count,
        "duplicateCount": dup_count,
        "uncertainCount": uncertain_count,
        "reconciledPairCount": reconciled_count,
    })
    .to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn csv_and_dates_and_similarity() {
        assert_eq!(
            parse_indian_date("15/08/2026".into()).unwrap(),
            "2026-08-15"
        );
        assert_eq!(
            parse_indian_date("05 Apr 2026".into()).unwrap(),
            "2026-04-05"
        );
        assert!(
            merchant_similarity("Swiggy India Pvt Ltd".into(), "SWIGGY BANGALORE".into()).unwrap()
                >= 0.45
        );
        assert_eq!(
            detect_ocr_source("Paid via Google Pay @okaxis".into()).unwrap(),
            "GPAY_SCREENSHOT"
        );
    }
}
