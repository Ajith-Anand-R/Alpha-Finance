import 'dart:convert';
import 'package:drift/drift.dart';
import '../core/domain.dart';
import '../core/money.dart';
import '../data/app_database.dart';
import '../data/repositories/bill_breakdown_repository.dart';
import '../domain/models/bill_models.dart';
import 'statement_parser.dart';

class ImportDraft {
  final List<ParsedTransaction> items;
  final Map<String, String> sources;
  final List<String> warnings;
  final String label;
  final String source;
  const ImportDraft(this.items, this.sources, this.warnings, this.label, this.source);
}

class ImportDraftStore {
  final AppDatabase db;
  const ImportDraftStore(this.db);

  Future<void> save(String scope, ImportDraft draft) async {
    if (draft.items.isEmpty) {
      await db.customStatement('DELETE FROM import_drafts WHERE scope=?', [scope]);
      return;
    }
    final encoded = jsonEncode({
      'items': draft.items.map(_encode).toList(), 'sources': draft.sources,
      'warnings': draft.warnings, 'label': draft.label, 'source': draft.source,
    });
    await db.customStatement('INSERT OR REPLACE INTO import_drafts(scope,data,updated_at) VALUES(?,?,?)',
      [scope, encoded, DateTime.now().millisecondsSinceEpoch]);
  }

  Future<ImportDraft?> load(String scope) async {
    final row = await db.customSelect('SELECT data FROM import_drafts WHERE scope=?',
      variables: [Variable(scope)]).getSingleOrNull();
    if (row == null) return null;
    final data = jsonDecode(row.read<String>('data')) as Map<String, dynamic>;
    return ImportDraft((data['items'] as List).map((v) => _decode(Map<String,dynamic>.from(v as Map))).toList(),
      Map<String,String>.from(data['sources'] as Map),
      (data['warnings'] as List).cast<String>(), data['label'] as String, data['source'] as String);
  }

  static Map<String,dynamic> _encode(ParsedTransaction item) {
    final bill = item.billBreakdown;
    return {
      'id': item.id, 'date': item.dateMillis, 'amount': item.amount.paise, 'credit': item.isCredit,
      'kind': item.detectedKind.name, 'merchant': item.merchant, 'description': item.description,
      'category': item.category, 'method': item.paymentMethod.name, 'reference': item.referenceId,
      'source': item.source.name, 'confidence': item.confidence, 'uncertain': item.uncertainFields,
      'status': item.status, 'duplicateReason': item.duplicateReason, 'selected': item.selected,
      'tax': item.taxAmount?.paise, 'discount': item.discountAmount?.paise,
      'split': item.splitByCategory, 'failed': item.isFailedOrPending,
      'text': item.rawOcrText, 'image': item.sourceImagePath, 'extraction': item.extractionSource.name,
      if (bill != null) 'bill': {
        'entryId': item.id, 'billType': bill.billType.name, 'invoiceNumber': bill.invoiceNumber,
        'subtotalPaise': bill.subtotal.paise, 'taxPaise': bill.taxTotal.paise,
        'chargesPaise': bill.chargesTotal.paise, 'discountPaise': bill.discountTotal.paise,
        'roundOffPaise': bill.roundOff.paise, 'grandTotalPaise': bill.grandTotal.paise,
        'componentsJson': bill.componentsToJson(), 'metaJson': bill.metadataToJson(), 'updatedAt': 0,
      },
    };
  }

  static ParsedTransaction _decode(Map<String,dynamic> row) {
    final bill = row['bill'];
    final method = PaymentMethod.values.byName(row['method'] as String);
    return ParsedTransaction(id: row['id'] as String, dateMillis: row['date'] as int,
      amount: Money(row['amount'] as int), isCredit: row['credit'] as bool,
      detectedKind: TransactionKind.values.byName(row['kind'] as String),
      merchant: row['merchant'] as String, description: row['description'] as String,
      category: row['category'] as String, paymentMethod: method,
      referenceId: row['reference'] as String, source: ImportSource.values.byName(row['source'] as String),
      confidence: (row['confidence'] as num).toDouble(),
      uncertainFields: (row['uncertain'] as List).cast<String>(), status: row['status'] as String,
      duplicateReason: row['duplicateReason'] as String?, selected: row['selected'] as bool,
      taxAmount: row['tax'] == null ? null : Money(row['tax'] as int),
      discountAmount: row['discount'] == null ? null : Money(row['discount'] as int),
      billBreakdown: bill == null ? null : BillBreakdownRepository.fromRow(
        ReceiptBreakdown.fromJson(Map<String,dynamic>.from(bill as Map)),
        merchant: row['merchant'] as String, billDateMillis: row['date'] as int, paymentMethod: method),
      splitByCategory: row['split'] as bool, isFailedOrPending: row['failed'] as bool,
      rawOcrText: row['text'] as String, sourceImagePath: row['image'] as String,
      extractionSource: BillExtractionSource.values.byName(row['extraction'] as String));
  }
}
