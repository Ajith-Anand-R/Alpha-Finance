import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tool_command_router.dart';

/// Metadata for a user-supplied or downloaded local GGUF model stored in private app storage.
class LocalGgufModelRecord {
  final String filePath;
  final String displayName;
  final int sizeBytes;
  final String sha256Digest;
  final int contextTokens;

  const LocalGgufModelRecord({
    required this.filePath,
    required this.displayName,
    required this.sizeBytes,
    required this.sha256Digest,
    this.contextTokens = 1024,
  });

  String get formattedSize {
    final mb = sizeBytes / (1024 * 1024);
    return mb >= 1024
        ? '${(mb / 1024).toStringAsFixed(2)} GB'
        : '${mb.toStringAsFixed(1)} MB';
  }
}

/// Manages local GGUF model files in private app storage with magic-byte and SHA-256 verification.
class LocalModelStore {
  static const _pathKey = 'af_local_gguf_path_v1';
  static const _nameKey = 'af_local_gguf_name_v1';
  static const _sizeKey = 'af_local_gguf_size_v1';
  static const _shaKey = 'af_local_gguf_sha_v1';
  static const _ctxKey = 'af_local_gguf_ctx_v1';
  static const int maxModelBytes = 2500 * 1024 * 1024; // 2.5 GB safety guard

  static Future<void> validateGgufHeader(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const FileSystemException('Selected GGUF file does not exist.');
    }
    final size = await file.length();
    if (size < 32) {
      throw const FormatException('File is too small to be a valid GGUF model.');
    }
    if (size > maxModelBytes) {
      throw const FormatException('Model exceeds the 2.5 GB mobile safety limit.');
    }
    final raf = await file.open();
    try {
      final header = await raf.read(4);
      // Magic bytes: "GGUF" (0x47 0x47 0x55 0x46)
      if (header.length != 4 ||
          header[0] != 0x47 ||
          header[1] != 0x47 ||
          header[2] != 0x55 ||
          header[3] != 0x46) {
        throw const FormatException('Invalid model header (expected a GGUF file).');
      }
    } finally {
      await raf.close();
    }
  }

  /// Copies a user-selected `.gguf` file into private app storage and records its SHA-256.
  static Future<LocalGgufModelRecord> importLocalFile(
    String sourcePath,
    String displayName, {
    int contextTokens = 1024,
  }) async {
    await validateGgufHeader(sourcePath);
    final dir = await getApplicationSupportDirectory();
    final modelsDir = Directory('${dir.path}/models');
    if (!await modelsDir.exists()) {
      await modelsDir.create(recursive: true);
    }
    final safeName = displayName
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final targetPath = '${modelsDir.path}/$safeName';
    final src = File(sourcePath);
    final dst = File(targetPath);
    if (src.absolute.path != dst.absolute.path) {
      await src.copy(targetPath);
    }
    final size = await dst.length();
    final digest = await _sha256Stream(dst);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pathKey, targetPath);
    await prefs.setString(_nameKey, displayName);
    await prefs.setInt(_sizeKey, size);
    await prefs.setString(_shaKey, digest);
    await prefs.setInt(_ctxKey, contextTokens.clamp(256, 2048));

    return LocalGgufModelRecord(
      filePath: targetPath,
      displayName: displayName,
      sizeBytes: size,
      sha256Digest: digest,
      contextTokens: contextTokens.clamp(256, 2048),
    );
  }

  static Future<LocalGgufModelRecord?> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_pathKey);
    if (path == null || path.isEmpty) return null;
    if (!await File(path).exists()) {
      await clearSaved(deleteFile: false);
      return null;
    }
    return LocalGgufModelRecord(
      filePath: path,
      displayName: prefs.getString(_nameKey) ?? path.split(RegExp(r'[/\\]')).last,
      sizeBytes: prefs.getInt(_sizeKey) ?? await File(path).length(),
      sha256Digest: prefs.getString(_shaKey) ?? '',
      contextTokens: prefs.getInt(_ctxKey) ?? 1024,
    );
  }

  static Future<void> clearSaved({bool deleteFile = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_pathKey);
    if (deleteFile && path != null && path.isNotEmpty) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }
    await prefs.remove(_pathKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_sizeKey);
    await prefs.remove(_shaKey);
    await prefs.remove(_ctxKey);
  }

  static Future<String> _sha256Stream(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }
}

/// Android `llama.cpp` JNI implementation of the replaceable [LocalToolModel] interface.
///
/// Communicates with `LocalToolModelBridge.kt` -> `libalpha_llama.so` on a background
/// task queue so inference never blocks the Flutter UI thread.
/// Can be swapped later for `CandleToolModel` or `MistralRsToolModel` without changing
/// Flutter UI widgets or the Rust command schema/validator/executor.
class LlamaCppToolModel implements LocalToolModel {
  static const MethodChannel defaultChannel =
      MethodChannel('com.alphafinance/local-tool-model');

  final MethodChannel channel;
  LocalToolModelStatus _cachedStatus = const LocalToolModelStatus(
    loaded: false,
    runtime: 'llama.cpp',
    modelId: null,
    contextTokens: 0,
    supportsMmap: true,
    note: 'No local GGUF model loaded. Deterministic fallback active.',
  );

  LlamaCppToolModel({this.channel = defaultChannel});

  @override
  String get name => 'llama.cpp';

  @override
  LocalToolModelStatus status() => _cachedStatus;

  Future<LocalToolModelStatus> refreshStatus() async {
    try {
      final raw = await channel.invokeMapMethod<dynamic, dynamic>('status');
      if (raw != null) {
        final nativeAvailable = raw['nativeAvailable'] == true;
        final loaded = raw['loaded'] == true;
        final modelId = raw['modelId'] as String?;
        final ctx = (raw['contextTokens'] as num?)?.toInt() ?? 0;
        final note = (raw['note'] as String?) ??
            (!nativeAvailable
                ? 'llama.cpp native runtime is unavailable on this platform.'
                : loaded
                    ? 'Running $modelId locally via llama.cpp (mmap, n_ctx=$ctx).'
                    : 'llama.cpp ready. Import a quantized GGUF model (e.g. FunctionGemma 270M Q4).');
        _cachedStatus = LocalToolModelStatus(
          loaded: loaded,
          runtime: nativeAvailable ? 'llama.cpp' : 'none',
          modelId: modelId,
          contextTokens: ctx,
          supportsMmap: true,
          note: note,
        );
      }
    } on MissingPluginException {
      _cachedStatus = const LocalToolModelStatus(
        loaded: false,
        runtime: 'none',
        supportsMmap: true,
        note: 'llama.cpp Android bridge not available on this platform.',
      );
    } on PlatformException catch (e) {
      _cachedStatus = LocalToolModelStatus(
        loaded: false,
        runtime: 'llama.cpp',
        supportsMmap: true,
        note: e.message ?? 'Could not query llama.cpp runtime status.',
      );
    }
    return _cachedStatus;
  }

  Future<LocalToolModelStatus> loadModel(
    LocalGgufModelRecord record, {
    int? threads,
  }) async {
    await LocalModelStore.validateGgufHeader(record.filePath);
    await channel.invokeMapMethod<dynamic, dynamic>('load', {
      'path': record.filePath,
      'modelId': record.displayName,
      'contextTokens': record.contextTokens,
      if (threads != null) 'threads': threads,
    });
    return refreshStatus();
  }

  Future<LocalToolModelStatus> unloadModel() async {
    try {
      await channel.invokeMethod<void>('unload');
    } on MissingPluginException {
      // Nothing to unload on non-Android platforms.
    }
    return refreshStatus();
  }

  @override
  Future<String?> proposeCommand(String prompt, String toolSchemasJson) async {
    if (!_cachedStatus.loaded) return null;
    try {
      final raw = await channel.invokeMethod<String>('propose', {
        'prompt': prompt,
        'toolSchemasJson': toolSchemasJson,
        'maxTokens': 192,
      });
      if (raw == null || raw.trim().isEmpty) return null;
      return extractFirstJsonObject(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Extracts the first balanced JSON object `{...}` from model text output.
  static String? extractFirstJsonObject(String raw) {
    final start = raw.indexOf('{');
    if (start < 0) return null;
    var depth = 0;
    var inString = false;
    var escape = false;
    for (var i = start; i < raw.length; i++) {
      final ch = raw.codeUnitAt(i);
      if (escape) {
        escape = false;
        continue;
      }
      if (ch == 0x5C && inString) {
        escape = true;
        continue;
      }
      if (ch == 0x22) {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == 0x7B) {
        depth++;
      } else if (ch == 0x7D) {
        depth--;
        if (depth == 0) {
          return raw.substring(start, i + 1);
        }
      }
    }
    return null;
  }
}
