import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/domain.dart';
import '../../core/double_entry_engine.dart';
import '../../core/money.dart';
import '../../core/file_security_validator.dart';
import '../../core/privacy_engine.dart';
import '../../services/ocr_service.dart';
import '../../services/finance_notifications.dart';
import '../../services/statement_parser.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import '../widgets/alpha_components.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => ImportScreenState();
}

class ImportScreenState extends ConsumerState<ImportScreen> {
  static const _pdfChannel = MethodChannel('com.alphafinance/statement-pdf');
  static const _shareChannel = MethodChannel('com.alphafinance/share');
  final _ocr = OcrService();
  final _imgPicker = ImagePicker();
  bool busy = false;
  String? transferAccountId;
  ({String firstId, DateTime date, Money amount})? statementClose;
  String? detectedLabel;
  String sourceName = 'csv';
  List<ParsedTransaction> items = [];
  List<String> warnings = [];
  String lastOcrText = '';
  String? targetAccountId;
  String? ownerMemberId;
  VisibilityLevel importVisibility = VisibilityLevel.fullyShared;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => consumeSharedIntent());
  }

  Future<void> consumeSharedIntent() async {
    if (busy) return;
    List<String> cachedPaths = const [];
    try {
      final raw = await _shareChannel.invokeMapMethod<String, dynamic>('consumeSharedPayload');
      if (raw == null || !mounted) return;
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final snap = ref.read(householdSnapshotProvider);
      setState(() => busy = true);
      final text = raw['text'] as String?;
      final paths = (raw['paths'] as List?)?.cast<String>() ?? const <String>[];
      cachedPaths = paths;
      final allItems = <ParsedTransaction>[];
      final allWarnings = <String>[];
      final rawBuf = StringBuffer();
      String label = 'Shared Import';
      if (text != null && text.trim().isNotEmpty) {
        rawBuf.writeln(text);
        final parsed = StatementParser.parseOcrText(text, learned: learned);
        allItems.addAll(parsed.items);
        allWarnings.addAll(parsed.warnings);
        label = parsed.detectedLabel;
      } else {
        for (final path in paths) {
          final f = File(path);
          if (!await f.exists()) continue;
          final lower = path.toLowerCase();
          final bytes = await f.readAsBytes();
          ParseResult result;
          if (lower.endsWith('.pdf')) {
            result = await _readPdf(bytes, learned);
          } else if (lower.endsWith('.xlsx')) {
            result = StatementParser.parseExcel(bytes, learned: learned);
          } else if (lower.endsWith('.csv')) {
            result = StatementParser.parseCsv(utf8.decode(bytes, allowMalformed: true), learned: learned);
          } else if (lower.endsWith('.txt')) {
            result = StatementParser.parseOcrText(utf8.decode(bytes, allowMalformed: true), learned: learned);
          } else {
            FileSecurityValidator.validateImage(bytes);
            final ocrText = await _ocr.recognizeImageFile(path);
            rawBuf.writeln(ocrText);
            result = StatementParser.parseOcrText(ocrText, learned: learned);
          }
          allItems.addAll(result.items);
          allWarnings.addAll(result.warnings);
          label = result.detectedLabel;
        }
      }
      if (mounted) {
        setState(() {
          detectedLabel = 'Shared: $label';
          sourceName = 'share_sheet';
          lastOcrText = rawBuf.toString().trim();
          warnings = allWarnings.toSet().toList();
          items = StatementParser.reconcileDuplicates(allItems, snap.entries);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => warnings = ['Could not process shared file: $e']);
      }
    } finally {
      for (final path in cachedPaths) {
        try {
          await File(path).delete();
        } on FileSystemException {
          // Android may already have reclaimed this temporary file.
        }
      }
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    _ocr.dispose();
    super.dispose();
  }

  Future<ParseResult> _readPdf(Uint8List bytes, Map<String, String> learned) async {
    final result = StatementParser.parsePdf(bytes, learned: learned);
    if (!result.isPasswordProtectedPdf || !mounted) return result;
    for (var attempt = 0; attempt < 3; attempt++) {
      var password = '';
      final entered = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Statement password'),
          content: TextField(
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'PDF password',
              helperText: attempt == 0 ? 'Used on this device only' : 'The previous password did not open the PDF',
            ),
            onChanged: (value) => password = value,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, password), child: const Text('Unlock')),
          ],
        ),
      );
      if (entered == null || entered.isEmpty || !mounted) return result;
      try {
        final text = await _pdfChannel.invokeMethod<String>('read', {'bytes': bytes, 'password': entered});
        return StatementParser.parseExtractedPdfText(text ?? '', learned: learned);
      } on MissingPluginException {
        return result;
      } on PlatformException catch (error) {
        if (error.code == 'unsupported') return result;
        if (error.code != 'password') {
          return const ParseResult(source: ImportSource.pdf, detectedLabel: 'Protected PDF',
              items: [], warnings: ['The PDF could not be extracted. Try a bank CSV or Excel export.']);
        }
      }
    }
    return const ParseResult(source: ImportSource.pdf, detectedLabel: 'Protected PDF',
        items: [], warnings: ['The password did not unlock the statement. No transactions were imported.']);
  }

  Future<void> _pickStatement() async {
    if (busy) return;
    final selectedWorkspace = ref.read(householdSnapshotProvider).workspaceId;
    final files = await FilePicker.pickFiles(
      type: FileType.custom, allowedExtensions: ['csv', 'xlsx', 'pdf', 'txt'],
    );
    if (!mounted || files.isEmpty || busy) return;
    setState(() => busy = true);
    try {
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final parsedFiles = <ParseResult>[];
      final problems = <String>[];
      for (final file in files.take(12)) {
        if (!mounted) return;
        final path = file.path;
        if (path == null) {
          problems.add('One file could not be opened.');
          continue;
        }
        final lower = file.name.toLowerCase();
        final limit = lower.endsWith('.pdf') ? FileSecurityValidator.maxPdfBytes :
            lower.endsWith('.xlsx') ? FileSecurityValidator.maxExcelBytes : FileSecurityValidator.maxCsvBytes;
        try {
          if (await File(path).length() > limit) {
            problems.add('A selected file exceeded the local size limit.');
            continue;
          }
          final bytes = await File(path).readAsBytes();
          final result = lower.endsWith('.xlsx')
              ? StatementParser.parseExcel(bytes, learned: learned)
              : lower.endsWith('.pdf')
                  ? await _readPdf(bytes, learned)
                  : StatementParser.parseCsv(utf8.decode(bytes, allowMalformed: true), learned: learned);
          parsedFiles.add(result);
        } catch (_) {
          problems.add('A selected file could not be parsed.');
        }
      }
      if (!mounted) return;
      final snapshot = ref.read(householdSnapshotProvider);
      if (selectedWorkspace != snapshot.workspaceId) {
        setState(() => warnings = ['The workspace changed while importing. Reopen the files in the intended workspace.']);
        return;
      }
      final single = parsedFiles.length == 1 ? parsedFiles.single : null;
      final proposed = parsedFiles.expand((file) => file.items).toList();
      final closing = single?.closingBalance;
      final first = proposed.firstOrNull;
      setState(() {
        detectedLabel = single?.detectedLabel ?? 'Batch statement import';
        sourceName = single?.source.name ?? 'statement_batch';
        warnings = [...problems, ...parsedFiles.expand((file) => file.warnings),
          if (files.length > 12) 'Only the first 12 selected files were processed.'];
        statementClose = closing == null || first == null ? null :
            (firstId: first.id, date: closing.date, amount: closing.amount);
        items = StatementParser.reconcileDuplicates(proposed, snapshot.entries);
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _scanBulkScreenshots() async {
    try {
      final picked = await _imgPicker.pickMultiImage(maxWidth: 2048, maxHeight: 2048, imageQuality: 95);
      if (picked.isEmpty) return;
      setState(() {
        busy = true;
        warnings = [];
        lastOcrText = '';
      });
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final allItems = <ParsedTransaction>[];
      final allWarnings = <String>[];
      final rawBuf = StringBuffer();
      for (final img in picked) {
        try {
          final bytes = await File(img.path).readAsBytes();
          FileSecurityValidator.validateImage(bytes);
          final text = await _ocr.recognizeImageFile(img.path);
          if (text.trim().isNotEmpty) {
            rawBuf.writeln('--- ${img.name} ---');
            rawBuf.writeln(text.trim());
          }
          final parsed = StatementParser.parseOcrText(text, learned: learned);
          allItems.addAll(parsed.items);
          allWarnings.addAll(parsed.warnings);
        } catch (imgErr) {
          allWarnings.add('${img.name}: $imgErr');
        }
      }
      final snap = ref.read(householdSnapshotProvider);
      if (mounted) {
        setState(() {
          detectedLabel = '${picked.length} Screenshot(s)';
          sourceName = 'upi_bulk';
          lastOcrText = rawBuf.toString().trim();
          warnings = allWarnings.toSet().toList();
          items = StatementParser.reconcileDuplicates(allItems, snap.entries);
          if (items.isEmpty && warnings.isEmpty) {
            warnings = ['No transaction amount detected from the selected image(s). Check the scanned text preview below or paste manually.'];
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => warnings = ['Image scan failed: $e']);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Image scan failed: $e')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _scanCameraBill() async {
    try {
      final picked = await _imgPicker.pickImage(source: ImageSource.camera, maxWidth: 2048, maxHeight: 2048, imageQuality: 95);
      if (picked == null) return;
      setState(() {
        busy = true;
        warnings = [];
        lastOcrText = '';
      });
      final bytes = await File(picked.path).readAsBytes();
      FileSecurityValidator.validateImage(bytes);
      final text = await _ocr.recognizeImageFile(picked.path);
      final learned = ref.read(learnedMappingsProvider).value ?? {};
      final parsed = StatementParser.parseOcrText(text, learned: learned);
      final snap = ref.read(householdSnapshotProvider);
      if (mounted) {
        setState(() {
          detectedLabel = parsed.detectedLabel;
          sourceName = parsed.source.name;
          lastOcrText = text.trim();
          warnings = parsed.warnings;
          items = StatementParser.reconcileDuplicates(parsed.items, snap.entries);
          if (items.isEmpty && warnings.isEmpty) {
            warnings = ['No transaction amount detected from photo. Review the scanned text below.'];
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => warnings = ['Camera OCR failed: $e']);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Camera OCR failed: $e')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _showPasteDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paste UPI / Bank SMS / CSV'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Paid ₹450 to Swiggy via UPI. UTR: 432198765432', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final raw = ctrl.text;
              Navigator.pop(ctx);
              final learned = ref.read(learnedMappingsProvider).value ?? {};
              final parsed = (raw.contains(',') && raw.split('\n').length >= 2)
                  ? StatementParser.parseCsv(raw, learned: learned)
                  : StatementParser.parseOcrText(raw, learned: learned);
              final snap = ref.read(householdSnapshotProvider);
              setState(() {
                detectedLabel = parsed.detectedLabel;
                sourceName = parsed.source.name;
                warnings = parsed.warnings;
                items = StatementParser.reconcileDuplicates(parsed.items, snap.entries);
              });
            },
            child: const Text('Parse'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(householdSnapshotProvider);
    final batches = ref.watch(importBatchesProvider).value ?? [];
    final bankAccounts = snap.accounts.where((a) => a.workspaceId == snap.workspaceId && [AccountType.bankSavings, AccountType.bankCurrent, AccountType.upiWallet, AccountType.creditCard, AccountType.cashInHand].contains(a.type)).toList();
    if (targetAccountId == null || !bankAccounts.any((a) => a.id == targetAccountId)) {
      targetAccountId = bankAccounts.where((a) => a.type == AccountType.bankSavings).firstOrNull?.id ?? bankAccounts.firstOrNull?.id;
    }
    if (ownerMemberId == null || !snap.members.any((m) => m.id == ownerMemberId)) {
      ownerMemberId = snap.members.firstOrNull?.id;
    }
    final closing = statementClose;
    String? reconciliationPreview;
    if (closing != null && items.any((item) => item.id == closing.firstId)) {
      final account = bankAccounts.where((account) => account.id == targetAccountId).firstOrNull;
      if (account != null && (account.type == AccountType.bankSavings || account.type == AccountType.bankCurrent)) {
        final cutoff = DateTime(closing.date.year, closing.date.month, closing.date.day + 1)
            .millisecondsSinceEpoch;
        final ledger = DoubleEntryEngine.computeAccountBalances([account],
            snap.aggregateEntries.where((entry) => entry.timestampMillis < cutoff).toList())[account.id] ?? Money.zero;
        final selectedMovement = items.where((item) => item.selected && !item.isFailedOrPending &&
            item.dateMillis > 0 && item.dateMillis < cutoff).fold(Money.zero,
            (total, item) => total + (item.isCredit ? item.amount : -item.amount));
        final difference = closing.amount - (ledger + selectedMovement);
        final date = MaterialLocalizations.of(context).formatCompactDate(closing.date);
        reconciliationPreview = difference.isZero
            ? 'Selected transactions reconcile to the statement balance on $date.'
            : 'Statement balance on $date: ${closing.amount.formatIndian(showDecimals: true)}. '
                'After selected transactions, the difference would be ${difference.formatIndian(showSign: true, showDecimals: true)}.';
      }
    }
    final selectedCount = items.where((i) => i.selected).length;
    final needsTransferAccount = items.any((item) => item.selected && item.detectedKind == TransactionKind.transfer);
    final transferAccounts = bankAccounts.where((account) =>
        account.id != targetAccountId && account.group == AccountGroup.asset).toList();
    final confirmedTransferAccount = transferAccounts.any((account) => account.id == transferAccountId)
        ? transferAccountId : null;
    final dupCount = items.where((i) => i.status == 'DUPLICATE_FLAGGED').length;
    final uncCount = items.where((i) => i.status == 'UNCERTAIN').length;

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
                      Text('Smart Import & OCR', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                      SizedBox(height: 2),
                      Text('Statements, UPI screenshots & multilingual receipts', style: TextStyle(fontSize: 12.5)),
                    ],
                  ),
                ),
                const AlphaStatusPill(label: 'On-Device', color: AlphaTheme.incomeTeal, icon: Icons.shield_outlined),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _importCard(Icons.description_outlined, 'Statement', 'PDF, CSV or Excel', AlphaTheme.emerald, _pickStatement)),
                const SizedBox(width: 10),
                Expanded(child: _importCard(Icons.collections_outlined, 'Bulk UPI Shots', 'Select 1+ screenshots', AlphaTheme.indigo, _scanBulkScreenshots)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _importCard(Icons.camera_alt_outlined, 'Scan Bill Photo', 'Camera + ML Kit OCR', AlphaTheme.gold, _scanCameraBill)),
                const SizedBox(width: 10),
                Expanded(child: _importCard(Icons.content_paste_rounded, 'Paste Text / SMS', 'Bank alerts or CSV', AlphaTheme.violet, _showPasteDialog)),
              ],
            ),
            if (busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
            for (final w in warnings)
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 18, color: AlphaTheme.gold),
                      const SizedBox(width: 8),
                      Expanded(child: Text(w, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500))),
                    ],
                  ),
                ),
              ),
            if (lastOcrText.isNotEmpty)
              Card(
                child: ExpansionTile(
                  initiallyExpanded: items.isEmpty,
                  leading: const Icon(Icons.text_snippet_outlined, size: 20, color: AlphaTheme.indigo),
                  title: const Text('Scanned OCR Text Preview', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                  subtitle: Text('${lastOcrText.split('\n').length} line(s) extracted on-device', style: const TextStyle(fontSize: 11.5)),
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(lastOcrText, style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace')),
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
                      Row(children: [
                        Expanded(child: Text('Review Queue ($detectedLabel)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                        TextButton(onPressed: () => setState(() { items = []; warnings = []; }), child: const Text('Clear')),
                      ]),
                      Text('${items.length} parsed • $dupCount duplicate(s) • $uncCount need review'),
                      if (reconciliationPreview != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(reconciliationPreview, style: Theme.of(context).textTheme.bodySmall),
                        ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: targetAccountId,
                        decoration: const InputDecoration(labelText: 'Target Account', border: OutlineInputBorder(), isDense: true),
                        items: [for (final a in bankAccounts) DropdownMenuItem(value: a.id, child: Text(a.name))],
                        onChanged: (v) => setState(() => targetAccountId = v),
                      ),
                      if (needsTransferAccount) ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          key: ValueKey(targetAccountId),
                          initialValue: confirmedTransferAccount,
                          decoration: const InputDecoration(labelText: 'Other transfer account'),
                          items: [for (final account in transferAccounts)
                            DropdownMenuItem(value: account.id, child: Text(account.name))],
                          onChanged: busy ? null : (id) => setState(() => transferAccountId = id),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (snap.members.isNotEmpty)
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: ownerMemberId ?? snap.members.first.id,
                                decoration: const InputDecoration(labelText: 'Owner', border: OutlineInputBorder(), isDense: true),
                                items: [for (final m in snap.members) DropdownMenuItem(value: m.id, child: Text(m.name))],
                                onChanged: (v) => setState(() => ownerMemberId = v),
                              ),
                            ),
                          if (snap.members.isNotEmpty) const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<VisibilityLevel>(
                              initialValue: importVisibility,
                              decoration: const InputDecoration(labelText: 'Privacy', border: OutlineInputBorder(), isDense: true),
                              items: [for (final v in VisibilityLevel.values) DropdownMenuItem(value: v, child: Text(v.displayName, overflow: TextOverflow.ellipsis))],
                              onChanged: (v) => setState(() => importVisibility = v ?? importVisibility),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: busy || selectedCount == 0 || targetAccountId == null ||
                              (needsTransferAccount && confirmedTransferAccount == null)
                              ? null
                              : () async {
                                  if (busy) return;
                                  setState(() => busy = true);
                                  try {
                                    final count = await ref.read(repositoryProvider).commitImport(
                                      snap.workspaceId, targetAccountId!, detectedLabel ?? 'Import',
                                      sourceName, List.of(items),
                                      ownerMemberId ?? snap.members.where((m) => m.id == snap.viewerMemberId).firstOrNull?.id,
                                      transferAccountId: confirmedTransferAccount,
                                      visibility: importVisibility,
                                    );
                                    if (!mounted) return;
                                    setState(() { items = []; warnings = []; });
                                    ScaffoldMessenger.of(this.context).showSnackBar(
                                      SnackBar(content: Text('Imported $count balanced transaction(s).')),
                                    );
                                    await FinanceNotifications.notify(FinanceNotification.imports, onceDaily: false);
                                  } catch (_) {
                                    if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(
                                      const SnackBar(content: Text('Import could not be saved. Review the accounts and transaction dates.')),
                                    );
                                  } finally {
                                    if (mounted) setState(() => busy = false);
                                  }
                                },
                          child: Text('Reconcile & Import $selectedCount Item(s)'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (var i = 0; i < items.length; i++)
                Builder(builder: (_) {
                  final item = items[i];
                  final cats = item.isCredit ? StandardCategories.income : StandardCategories.expense;
                  final safeCat = cats.contains(item.category) ? item.category : cats.first;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Checkbox(value: item.selected, onChanged: busy || item.isFailedOrPending || item.dateMillis <= 0 ? null : (v) => setState(() => items[i] = item.copyWith(selected: v ?? false))),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.merchant, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text('${item.detectedKind.displayName} • ${(item.confidence * 100).round()}% conf', style: const TextStyle(fontSize: 11)),
                                ],
                              ),
                            ),
                            Text('${item.isCredit ? '+' : '-'}${item.amount.formatIndian()}', style: TextStyle(fontWeight: FontWeight.bold, color: item.isCredit ? AlphaTheme.incomeTeal : AlphaTheme.coral)),
                          ]),
                          if (item.isFailedOrPending)
                            const Padding(
                              padding: EdgeInsets.only(left: 12, bottom: 4),
                              child: Text('FAILED / DECLINED PAYMENT (auto-excluded)', style: TextStyle(color: AlphaTheme.coral, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          if (item.taxAmount != null || item.discountAmount != null || item.lineItems.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 12, bottom: 4),
                              child: Text(
                                [
                                  if (item.lineItems.isNotEmpty) '${item.lineItems.length} item(s)',
                                  if (item.taxAmount != null) 'Tax: ${item.taxAmount!.formatIndian(showDecimals: true)}',
                                  if (item.discountAmount != null) 'Disc: ${item.discountAmount!.formatIndian(showDecimals: true)}',
                                ].join(' • '),
                                style: const TextStyle(fontSize: 11, color: AlphaTheme.indigo),
                              ),
                            ),
                          TextButton.icon(
                            icon: const Icon(Icons.event),
                            label: Text(item.dateMillis <= 0 ? 'Set transaction date' :
                                MaterialLocalizations.of(context).formatCompactDate(
                                    DateTime.fromMillisecondsSinceEpoch(item.dateMillis))),
                            onPressed: busy ? null : () async {
                              final today = DateTime.now();
                              final date = await showDatePicker(
                                context: context, initialDate: item.dateMillis <= 0
                                    ? today : DateTime.fromMillisecondsSinceEpoch(item.dateMillis),
                                firstDate: DateTime(1995), lastDate: DateTime(2040, 12, 31),
                              );
                              if (!mounted || date == null || i >= items.length || items[i].id != item.id) return;
                              setState(() {
                                final edited = item.copyWith(
                                  dateMillis: date.millisecondsSinceEpoch,
                                  uncertainFields: item.uncertainFields.where((field) => field != 'date').toList(),
                                );
                                items[i] = StatementParser.reconcileDuplicates(
                                  [edited], snap.entries,
                                ).single;
                              });
                            },
                          ),
                          if (item.uncertainFields.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 12, bottom: 4),
                              child: Text('Verify: ${item.uncertainFields.join(", ")}', style: const TextStyle(color: AlphaTheme.gold, fontSize: 11, fontWeight: FontWeight.w600)),
                            ),
                          if (item.duplicateReason != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 12, bottom: 4),
                              child: Text(item.duplicateReason!, style: const TextStyle(color: AlphaTheme.coral, fontSize: 11)),
                            ),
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
                                        label: Text(c, style: const TextStyle(fontSize: 11)),
                                        selected: safeCat == c,
                                        onSelected: (_) => setState(() => items[i] = item.copyWith(category: c)),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
            if (batches.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Import History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              for (final b in batches.take(6))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: AlphaTheme.incomeTeal),
                    title: Text(b.fileName),
                    subtitle: Text('${b.importedCount} imported • ${b.duplicateCount} duplicates skipped'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _importCard(IconData icon, String title, String sub, Color tint, VoidCallback onTap) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AlphaIconBadge(icon: icon, color: tint, size: 44, iconSize: 22, radius: 14),
                const SizedBox(height: 12),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 2),
                Text(sub, style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      );
}
