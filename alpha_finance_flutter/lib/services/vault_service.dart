import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Categories for the encrypted Digital Financial Vault.
enum VaultCategory {
  receipt('Receipt'),
  insurance('Insurance Policy'),
  tax('Tax & ITR'),
  statement('Bank Statement'),
  propertyLoan('Property & Loan'),
  investment('Investment Doc'),
  kyc('Identity / KYC'),
  warranty('Warranty / Bill');

  final String displayName;
  const VaultCategory(this.displayName);

  static VaultCategory fromName(String? raw) {
    for (final c in VaultCategory.values) {
      if (c.name == raw) return c;
    }
    return VaultCategory.receipt;
  }
}

class EncryptedVaultBlob {
  final String filePath;
  final String sha256Digest;
  final int originalSizeBytes;

  const EncryptedVaultBlob({
    required this.filePath,
    required this.sha256Digest,
    required this.originalSizeBytes,
  });
}

/// Zero-knowledge local encrypted Digital Financial Vault.
/// - Master 64-byte key (32B AES-256 + 32B HMAC-SHA256) stored in Android Keystore via flutter_secure_storage.
/// - Encrypt-then-MAC format: `AFV1` magic + 16B IV + ciphertext + 32B HMAC-SHA256.
/// - Verifies SHA-256 digest & HMAC on every read; refuses tampered blobs.
class VaultService {
  static const _storage = FlutterSecureStorage();
  static const _masterKeyName = 'af_vault_master_key_v1';
  static const _uuid = Uuid();
  static const maxFileSizeBytes = 25 * 1024 * 1024; // 25 MB per document
  static const _allowedExtensions = {'pdf', 'png', 'jpg', 'jpeg', 'webp', 'heic', 'heif', 'csv', 'xlsx', 'txt'};

  static Uint8List? _testMasterKey;

  /// Optional test hook so unit tests can exercise encryption without Android Keystore channels.
  static void setTestMasterKey(Uint8List? key64) => _testMasterKey = key64;

  static Future<Uint8List> _getOrCreateMasterKey() async {
    final override = _testMasterKey;
    if (override != null && override.length == 64) return override;
    final existing = await _storage.read(key: _masterKeyName);
    if (existing != null) {
      final decoded = base64Decode(existing);
      if (decoded.length == 64) return Uint8List.fromList(decoded);
    }
    final rng = Random.secure();
    final key = Uint8List.fromList(List<int>.generate(64, (_) => rng.nextInt(256)));
    await _storage.write(key: _masterKeyName, value: base64Encode(key));
    return key;
  }

  static void validateUpload({required String fileName, required int byteLength}) {
    if (byteLength <= 0) {
      throw const FormatException('Cannot store an empty file in the vault.');
    }
    if (byteLength > maxFileSizeBytes) {
      throw const FormatException('Vault file exceeds 25 MB safety limit.');
    }
    final dot = fileName.lastIndexOf('.');
    final ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : '';
    if (!_allowedExtensions.contains(ext)) {
      throw FormatException('Unsupported vault file type: .$ext (allowed: pdf, images, csv, xlsx, txt).');
    }
  }

  /// Encrypts raw bytes into `AFV1 || IV(16) || CIPHERTEXT || HMAC(32)`.
  static Uint8List encryptBytes(Uint8List plainBytes, Uint8List masterKey64) {
    if (masterKey64.length != 64) throw ArgumentError('Vault master key must be 64 bytes.');
    final aesKey = enc.Key(Uint8List.sublistView(masterKey64, 0, 32));
    final macKey = Uint8List.sublistView(masterKey64, 32, 64);

    final rng = Random.secure();
    final ivBytes = Uint8List.fromList(List<int>.generate(16, (_) => rng.nextInt(256)));
    final encrypter = enc.Encrypter(enc.AES(aesKey, mode: enc.AESMode.cbc));
    final cipherBytes = encrypter.encryptBytes(plainBytes, iv: enc.IV(ivBytes)).bytes;

    final header = utf8.encode('AFV1');
    final authInput = BytesBuilder(copy: false)
      ..add(header)
      ..add(ivBytes)
      ..add(cipherBytes);
    final payload = authInput.takeBytes();
    final mac = Hmac(sha256, macKey).convert(payload).bytes;

    final out = BytesBuilder(copy: false)
      ..add(payload)
      ..add(mac);
    return out.takeBytes();
  }

  /// Verifies HMAC in constant time and decrypts an `AFV1` vault blob.
  static Uint8List decryptBytes(Uint8List blob, Uint8List masterKey64) {
    if (masterKey64.length != 64) throw ArgumentError('Vault master key must be 64 bytes.');
    if (blob.length < 4 + 16 + 16 + 32) {
      throw const FormatException('Corrupted vault document (too short).');
    }
    if (utf8.decode(blob.sublist(0, 4), allowMalformed: true) != 'AFV1') {
      throw const FormatException('Unsupported vault format header.');
    }
    final macStart = blob.length - 32;
    final payload = blob.sublist(0, macStart);
    final expectedMac = blob.sublist(macStart);

    final macKey = Uint8List.sublistView(masterKey64, 32, 64);
    final actualMac = Hmac(sha256, macKey).convert(payload).bytes;
    var diff = 0;
    for (var i = 0; i < 32; i++) {
      diff |= actualMac[i] ^ expectedMac[i];
    }
    if (diff != 0) {
      throw const FormatException('Vault integrity check failed (file tampered or wrong key).');
    }

    final ivBytes = payload.sublist(4, 20);
    final cipherBytes = payload.sublist(20);
    final aesKey = enc.Key(Uint8List.sublistView(masterKey64, 0, 32));
    final encrypter = enc.Encrypter(enc.AES(aesKey, mode: enc.AESMode.cbc));
    return Uint8List.fromList(encrypter.decryptBytes(enc.Encrypted(cipherBytes), iv: enc.IV(ivBytes)));
  }

  static Future<Directory> _vaultDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/alpha_vault');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<EncryptedVaultBlob> encryptAndStoreFile({
    required String sourceFileName,
    required Uint8List plainBytes,
    Directory? overrideDir,
  }) async {
    validateUpload(fileName: sourceFileName, byteLength: plainBytes.length);
    final key = await _getOrCreateMasterKey();
    final digest = sha256.convert(plainBytes).toString();
    final encrypted = encryptBytes(plainBytes, key);
    final dir = overrideDir ?? await _vaultDir();
    final target = File('${dir.path}/${_uuid.v4()}.afv');
    await target.writeAsBytes(encrypted, flush: true);
    return EncryptedVaultBlob(
      filePath: target.path,
      sha256Digest: digest,
      originalSizeBytes: plainBytes.length,
    );
  }

  static Future<Uint8List> readAndDecrypt({
    required String encryptedFilePath,
    required String expectedSha256,
  }) async {
    final file = File(encryptedFilePath);
    if (!await file.exists()) {
      throw const FileSystemException('Encrypted vault file not found on device.');
    }
    final key = await _getOrCreateMasterKey();
    final decrypted = decryptBytes(await file.readAsBytes(), key);
    final actualSha = sha256.convert(decrypted).toString();
    if (actualSha != expectedSha256) {
      throw const FormatException('Vault document SHA-256 verification failed.');
    }
    return decrypted;
  }

  static Future<void> deleteEncryptedFile(String path) async {
    final f = File(path);
    if (await f.exists()) {
      // Overwrite length with zeros before deleting for basic flash-hygiene best effort
      try {
        final len = await f.length();
        await f.writeAsBytes(Uint8List(len < 65536 ? len : 65536), flush: true);
      } catch (_) {}
      await f.delete();
    }
  }

  static String mimeForExtension(String fileName) {
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'heic' || 'heif' => 'image/heif',
      'csv' => 'text/csv',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      _ => 'application/octet-stream',
    };
  }
}
