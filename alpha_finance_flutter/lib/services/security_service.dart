import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Production security service:
/// - Biometric auth (local_auth + FlutterFragmentActivity)
/// - Cryptographic salted PIN hashing with constant-time compare & exponential lockout
/// - PBKDF2-HMAC-SHA256 + AES-256-CBC + HMAC-SHA256 (Encrypt-then-MAC) backups (AFBK2)
/// - Native Android FLAG_SECURE screenshot & recents protection toggle
/// - Encrypted secret storage (flutter_secure_storage)
class SecurityService {
  static const _storage = FlutterSecureStorage();
  static final _localAuth = LocalAuthentication();
  static const _platform = MethodChannel('com.alphafinance/security');

  static const _pinHashKey = 'af_pin_hash';
  static const _pinSaltKey = 'af_pin_salt';
  static const _bioEnabledKey = 'af_bio_enabled';
  static const _flagSecureKey = 'af_flag_secure';
  static const _geminiKey = 'af_gemini_api_key';
  static const _cloudAiConsentKey = 'af_cloud_ai_consent';
  static const _supabaseUrlKey = 'af_supabase_url';
  static const _supabaseAnonKey = 'af_supabase_anon';
  static const _failsKey = 'af_pin_fails';
  static const _lockoutKey = 'af_lockout_ms';

  static const int maxFreePinAttempts = 5;

  Future<void> setFlagSecure(bool enabled) async {
    await _storage.write(key: _flagSecureKey, value: enabled.toString());
    try {
      await _platform.invokeMethod('setFlagSecure', {'enabled': enabled});
    } catch (_) {
      // Safe no-op on non-Android platforms / unit tests
    }
  }

  Future<bool> isFlagSecureEnabled() async {
    final raw = await _storage.read(key: _flagSecureKey);
    return raw == null || raw == 'true';
  }

  Future<bool> canUseBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics && await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Authenticate to unlock Alpha Finance',
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBiometricEnabled() async => (await _storage.read(key: _bioEnabledKey)) == 'true';
  Future<void> setBiometricEnabled(bool v) => _storage.write(key: _bioEnabledKey, value: v.toString());
  Future<bool> isPinEnabled() async => (await _storage.read(key: _pinHashKey)) != null;

  Future<int> getLockoutRemainingSeconds() async {
    final until = int.tryParse(await _storage.read(key: _lockoutKey) ?? '0') ?? 0;
    final rem = until - DateTime.now().millisecondsSinceEpoch;
    return rem > 0 ? (rem / 1000).ceil() : 0;
  }

  Future<void> savePin(String pin) async {
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
      throw ArgumentError('PIN must be 4 to 8 numeric digits.');
    }
    final salt = base64Encode(_secureRandomBytes(16));
    final hash = hashPinForTest(pin, salt);
    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.write(key: _pinHashKey, value: hash);
    await _storage.write(key: _failsKey, value: '0');
    await _storage.write(key: _lockoutKey, value: '0');
  }

  Future<void> disablePin() async {
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _pinHashKey);
    await _storage.write(key: _failsKey, value: '0');
    await _storage.write(key: _lockoutKey, value: '0');
  }

  Future<bool> verifyPin(String candidate) async {
    final lockUntil = int.tryParse(await _storage.read(key: _lockoutKey) ?? '0') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < lockUntil) return false;

    final salt = await _storage.read(key: _pinSaltKey);
    final expected = await _storage.read(key: _pinHashKey);
    if (salt == null || expected == null) return false;

    final actual = hashPinForTest(candidate, salt);
    final ok = _constantTimeEquals(utf8.encode(actual), utf8.encode(expected));
    if (ok) {
      await _storage.write(key: _failsKey, value: '0');
      await _storage.write(key: _lockoutKey, value: '0');
    } else {
      final fails = (int.tryParse(await _storage.read(key: _failsKey) ?? '0') ?? 0) + 1;
      await _storage.write(key: _failsKey, value: fails.toString());
      final lockMs = lockoutMillisForFailures(fails);
      if (lockMs > 0) {
        await _storage.write(key: _lockoutKey, value: (now + lockMs).toString());
      }
    }
    return ok;
  }

  static int lockoutMillisForFailures(int failedAttempts) {
    if (failedAttempts < maxFreePinAttempts) return 0;
    final exp = (failedAttempts - maxFreePinAttempts).clamp(0, 5);
    return 30000 * (1 << exp); // 30s, 60s, 120s, 240s, 480s, 960s
  }

  static String hashPinForTest(String pin, String salt) {
    final derived = _pbkdf2HmacSha256(
      password: utf8.encode(pin),
      salt: utf8.encode('af_pin_v2:$salt'),
      iterations: 20000,
      keyLength: 32,
    );
    return base64Encode(derived);
  }

  Future<String?> getGeminiApiKey() => _storage.read(key: _geminiKey);
  Future<void> setGeminiApiKey(String key) =>
      key.trim().isEmpty ? _storage.delete(key: _geminiKey) : _storage.write(key: _geminiKey, value: key.trim());

  Future<bool> isCloudAiConsentEnabled() async => (await _storage.read(key: _cloudAiConsentKey)) == 'true';
  Future<void> setCloudAiConsentEnabled(bool enabled) => _storage.write(key: _cloudAiConsentKey, value: enabled.toString());

  Future<(String?, String?)> getSupabaseConfig() async =>
      (await _storage.read(key: _supabaseUrlKey), await _storage.read(key: _supabaseAnonKey));

  Future<void> setSupabaseConfig(String url, String anonKey) async {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isNotEmpty && !trimmedUrl.startsWith('https://')) {
      throw ArgumentError('Supabase URL must use HTTPS for secure transport.');
    }
    await _storage.write(key: _supabaseUrlKey, value: trimmedUrl);
    await _storage.write(key: _supabaseAnonKey, value: anonKey.trim());
  }

  Future<void> clearAll() => _storage.deleteAll();

  /// Encrypt-then-MAC authenticated backup archive (AFBK2):
  /// PBKDF2-HMAC-SHA256 (50,000 iterations, random 16B salt) -> 64B (32B AES key + 32B HMAC key)
  static String encryptJsonBackup(String jsonStr, String passphrase, {int iterations = 50000}) {
    if (passphrase.length < 6) {
      throw ArgumentError('Backup passphrase must be at least 6 characters.');
    }
    final salt = _secureRandomBytes(16);
    final ivBytes = _secureRandomBytes(16);
    final derived = _pbkdf2HmacSha256(
      password: utf8.encode(passphrase),
      salt: salt,
      iterations: iterations,
      keyLength: 64,
    );
    final aesKey = enc.Key(Uint8List.sublistView(derived, 0, 32));
    final macKey = Uint8List.sublistView(derived, 32, 64);

    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(aesKey, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(jsonStr, iv: iv);

    final authInput = <int>[...salt, ...ivBytes, ...encrypted.bytes];
    final mac = Hmac(sha256, macKey).convert(authInput).bytes;

    return 'AFBK2:$iterations:${base64Encode(salt)}:${base64Encode(ivBytes)}:${encrypted.base64}:${base64Encode(mac)}';
  }

  static String decryptJsonBackup(String archive, String passphrase) {
    final parts = archive.trim().split(':');
    if (parts.length == 6 && parts[0] == 'AFBK2') {
      final iterations = int.tryParse(parts[1]);
      if (iterations == null || iterations < 1000 || iterations > 500000) {
        throw const FormatException('Invalid backup KDF iteration count.');
      }
      final salt = base64Decode(parts[2]);
      final ivBytes = base64Decode(parts[3]);
      final cipherBytes = base64Decode(parts[4]);
      final expectedMac = base64Decode(parts[5]);

      final derived = _pbkdf2HmacSha256(
        password: utf8.encode(passphrase),
        salt: salt,
        iterations: iterations,
        keyLength: 64,
      );
      final aesKey = enc.Key(Uint8List.sublistView(derived, 0, 32));
      final macKey = Uint8List.sublistView(derived, 32, 64);

      final actualMac = Hmac(sha256, macKey).convert(<int>[...salt, ...ivBytes, ...cipherBytes]).bytes;
      if (!_constantTimeEquals(actualMac, expectedMac)) {
        throw const FormatException('Backup integrity check failed (wrong passphrase or corrupted/tampered file).');
      }

      final encrypter = enc.Encrypter(enc.AES(aesKey, mode: enc.AESMode.cbc));
      return encrypter.decrypt64(parts[4], iv: enc.IV(ivBytes));
    }
    // Legacy AFBK1 fallback (read-only compatibility)
    if (parts.length == 3 && parts[0] == 'AFBK1') {
      final keyBytes = Uint8List.fromList(sha256.convert(utf8.encode('af_kdf_v1:$passphrase')).bytes);
      final encrypter = enc.Encrypter(enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc));
      return encrypter.decrypt64(parts[2], iv: enc.IV.fromBase64(parts[1]));
    }
    throw const FormatException('Invalid Alpha Finance backup format.');
  }

  static Uint8List _secureRandomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Standard RFC 2898 PBKDF2-HMAC-SHA256 implementation (zero extra dependencies).
  static Uint8List _pbkdf2HmacSha256({
    required List<int> password,
    required List<int> salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, password);
    const hLen = 32;
    final blocks = (keyLength + hLen - 1) ~/ hLen;
    final output = BytesBuilder(copy: false);

    for (var blockIdx = 1; blockIdx <= blocks; blockIdx++) {
      final saltBlock = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..[salt.length] = (blockIdx >> 24) & 0xff
        ..[salt.length + 1] = (blockIdx >> 16) & 0xff
        ..[salt.length + 2] = (blockIdx >> 8) & 0xff
        ..[salt.length + 3] = blockIdx & 0xff;
      var u = Uint8List.fromList(hmac.convert(saltBlock).bytes);
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.add(t);
    }
    final all = output.takeBytes();
    return Uint8List.sublistView(all, 0, keyLength);
  }

  static Future<File> writeTempFile(String dirPath, String name, List<int> bytes) async {
    final f = File('$dirPath/$name');
    await f.parent.create(recursive: true);
    return f.writeAsBytes(bytes, flush: true);
  }
}
