import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/double_entry_engine.dart';
import '../../../../core/money.dart';
import '../../../../core/privacy_engine.dart';
import '../../../../data/finance_repository.dart';
import '../../../../domain/models/bill_models.dart';
import '../../../../domain/use_cases/group_bills_use_case.dart';
import '../../../../domain/use_cases/parse_bill_use_case.dart';
import '../../../../services/statement_parser.dart';

/// MVVM ViewModel for the Bill Import & OCR review workflow.
/// Keeps all OCR orchestration, grouping, editing, reconciliation, and commit
/// logic out of the Flutter Widget tree.
class BillImportViewModel extends ChangeNotifier {
  BillImportViewModel({
    required this.parseBillUseCase,
    required this.groupBillsUseCase,
    required this.repository,
  });

  final ParseBillUseCase parseBillUseCase;
  final GroupBillsUseCase groupBillsUseCase;
  final FinanceRepository repository;
  Map<String, String> sourceDocumentIds = {};
  String _commitId = '';
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _statusMessage;
  String? get statusMessage => _statusMessage;

  String? _detectedLabel;
  String? get detectedLabel => _detectedLabel;

  String _sourceName = 'csv';
  String get sourceName => _sourceName;

  List<ParsedTransaction> _items = const [];
  List<ParsedTransaction> get items => List.unmodifiable(_items);

  List<String> _warnings = const [];
  List<String> get warnings => List.unmodifiable(_warnings);

  String _lastOcrText = '';
  String get lastOcrText => _lastOcrText;

  OcrQualityReport? _qualityReport;
  OcrQualityReport? get qualityReport => _qualityReport;

  ({String firstId, DateTime date, Money amount})? _statementClose;
  ({String firstId, DateTime date, Money amount})? get statementClose =>
      _statementClose;

  String? _targetAccountId;
  String? get targetAccountId => _targetAccountId;

  String? _transferAccountId;
  String? get transferAccountId => _transferAccountId;

  String? _ownerMemberId;
  String? get ownerMemberId => _ownerMemberId;

  VisibilityLevel _importVisibility = VisibilityLevel.fullyShared;
  VisibilityLevel get importVisibility => _importVisibility;

  int get selectedCount => _items.where((i) => i.selected).length;
  int get duplicateCount =>
      _items.where((i) => i.status == 'DUPLICATE_FLAGGED').length;
  int get uncertainCount => _items.where((i) => i.status == 'UNCERTAIN').length;

  List<BillGroupSummary> get billTypeGroups =>
      groupBillsUseCase.groupParsedByType(_items);

  List<BillGroupSummary> get categoryGroups =>
      groupBillsUseCase.groupParsedByCategory(_items);

  void setBusy(bool busy, {String? status}) {
    _isBusy = busy;
    _statusMessage = status;
    notifyListeners();
  }

  void setTargetAccount(String? id) {
    _targetAccountId = id;
    notifyListeners();
  }

  void setTransferAccount(String? id) {
    _transferAccountId = id;
    notifyListeners();
  }

  void setOwnerMember(String? id) {
    _ownerMemberId = id;
    notifyListeners();
  }

  void setVisibility(VisibilityLevel v) {
    _importVisibility = v;
    notifyListeners();
  }

  void ensureDefaults({
    required List<String> validAccountIds,
    required String? defaultAccountId,
    required List<String> validMemberIds,
    required String? defaultMemberId,
  }) {
    if (_targetAccountId == null ||
        !validAccountIds.contains(_targetAccountId)) {
      _targetAccountId = defaultAccountId;
    }
    if (_ownerMemberId == null || !validMemberIds.contains(_ownerMemberId)) {
      _ownerMemberId = defaultMemberId;
    }
  }

  void applyBatchResults({
    required String detectedLabel,
    required String sourceName,
    required List<ParsedTransaction> proposedItems,
    required List<String> warnings,
    required List<JournalEntryModel> existingEntries,
    String rawOcrText = '',
    OcrQualityReport? qualityReport,
    ({String firstId, DateTime date, Money amount})? statementClose,
  }) {
    _detectedLabel = detectedLabel;
    _sourceName = sourceName;
    _warnings = warnings.toSet().toList();
    _lastOcrText = rawOcrText.trim();
    _qualityReport = qualityReport;
    _statementClose = statementClose;
    _items = StatementParser.reconcileDuplicates(proposedItems, existingEntries);
    notifyListeners();
  }

  Future<BillParseOutput> scanImageFile(
    String path, {
    required Map<String, String> learned,
  }) =>
      parseBillUseCase.scanImageFile(path, learned: learned);

  ParseResult parseText(
    String raw, {
    required Map<String, String> learned,
  }) =>
      parseBillUseCase.parseText(raw, learned: learned);

  Future<void> scanSingleImage({
    required String imagePath,
    required Map<String, String> learned,
    required List<JournalEntryModel> existingEntries,
  }) async {
    setBusy(true, status: 'Reading bill on-device...');
    try {
      final out = await parseBillUseCase.scanImageFile(
        imagePath,
        learned: learned,
      );
      final warnings = [
        ...out.parseResult.warnings,
        if (out.parseResult.items.isEmpty)
          'No transaction amount detected from photo. Review the scanned text below or try Enhance with Gemini.',
      ];
      applyBatchResults(
        detectedLabel: out.parseResult.detectedLabel,
        sourceName: out.parseResult.source.name,
        proposedItems: out.parseResult.items,
        warnings: warnings,
        existingEntries: existingEntries,
        rawOcrText: out.ocrResult.text,
        qualityReport: out.ocrResult.quality,
      );
    } catch (e) {
      _warnings = ['OCR scan failed: $e'];
      notifyListeners();
    } finally {
      setBusy(false);
    }
  }

  Future<void> enhanceItemWithGemini({
    required String itemId,
    required String apiKey,
  }) async {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return;
    }
    final target = _items[idx];
    setBusy(true, status: 'Deep-parsing bill with Gemini Vision...');
    try {
      final upgraded = await parseBillUseCase.enhanceWithGemini(
        apiKey: apiKey,
        item: target,
      );
      if (upgraded == null) {
        _warnings = [
          ..._warnings,
          'Gemini enhancement unavailable or returned no structured items. Kept local OCR result.',
        ];
        notifyListeners();
        return;
      }
      final next = List<ParsedTransaction>.of(_items);
      final domCategory = upgraded.itemTotalsByCategory.keys.firstOrNull ??
          upgraded.billType.defaultCategory;
      next[idx] = target.copyWith(
        merchant: upgraded.merchant,
        amount: upgraded.grandTotal,
        category: domCategory,
        dateMillis: (upgraded.billDateMillis != null &&
                upgraded.billDateMillis! > 0)
            ? upgraded.billDateMillis
            : target.dateMillis,
        taxAmount: upgraded.taxTotal.isPositive ? upgraded.taxTotal : null,
        discountAmount:
            upgraded.discountTotal.isPositive ? upgraded.discountTotal : null,
        billBreakdown: upgraded,
        splitByCategory: upgraded.supportsMultiCategorySplit,
        extractionSource: BillExtractionSource.geminiVision,
      );
      _items = next;
      _warnings = _warnings
          .where((w) => !w.contains('differs from printed total'))
          .toList();
      notifyListeners();
    } finally {
      setBusy(false);
    }
  }

  void updateItemBreakdown(String itemId, BillBreakdown updated) {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return;
    }
    final target = _items[idx];
    final domCategory = updated.itemTotalsByCategory.keys.firstOrNull ??
        updated.billType.defaultCategory;
    final next = List<ParsedTransaction>.of(_items);
    next[idx] = target.copyWith(
      merchant: updated.merchant,
      amount: updated.grandTotal.isPositive ? updated.grandTotal : target.amount,
      category: domCategory,
      taxAmount: updated.taxTotal.isPositive ? updated.taxTotal : null,
      discountAmount:
          updated.discountTotal.isPositive ? updated.discountTotal : null,
      billBreakdown: updated,
      splitByCategory: target.splitByCategory && updated.supportsMultiCategorySplit,
      extractionSource: BillExtractionSource.manualEdit,
    );
    _items = next;
    notifyListeners();
  }

  void removeAttachedItem(String itemId) {
    _items = _items.where((item) => item.id != itemId).toList();
    sourceDocumentIds.remove(itemId);
    notifyListeners();
  }

  void toggleItemSelection(String itemId, bool selected) {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return;
    }
    final next = List<ParsedTransaction>.of(_items);
    next[idx] = next[idx].copyWith(selected: selected);
    _items = next;
    notifyListeners();
  }

  void toggleSplitByCategory(String itemId, bool split) {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return;
    }
    final next = List<ParsedTransaction>.of(_items);
    next[idx] = next[idx].copyWith(splitByCategory: split);
    _items = next;
    notifyListeners();
  }

  void updateItemCategory(String itemId, String category) {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return;
    }
    final next = List<ParsedTransaction>.of(_items);
    next[idx] = next[idx].copyWith(category: category);
    _items = next;
    notifyListeners();
  }

  void updateItemDate(
    String itemId,
    DateTime date,
    List<JournalEntryModel> existingEntries,
  ) {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return;
    }
    final edited = _items[idx].copyWith(
      dateMillis: date.millisecondsSinceEpoch,
      uncertainFields: _items[idx]
          .uncertainFields
          .where((field) => field != 'date')
          .toList(),
    );
    final reconciled = StatementParser.reconcileDuplicates(
      [edited],
      existingEntries,
    ).single;
    final next = List<ParsedTransaction>.of(_items);
    next[idx] = reconciled;
    _items = next;
    notifyListeners();
  }

  void addWarnings(List<String> extra) {
    _warnings = {..._warnings, ...extra}.toList();
    notifyListeners();
  }

  void clear() {
    sourceDocumentIds = {};
    _commitId = '';
    _items = const [];
    _warnings = const [];
    _lastOcrText = '';
    _qualityReport = null;
    _statementClose = null;
    _detectedLabel = null;
    notifyListeners();
  }

  Future<int> commitImport({
    required String workspaceId,
    required String targetBankId,
    String? transferAccountId,
    String? fallbackMemberId,
  }) async {
    setBusy(true, status: 'Saving balanced entries & bill breakdowns...');
    try {
      if (_commitId.isEmpty) {
        _commitId = 'imp_${const Uuid().v4()}';
      }
      final count = await repository.commitImport(
        workspaceId,
        targetBankId,
        _detectedLabel ?? 'Import',
        _sourceName,
        List.of(_items),
        _ownerMemberId ?? fallbackMemberId,
        transferAccountId: transferAccountId,
        visibility: _importVisibility,
        sourceDocumentIds: sourceDocumentIds,
        commitId: _commitId,
      );
      clear();
      return count;
    } finally {
      setBusy(false);
    }
  }
}
