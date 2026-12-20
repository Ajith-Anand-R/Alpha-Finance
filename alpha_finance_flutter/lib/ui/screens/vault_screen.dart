import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/privacy_engine.dart';
import '../../data/app_database.dart';
import '../../services/vault_service.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

/// Zero-knowledge encrypted Digital Financial Vault (AES-256-CBC + HMAC-SHA256).
/// Privacy-first: defaults every uploaded document to `PRIVATE` so even family admins
/// cannot access another member's statements, policies, ITRs, or receipts unless shared.
class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  static final _dateFmt = DateFormat('dd MMM yyyy');
  VaultCategory? filterCat;
  bool busy = false;

  Future<void> _addFromFile() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'csv', 'xlsx', 'txt'],
    );
    if (picked.isEmpty || picked.first.path == null || !mounted) return;
    final f = picked.first;
    await _promptMetadataAndEncrypt(fileName: f.name, path: f.path!);
  }

  Future<void> _capturePhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
    if (img == null || !mounted) return;
    await _promptMetadataAndEncrypt(fileName: img.name, path: img.path);
  }

  Future<void> _promptMetadataAndEncrypt({required String fileName, required String path}) async {
    final snap = ref.read(householdSnapshotProvider);
    final titleCtrl = TextEditingController(text: fileName.replaceAll(RegExp(r'\.[^.]+$'), ''));
    final notesCtrl = TextEditingController();
    var category = VaultCategory.receipt;
    var vis = VisibilityLevel.privateOnly;
    final shared = <String>{};
    DateTime? expiry;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Encrypt & Save to Vault'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Document Title', border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                DropdownButtonFormField<VaultCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder(), isDense: true),
                  items: [for (final c in VaultCategory.values) DropdownMenuItem(value: c, child: Text(c.displayName))],
                  onChanged: (v) => setD(() => category = v ?? category),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<VisibilityLevel>(
                  initialValue: vis,
                  decoration: const InputDecoration(labelText: 'Privacy (Default: Private)', border: OutlineInputBorder(), isDense: true),
                  items: [for (final v in VisibilityLevel.values) DropdownMenuItem(value: v, child: Text(v.displayName))],
                  onChanged: (v) => setD(() => vis = v ?? vis),
                ),
                if (vis == VisibilityLevel.selective && snap.members.length > 1)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final m in snap.members.where((m) => m.id != snap.viewerMemberId))
                        FilterChip(
                          label: Text(m.name, style: const TextStyle(fontSize: 11)),
                          selected: shared.contains(m.id),
                          onSelected: (sel) => setD(() => sel ? shared.add(m.id) : shared.remove(m.id)),
                        ),
                    ],
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_outlined, size: 16),
                  label: Text(expiry == null ? 'Set Expiry / Renewal Date (optional)' : 'Expires: ${_dateFmt.format(expiry!)}'),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 365)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (d != null) setD(() => expiry = d);
                  },
                ),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (OTPs/PINs auto-redacted)', border: OutlineInputBorder(), isDense: true)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton.icon(
              icon: const Icon(Icons.lock, size: 16),
              label: const Text('Encrypt & Save'),
              onPressed: () async {
                Navigator.pop(ctx);
                setState(() => busy = true);
                try {
                  final bytes = await File(path).readAsBytes();
                  final blob = await VaultService.encryptAndStoreFile(
                    sourceFileName: fileName,
                    plainBytes: bytes,
                  );
                  await ref.read(repositoryProvider).addVaultDocument(
                        workspaceId: snap.workspaceId,
                        title: titleCtrl.text.trim().isEmpty ? fileName : titleCtrl.text.trim(),
                        originalFileName: fileName,
                        category: category.name,
                        mimeType: VaultService.mimeForExtension(fileName),
                        encryptedFilePath: blob.filePath,
                        fileSizeBytes: blob.originalSizeBytes,
                        sha256Digest: blob.sha256Digest,
                        expiryDateMillis: expiry?.millisecondsSinceEpoch,
                        notes: notesCtrl.text,
                        ownerMemberId: snap.viewerMemberId,
                        visibility: vis,
                        sharedWithMemberIds: vis == VisibilityLevel.selective ? shared : const {},
                      );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Document encrypted with AES-256 + HMAC & saved to Vault.')));
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Vault error: $e')));
                  }
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDecryptedCopy(VaultDocument doc) async {
    setState(() => busy = true);
    try {
      final bytes = await VaultService.readAndDecrypt(
        encryptedFilePath: doc.encryptedFilePath,
        expectedSha256: doc.sha256Digest,
      );
      final tmpDir = await getTemporaryDirectory();
      final tmpFile = File('${tmpDir.path}/vault_view_${doc.originalFileName}');
      await tmpFile.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(tmpFile.path, mimeType: doc.mimeType)], text: doc.title),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Decrypt failed: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(householdSnapshotProvider);
    final authorized = (ref.watch(vaultDocumentsProvider).value ?? [])
        .where(snap.canReadDocument)
        .where((document) => filterCat == null || document.category == filterCat!.name)
        .toList();

    final expiringSoon = authorized.where((d) {
      final exp = d.expiryDateMillis;
      if (exp == null) return false;
      final days = (exp - DateTime.now().millisecondsSinceEpoch) / 86400000;
      return days >= -1 && days <= 30;
    }).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Digital Financial Vault')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_moderator),
        label: const Text('Add Document'),
        onPressed: _addFromFile,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user, color: AlphaTheme.emerald, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Zero-Knowledge Local Vault', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            '${authorized.length} encrypted doc(s) • AES-256 + HMAC${expiringSoon > 0 ? ' • $expiringSoon expiring soon!' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Capture receipt/policy photo',
                      icon: const Icon(Icons.camera_alt_outlined),
                      onPressed: _capturePhoto,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                ChoiceChip(label: const Text('All'), selected: filterCat == null, onSelected: (_) => setState(() => filterCat = null)),
                const SizedBox(width: 6),
                for (final c in VaultCategory.values) ...[
                  ChoiceChip(
                    label: Text(c.displayName, style: const TextStyle(fontSize: 11)),
                    selected: filterCat == c,
                    onSelected: (_) => setState(() => filterCat = filterCat == c ? null : c),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          Expanded(
            child: authorized.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Store encrypted insurance policies, tax ITRs, receipts, KYC docs, and statements here. Default privacy is Private.')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: authorized.length,
                    itemBuilder: (_, idx) {
                      final d = authorized[idx];
                      final vis = VisibilityLevel.fromCode(d.visibility);
                      final isOwner = snap.ownsRecord(PrivacyMeta(
                        ownerMemberId: snap.memberAuthIdentities[d.ownerMemberId] ?? d.ownerMemberId,
                      ), d.workspaceId);
                      final kb = (d.fileSizeBytes / 1024).toStringAsFixed(1);
                      final expStr = d.expiryDateMillis != null ? ' • Exp ${_dateFmt.format(DateTime.fromMillisecondsSinceEpoch(d.expiryDateMillis!))}' : '';
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AlphaTheme.emerald.withValues(alpha: 0.14),
                            child: Icon(vis == VisibilityLevel.privateOnly ? Icons.lock : Icons.description_outlined, color: vis == VisibilityLevel.privateOnly ? AlphaTheme.coral : AlphaTheme.emerald, size: 20),
                          ),
                          title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${VaultCategory.fromName(d.category).displayName} • $kb KB • ${vis.displayName}$expStr'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.open_in_new, size: 20), tooltip: 'Decrypt & open/share', onPressed: () => _openDecryptedCopy(d)),
                              if (isOwner)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AlphaTheme.coral, size: 20),
                                  onPressed: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (dialogContext) => AlertDialog(
                                        title: const Text('Delete this vault document?'),
                                        content: const Text('The encrypted local copy will be permanently removed.'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                                          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
                                        ],
                                      ),
                                    );
                                    if (!mounted || confirmed != true) return;
                                    final current = ref.read(householdSnapshotProvider);
                                    if (!current.ownsRecord(PrivacyMeta(
                                      ownerMemberId: current.memberAuthIdentities[d.ownerMemberId] ?? d.ownerMemberId,
                                    ), d.workspaceId)) return;
                                    await VaultService.deleteEncryptedFile(d.encryptedFilePath);
                                    await ref.read(repositoryProvider).deleteVaultDocument(d.id);
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
