import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

typedef _NativeVersionFn = Pointer<Char> Function();
typedef _DartVersionFn = Pointer<Char> Function();

typedef _NativeCallFn = Pointer<Char> Function(Pointer<Char> op, Pointer<Char> payload);
typedef _DartCallFn = Pointer<Char> Function(Pointer<Char> op, Pointer<Char> payload);

typedef _NativeFreeFn = Void Function(Pointer<Char> ptr);
typedef _DartFreeFn = void Function(Pointer<Char> ptr);

/// Native high-performance Rust engine bridge (`libalpha_engine.so` / `alpha_engine.dll`)
/// powered by `dart:ffi` for zero-MethodChannel-overhead execution on Android & desktop.
///
/// Covers:
/// - Crypto & Security (PBKDF2-HMAC-SHA256, constant-time verify, AFBK2, AFV1)
/// - Common (Indian currency formatting, exact HALF_UP decimal parsing, Luhn, redaction, sanitizer)
/// - Ledger (validation, split expense, reversal, balances, summary, SHA-256 audit chain, fingerprint)
/// - Splitwise (equal split, percentage split, minimal-transfer debt simplification)
/// - Privacy (projection, authorized summary, personal-vs-shared split)
/// - Parsers (CSV, PDF `/FlateDecode`, XLSX OpenXML, UPI/Receipt OCR, dedup, NL tx draft)
/// - AI (categorization, anomaly & recurring detection, 30/60/90d forecast, insights, NL assistant)
/// - Exporters (CSV, PDF 1.4, compressed 6-sheet `.xlsx` bytes)
class RustEngineService {
  RustEngineService._(DynamicLibrary lib)
      : _version = lib.lookupFunction<_NativeVersionFn, _DartVersionFn>('alpha_engine_version'),
        _call = lib.lookupFunction<_NativeCallFn, _DartCallFn>('alpha_engine_call'),
        _free = lib.lookupFunction<_NativeFreeFn, _DartFreeFn>('alpha_engine_free_string');

  final _DartVersionFn _version;
  final _DartCallFn _call;
  final _DartFreeFn _free;

  static RustEngineService? _instance;
  static bool _attemptedLoad = false;

  /// Loads the bundled native Rust library if available on the current platform.
  /// Returns `null` when running in environments without the compiled shared library.
  static RustEngineService? tryLoad({String? overridePath}) {
    if (overridePath != null) {
      return RustEngineService._(DynamicLibrary.open(overridePath));
    }
    if (_attemptedLoad) return _instance;
    _attemptedLoad = true;
    try {
      final lib = Platform.isAndroid
          ? DynamicLibrary.open('libalpha_engine.so')
          : Platform.isWindows
              ? DynamicLibrary.open('alpha_engine.dll')
              : Platform.isLinux
                  ? DynamicLibrary.open('libalpha_engine.so')
                  : Platform.isMacOS
                      ? DynamicLibrary.open('libalpha_engine.dylib')
                      : null;
      if (lib != null) {
        _instance = RustEngineService._(lib);
      }
    } catch (_) {
      _instance = null;
    }
    return _instance;
  }

  /// Low-level UTF-8 C string allocation using `dart:ffi` `calloc`?
  /// To avoid adding an extra `package:ffi` dependency, we encode directly into
  /// a temporary `malloc`-backed buffer via a tiny pure-Dart helper? No — let's use
  /// `DynamicLibrary.process()` or platform libc `malloc`/`free`! Even cleaner:
  /// we can allocate via `calloc` from `libc` / `ucrtbase` — wait: let's add zero
  /// risk by keeping `package:ffi` unnecessary using a small static allocator? No!
  /// `DynamicLibrary` has no built-in Dart `Pointer<Char>` allocator without `ffi`.
  /// Let's use the standard `package:ffi` if present, OR check `pubspec.lock`.
  static Pointer<Char> _allocCString(String s) {
    final bytes = utf8.encode(s);
    final ptr = _cMalloc(bytes.length + 1).cast<Uint8>();
    if (ptr == nullptr) {
      throw OutOfMemoryError();
    }
    final list = ptr.asTypedList(bytes.length + 1);
    list.setAll(0, bytes);
    list[bytes.length] = 0;
    return ptr.cast<Char>();
  }

  static void _freeCString(Pointer<Char> ptr) {
    if (ptr != nullptr) _cFree(ptr.cast<Void>());
  }

  static final DynamicLibrary _libc = Platform.isWindows
      ? DynamicLibrary.open('ucrtbase.dll')
      : DynamicLibrary.process();

  static final Pointer<Void> Function(int) _cMalloc = _libc
      .lookupFunction<Pointer<Void> Function(IntPtr), Pointer<Void> Function(int)>('malloc');

  static final void Function(Pointer<Void>) _cFree = _libc
      .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>('free');

  static String _readCString(Pointer<Char> ptr) {
    if (ptr == nullptr) return '';
    final bytes = ptr.cast<Uint8>();
    var len = 0;
    while (bytes[len] != 0) {
      len++;
    }
    return utf8.decode(bytes.asTypedList(len), allowMalformed: true);
  }

  /// Calls any Rust engine operation and unwraps `{"ok": ...}` or throws `StateError`.
  dynamic call(String op, [Map<String, dynamic> payload = const {}]) {
    final opPtr = _allocCString(op);
    final payloadPtr = _allocCString(jsonEncode(payload));
    Pointer<Char> resPtr = nullptr;
    try {
      resPtr = _call(opPtr, payloadPtr);
      final raw = _readCString(resPtr);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded.containsKey('error')) {
        throw StateError('alpha-engine[$op]: ${decoded['error']}');
      }
      return decoded['ok'];
    } finally {
      if (resPtr != nullptr) _free(resPtr);
      _freeCString(opPtr);
      _freeCString(payloadPtr);
    }
  }

  Map<String, dynamic> version() {
    final resPtr = _version();
    try {
      final decoded = jsonDecode(_readCString(resPtr)) as Map<String, dynamic>;
      return Map<String, dynamic>.from(decoded['ok'] as Map);
    } finally {
      _free(resPtr);
    }
  }

  // --- Common ---
  String formatInr(int paise, {bool showDecimals = true, bool showSign = false, bool masked = false, String symbol = '₹'}) =>
      call('format_inr', {'paise': paise, 'showDecimals': showDecimals, 'showSign': showSign, 'masked': masked, 'symbol': symbol}) as String;

  String formatInrCompact(int paise, {bool masked = false, String symbol = '₹'}) =>
      call('format_inr_compact', {'paise': paise, 'masked': masked, 'symbol': symbol}) as String;

  int? parseMoneyPaise(String raw) => call('parse_money_paise', {'raw': raw}) as int?;

  bool passesLuhn(String digits) => call('passes_luhn', {'digits': digits}) as bool;

  Map<String, dynamic> inspectAndRedact(String input) =>
      Map<String, dynamic>.from(call('inspect_and_redact', {'input': input}) as Map);

  Map<String, dynamic> sanitizeDocument(String input, {int maxLen = 12000}) =>
      Map<String, dynamic>.from(call('sanitize_document', {'input': input, 'maxLen': maxLen}) as Map);

  // --- Security (Native Rust PBKDF2-HMAC-SHA256 / AES-256-CBC / HMAC-SHA256) ---
  int pinLockoutMillis(int failedAttempts) => call('pin_lockout_ms', {'failedAttempts': failedAttempts}) as int;

  Map<String, dynamic> hashPin(String pin, {int? iterations}) =>
      Map<String, dynamic>.from(call('hash_pin', {'pin': pin, 'iterations': ?iterations}) as Map);

  String hashPinWithSalt(String pin, String saltBase64, {int iterations = 20000}) =>
      call('hash_pin_with_salt', {'pin': pin, 'salt': saltBase64, 'iterations': iterations}) as String;

  bool verifyPin(String candidate, String saltBase64, String expectedHashBase64, {int? iterations}) =>
      call('verify_pin', {'candidate': candidate, 'salt': saltBase64, 'expectedHash': expectedHashBase64, 'iterations': ?iterations}) as bool;

  String encryptAfbk2(String plaintext, String passphrase, {int? iterations}) =>
      call('encrypt_afbk2', {'plaintext': plaintext, 'passphrase': passphrase, 'iterations': ?iterations}) as String;

  String decryptAfbk2(String archive, String passphrase) =>
      call('decrypt_afbk2', {'archive': archive, 'passphrase': passphrase}) as String;

  ({Uint8List encrypted, String sha256Digest, int originalSizeBytes}) encryptAfv1(Uint8List plainBytes, Uint8List masterKey64) {
    final res = Map<String, dynamic>.from(call('encrypt_afv1', {
      'plainBase64': base64Encode(plainBytes),
      'masterKeyBase64': base64Encode(masterKey64),
    }) as Map);
    return (
      encrypted: base64Decode(res['encryptedBase64'] as String),
      sha256Digest: res['sha256Digest'] as String,
      originalSizeBytes: res['originalSizeBytes'] as int,
    );
  }

  Uint8List decryptAfv1(Uint8List blob, Uint8List masterKey64, {String? expectedSha256}) {
    final b64 = call('decrypt_afv1', {
      'blobBase64': base64Encode(blob),
      'masterKeyBase64': base64Encode(masterKey64),
      'expectedSha256': ?expectedSha256,
    }) as String;
    return base64Decode(b64);
  }

  // --- Ledger / Splitwise / Privacy ---
  String computeAuditHash({
    required String previousHash,
    required String entryId,
    required String action,
    required String actorMemberId,
    required String summary,
    required int timestampMillis,
  }) =>
      call('compute_audit_hash', {
        'previousHash': previousHash,
        'entryId': entryId,
        'action': action,
        'actorMemberId': actorMemberId,
        'summary': summary,
        'timestampMillis': timestampMillis,
      }) as String;

  bool verifyAuditChain(List<Map<String, dynamic>> records) =>
      call('verify_audit_chain', {'records': records}) as bool;

  String entryFingerprint({
    required int timestampMillis,
    required int amountPaise,
    String merchant = '',
    String referenceId = '',
  }) =>
      call('entry_fingerprint', {
        'timestampMillis': timestampMillis,
        'amountPaise': amountPaise,
        'merchant': merchant,
        'referenceId': referenceId,
      }) as String;

  Map<String, dynamic> summarizeLedger({
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> entries,
    required int periodStartMillis,
    required int periodEndMillis,
  }) =>
      Map<String, dynamic>.from(call('summarize_ledger', {
        'accounts': accounts,
        'entries': entries,
        'periodStartMillis': periodStartMillis,
        'periodEndMillis': periodEndMillis,
      }) as Map);

  Map<String, dynamic> computeSplitwise({
    required List<Map<String, dynamic>> entries,
    required List<String> memberIds,
  }) =>
      Map<String, dynamic>.from(call('splitwise_compute', {
        'entries': entries,
        'memberIds': memberIds,
      }) as Map);

  List<Map<String, dynamic>> equalSplit(int totalPaise, List<String> memberIds) =>
      (call('splitwise_equal_split', {'totalPaise': totalPaise, 'memberIds': memberIds}) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  Map<String, dynamic> privacySummarize({
    required String viewerMemberId,
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> entries,
    required Map<String, dynamic> entryMeta,
    Map<String, dynamic> accountMeta = const {},
    bool isPersonalWorkspace = false,
    required int periodStartMillis,
    required int periodEndMillis,
  }) =>
      Map<String, dynamic>.from(call('privacy_summarize', {
        'viewerMemberId': viewerMemberId,
        'accounts': accounts,
        'entries': entries,
        'entryMeta': entryMeta,
        'accountMeta': accountMeta,
        'isPersonalWorkspace': isPersonalWorkspace,
        'periodStartMillis': periodStartMillis,
        'periodEndMillis': periodEndMillis,
      }) as Map);

  // --- Parsers (CSV / PDF / XLSX / OCR / Dedup / NL) ---
  Map<String, dynamic> parseCsv(String csv, {String source = 'CSV', Map<String, String> learnedMappings = const {}}) =>
      Map<String, dynamic>.from(call('parse_csv', {'csv': csv, 'source': source, 'learnedMappings': learnedMappings}) as Map);

  Map<String, dynamic> parsePdfBytes(Uint8List pdfBytes, {Map<String, String> learnedMappings = const {}}) =>
      Map<String, dynamic>.from(call('parse_pdf_base64', {'pdfBase64': base64Encode(pdfBytes), 'learnedMappings': learnedMappings}) as Map);

  Map<String, dynamic> parseXlsxBytes(Uint8List xlsxBytes, {Map<String, String> learnedMappings = const {}}) =>
      Map<String, dynamic>.from(call('parse_xlsx_base64', {'xlsxBase64': base64Encode(xlsxBytes), 'learnedMappings': learnedMappings}) as Map);

  Map<String, dynamic> parseOcr(String text, {String? sourceHint, Map<String, String> learnedMappings = const {}, String fallbackDateIso = '2026-04-01'}) =>
      Map<String, dynamic>.from(call('parse_ocr', {
        'text': text,
        'sourceHint': ?sourceHint,
        'learnedMappings': learnedMappings,
        'fallbackDateIso': fallbackDateIso,
      }) as Map);

  Map<String, dynamic>? parseNlTransaction(String query, {String referenceDateIso = '2026-04-01', Map<String, String> learnedMappings = const {}}) {
    final res = call('parse_nl_tx', {'query': query, 'referenceDateIso': referenceDateIso, 'learnedMappings': learnedMappings});
    return res == null ? null : Map<String, dynamic>.from(res as Map);
  }

  // --- AI ---
  Map<String, dynamic> categorize(String text, {bool isIncome = false, Map<String, String> learnedMappings = const {}}) =>
      Map<String, dynamic>.from(call('categorize', {'text': text, 'isIncome': isIncome, 'learnedMappings': learnedMappings}) as Map);

  Map<String, dynamic> analyzeSpending({
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> entries,
    required String referenceDateIso,
  }) =>
      Map<String, dynamic>.from(call('analyze_spending', {
        'accounts': accounts,
        'entries': entries,
        'referenceDateIso': referenceDateIso,
      }) as Map);

  Map<String, dynamic> askAssistant({
    required String query,
    required String workspaceName,
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> entries,
    required String referenceDateIso,
    bool masked = false,
  }) =>
      Map<String, dynamic>.from(call('assistant_answer', {
        'query': query,
        'workspaceName': workspaceName,
        'accounts': accounts,
        'entries': entries,
        'referenceDateIso': referenceDateIso,
        'masked': masked,
      }) as Map);

  // --- Exporters ---
  String exportCsv(List<Map<String, dynamic>> entries, {Map<String, String> memberNames = const {}}) =>
      call('export_csv', {'entries': entries, 'memberNames': memberNames}) as String;

  Uint8List exportPdfBytes(Map<String, dynamic> request) =>
      base64Decode(call('export_pdf_base64', request) as String);

  Uint8List exportXlsxBytes(Map<String, dynamic> request) =>
      base64Decode(call('export_xlsx_base64', request) as String);
}
