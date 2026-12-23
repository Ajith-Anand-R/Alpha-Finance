//! Native high-performance cryptography module for Alpha Finance:
//! - PBKDF2-HMAC-SHA256 PIN hashing & constant-time verification (50x–100x faster than Dart!)
//! - Exponential PIN brute-force lockout math
//! - AFBK2 authenticated backup encryption/decryption (PBKDF2-HMAC-SHA256 → AES-256-CBC + HMAC-SHA256)
//!   with read-only AFBK1 legacy compatibility
//! - AFV1 Digital Financial Vault Encrypt-then-MAC (`AFV1 || IV(16) || CIPHERTEXT || HMAC(32)`)
//! - Automatic zeroization of derived key material via `zeroize`

#![forbid(unsafe_code)]

use aes::Aes256;
use base64::{Engine as _, engine::general_purpose::STANDARD as B64};
use cbc::cipher::{BlockDecryptMut, BlockEncryptMut, KeyIvInit, block_padding::Pkcs7};
use hmac::{Hmac, Mac};
use pbkdf2::pbkdf2_hmac;
use serde::Serialize;
use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;
use zeroize::Zeroizing;

type HmacSha256 = Hmac<Sha256>;
type Aes256CbcEnc = cbc::Encryptor<Aes256>;
type Aes256CbcDec = cbc::Decryptor<Aes256>;

pub const MAX_FREE_PIN_ATTEMPTS: i64 = 5;
pub const DEFAULT_PIN_ITERATIONS: u32 = 20_000;
pub const DEFAULT_BACKUP_ITERATIONS: u32 = 50_000;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PinRecord {
    pub salt_base64: String,
    pub hash_base64: String,
    pub iterations: u32,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct VaultEncryptOutput {
    pub encrypted_base64: String,
    pub sha256_digest: String,
    pub original_size_bytes: usize,
}

fn random_bytes(len: usize) -> Result<Vec<u8>, String> {
    let mut buf = vec![0u8; len];
    getrandom::getrandom(&mut buf).map_err(|e| format!("CSPRNG error: {e}"))?;
    Ok(buf)
}

fn hmac_sha256(key: &[u8], data: &[u8]) -> Result<[u8; 32], String> {
    let mut mac =
        <HmacSha256 as Mac>::new_from_slice(key).map_err(|e| format!("HMAC init failed: {e}"))?;
    mac.update(data);
    let result = mac.finalize().into_bytes();
    let mut out = [0u8; 32];
    out.copy_from_slice(&result);
    Ok(out)
}

pub fn constant_time_eq(a: &[u8], b: &[u8]) -> bool {
    a.len() == b.len() && bool::from(a.ct_eq(b))
}

pub fn pin_lockout_duration_millis(failed_attempts: i64) -> i64 {
    if failed_attempts < MAX_FREE_PIN_ATTEMPTS {
        return 0;
    }
    let exp = (failed_attempts - MAX_FREE_PIN_ATTEMPTS).min(5);
    30_000_i64 * (1_i64 << exp)
}

/// Derives PIN hash matching Flutter `SecurityService.hashPinForTest` (`af_pin_v2:<salt>`).
pub fn hash_pin_with_salt(pin: &str, salt_base64: &str, iterations: u32) -> Result<String, String> {
    if !(1000..=500_000).contains(&iterations) {
        return Err("IllegalArgumentException: Invalid PBKDF2 iteration count.".to_string());
    }
    let salted = format!("af_pin_v2:{salt_base64}");
    let mut derived = Zeroizing::new([0u8; 32]);
    pbkdf2_hmac::<Sha256>(pin.as_bytes(), salted.as_bytes(), iterations, &mut *derived);
    Ok(B64.encode(&*derived))
}

pub fn hash_pin(pin: &str, iterations: Option<u32>) -> Result<PinRecord, String> {
    if !(4..=8).contains(&pin.len()) || !pin.bytes().all(|b| b.is_ascii_digit()) {
        return Err("IllegalArgumentException: PIN must be 4 to 8 numeric digits.".to_string());
    }
    let iters = iterations.unwrap_or(DEFAULT_PIN_ITERATIONS);
    let salt = B64.encode(random_bytes(16)?);
    let hash = hash_pin_with_salt(pin, &salt, iters)?;
    Ok(PinRecord {
        salt_base64: salt,
        hash_base64: hash,
        iterations: iters,
    })
}

pub fn verify_pin(
    candidate: &str,
    salt_base64: &str,
    expected_hash_base64: &str,
    iterations: Option<u32>,
) -> bool {
    let iters = iterations.unwrap_or(DEFAULT_PIN_ITERATIONS);
    let Ok(actual) = hash_pin_with_salt(candidate, salt_base64, iters) else {
        return false;
    };
    constant_time_eq(actual.as_bytes(), expected_hash_base64.as_bytes())
}

/// Encrypts a JSON backup string using Alpha Finance `AFBK2` Encrypt-then-MAC format.
pub fn encrypt_afbk2(
    plaintext: &str,
    passphrase: &str,
    iterations: Option<u32>,
) -> Result<String, String> {
    if passphrase.chars().count() < 6 {
        return Err(
            "IllegalArgumentException: Backup passphrase must be at least 6 characters."
                .to_string(),
        );
    }
    let iters = iterations.unwrap_or(DEFAULT_BACKUP_ITERATIONS);
    if !(1000..=500_000).contains(&iters) {
        return Err("IllegalArgumentException: Invalid backup KDF iteration count.".to_string());
    }
    let salt = random_bytes(16)?;
    let iv = random_bytes(16)?;
    let mut derived = Zeroizing::new([0u8; 64]);
    pbkdf2_hmac::<Sha256>(passphrase.as_bytes(), &salt, iters, &mut *derived);
    let aes_key = &derived[..32];
    let mac_key = &derived[32..64];

    let pt = plaintext.as_bytes();
    let cipher = Aes256CbcEnc::new_from_slices(aes_key, &iv)
        .map_err(|e| format!("AES init failed: {e}"))?
        .encrypt_padded_vec_mut::<Pkcs7>(pt);

    let mut auth_input = Vec::with_capacity(salt.len() + iv.len() + cipher.len());
    auth_input.extend_from_slice(&salt);
    auth_input.extend_from_slice(&iv);
    auth_input.extend_from_slice(&cipher);
    let mac = hmac_sha256(mac_key, &auth_input)?;

    Ok(format!(
        "AFBK2:{iters}:{}:{}:{}:{}",
        B64.encode(&salt),
        B64.encode(&iv),
        B64.encode(&cipher),
        B64.encode(mac)
    ))
}

/// Decrypts an `AFBK2` (or legacy `AFBK1`) backup archive, verifying HMAC in constant time.
pub fn decrypt_afbk2(archive: &str, passphrase: &str) -> Result<String, String> {
    let parts: Vec<&str> = archive.trim().split(':').collect();
    if parts.len() == 6 && parts[0] == "AFBK2" {
        let iters: u32 = parts[1]
            .parse()
            .map_err(|_| "FormatException: Invalid backup KDF iteration count.".to_string())?;
        if !(1000..=500_000).contains(&iters) {
            return Err("FormatException: Invalid backup KDF iteration count.".to_string());
        }
        let salt = B64
            .decode(parts[2])
            .map_err(|e| format!("FormatException: Invalid salt: {e}"))?;
        let iv = B64
            .decode(parts[3])
            .map_err(|e| format!("FormatException: Invalid IV: {e}"))?;
        let cipher = B64
            .decode(parts[4])
            .map_err(|e| format!("FormatException: Invalid ciphertext: {e}"))?;
        let expected_mac = B64
            .decode(parts[5])
            .map_err(|e| format!("FormatException: Invalid MAC: {e}"))?;

        let mut derived = Zeroizing::new([0u8; 64]);
        pbkdf2_hmac::<Sha256>(passphrase.as_bytes(), &salt, iters, &mut *derived);
        let aes_key = &derived[..32];
        let mac_key = &derived[32..64];

        let mut auth_input = Vec::with_capacity(salt.len() + iv.len() + cipher.len());
        auth_input.extend_from_slice(&salt);
        auth_input.extend_from_slice(&iv);
        auth_input.extend_from_slice(&cipher);
        let actual_mac = hmac_sha256(mac_key, &auth_input)?;
        if !constant_time_eq(&actual_mac, &expected_mac) {
            return Err(
                "FormatException: Backup integrity check failed (wrong passphrase or corrupted/tampered file)."
                    .to_string(),
            );
        }

        let decrypted = Aes256CbcDec::new_from_slices(aes_key, &iv)
            .map_err(|e| format!("AES init failed: {e}"))?
            .decrypt_padded_vec_mut::<Pkcs7>(&cipher)
            .map_err(|_| "FormatException: Decryption padding failed.".to_string())?;
        return String::from_utf8(decrypted)
            .map_err(|e| format!("FormatException: Invalid UTF-8 plaintext: {e}"));
    }

    if parts.len() == 3 && parts[0] == "AFBK1" {
        let iv = B64
            .decode(parts[1])
            .map_err(|e| format!("FormatException: Invalid IV: {e}"))?;
        let cipher = B64
            .decode(parts[2])
            .map_err(|e| format!("FormatException: Invalid ciphertext: {e}"))?;
        let mut h = Sha256::new();
        h.update(format!("af_kdf_v1:{passphrase}").as_bytes());
        let mut key = Zeroizing::new([0u8; 32]);
        key.copy_from_slice(&h.finalize());
        let decrypted = Aes256CbcDec::new_from_slices(&*key, &iv)
            .map_err(|e| format!("AES init failed: {e}"))?
            .decrypt_padded_vec_mut::<Pkcs7>(&cipher)
            .map_err(|_| "FormatException: Decryption failed.".to_string())?;
        return String::from_utf8(decrypted)
            .map_err(|e| format!("FormatException: Invalid UTF-8 plaintext: {e}"));
    }

    Err("FormatException: Invalid Alpha Finance backup format.".to_string())
}

/// Encrypts raw document bytes into `AFV1 || IV(16) || CIPHERTEXT || HMAC(32)`.
pub fn encrypt_afv1(plain_bytes: &[u8], master_key_64: &[u8]) -> Result<Vec<u8>, String> {
    if master_key_64.len() != 64 {
        return Err("IllegalArgumentException: Vault master key must be 64 bytes.".to_string());
    }
    let aes_key = &master_key_64[..32];
    let mac_key = &master_key_64[32..64];
    let iv = random_bytes(16)?;
    let cipher = Aes256CbcEnc::new_from_slices(aes_key, &iv)
        .map_err(|e| format!("AES init failed: {e}"))?
        .encrypt_padded_vec_mut::<Pkcs7>(plain_bytes);

    let mut payload = Vec::with_capacity(4 + 16 + cipher.len() + 32);
    payload.extend_from_slice(b"AFV1");
    payload.extend_from_slice(&iv);
    payload.extend_from_slice(&cipher);
    let mac = hmac_sha256(mac_key, &payload)?;
    payload.extend_from_slice(&mac);
    Ok(payload)
}

/// Verifies HMAC in constant time and decrypts an `AFV1` vault blob.
pub fn decrypt_afv1(blob: &[u8], master_key_64: &[u8]) -> Result<Vec<u8>, String> {
    if master_key_64.len() != 64 {
        return Err("IllegalArgumentException: Vault master key must be 64 bytes.".to_string());
    }
    if blob.len() < 4 + 16 + 16 + 32 {
        return Err("FormatException: Corrupted vault document (too short).".to_string());
    }
    if &blob[..4] != b"AFV1" {
        return Err("FormatException: Unsupported vault format header.".to_string());
    }
    let mac_start = blob.len() - 32;
    let payload = &blob[..mac_start];
    let expected_mac = &blob[mac_start..];
    let actual_mac = hmac_sha256(&master_key_64[32..64], payload)?;
    if !constant_time_eq(&actual_mac, expected_mac) {
        return Err(
            "FormatException: Vault integrity check failed (file tampered or wrong key)."
                .to_string(),
        );
    }
    let iv = &payload[4..20];
    let cipher = &payload[20..];
    Aes256CbcDec::new_from_slices(&master_key_64[..32], iv)
        .map_err(|e| format!("AES init failed: {e}"))?
        .decrypt_padded_vec_mut::<Pkcs7>(cipher)
        .map_err(|_| "FormatException: Vault decryption failed.".to_string())
}

pub fn encrypt_afv1_b64(
    plain_b64: &str,
    master_key_b64: &str,
) -> Result<VaultEncryptOutput, String> {
    let plain = B64
        .decode(plain_b64)
        .map_err(|e| format!("Invalid plain base64: {e}"))?;
    let key = Zeroizing::new(
        B64.decode(master_key_b64)
            .map_err(|e| format!("Invalid key base64: {e}"))?,
    );
    let sha = crate::common::sha256_hex(&plain);
    let blob = encrypt_afv1(&plain, &key)?;
    Ok(VaultEncryptOutput {
        encrypted_base64: B64.encode(blob),
        sha256_digest: sha,
        original_size_bytes: plain.len(),
    })
}

pub fn decrypt_afv1_b64(
    blob_b64: &str,
    master_key_b64: &str,
    expected_sha256: Option<&str>,
) -> Result<String, String> {
    let blob = B64
        .decode(blob_b64)
        .map_err(|e| format!("Invalid blob base64: {e}"))?;
    let key = Zeroizing::new(
        B64.decode(master_key_b64)
            .map_err(|e| format!("Invalid key base64: {e}"))?,
    );
    let plain = decrypt_afv1(&blob, &key)?;
    if let Some(exp) = expected_sha256
        && !exp.is_empty()
    {
        let actual = crate::common::sha256_hex(&plain);
        if !constant_time_eq(actual.as_bytes(), exp.as_bytes()) {
            return Err("FormatException: Vault document SHA-256 verification failed.".to_string());
        }
    }
    Ok(B64.encode(plain))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pin_and_afbk2_and_afv1_roundtrip() {
        let rec = hash_pin("2580", Some(2000)).unwrap();
        assert!(verify_pin(
            "2580",
            &rec.salt_base64,
            &rec.hash_base64,
            Some(2000)
        ));
        assert!(!verify_pin(
            "2581",
            &rec.salt_base64,
            &rec.hash_base64,
            Some(2000)
        ));

        let enc = encrypt_afbk2(r#"{"balance":125000}"#, "StrongPass#2026", Some(2000)).unwrap();
        assert!(enc.starts_with("AFBK2:2000:"));
        assert_eq!(
            decrypt_afbk2(&enc, "StrongPass#2026").unwrap(),
            r#"{"balance":125000}"#
        );
        assert!(decrypt_afbk2(&enc, "WrongPass#2026").is_err());

        let key = random_bytes(64).unwrap();
        let plain = b"Alpha Finance Encrypted Receipt PDF";
        let mut blob = encrypt_afv1(plain, &key).unwrap();
        assert_eq!(decrypt_afv1(&blob, &key).unwrap(), plain);
        let last = blob.len() - 1;
        blob[last] ^= 0x01;
        assert!(decrypt_afv1(&blob, &key).is_err());
    }
}
