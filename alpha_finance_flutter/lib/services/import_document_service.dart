import 'dart:io';
import 'package:drift/drift.dart';
import 'package:crypto/crypto.dart';
import '../data/finance_repository.dart';
import 'vault_service.dart';

/// Retains originals in the existing encrypted vault before temporary intake expires.
class ImportDocumentService {
  final FinanceRepository repository;
  const ImportDocumentService(this.repository);

  Future<String> retain(String path, String name, String workspaceId, String memberId) async {
    final file = File(path);
    final size = await file.length();
    VaultService.validateUpload(fileName: name, byteLength: size);
    final bytes = await file.readAsBytes();
    final digest = sha256.convert(bytes).toString();
    final existing = await (repository.db.select(repository.db.vaultDocuments)
      ..where((d) => d.workspaceId.equals(workspaceId) & d.sha256Digest.equals(digest)
          & d.ownerMemberId.equals(memberId))).get();
    for (final document in existing) {
      if (await File(document.encryptedFilePath).exists()) return document.id;
    }
    final stored = await VaultService.encryptAndStoreFile(sourceFileName: name, plainBytes: bytes);
    try {
      final extension = name.contains('.') ? name.split('.').last.toLowerCase() : '';
      return await repository.addVaultDocument(workspaceId: workspaceId,
        title: name, originalFileName: name,
        category: const {'pdf', 'csv', 'xlsx', 'txt'}.contains(extension) ? 'statement' : 'receipt',
        mimeType: VaultService.mimeForExtension(name),
        encryptedFilePath: stored.filePath, fileSizeBytes: size,
        sha256Digest: digest, ownerMemberId: memberId,
        notes: 'Import original. Retained for review and recovery.');
    } catch (_) {
      await VaultService.deleteEncryptedFile(stored.filePath);
      rethrow;
    }
  }
}
