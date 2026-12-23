//! Pure-Rust port of Alpha Finance `core/common` and `core/security` PIN backoff logic.
//! Matches Kotlin/JVM UTF-16 string indexing, wrapping integer math, HALF_UP rounding,
//! Asia/Kolkata (UTC+05:30) civil date conversion, Luhn validation, and credential redaction.

#![forbid(unsafe_code)]

use regex::Regex;
use serde_json::json;
use std::sync::OnceLock;

const IST_OFFSET_MS: i64 = 19_800_000; // Asia/Kolkata = UTC+05:30
const MS_PER_DAY: i64 = 86_400_000;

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

fn otp_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(
            r"(?i)\b(otp|one[ -]?time[ -]?password|verification code)\s*[:\-=is]*\s*\d{4,8}\b",
        )
        .unwrap()
    })
}

fn pin_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"(?i)\b(upi[ -]?pin|atm[ -]?pin|mpin|tpin|card[ -]?pin|cvv|cvc)\s*[:\-=is]*\s*\d{3,6}\b")
            .unwrap()
    })
}

fn password_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"(?i)\b(password|passwd|netbanking pwd|login pwd)\s*[:\-=is]+\s*\S{4,}")
            .unwrap()
    })
}

fn card_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new(r"\b(?:\d[ -]?){13,19}\b").unwrap())
}

fn money_strip_regex() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| {
        Regex::new(r"(?i)(rs\.?|inr|₹|/\-?|cr|dr|debited|credited|\s|\(|\)|,)").unwrap()
    })
}

/// Howard Hinnant's civil-from-days algorithm: returns (year, month 1..=12, day 1..=31).
fn civil_from_days(z: i64) -> (i64, u32, u32) {
    let z = z + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = (z - era * 146_097) as u64; // [0, 146096]
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365; // [0, 399]
    let y = yoe as i64 + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100); // [0, 365]
    let mp = (5 * doy + 2) / 153; // [0, 11]
    let d = doy - (153 * mp + 2) / 5 + 1; // [1, 31]
    let m = if mp < 10 { mp + 3 } else { mp - 9 }; // [1, 12]
    let y = if m <= 2 { y + 1 } else { y };
    (y, m as u32, d as u32)
}

/// Howard Hinnant's days-from-civil algorithm.
fn days_from_civil(y: i64, m: u32, d: u32) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = (y - era * 400) as u64; // [0, 399]
    let mp = if m > 2 { m - 3 } else { m + 9 } as u64;
    let doy = (153 * mp + 2) / 5 + d as u64 - 1; // [0, 365]
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy; // [0, 146096]
    era * 146_097 + doe as i64 - 719_468
}

fn is_leap_year(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
}

fn days_in_month(y: i64, m: i64) -> u32 {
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

fn validate_local_date(year: i64, month: i64, day: i64) -> Result<(i64, u32, u32), String> {
    if !(1..=12).contains(&month) {
        return Err(format!(
            "DateTimeException: Invalid value for MonthOfYear (valid values 1 - 12): {month}"
        ));
    }
    let dim = days_in_month(year, month);
    if day < 1 || day > i64::from(dim) {
        return Err(format!(
            "DateTimeException: Invalid value for DayOfMonth: {day}"
        ));
    }
    if !(-999_999_999..=999_999_999).contains(&year) {
        return Err(format!("DateTimeException: Invalid value for Year: {year}"));
    }
    Ok((year, month as u32, day as u32))
}

fn epoch_millis_to_ist_date(epoch_millis: i64) -> Result<(i64, u32, u32), String> {
    let offset: i128 = if epoch_millis < -2_019_706_400_000 {
        // Asia/Kolkata historical LMT before 1906-01-01 (+05:53:28)
        21_208_000
    } else {
        i128::from(IST_OFFSET_MS)
    };
    let ist_ms = i128::from(epoch_millis) + offset;
    let days = ist_ms.div_euclid(i128::from(MS_PER_DAY)) as i64;
    Ok(civil_from_days(days))
}

fn format_year_4(year: i64) -> String {
    // Java DateTimeFormatter pattern `yyyy` prints year-of-era (1 - year when year <= 0)
    // and prepends '+' when more than 4 digits.
    let yoe = if year <= 0 { 1 - year } else { year };
    if yoe > 9999 {
        format!("+{yoe}")
    } else {
        format!("{yoe:04}")
    }
}

fn trim_trailing_zero(value: f64) -> String {
    let formatted = format!("{value:.2}");
    let s = formatted.trim_end_matches('0').trim_end_matches('.');
    s.to_string()
}

/// Port of `formatInr` (`AlphaCommonFacade.java:8`).
pub fn format_inr(
    paise: i64,
    show_decimals: bool,
    show_sign: bool,
    masked: bool,
    symbol: String,
) -> Result<String, String> {
    if masked {
        return Ok(format!("{symbol} ••••••"));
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
        let grouped = group_indian_digits(rupees.to_string())?;
        let dec = if rem_paise < 0 {
            // Kotlin's remPaise.toString().padStart(2, '0') on negative numbers keeps '-'
            let s = rem_paise.to_string();
            if s.len() < 2 { format!("0{s}") } else { s }
        } else {
            format!("{rem_paise:02}")
        };
        Ok(format!("{sign}{symbol}{grouped}.{dec}"))
    } else {
        let rounded_rupees = if rem_paise >= 50 {
            rupees.wrapping_add(1)
        } else {
            rupees
        };
        let grouped = group_indian_digits(rounded_rupees.to_string())?;
        Ok(format!("{sign}{symbol}{grouped}"))
    }
}

/// Port of `formatInrCompact` (`AlphaCommonFacade.java:12`).
pub fn format_inr_compact(paise: i64, masked: bool, symbol: String) -> Result<String, String> {
    if masked {
        return Ok(format!("{symbol} •••"));
    }
    let is_neg = paise < 0;
    let abs_rupees = (paise.wrapping_abs() as f64) / 100.0;
    let sign = if is_neg { "-" } else { "" };
    if abs_rupees >= 1_00_00_000.0 {
        let cr = abs_rupees / 1_00_00_000.0;
        Ok(format!("{sign}{symbol}{}Cr", trim_trailing_zero(cr)))
    } else if abs_rupees >= 1_00_000.0 {
        let l = abs_rupees / 1_00_000.0;
        Ok(format!("{sign}{symbol}{}L", trim_trailing_zero(l)))
    } else if abs_rupees >= 1_000.0 {
        let k = abs_rupees / 1_000.0;
        Ok(format!("{sign}{symbol}{}K", trim_trailing_zero(k)))
    } else {
        format_inr(paise, false, false, false, symbol)
    }
}

/// Port of `groupIndianDigits` (`AlphaCommonFacade.java:16`).
/// Operates on UTF-16 code units to match Kotlin/JVM `String.length`, `takeLast`, `dropLast`.
pub fn group_indian_digits(digits: String) -> Result<String, String> {
    let units: Vec<u16> = digits.encode_utf16().collect();
    if units.len() <= 3 {
        return Ok(digits);
    }
    let mut out: Vec<u16> = Vec::with_capacity(units.len() + units.len() / 2);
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
    for (i, g) in groups.iter().rev().enumerate() {
        if i > 0 {
            out.push(b',' as u16);
        }
        out.extend_from_slice(g);
    }
    out.push(b',' as u16);
    out.extend_from_slice(last_three);
    Ok(String::from_utf16_lossy(&out))
}

/// Exact HALF_UP decimal parser matching Java `BigDecimal(cleaned).setScale(2, HALF_UP).movePointRight(2).longValueExact()`.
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
    if idx >= bytes.len() {
        return None;
    }

    let mut int_digits: Vec<u8> = Vec::new();
    let mut frac_digits: Vec<u8> = Vec::new();
    let mut seen_dot = false;
    let mut exp_part: i64 = 0;
    let mut has_digit = false;

    while idx < bytes.len() {
        let b = bytes[idx];
        if b.is_ascii_digit() {
            has_digit = true;
            if seen_dot {
                frac_digits.push(b - b'0');
            } else {
                int_digits.push(b - b'0');
            }
            idx += 1;
        } else if b == b'.' && !seen_dot {
            seen_dot = true;
            idx += 1;
        } else if b == b'e' || b == b'E' {
            idx += 1;
            if idx >= bytes.len() {
                return None;
            }
            let exp_str = std::str::from_utf8(&bytes[idx..]).ok()?;
            exp_part = exp_str.parse::<i64>().ok()?;
            idx = bytes.len();
        } else {
            return None;
        }
    }

    if !has_digit {
        return None;
    }

    // Build all digits + decimal point position (number of digits after shift = frac_digits.len() - exp_part)
    let mut all: Vec<u8> = Vec::with_capacity(int_digits.len() + frac_digits.len());
    all.extend_from_slice(&int_digits);
    all.extend_from_slice(&frac_digits);
    let scale = (frac_digits.len() as i64).checked_sub(exp_part)?;
    // We want scale == 2 (i.e., paise). Shift = 2 - scale.
    let shift = 2i64.checked_sub(scale)?;

    let value_u128: u128 = if shift >= 0 {
        let shift_usize = usize::try_from(shift).ok()?;
        let mut acc: u128 = 0;
        let first_nz = all.iter().position(|&d| d != 0).unwrap_or(all.len());
        if first_nz == all.len() {
            return Some(0);
        }
        for &d in &all[first_nz..] {
            acc = acc.checked_mul(10)?.checked_add(u128::from(d))?;
        }
        for _ in 0..shift_usize {
            acc = acc.checked_mul(10)?;
        }
        acc
    } else {
        let cut = usize::try_from(-shift).ok()?;
        if cut > all.len() {
            // Only non-zero if cut == all.len() + 1? No, < 0.5 always.
            return Some(0);
        }
        let keep = all.len() - cut;
        let mut acc: u128 = 0;
        for &d in &all[..keep] {
            acc = acc.checked_mul(10)?.checked_add(u128::from(d))?;
        }
        if all[keep] >= 5 {
            acc = acc.checked_add(1)?;
        }
        acc
    };

    if neg {
        if value_u128 == (i64::MAX as u128) + 1 {
            Some(i64::MIN)
        } else if value_u128 <= i64::MAX as u128 {
            Some(-(value_u128 as i64))
        } else {
            None
        }
    } else if value_u128 <= i64::MAX as u128 {
        Some(value_u128 as i64)
    } else {
        None
    }
}

/// Port of `parseMoneyPaise` (`AlphaCommonFacade.java:20`).
pub fn parse_money_paise(raw: String) -> Result<String, String> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Ok(String::new());
    }
    let tb = trimmed.as_bytes();
    let lower_end_dr = tb.len() >= 2 && tb[tb.len() - 2..].eq_ignore_ascii_case(b"dr");
    let negative = trimmed.starts_with('-')
        || (trimmed.starts_with('(') && trimmed.ends_with(')'))
        || lower_end_dr;
    let stripped = money_strip_regex().replace_all(trimmed, "");
    let s = stripped.strip_prefix('+').unwrap_or(&stripped);
    let cleaned = s.strip_prefix('-').unwrap_or(s);
    if cleaned.is_empty() || cleaned == "." {
        return Ok(String::new());
    }
    match parse_decimal_to_paise(cleaned) {
        Some(v) => {
            let final_v = if negative && v > 0 {
                v.wrapping_neg()
            } else {
                v
            };
            Ok(final_v.to_string())
        }
        None => Ok(String::new()),
    }
}

/// Port of `moneyPercentageOf` (`AlphaCommonFacade.java:24`).
pub fn money_percentage_of(paise: i64, total_paise: i64) -> Result<f64, String> {
    if total_paise == 0 {
        return Ok(0.0);
    }
    Ok((paise as f64 / total_paise as f64) * 100.0)
}

/// Port of `passesLuhn` (`AlphaCommonFacade.java:28`).
pub fn passes_luhn(digits: String) -> Result<bool, String> {
    let bytes = digits.as_bytes();
    if bytes.len() < 13 || bytes.iter().any(|b| !b.is_ascii_digit()) {
        return Ok(false);
    }
    let mut sum: i32 = 0;
    let mut double_digit = false;
    for &b in bytes.iter().rev() {
        let mut d = i32::from(b - b'0');
        if double_digit {
            d *= 2;
            if d > 9 {
                d -= 9;
            }
        }
        sum += d;
        double_digit = !double_digit;
    }
    Ok(sum % 10 == 0)
}

/// Port of `containsBlockedCredential` (`AlphaCommonFacade.java:32`).
pub fn contains_blocked_credential(input: String) -> Result<bool, String> {
    let (has, _, _) = inspect_and_redact_inner(&input);
    Ok(has)
}

fn inspect_and_redact_inner(input: &str) -> (bool, Vec<&'static str>, String) {
    if input.trim().is_empty() {
        return (false, Vec::new(), input.to_string());
    }
    let mut findings: Vec<&'static str> = Vec::new();
    let mut output = input.to_string();

    if otp_regex().is_match(&output) {
        findings.push("OTP");
        output = otp_regex()
            .replace_all(&output, "$1: [REDACTED]")
            .into_owned();
    }
    if pin_regex().is_match(&output) {
        findings.push("PIN/CVV");
        output = pin_regex()
            .replace_all(&output, "$1: [REDACTED]")
            .into_owned();
    }
    if password_regex().is_match(&output) {
        findings.push("Password");
        output = password_regex()
            .replace_all(&output, "$1: [REDACTED]")
            .into_owned();
    }

    let snapshot = output.clone();
    for m in card_regex().find_iter(&snapshot) {
        let raw_match = m.as_str();
        let digits: String = raw_match.chars().filter(|c| c.is_ascii_digit()).collect();
        if (13..=19).contains(&digits.len()) && passes_luhn(digits.clone()).unwrap_or(false) {
            if !findings.contains(&"Card Number") {
                findings.push("Card Number");
            }
            let last4 = &digits[digits.len() - 4..];
            let masked = format!("XXXX-XXXX-XXXX-{last4}");
            output = output.replace(raw_match, &masked);
        }
    }

    let has = !findings.is_empty();
    (has, findings, output)
}

/// Port of `inspectAndRedactJson` (`AlphaCommonFacade.java:36`).
pub fn inspect_and_redact_json(input: String) -> Result<String, String> {
    let (has, findings, redacted) = inspect_and_redact_inner(&input);
    Ok(json!({
        "hasSensitiveData": has,
        "findings": findings,
        "redactedText": redacted,
    })
    .to_string())
}

/// Port of `fyLabel` (`AlphaCommonFacade.java:40`).
pub fn fy_label(start_year: i64) -> Result<String, String> {
    let end_year = (start_year as i32).wrapping_add(1);
    let mod100 = end_year.wrapping_rem(100);
    let suffix = if mod100 < 0 {
        mod100.to_string()
    } else {
        format!("{mod100:02}")
    };
    Ok(format!("FY {start_year}-{suffix}"))
}

/// Port of `fyStartYear` (`AlphaCommonFacade.java:44`).
pub fn fy_start_year(year: i64, month: i64, start_month: i64) -> Result<i64, String> {
    let _ = validate_local_date(year, month, 1)?;
    if !(1..=12).contains(&start_month) {
        return Err(format!(
            "DateTimeException: Invalid value for MonthOfYear (valid values 1 - 12): {start_month}"
        ));
    }
    Ok(if month >= start_month { year } else { year - 1 })
}

/// Port of `fyQuarter` (`AlphaCommonFacade.java:48`).
pub fn fy_quarter(year: i64, month: i64, start_year: i64, start_month: i64) -> Result<i64, String> {
    let _ = validate_local_date(year, month, 1)?;
    if !(1..=12).contains(&start_month) {
        return Err(format!(
            "DateTimeException: Invalid value for MonthOfYear (valid values 1 - 12): {start_month}"
        ));
    }
    let months_from_start = (year - start_year)
        .wrapping_mul(12)
        .wrapping_add(month - start_month);
    let q = (months_from_start.wrapping_div(3)).clamp(0, 3) + 1;
    Ok(q)
}

/// Port of `fyForEpochMillis` (`AlphaCommonFacade.java:52`).
pub fn fy_for_epoch_millis(epoch_millis: i64) -> Result<String, String> {
    let (y, m, _d) = epoch_millis_to_ist_date(epoch_millis)?;
    let start_year = if m >= 4 { y } else { y - 1 };
    fy_label(start_year)
}

/// Port of `formatDisplayDate` (`AlphaCommonFacade.java:56`).
pub fn format_display_date(epoch_millis: i64) -> Result<String, String> {
    let (y, m, d) = epoch_millis_to_ist_date(epoch_millis)?;
    let mon = SHORT_MONTHS[(m - 1) as usize];
    Ok(format!("{d:02} {mon} {}", format_year_4(y)))
}

/// Port of `formatShortDate` (`AlphaCommonFacade.java:60`).
pub fn format_short_date(epoch_millis: i64) -> Result<String, String> {
    let (_y, m, d) = epoch_millis_to_ist_date(epoch_millis)?;
    let mon = SHORT_MONTHS[(m - 1) as usize];
    Ok(format!("{d:02} {mon}"))
}

/// Port of `formatMonthYear` (`AlphaCommonFacade.java:64`).
pub fn format_month_year(epoch_millis: i64) -> Result<String, String> {
    let (y, m, _d) = epoch_millis_to_ist_date(epoch_millis)?;
    let mon = SHORT_MONTHS[(m - 1) as usize];
    Ok(format!("{mon} {}", format_year_4(y)))
}

/// Port of `monthName` (`AlphaCommonFacade.java:68`).
pub fn month_name(month: i64) -> Result<String, String> {
    if !(1..=12).contains(&month) {
        return Err(format!(
            "DateTimeException: Invalid value for MonthOfYear (valid values 1 - 12): {month}"
        ));
    }
    Ok(FULL_MONTHS[(month - 1) as usize].to_string())
}

/// Port of `localDateStartMillis` (`AlphaCommonFacade.java:72`).
pub fn local_date_start_millis(year: i64, month: i64, day: i64) -> Result<i64, String> {
    let (y, m, d) = validate_local_date(year, month, day)?;
    let days = days_from_civil(y, m, d);
    let offset = if y < 1906 {
        21_208_000_i64
    } else {
        IST_OFFSET_MS
    };
    days.checked_mul(MS_PER_DAY)
        .and_then(|ms| ms.checked_sub(offset))
        .ok_or_else(|| "long overflow".to_string())
}

/// Port of `localDateEndMillis` (`AlphaCommonFacade.java:76`).
pub fn local_date_end_millis(year: i64, month: i64, day: i64) -> Result<i64, String> {
    let (y, m, d) = validate_local_date(year, month, day)?;
    let next_days = days_from_civil(y, m, d) + 1;
    let offset = if y < 1906 {
        21_208_000_i64
    } else {
        IST_OFFSET_MS
    };
    next_days
        .checked_mul(MS_PER_DAY)
        .and_then(|ms| ms.checked_sub(offset))
        .and_then(|ms| ms.checked_sub(1))
        .ok_or_else(|| "long overflow".to_string())
}

/// Port of `pinLockoutDurationMillis` (`AlphaCommonFacade.java:80`).
pub fn pin_lockout_duration_millis(failed_attempts: i64) -> Result<i64, String> {
    const MAX_FREE_ATTEMPTS: i64 = 5;
    if failed_attempts < MAX_FREE_ATTEMPTS {
        return Ok(0);
    }
    let exponent = (failed_attempts - MAX_FREE_ATTEMPTS).min(5);
    Ok(30_000_i64 * (1_i64 << exponent))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn indian_currency_and_luhn() {
        assert_eq!(
            format_inr(12_500_050, true, false, false, "₹".into()).unwrap(),
            "₹1,25,000.50"
        );
        assert_eq!(
            format_inr(-50000, false, false, false, "₹".into()).unwrap(),
            "-₹500"
        );
        assert_eq!(
            format_inr_compact(2_50_00_000_00, false, "₹".into()).unwrap(),
            "₹2.5Cr"
        );
        assert_eq!(
            parse_money_paise("₹1,25,000.50".into()).unwrap(),
            "12500050"
        );
        assert_eq!(parse_money_paise("(500.00)".into()).unwrap(), "-50000");
        assert_eq!(passes_luhn("4532015112830366".into()).unwrap(), true);
        assert_eq!(passes_luhn("4532015112830367".into()).unwrap(), false);
        assert_eq!(pin_lockout_duration_millis(4).unwrap(), 0);
        assert_eq!(pin_lockout_duration_millis(5).unwrap(), 30_000);
        assert_eq!(pin_lockout_duration_millis(12).unwrap(), 960_000);
    }
}
