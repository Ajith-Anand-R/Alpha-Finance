import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/domain.dart';
import '../../core/double_entry_engine.dart';
import '../../core/file_security_validator.dart';
import '../../core/money.dart';
import '../../core/privacy_engine.dart';
import '../../domain/models/bill_models.dart';
import '../../domain/use_cases/parse_bill_use_case.dart';
import '../../services/finance_notifications.dart';
import '../../services/ocr_service.dart';
import '../../services/statement_parser.dart';
import '../../services/pdf_import_service.dart';
import '../../services/import_document_service.dart';
import '../../services/import_draft_store.dart';
import '../../state/app_controller.dart';
import '../features/bill_import/view_models/bill_import_view_model.dart';
import '../theme.dart';
import '../widgets/alpha_components.dart';
import '../widgets/bill_breakdown_sheet.dart';
import 'receipt_history_screen.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => ImportScreenState();
}

class ImportScreenState extends ConsumerState<ImportScreen> {
  static const _shareChannel = MethodChannel('com.alphafinance/share');
  final _ocr = OcrService();
  final _imgPicker = ImagePicker();
  late final BillImportViewModel _vm;
  bool _groupByCategory = false;
  bool _geminiAvailable = false;
  String? _geminiKey;
  Timer? _draftTimer;
  String _draftScope = '';
  bool _loadingDraft = true;
  bool _draftSaveFailed = false;
  Future<void> _draftWrites = Future.value();
  String? _lastOriginalId;
  bool _cancelImport = false;

  @override
  void initState() {
    super.initState();
    _vm = BillImportViewModel(
      parseBillUseCase: ParseBillUseCase(ocrService: _ocr),
      groupBillsUseCase: ref.read(groupBillsUseCaseProvider),
      repository: ref.read(repositoryProvider),
    );
    _vm.addListener(_scheduleDraft);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _switchDraft();
      if (!mounted) return;
      _refreshGeminiAvailability();
      consumeSharedIntent();
    });
  }

  String _currentDraftScope() {
    final workspace = ref.read(householdSnapshotProvider).workspaceId;
    final user = ref.read(alphaSyncProvider).currentUser?.id ?? 'offline';
    return '$user/$workspace';
  }

  void _scheduleDraft() {
    if (_loadingDraft || _vm.isBusy || _draftSaveFailed) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 350), _saveDraft);
  }

  void _saveDraft() {
    if (_draftScope.isEmpty) return;
    final store = ImportDraftStore(ref.read(databaseProvider));
    final scope = _draftScope;
    final draft = ImportDraft(List.of(_vm.items), Map.of(_vm.sourceDocumentIds),
      List.of(_vm.warnings), _vm.detectedLabel ?? 'Import draft', _vm.sourceName);
    _draftWrites = _draftWrites.then((_) => store.save(scope, draft)).catchError((Object _) {
      _draftSaveFailed = true;
      if (mounted) _vm.addWarnings(['The review draft could not be saved. Keep this screen open until you save the import.']);
    });
  }

  Future<void> _switchDraft() async {
    if (!_loadingDraft) _saveDraft();
    _loadingDraft = true;
    _draftTimer?.cancel();
    final scope = _currentDraftScope();
    _cancelImport = false;
    final store = ImportDraftStore(ref.read(databaseProvider));
    await _draftWrites;
    final draft = await store.load(scope);
    if (!mounted) return;
    _draftScope = scope;
    _vm.clear();
    if (draft != null) {
      _vm.sourceDocumentIds = draft.sources;
      _vm.applyBatchResults(detectedLabel: draft.label, sourceName: draft.source,
        proposedItems: draft.items, warnings: [...draft.warnings, 'Restored your unsaved import review.'],
        existingEntries: ref.read(householdSnapshotProvider).entries);
    }
    _loadingDraft = false;
    _draftSaveFailed = false;
  }

  Future<void> _refreshGeminiAvailability() async {
    final sec = ref.read(securityProvider);
    final consent = await sec.isCloudAiConsentEnabled();
    final key = consent ? await sec.getGeminiApiKey() : null;
    if (mounted) {
      setState(() {
        _geminiKey = (key != null && key.trim().isNotEmpty) ? key.trim() : null;
        _geminiAvailable = consent && _geminiKey != null;
      });
    }
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _vm.removeListener(_scheduleDraft);
    if (!_loadingDraft) _saveDraft();
    _vm.dispose();
    _ocr.dispose();
    super.dispose();
  }

  Future<void> consumeSharedIntent() async {
    if (_vm.isBusy) {
      return;
    }
    List<String> cachedPaths = const [];
    try {
      final raw = await _shareChannel
          .invokeMapMethod<String, dynamic>('consumeSharedPayload');
      if (raw == null || !mounted) {
        return;
      }
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final snap = ref.read(householdSnapshotProvider);
      _vm.setBusy(true, status: 'Processing shared document...');
      final text = raw['text'] as String?;
      final paths = (raw['paths'] as List?)?.cast<String>() ?? const <String>[];
      cachedPaths = paths;
      final allItems = <ParsedTransaction>[];
      final allWarnings = <String>[];
      final rawBuf = StringBuffer();
      OcrQualityReport? lastQuality;
      var label = 'Shared Import';
      if (text != null && text.trim().isNotEmpty) {
        rawBuf.writeln(text);
        final parsed = _vm.parseText(text, learned: learned);
        allItems.addAll(parsed.items);
        allWarnings.addAll(parsed.warnings);
        label = parsed.detectedLabel;
      } else {
        for (final path in paths) {
          final f = File(path);
          if (!await f.exists()) {
            continue;
          }
          final lower = path.toLowerCase();
          final bytes = await f.readAsBytes();
          final documentId = await _retainOriginal(path, path.split(RegExp(r'[/\\]')).last);
          ParseResult result;
          if (lower.endsWith('.pdf')) {
            result = await _readPdf(bytes, learned);
          } else if (lower.endsWith('.xlsx')) {
            result = StatementParser.parseExcel(bytes, learned: learned);
          } else if (lower.endsWith('.csv')) {
            result = StatementParser.parseCsv(
              utf8.decode(bytes, allowMalformed: true),
              learned: learned,
            );
          } else if (lower.endsWith('.txt')) {
            result = _vm.parseText(
              utf8.decode(bytes, allowMalformed: true),
              learned: learned,
            );
          } else {
            FileSecurityValidator.validateImage(bytes);
            final out = await _vm.scanImageFile(path, learned: learned);
            rawBuf.writeln(out.ocrResult.text);
            lastQuality = out.ocrResult.quality;
            result = out.parseResult;
          }
          for (final item in result.items) { _vm.sourceDocumentIds[item.id] = documentId; }
          allItems.addAll(result.items);
          allWarnings.addAll(result.warnings);
          label = result.detectedLabel;
        }
      }
      if (mounted) {
        _vm.applyBatchResults(
          detectedLabel: 'Shared: $label',
          sourceName: 'share_sheet',
          proposedItems: allItems,
          warnings: allWarnings,
          existingEntries: snap.entries,
          rawOcrText: rawBuf.toString(),
          qualityReport: lastQuality,
        );
      }
    } catch (e) {
      if (mounted) {
        _vm.addWarnings(['Could not process shared file: $e']);
      }
    } finally {
      for (final path in cachedPaths) {
        try {
          await File(path).delete();
        } on FileSystemException {
          // Android may already have reclaimed this temporary file.
        }
      }
      if (mounted) {
        _vm.setBusy(false);
      }
    }
  }

  Future<String> _retainOriginal(String path, String name) {
    final snapshot = ref.read(householdSnapshotProvider);
    return ImportDocumentService(ref.read(repositoryProvider)).retain(
      path, name, snapshot.workspaceId, snapshot.viewerMemberId).then((id) {
        _lastOriginalId = id;
        return id;
      });
  }

  Future<void> _readWithAlphaCloud() async {
    final document = _lastOriginalId ?? _vm.sourceDocumentIds.values.firstOrNull;
    if (document == null || _vm.isBusy) return;
    final scope = _currentDraftScope();
    _cancelImport = false;
    _vm.setBusy(true, status: 'Reading the original with private Alpha Cloud OCR…');
    try {
      final raw = await ref.read(alphaSyncProvider).readReceiptWithCloud(ref.read(databaseProvider), document,
        isCancelled: () => !mounted || _cancelImport);
      if (!mounted || _currentDraftScope() != scope) return;
      final result = _vm.parseText(raw, learned: ref.read(learnedMappingsProvider).value ?? {});
      if (result.items.isEmpty) {
        _vm.applyBatchResults(detectedLabel: _vm.detectedLabel ?? 'Receipt',
          sourceName: _vm.sourceName, proposedItems: _vm.items,
          warnings: [..._vm.warnings, 'Alpha Cloud returned text but no verified total. Review the source or paste the corrected text.'],
          existingEntries: ref.read(householdSnapshotProvider).entries, rawOcrText: raw);
        return;
      }
      final remaining = _vm.items.where((item) => _vm.sourceDocumentIds[item.id] != document).toList();
      for (final item in result.items) { _vm.sourceDocumentIds[item.id] = document; }
      _vm.applyBatchResults(detectedLabel: result.detectedLabel, sourceName: 'alpha_cloud_ocr',
        proposedItems: [...remaining, ...result.items], warnings: result.warnings,
        existingEntries: ref.read(householdSnapshotProvider).entries, rawOcrText: raw);
    } catch (e) {
      if (mounted) _vm.addWarnings([e is StateError ? e.message.toString() : 'Private Cloud OCR is unavailable. Your local review is retained.']);
    } finally {
      if (mounted) _vm.setBusy(false);
    }
  }

  Future<void> _enhanceItemWithGemini({required String itemId, required String apiKey}) async {
    final item = _vm.items.where((item) => item.id == itemId).firstOrNull;
    if (item == null) return;
    final agreed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Send this document to Google Gemini?'),
      content: Text(item.sourceImagePath.isNotEmpty
        ? 'Google Gemini will receive this receipt image and extracted text to improve its item breakdown.'
        : 'Google Gemini will receive the extracted text for this document to improve its item breakdown.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep local result')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send this document')),
      ],
    ));
    if (agreed == true) await _vm.enhanceItemWithGemini(itemId: itemId, apiKey: apiKey);
  }

  Future<void> _attachReceipt(ParsedTransaction item) async {
    final breakdown = item.billBreakdown;
    if (breakdown == null) return;
    final snapshot = ref.read(householdSnapshotProvider);
    final ownerIds = {snapshot.viewerMemberId, if (ref.read(alphaSyncProvider).currentUser != null)
      ref.read(alphaSyncProvider).currentUser!.id};
    final candidates = snapshot.entries.where((entry) =>
      entry.kind == TransactionKind.expense && entry.amount.paise == item.amount.paise &&
      (entry.timestampMillis - item.dateMillis).abs() <= 7 * 86400000).toList();
    final selected = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(
      title: const Text('Attach to an existing payment'),
      children: [
        if (candidates.isEmpty) const Padding(padding: EdgeInsets.all(16),
          child: Text('No payment with the same amount was found within seven days.')),
        for (final entry in candidates) SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, entry.id),
          child: Text('${entry.merchant.isEmpty ? entry.title : entry.merchant} · '
            '${DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis).toString().substring(0, 10)} · '
            '${entry.amount.formatIndian(showDecimals: true)}')),
      ],
    ));
    if (selected == null) return;
    try {
      await ref.read(repositoryProvider).attachReceiptToPayment(entryId: selected,
        workspaceId: snapshot.workspaceId, breakdown: breakdown, ownerIds: ownerIds,
        documentId: _vm.sourceDocumentIds[item.id]);
      _vm.removeAttachedItem(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt attached to the existing payment.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not attach this receipt. Check the payment owner and total.')));
      }
    }
  }

  Future<ParseResult> _readPdf(
    Uint8List bytes,
    Map<String, String> learned,
  ) async {
    return PdfImportService(_ocr).read(bytes, learned: learned,
      isCancelled: () => !mounted || _cancelImport,
      onProgress: (page, total) {
        if (mounted) _vm.setBusy(true, status: 'Reading PDF page $page of $total…');
      },
      requestPassword: (attempt) async {
        if (!mounted) return null;
        final controller = TextEditingController();
        try {
          return await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
            title: const Text('PDF password'),
            content: TextField(controller: controller, obscureText: true,
              enableSuggestions: false, autocorrect: false, autofocus: true,
              decoration: InputDecoration(helperText: attempt == 0
                ? 'Used on this device to open the PDF'
                : 'The previous password did not open this PDF')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, controller.text),
                child: const Text('Unlock')),
            ],
          ));
        } finally {
          controller.dispose();
        }
      },
    );
  }

  Future<void> _pickStatement() async {
    if (_vm.isBusy) {
      return;
    }
    final selectedWorkspace = ref.read(householdSnapshotProvider).workspaceId;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'pdf', 'txt', 'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'],
    );
    if (!mounted || files.isEmpty || _vm.isBusy) {
      return;
    }
    _vm.setBusy(true, status: 'Parsing statement files...');
    _cancelImport = false;
    try {
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final parsedFiles = <ParseResult>[];
      final problems = <String>[];
      for (final file in files.take(12)) {
        if (!mounted || _cancelImport) {
          return;
        }
        final path = file.path;
        if (path == null) {
          problems.add('One file could not be opened.');
          continue;
        }
        final lower = file.name.toLowerCase();
        final isImage = RegExp(r'\.(jpg|jpeg|png|webp|heic|heif)$').hasMatch(lower);
        final limit = lower.endsWith('.pdf')
            ? FileSecurityValidator.maxPdfBytes
            : lower.endsWith('.xlsx')
                ? FileSecurityValidator.maxExcelBytes
                : isImage
                    ? FileSecurityValidator.maxImageBytes
                    : FileSecurityValidator.maxCsvBytes;
        try {
          if (await File(path).length() > limit) {
            problems.add('A selected file exceeded the local size limit.');
            continue;
          }
          final bytes = await File(path).readAsBytes();
          if (isImage) {
            FileSecurityValidator.validateImage(bytes);
          }
          final documentId = await _retainOriginal(path, file.name);
          final result = lower.endsWith('.xlsx')
              ? StatementParser.parseExcel(bytes, learned: learned)
              : lower.endsWith('.pdf')
                  ? await _readPdf(bytes, learned)
                  : isImage
                      ? (await _vm.scanImageFile(path, learned: learned)).parseResult
                      : StatementParser.parseCsv(
                          utf8.decode(bytes, allowMalformed: true),
                          learned: learned,
                        );
          for (final item in result.items) { _vm.sourceDocumentIds[item.id] = documentId; }
          parsedFiles.add(result);
        } catch (_) {
          problems.add('A selected file could not be parsed.');
        }
      }
      if (!mounted) {
        return;
      }
      final snapshot = ref.read(householdSnapshotProvider);
      if (selectedWorkspace != snapshot.workspaceId) {
        _vm.addWarnings([
          'The workspace changed while importing. Reopen the files in the intended workspace.',
        ]);
        return;
      }
      final single = parsedFiles.length == 1 ? parsedFiles.single : null;
      final proposed = parsedFiles.expand((file) => file.items).toList();
      final closing = single?.closingBalance;
      final first = proposed.firstOrNull;
      _vm.applyBatchResults(
        detectedLabel: single?.detectedLabel ?? 'Batch statement import',
        sourceName: single?.source.name ?? 'statement_batch',
        proposedItems: proposed,
        warnings: [
          ...problems,
          ...parsedFiles.expand((file) => file.warnings),
          if (files.length > 12) 'Only the first 12 selected files were processed.',
        ],
        existingEntries: snapshot.entries,
        statementClose: closing == null || first == null
            ? null
            : (firstId: first.id, date: closing.date, amount: closing.amount),
      );
    } finally {
      if (mounted) {
        _vm.setBusy(false);
      }
    }
  }

  Future<void> _scanBulkScreenshots() async {
    await _refreshGeminiAvailability();
    try {
      final picked = await _imgPicker.pickMultiImage(
      );
      if (picked.isEmpty) {
        return;
      }
      _vm.setBusy(true, status: 'Scanning ${picked.length} bill image(s)...');
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final allItems = <ParsedTransaction>[];
      final allWarnings = <String>[];
      final rawBuf = StringBuffer();
      OcrQualityReport? worstQuality;
      for (final img in picked) {
        try {
          final bytes = await File(img.path).readAsBytes();
          FileSecurityValidator.validateImage(bytes);
          final documentId = await _retainOriginal(img.path, img.name);
          final out = await _vm.scanImageFile(img.path, learned: learned);
          for (final item in out.parseResult.items) { _vm.sourceDocumentIds[item.id] = documentId; }
          if (out.ocrResult.text.trim().isNotEmpty) {
            rawBuf.writeln('--- ${img.name} ---');
            rawBuf.writeln(out.ocrResult.text.trim());
          }
          if (worstQuality == null ||
              (out.ocrResult.quality.isLowQuality && !worstQuality.isLowQuality)) {
            worstQuality = out.ocrResult.quality;
          }
          allItems.addAll(out.parseResult.items);
          allWarnings.addAll(out.parseResult.warnings);
          if (out.parseResult.items.isEmpty) {
            allWarnings.add(
              '${img.name}: Could not find a clear total amount in this photo.',
            );
          }
        } catch (imgErr) {
          allWarnings.add('${img.name}: $imgErr');
        }
      }
      if (!mounted) {
        return;
      }
      final snap = ref.read(householdSnapshotProvider);
      _vm.applyBatchResults(
        detectedLabel: '${picked.length} Bill / Screenshot(s)',
        sourceName: 'upi_bulk',
        proposedItems: allItems,
        warnings: allWarnings.isEmpty && allItems.isEmpty
            ? [
                'No transaction amount detected from the selected image(s). Check the scanned text preview below or paste manually.',
              ]
            : allWarnings,
        existingEntries: snap.entries,
        rawOcrText: rawBuf.toString(),
        qualityReport: worstQuality,
      );
    } catch (e) {
      if (mounted) {
        _vm.addWarnings(['Image scan failed: $e']);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Image scan failed: $e')));
      }
    } finally {
      if (mounted) {
        _vm.setBusy(false);
      }
    }
  }

  Future<void> _scanCameraBill() async {
    await _refreshGeminiAvailability();
    try {
      final picked = await _imgPicker.pickImage(
        source: ImageSource.camera,
      );
      if (picked == null) {
        return;
      }
      final bytes = await File(picked.path).readAsBytes();
      FileSecurityValidator.validateImage(bytes);
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final snap = ref.read(householdSnapshotProvider);
      final documentId = await _retainOriginal(picked.path, picked.name);
      await _vm.scanSingleImage(
        imagePath: picked.path,
        learned: learned,
        existingEntries: snap.entries,
      );
      for (final item in _vm.items) { _vm.sourceDocumentIds[item.id] = documentId; }
    } catch (e) {
      if (mounted) {
        _vm.addWarnings(['Camera OCR failed: $e']);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Camera OCR failed: $e')));
      }
    }
  }

  void _showPasteDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paste Bill / UPI / Bank SMS / CSV'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'DMart Supermarket\nMilk 2 64.00\nGrand Total: ₹128.00',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final raw = ctrl.text;
              Navigator.pop(ctx);
              final learned = ref.read(learnedMappingsProvider).value ?? {};
              final parsed = (raw.contains(',') && raw.split('\n').length >= 2)
                  ? StatementParser.parseCsv(raw, learned: learned)
                  : _vm.parseText(raw, learned: learned);
              final snap = ref.read(householdSnapshotProvider);
              _vm.applyBatchResults(
                detectedLabel: parsed.detectedLabel,
                sourceName: parsed.source.name,
                proposedItems: parsed.items,
                warnings: parsed.warnings,
                existingEntries: snap.entries,
                rawOcrText: raw,
              );
            },
            child: const Text('Parse'),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  void _openBreakdownEditor(ParsedTransaction item) {
    final existing = item.billBreakdown ??
        BillBreakdown(
          billType: BillType.generalReceipt,
          merchant: item.merchant,
          billDateMillis: item.dateMillis > 0 ? item.dateMillis : null,
          paymentMethod: item.paymentMethod,
          components: [
            BillComponent(
              name: item.merchant,
              category: item.category,
              amount: item.amount,
            ),
          ],
          subtotal: item.amount,
          grandTotal: item.amount,
        );

    showBillBreakdownSheet(
      context,
      breakdown: existing,
      subtitle: item.referenceId.isNotEmpty
          ? 'Ref ${item.referenceId} • ${item.extractionSource.displayName}'
          : item.extractionSource.displayName,
      onChanged: (updated) => _vm.updateItemBreakdown(item.id, updated),
      onEnhanceWithGemini: (_geminiAvailable && _geminiKey != null)
          ? () async {
              await _enhanceItemWithGemini(
                itemId: item.id,
                apiKey: _geminiKey!,
              );
              return _vm.items
                  .where((x) => x.id == item.id)
                  .firstOrNull
                  ?.billBreakdown;
            }
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(householdSnapshotProvider);
    if (!_loadingDraft && _draftScope != _currentDraftScope()) {
      _saveDraft();
      _loadingDraft = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _switchDraft();
      });
    }
    final batches = ref.watch(importBatchesProvider).value ?? [];
    final bankAccounts = snap.accounts
        .where((a) =>
            a.workspaceId == snap.workspaceId &&
            [
              AccountType.bankSavings,
              AccountType.bankCurrent,
              AccountType.upiWallet,
              AccountType.creditCard,
              AccountType.cashInHand,
            ].contains(a.type))
        .toList();

    _vm.ensureDefaults(
      validAccountIds: bankAccounts.map((a) => a.id).toList(),
      defaultAccountId: bankAccounts
              .where((a) => a.type == AccountType.bankSavings)
              .firstOrNull
              ?.id ??
          bankAccounts.firstOrNull?.id,
      validMemberIds: snap.members.map((m) => m.id).toList(),
      defaultMemberId: snap.members.firstOrNull?.id,
    );

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final items = _vm.items;
        final targetAccountId = _vm.targetAccountId;
        final transferAccounts = bankAccounts
            .where((account) =>
                account.id != targetAccountId &&
                account.group == AccountGroup.asset)
            .toList();
        final confirmedTransferAccount =
            transferAccounts.any((a) => a.id == _vm.transferAccountId)
                ? _vm.transferAccountId
                : null;
        final needsTransferAccount = items.any((item) =>
            item.selected && item.detectedKind == TransactionKind.transfer);

        String? reconciliationPreview;
        final closing = _vm.statementClose;
        if (closing != null && items.any((it) => it.id == closing.firstId)) {
          final account =
              bankAccounts.where((a) => a.id == targetAccountId).firstOrNull;
          if (account != null &&
              (account.type == AccountType.bankSavings ||
                  account.type == AccountType.bankCurrent)) {
            final cutoff = DateTime(
              closing.date.year,
              closing.date.month,
              closing.date.day + 1,
            ).millisecondsSinceEpoch;
            final ledger = DoubleEntryEngine.computeAccountBalances(
              [account],
              snap.aggregateEntries
                  .where((e) => e.timestampMillis < cutoff)
                  .toList(),
            )[account.id] ??
                Money.zero;
            final selectedMovement = items
                .where((it) =>
                    it.selected &&
                    !it.isFailedOrPending &&
                    it.dateMillis > 0 &&
                    it.dateMillis < cutoff)
                .fold(
                  Money.zero,
                  (total, it) => total + (it.isCredit ? it.amount : -it.amount),
                );
            final difference = closing.amount - (ledger + selectedMovement);
            final date =
                MaterialLocalizations.of(context).formatCompactDate(closing.date);
            reconciliationPreview = difference.isZero
                ? 'Selected transactions reconcile to the statement balance on $date.'
                : 'Statement balance on $date: ${closing.amount.formatIndian(showDecimals: true)}. '
                    'After selected transactions, the difference would be ${difference.formatIndian(showSign: true, showDecimals: true)}.';
          }
        }

        final groups =
            _groupByCategory ? _vm.categoryGroups : _vm.billTypeGroups;
        final quality = _vm.qualityReport;

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Smart Import & OCR',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Bills, GST invoices, UPI shots & bank statements',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    AlphaStatusPill(
                      label: _geminiAvailable ? 'Hybrid AI' : 'On-Device',
                      color: _geminiAvailable
                          ? AlphaTheme.indigo
                          : AlphaTheme.incomeTeal,
                      icon: _geminiAvailable
                          ? Icons.auto_awesome_rounded
                          : Icons.shield_outlined,
                    ),
                  ],
                ),
                TextButton.icon(
                  icon: const Icon(Icons.history),
                  label: const Text('Previous bills and shopping items'),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReceiptHistoryScreen())),
                ),
                if (_lastOriginalId != null || _vm.sourceDocumentIds.isNotEmpty)
                  TextButton.icon(
                    icon: const Icon(Icons.cloud_outlined),
                    label: const Text('Read latest receipt with Alpha Cloud'),
                    onPressed: _vm.isBusy ? null : _readWithAlphaCloud,
                  ),
                if (_vm.isBusy && ((_vm.statusMessage ?? '').contains('PDF page') ||
                    (_vm.statusMessage ?? '').contains('private Alpha Cloud OCR')))
                  TextButton(onPressed: () => setState(() => _cancelImport = true),
                    child: const Text('Stop reading')),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _importCard(
                        Icons.description_outlined,
                        'Import files',
                        'PDF, photos, CSV, Excel',
                        AlphaTheme.emerald,
                        _pickStatement,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _importCard(
                        Icons.collections_outlined,
                        'Bulk Bills / UPI',
                        'Select 1+ images',
                        AlphaTheme.indigo,
                        _scanBulkScreenshots,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _importCard(
                        Icons.camera_alt_outlined,
                        'Scan Bill Photo',
                        'Deskewed ML Kit OCR',
                        AlphaTheme.gold,
                        _scanCameraBill,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _importCard(
                        Icons.content_paste_rounded,
                        'Paste Text / SMS',
                        'Bills, alerts or CSV',
                        AlphaTheme.violet,
                        _showPasteDialog,
                      ),
                    ),
                  ],
                ),
                if (_vm.isBusy)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        if (_vm.statusMessage != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _vm.statusMessage!,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ],
                    ),
                  ),

                // OCR Quality Diagnostic Banner
                if (quality != null &&
                    (quality.isLowQuality || quality.skewDegrees >= 8.0))
                  Card(
                    color: quality.isLowQuality
                        ? AlphaTheme.coral.withValues(alpha: 0.12)
                        : AlphaTheme.gold.withValues(alpha: 0.12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                quality.isLowQuality
                                    ? Icons.warning_amber_rounded
                                    : Icons.rotate_90_degrees_ccw_rounded,
                                size: 18,
                                color: quality.isLowQuality
                                    ? AlphaTheme.coral
                                    : AlphaTheme.gold,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  quality.isLowQuality
                                      ? 'Low OCR Quality (${quality.reconstructedRowCount} rows)'
                                      : 'Auto-deskewed (~${quality.skewDegrees.round()}° tilt)',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (quality.recommendedAction != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              quality.recommendedAction!,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.camera_alt_outlined,
                                    size: 16),
                                label: const Text('Retake'),
                                onPressed: _scanCameraBill,
                              ),
                              if (_geminiAvailable &&
                                  _geminiKey != null &&
                                  items.isNotEmpty)
                                FilledButton.icon(
                                  icon: const Icon(Icons.auto_awesome_rounded,
                                      size: 16),
                                  label: const Text('Enhance with Gemini'),
                                  onPressed: () => _enhanceItemWithGemini(
                                    itemId: items.first.id,
                                    apiKey: _geminiKey!,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                for (final w in _vm.warnings)
                  Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline,
                              size: 18, color: AlphaTheme.gold),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              w,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_vm.lastOcrText.isNotEmpty)
                  Card(
                    child: ExpansionTile(
                      initiallyExpanded: items.isEmpty,
                      leading: const Icon(
                        Icons.text_snippet_outlined,
                        size: 20,
                        color: AlphaTheme.indigo,
                      ),
                      title: const Text(
                        'Scanned OCR Text Preview',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        [
                          '${_vm.lastOcrText.split('\n').length} row(s)',
                          if (quality != null) quality.scriptDetected,
                          'on-device',
                        ].join(' • '),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      children: [
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SelectableText(
                            _vm.lastOcrText,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (items.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Review Queue (${_vm.detectedLabel})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _vm.clear,
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                          Text(
                            '${items.length} parsed • ${_vm.duplicateCount} duplicate(s) • ${_vm.uncertainCount} need review',
                          ),

                          // Grouped Summary Switch (By Bill Type / By Category)
                          if (groups.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: const Text('By Bill Type',
                                      style: TextStyle(fontSize: 11.5)),
                                  selected: !_groupByCategory,
                                  onSelected: (_) =>
                                      setState(() => _groupByCategory = false),
                                ),
                                const SizedBox(width: 6),
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: const Text('By Category',
                                      style: TextStyle(fontSize: 11.5)),
                                  selected: _groupByCategory,
                                  onSelected: (_) =>
                                      setState(() => _groupByCategory = true),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final g in groups)
                                  AlphaStatusPill(
                                    label:
                                        '${g.label} (${g.billCount}) • ${g.total.formatIndian()}',
                                    color: g.billType != null
                                        ? billTypeColor(g.billType!)
                                        : AlphaTheme.indigo,
                                    icon: g.billType != null
                                        ? billTypeIcon(g.billType!)
                                        : Icons.category_outlined,
                                  ),
                              ],
                            ),
                          ],

                          if (reconciliationPreview != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                reconciliationPreview,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: targetAccountId,
                            decoration: const InputDecoration(
                              labelText: 'Target Account',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              for (final a in bankAccounts)
                                DropdownMenuItem(
                                  value: a.id,
                                  child: Text(a.name),
                                ),
                            ],
                            onChanged: _vm.setTargetAccount,
                          ),
                          if (needsTransferAccount) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              key: ValueKey(targetAccountId),
                              initialValue: confirmedTransferAccount,
                              decoration: const InputDecoration(
                                labelText: 'Other transfer account',
                              ),
                              items: [
                                for (final account in transferAccounts)
                                  DropdownMenuItem(
                                    value: account.id,
                                    child: Text(account.name),
                                  ),
                              ],
                              onChanged:
                                  _vm.isBusy ? null : _vm.setTransferAccount,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (snap.members.isNotEmpty)
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _vm.ownerMemberId ??
                                        snap.members.first.id,
                                    decoration: const InputDecoration(
                                      labelText: 'Owner',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                    items: [
                                      for (final m in snap.members)
                                        DropdownMenuItem(
                                          value: m.id,
                                          child: Text(m.name),
                                        ),
                                    ],
                                    onChanged: _vm.setOwnerMember,
                                  ),
                                ),
                              if (snap.members.isNotEmpty)
                                const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<VisibilityLevel>(
                                  initialValue: _vm.importVisibility,
                                  decoration: const InputDecoration(
                                    labelText: 'Privacy',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  items: [
                                    for (final v in VisibilityLevel.values)
                                      DropdownMenuItem(
                                        value: v,
                                        child: Text(
                                          v.displayName,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      _vm.setVisibility(v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _vm.isBusy ||
                                      _vm.selectedCount == 0 ||
                                      targetAccountId == null ||
                                      (needsTransferAccount &&
                                          confirmedTransferAccount == null)
                                  ? null
                                  : () async {
                                      try {
                                        final count = await _vm.commitImport(
                                          workspaceId: snap.workspaceId,
                                          targetBankId: targetAccountId,
                                          transferAccountId:
                                              confirmedTransferAccount,
                                          fallbackMemberId: snap.members
                                              .where((m) =>
                                                  m.id == snap.viewerMemberId)
                                              .firstOrNull
                                              ?.id,
                                        );
                                        if (!context.mounted) {
                                          return;
                                        }
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Imported $count balanced transaction(s) with full bill breakdowns.',
                                            ),
                                          ),
                                        );
                                        await FinanceNotifications.notify(
                                          FinanceNotification.imports,
                                          onceDaily: false,
                                        );
                                      } catch (_) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Import could not be saved. Review the accounts and transaction dates.',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              child: Text(
                                'Reconcile & Import ${_vm.selectedCount} Item(s)',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final item in items)
                    _buildReviewItemCard(context, snap, item),
                ],
                if (batches.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Import History',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  for (final b in batches.take(6))
                    Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.check_circle,
                          color: AlphaTheme.incomeTeal,
                        ),
                        title: Text(b.fileName),
                        subtitle: Text(
                          '${b.importedCount} imported • ${b.duplicateCount} duplicates skipped',
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReviewItemCard(
    BuildContext context,
    HouseholdSnapshot snap,
    ParsedTransaction item,
  ) {
    final bd = item.billBreakdown;
    final bType = bd?.billType;
    final cats = item.isCredit
        ? StandardCategories.income
        : StandardCategories.expense;
    final safeCat = cats.contains(item.category) ? item.category : cats.first;
    final tint = bType != null
        ? billTypeColor(bType)
        : (item.isCredit ? AlphaTheme.incomeTeal : AlphaTheme.coral);
    final itemCatTotals = bd?.allocatedCategoryTotals ?? const <String, Money>{};

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openBreakdownEditor(item),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Checkbox(
                    value: item.selected,
                    onChanged: _vm.isBusy ||
                            item.isFailedOrPending ||
                            item.dateMillis <= 0
                        ? null
                        : (v) => _vm.toggleItemSelection(item.id, v ?? false),
                  ),
                  if (bType != null) ...[
                    AlphaIconBadge(
                      icon: billTypeIcon(bType),
                      color: tint,
                      size: 36,
                      iconSize: 18,
                      radius: 10,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.merchant,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          [
                            if (bType != null)
                              bType.displayName
                            else
                              item.detectedKind.displayName,
                            '${(item.confidence * 100).round()}% conf',
                            if (item.extractionSource ==
                                BillExtractionSource.geminiVision)
                              'Gemini',
                            if (item.extractionSource ==
                                BillExtractionSource.manualEdit)
                              'Edited',
                          ].join(' • '),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${item.isCredit ? '+' : '-'}${item.amount.formatIndian(showDecimals: bd != null)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: item.isCredit
                              ? AlphaTheme.incomeTeal
                              : AlphaTheme.coral,
                        ),
                      ),
                      if (bd != null && bd.hasComponents)
                        Text(
                          bd.isReconciled ? 'Exact match' : 'Tap to inspect',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: bd.isReconciled
                                ? AlphaTheme.incomeTeal
                                : AlphaTheme.gold,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (item.isFailedOrPending)
                const Padding(
                  padding: EdgeInsets.only(left: 12, bottom: 4),
                  child: Text(
                    'FAILED / DECLINED PAYMENT (auto-excluded)',
                    style: TextStyle(
                      color: AlphaTheme.coral,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (bd != null &&
                  !item.isCredit &&
                  !item.isFailedOrPending &&
                  !(bd.hasComponents ||
                      item.taxAmount != null ||
                      item.discountAmount != null))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      icon: const Icon(Icons.link, size: 16),
                      label: const Text(
                        'Attach to existing payment',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _attachReceipt(item),
                    ),
                  ),
                ),
              if (bd != null &&
                  (bd.hasComponents ||
                      item.taxAmount != null ||
                      item.discountAmount != null)) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (bd.items.isNotEmpty)
                        AlphaStatusPill(
                          label: '${bd.items.length} item(s)',
                          color: tint,
                          icon: Icons.list_alt_rounded,
                        ),
                      if (bd.chargesTotal.isPositive)
                        AlphaStatusPill(
                          label:
                              'Fees ${bd.chargesTotal.formatIndian(showDecimals: true)}',
                          color: AlphaTheme.gold,
                        ),
                      if (item.taxAmount != null && item.taxAmount!.isPositive)
                        AlphaStatusPill(
                          label:
                              'Tax ${item.taxAmount!.formatIndian(showDecimals: true)}',
                          color: AlphaTheme.indigo,
                        ),
                      if (item.discountAmount != null &&
                          item.discountAmount!.isPositive)
                        AlphaStatusPill(
                          label:
                              'Disc -${item.discountAmount!.formatIndian(showDecimals: true)}',
                          color: AlphaTheme.incomeTeal,
                        ),
                      for (final m in bd.metadata.entries.take(2))
                        AlphaStatusPill(
                          label: '${m.key}: ${m.value}',
                          color: AlphaTheme.slate,
                        ),
                    ],
                  ),
                ),
                if (itemCatTotals.length >= 2)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final ct in itemCatTotals.entries)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: Text(
                              '${ct.key}: ${ct.value.formatIndian()}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: Text(
                          'View / edit ${bd.components.length} component(s)',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => _openBreakdownEditor(item),
                      ),
                      IconButton(
                        tooltip: 'Attach to an existing payment',
                        icon: const Icon(Icons.link),
                        onPressed: () => _attachReceipt(item),
                      ),
                      const Spacer(),
                      if (bd.supportsMultiCategorySplit)
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text(
                            'Split by category',
                            style: TextStyle(fontSize: 10.5),
                          ),
                          selected: item.splitByCategory,
                          onSelected: (v) =>
                              _vm.toggleSplitByCategory(item.id, v),
                        ),
                    ],
                  ),
                ),
              ],
              TextButton.icon(
                icon: const Icon(Icons.event),
                label: Text(
                  item.dateMillis <= 0
                      ? 'Set transaction date'
                      : MaterialLocalizations.of(context).formatCompactDate(
                          DateTime.fromMillisecondsSinceEpoch(item.dateMillis),
                        ),
                ),
                onPressed: _vm.isBusy
                    ? null
                    : () async {
                        final today = DateTime.now();
                        final date = await showDatePicker(
                          context: context,
                          initialDate: item.dateMillis <= 0
                              ? today
                              : DateTime.fromMillisecondsSinceEpoch(
                                  item.dateMillis,
                                ),
                          firstDate: DateTime(1995),
                          lastDate: DateTime(2040, 12, 31),
                        );
                        if (!mounted || date == null) {
                          return;
                        }
                        _vm.updateItemDate(item.id, date, snap.entries);
                      },
              ),
              if (item.uncertainFields.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 4),
                  child: Text(
                    'Verify: ${item.uncertainFields.join(", ")}',
                    style: const TextStyle(
                      color: AlphaTheme.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (item.duplicateReason != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 4),
                  child: Text(
                    item.duplicateReason!,
                    style: const TextStyle(
                      color: AlphaTheme.coral,
                      fontSize: 11,
                    ),
                  ),
                ),
              if (!item.splitByCategory ||
                  !(bd?.supportsMultiCategorySplit ?? false))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final c in cats.take(8))
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                c,
                                style: const TextStyle(fontSize: 11),
                              ),
                              selected: safeCat == c,
                              onSelected: (_) =>
                                  _vm.updateItemCategory(item.id, c),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _importCard(
    IconData icon,
    String title,
    String sub,
    Color tint,
    VoidCallback onTap,
  ) =>
      Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AlphaIconBadge(
                  icon: icon,
                  color: tint,
                  size: 44,
                  iconSize: 22,
                  radius: 14,
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
