import 'package:drift/drift.dart';
import '../../core/domain.dart';
import '../../core/double_entry_engine.dart';
import '../../core/money.dart';
import '../../domain/models/bill_models.dart';
import '../app_database.dart';

/// Repository for persisting, querying, watching, and deleting structured
/// [BillBreakdown] records linked 1:1 with `JournalEntries` in Drift.
class BillBreakdownRepository {
  final AppDatabase db;

  const BillBreakdownRepository(this.db);

  static ReceiptBreakdownsCompanion toCompanion(
    String entryId,
    BillBreakdown breakdown, {
    int? updatedAtMillis,
  }) =>
      ReceiptBreakdownsCompanion.insert(
        entryId: entryId,
        billType: breakdown.billType.name,
        invoiceNumber: Value(breakdown.invoiceNumber),
        subtotalPaise: Value(breakdown.subtotal.paise),
        taxPaise: Value(breakdown.taxTotal.paise),
        chargesPaise: Value(breakdown.chargesTotal.paise),
        discountPaise: Value(breakdown.discountTotal.paise),
        roundOffPaise: Value(breakdown.roundOff.paise),
        grandTotalPaise: breakdown.grandTotal.paise,
        componentsJson: Value(breakdown.componentsToJson()),
        metaJson: Value(breakdown.metadataToJson()),
        updatedAt: updatedAtMillis ?? DateTime.now().millisecondsSinceEpoch,
      );

  static BillBreakdown fromRow(
    ReceiptBreakdown row, {
    String merchant = '',
    int? billDateMillis,
    PaymentMethod paymentMethod = PaymentMethod.cash,
  }) =>
      BillBreakdown(
        billType: BillType.fromName(row.billType),
        merchant: merchant.isNotEmpty ? merchant : 'Receipt',
        invoiceNumber: row.invoiceNumber,
        billDateMillis: billDateMillis,
        paymentMethod: paymentMethod,
        components: BillBreakdown.componentsFromJson(row.componentsJson),
        subtotal: Money(row.subtotalPaise),
        taxTotal: Money(row.taxPaise),
        chargesTotal: Money(row.chargesPaise),
        discountTotal: Money(row.discountPaise),
        roundOff: Money(row.roundOffPaise),
        grandTotal: Money(row.grandTotalPaise),
        metadata: BillBreakdown.metadataFromJson(row.metaJson),
      );

  Future<void> saveBreakdown(String entryId, BillBreakdown breakdown) async {
    await db
        .into(db.receiptBreakdowns)
        .insertOnConflictUpdate(toCompanion(entryId, breakdown));
  }

  Future<BillBreakdown?> getBreakdown(
    String entryId, {
    JournalEntryModel? entry,
  }) async {
    final row = await (db.select(db.receiptBreakdowns)
          ..where((r) => r.entryId.equals(entryId)))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return fromRow(
      row,
      merchant: entry?.merchant.isNotEmpty == true
          ? entry!.merchant
          : (entry?.title ?? ''),
      billDateMillis: entry?.timestampMillis,
      paymentMethod: entry?.paymentMethod ?? PaymentMethod.cash,
    );
  }

  Stream<Map<String, BillBreakdown>> watchAllBreakdowns() {
    return db.select(db.receiptBreakdowns).watch().map((rows) => {
          for (final row in rows) row.entryId: fromRow(row),
        });
  }

  Stream<BillBreakdown?> watchBreakdownForEntry(
    String entryId, {
    String merchant = '',
    int? billDateMillis,
    PaymentMethod paymentMethod = PaymentMethod.cash,
  }) {
    return (db.select(db.receiptBreakdowns)
          ..where((r) => r.entryId.equals(entryId)))
        .watchSingleOrNull()
        .map((row) => row == null
            ? null
            : fromRow(
                row,
                merchant: merchant,
                billDateMillis: billDateMillis,
                paymentMethod: paymentMethod,
              ));
  }

  Future<void> deleteBreakdown(String entryId) =>
      (db.delete(db.receiptBreakdowns)..where((r) => r.entryId.equals(entryId)))
          .go();

  /// Enriches a stored breakdown with authoritative merchant/date/method from its
  /// parent [JournalEntryModel].
  static BillBreakdown hydrateWithEntry(
    BillBreakdown stored,
    JournalEntryModel entry,
  ) =>
      stored.copyWith(
        merchant: entry.merchant.isNotEmpty ? entry.merchant : entry.title,
        billDateMillis: entry.timestampMillis,
        paymentMethod: entry.paymentMethod,
      );
}
