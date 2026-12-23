//! Core shared utilities: Indian currency formatting, exact HALF_UP decimal parsing,
//! Luhn validation, sensitive credential redaction, untrusted document sanitization,
//! and Asia/Kolkata (IST) civil date & Indian Financial Year math.

#![forbid(unsafe_code)]

use regex::Regex;
use serde::Serialize;
use std::sync::OnceLock;

pub const IST_OFFSET_MS: i64 = 19_800_000;
pub const MS_PER_DAY: i64 = 86_400_000;

const SHORT_MONTHS: [&str; 12] = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];
const FULL_MONTHS: [&str; 12] = [
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
];

fn compile(re: &'static OnceLock<Regex>, pattern: &str) -> &'static Regex {
    re.get_or_init(|| {
        Regex::new(pattern).unwrap_or_else(|_| Regex::new("a^").expect("static fallback regex"))
    })
}

fn otp_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    compile(
        &RE,
        r"(?i)\b(otp|one[ -]?time[ -]?password|verification code)\s*[:\-=is]*\s*\d{4,8}\b",
    )
}
fn pin_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    compile(
        &RE,
        r"(?i)\b(upi[ -]?pin|atm[ -]?pin|mpin|tpin|card[ -]?pin|cvv|cvc)\s*[:\-=is]*\s*\d{3,6}\b",
    )
}
fn password_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    compile(
        &RE,
        r"(?i)\b(password|passwd|netbanking pwd|login pwd)\s*[:\-=is]+\s*\S{4,}",
    )
}
fn card_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    compile(&RE, r"\b(?:\d[ -]?){13,19}\b")
}
fn money_strip_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    compile(
        &RE,
        r"(?i)(rs\.?|inr|₹|/\-?|cr|dr|debited|credited|\s|\(|\)|,)",
    )
}
fn prompt_injection_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    compile(
        &RE,
        r"(?i)(ignore\s+(all\s+)?(previous|prior|above)\s+instructions?|system\s*:\s*|assistant\s*:\s*|<\s*/?\s*(system|prompt|instructions?)\s*>|you\s+are\s+now\s+)",
    )
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RedactionResult {
    pub has_sensitive_data: bool,
    pub findings: Vec<String>,
    pub redacted_text: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SanitizedDocument {
    pub sanitized_text: String,
    pub stripped_chars: usize,
    pub had_injection_marker: bool,
    pub was_truncated: bool,
}

/// Howard Hinnant's civil-from-days algorithm: returns (year, month 1..=12, day 1..=31).
pub fn civil_from_days(z: i64) -> (i64, u32, u32) {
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

/// Howard Hinnant's days-from-civil algorithm.
pub fn days_from_civil(y: i64, m: u32, d: u32) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = (y - era * 400) as u64;
    let mp = if m > 2 { m - 3 } else { m + 9 } as u64;
    let doy = (153 * mp + 2) / 5 + d as u64 - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe as i64 - 719_468
}

pub fn is_leap_year(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
}

pub fn days_in_month(y: i64, m: u32) -> u32 {
    match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 => {
            if is_leap_year(y) {
                29
            } else {
                28
            }
        }
        _ => 0,
    }
}

pub fn add_months_clamped(y: i64, m: u32, d: u32, delta: i64) -> (i64, u32, u32) {
    let total = y * 12 + (m as i64 - 1) + delta;
    let ny = total.div_euclid(12);
    let nm = (total.rem_euclid(12) + 1) as u32;
    let nd = d.min(days_in_month(ny, nm));
    (ny, nm, nd)
}

pub fn epoch_millis_to_ist_days(epoch_millis: i64) -> i64 {
    let offset: i128 = if epoch_millis < -2_019_706_400_000 {
        21_208_000
    } else {
        i128::from(IST_OFFSET_MS)
    };
    (i128::from(epoch_millis) + offset).div_euclid(i128::from(MS_PER_DAY)) as i64
}

pub fn epoch_millis_to_ist_date(epoch_millis: i64) -> (i64, u32, u32) {
    civil_from_days(epoch_millis_to_ist_days(epoch_millis))
}

pub fn local_date_start_millis_ist(y: i64, m: u32, d: u32) -> Result<i64, String> {
    if !(1..=12).contains(&m) {
        return Err(format!("DateTimeException: Invalid month: {m}"));
    }
    if d < 1 || d > days_in_month(y, m) {
        return Err(format!("DateTimeException: Invalid day: {d}"));
    }
    let offset = if y < 1906 { 21_208_000 } else { IST_OFFSET_MS };
    days_from_civil(y, m, d)
        .checked_mul(MS_PER_DAY)
        .and_then(|ms| ms.checked_sub(offset))
        .ok_or_else(|| "ArithmeticException: long overflow".to_string())
}

pub fn local_date_end_millis_ist(y: i64, m: u32, d: u32) -> Result<i64, String> {
    if !(1..=12).contains(&m) {
        return Err(format!("DateTimeException: Invalid month: {m}"));
    }
    if d < 1 || d > days_in_month(y, m) {
        return Err(format!("DateTimeException: Invalid day: {d}"));
    }
    let offset = if y < 1906 { 21_208_000 } else { IST_OFFSET_MS };
    (days_from_civil(y, m, d) + 1)
        .checked_mul(MS_PER_DAY)
        .and_then(|ms| ms.checked_sub(offset))
        .and_then(|ms| ms.checked_sub(1))
        .ok_or_else(|| "ArithmeticException: long overflow".to_string())
}

pub fn format_display_date(epoch_millis: i64) -> String {
    let (y, m, d) = epoch_millis_to_ist_date(epoch_millis);
    let yoe = if y <= 0 { 1 - y } else { y };
    let ystr = if yoe > 9999 {
        format!("+{yoe}")
    } else {
        format!("{yoe:04}")
    };
    format!("{d:02} {} {ystr}", SHORT_MONTHS[(m - 1) as usize])
}

pub fn format_short_date(epoch_millis: i64) -> String {
    let (_y, m, d) = epoch_millis_to_ist_date(epoch_millis);
    format!("{d:02} {}", SHORT_MONTHS[(m - 1) as usize])
}

pub fn format_month_year(epoch_millis: i64) -> String {
    let (y, m, _d) = epoch_millis_to_ist_date(epoch_millis);
    let yoe = if y <= 0 { 1 - y } else { y };
    let ystr = if yoe > 9999 {
        format!("+{yoe}")
    } else {
        format!("{yoe:04}")
    };
    format!("{} {ystr}", SHORT_MONTHS[(m - 1) as usize])
}

pub fn month_name(month: u32) -> Result<&'static str, String> {
    if !(1..=12).contains(&month) {
        return Err(format!("DateTimeException: Invalid month: {month}"));
    }
    Ok(FULL_MONTHS[(month - 1) as usize])
}

pub fn fy_label(start_year: i64) -> String {
    let end_year = (start_year as i32).wrapping_add(1);
    let mod100 = end_year.wrapping_rem(100);
    if mod100 < 0 {
        format!("FY {start_year}-{mod100}")
    } else {
        format!("FY {start_year}-{mod100:02}")
    }
}

pub fn fy_for_date(y: i64, m: u32, start_month: u32) -> i64 {
    if m >= start_month { y } else { y - 1 }
}

pub fn fy_quarter(y: i64, m: u32, start_year: i64, start_month: u32) -> i64 {
    let months = (y - start_year) * 12 + (i64::from(m) - i64::from(start_month));
    (months / 3).clamp(0, 3) + 1
}

pub fn parse_iso_date(s: &str) -> Result<(i64, u32, u32), String> {
    let parts: Vec<&str> = s.trim().split('-').collect();
    if parts.len() != 3 {
        return Err(format!("DateTimeParseException: Invalid ISO date '{s}'"));
    }
    let y: i64 = parts[0]
        .parse()
        .map_err(|_| format!("DateTimeParseException: Invalid year in '{s}'"))?;
    let m: u32 = parts[1]
        .parse()
        .map_err(|_| format!("DateTimeParseException: Invalid month in '{s}'"))?;
    let d: u32 = parts[2]
        .parse()
        .map_err(|_| format!("DateTimeParseException: Invalid day in '{s}'"))?;
    if !(1..=12).contains(&m) || d < 1 || d > days_in_month(y, m) {
        return Err(format!("DateTimeParseException: Invalid date '{s}'"));
    }
    Ok((y, m, d))
}

pub fn fmt_iso_date(y: i64, m: u32, d: u32) -> String {
    format!("{y:04}-{m:02}-{d:02}")
}

pub fn group_indian_digits(digits: &str) -> String {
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
    let mut out = Vec::with_capacity(units.len() + groups.len());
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

pub fn format_inr(
    paise: i64,
    show_decimals: bool,
    show_sign: bool,
    masked: bool,
    symbol: &str,
) -> String {
    if masked {
        return format!("{symbol} ••••••");
    }
    let is_neg = paise < 0;
    let abs_paise = paise.wrapping_abs();
    let rupees = abs_paise.wrapping_div(100);
    let rem_paise = abs_paise.wrapping_rem(100);
    let sign = if is_neg {
        "-"
    } else if show_sign && paise > 0 {
        "+"
    } else {
        ""
    };
    if show_decimals {
        let grouped = group_indian_digits(&rupees.to_string());
        format!("{sign}{symbol}{grouped}.{rem_paise:02}")
    } else {
        let rounded = if rem_paise >= 50 {
            rupees.wrapping_add(1)
        } else {
            rupees
        };
        format!(
            "{sign}{symbol}{}",
            group_indian_digits(&rounded.to_string())
        )
    }
}

pub fn format_inr_compact(paise: i64, masked: bool, symbol: &str) -> String {
    if masked {
        return format!("{symbol} •••");
    }
    let is_neg = paise < 0;
    let abs_rupees = (paise.wrapping_abs() as f64) / 100.0;
    let sign = if is_neg { "-" } else { "" };
    let trim = |v: f64| {
        let s = format!("{v:.2}");
        s.trim_end_matches('0').trim_end_matches('.').to_string()
    };
    if abs_rupees >= 10_000_000.0 {
        format!("{sign}{symbol}{}Cr", trim(abs_rupees / 10_000_000.0))
    } else if abs_rupees >= 100_000.0 {
        format!("{sign}{symbol}{}L", trim(abs_rupees / 100_000.0))
    } else if abs_rupees >= 1_000.0 {
        format!("{sign}{symbol}{}K", trim(abs_rupees / 1_000.0))
    } else {
        format_inr(paise, false, false, false, symbol)
    }
}

pub fn parse_money_paise(raw: &str) -> Option<i64> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return None;
    }
    let tb = trimmed.as_bytes();
    let neg = trimmed.starts_with('-')
        || (trimmed.starts_with('(') && trimmed.ends_with(')'))
        || (tb.len() >= 2 && tb[tb.len() - 2..].eq_ignore_ascii_case(b"dr"));
    let stripped = money_strip_regex().replace_all(trimmed, "");
    let s = stripped.strip_prefix('+').unwrap_or(&stripped);
    let cleaned = s.strip_prefix('-').unwrap_or(s);
    if cleaned.is_empty() || cleaned == "." {
        return None;
    }

    let bytes = cleaned.as_bytes();
    let mut idx = 0usize;
    let mut all = Vec::with_capacity(bytes.len());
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
        for _ in 0..usize::try_from(shift).ok()? {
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
    let signed = if neg {
        if val == (i64::MAX as u128) + 1 {
            i64::MIN
        } else if val <= i64::MAX as u128 {
            -(val as i64)
        } else {
            return None;
        }
    } else if val <= i64::MAX as u128 {
        val as i64
    } else {
        return None;
    };
    Some(signed)
}

pub fn passes_luhn(digits: &str) -> bool {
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

pub fn inspect_and_redact(input: &str) -> RedactionResult {
    if input.trim().is_empty() {
        return RedactionResult {
            has_sensitive_data: false,
            findings: Vec::new(),
            redacted_text: input.to_string(),
        };
    }
    let mut findings = Vec::new();
    let mut output = input.to_string();

    if otp_regex().is_match(&output) {
        findings.push("OTP".to_string());
        output = otp_regex()
            .replace_all(&output, "$1: [REDACTED]")
            .into_owned();
    }
    if pin_regex().is_match(&output) {
        findings.push("PIN/CVV".to_string());
        output = pin_regex()
            .replace_all(&output, "$1: [REDACTED]")
            .into_owned();
    }
    if password_regex().is_match(&output) {
        findings.push("Password".to_string());
        output = password_regex()
            .replace_all(&output, "$1: [REDACTED]")
            .into_owned();
    }
    let snap = output.clone();
    for m in card_regex().find_iter(&snap) {
        let raw = m.as_str();
        let digits: String = raw.chars().filter(|c| c.is_ascii_digit()).collect();
        if (13..=19).contains(&digits.len()) && passes_luhn(&digits) {
            if !findings.iter().any(|f| f == "Card Number") {
                findings.push("Card Number".to_string());
            }
            let masked = format!("XXXX-XXXX-XXXX-{}", &digits[digits.len() - 4..]);
            output = output.replace(raw, &masked);
        }
    }
    RedactionResult {
        has_sensitive_data: !findings.is_empty(),
        findings,
        redacted_text: output,
    }
}

/// Scrubs control characters, bidirectional overrides, zero-width chars,
/// and prompt-injection markers from untrusted OCR/PDF/CSV/LLM documents.
pub fn sanitize_untrusted_document(raw: &str, max_len: usize) -> SanitizedDocument {
    let mut stripped = 0usize;
    let mut cleaned = String::with_capacity(raw.len().min(max_len));
    for ch in raw.chars() {
        let code = ch as u32;
        let is_bad_ctrl = (code < 0x20 && ch != '\n' && ch != '\r' && ch != '\t')
            || code == 0x7F
            || (0x200B..=0x200F).contains(&code)
            || (0x202A..=0x202E).contains(&code)
            || (0x2066..=0x2069).contains(&code)
            || code == 0xFEFF;
        if is_bad_ctrl {
            stripped += 1;
        } else {
            cleaned.push(ch);
        }
    }
    let had_injection = prompt_injection_regex().is_match(&cleaned);
    let scrubbed = if had_injection {
        prompt_injection_regex()
            .replace_all(&cleaned, "[REMOVED_MARKER]")
            .into_owned()
    } else {
        cleaned
    };
    let mut was_truncated = false;
    let final_text = if scrubbed.chars().count() > max_len {
        was_truncated = true;
        scrubbed.chars().take(max_len).collect()
    } else {
        scrubbed
    };
    SanitizedDocument {
        sanitized_text: final_text,
        stripped_chars: stripped,
        had_injection_marker: had_injection,
        was_truncated,
    }
}

pub fn take_utf16(s: &str, max_units: usize) -> String {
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

pub fn pad_end_utf16(s: &str, target: usize) -> String {
    let cur = s.encode_utf16().count();
    if cur >= target {
        s.to_string()
    } else {
        format!("{s}{}", " ".repeat(target - cur))
    }
}

pub fn pad_start_utf16(s: &str, target: usize) -> String {
    let cur = s.encode_utf16().count();
    if cur >= target {
        s.to_string()
    } else {
        format!("{}{s}", " ".repeat(target - cur))
    }
}

pub fn sha256_hex(bytes: &[u8]) -> String {
    use sha2::{Digest, Sha256};
    let mut hasher = Sha256::new();
    hasher.update(bytes);
    let digest = hasher.finalize();
    let mut out = String::with_capacity(digest.len() * 2);
    for b in digest {
        out.push_str(&format!("{b:02x}"));
    }
    out
}
