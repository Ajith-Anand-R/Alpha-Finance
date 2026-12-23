import 'dart:convert';
import '../../core/domain.dart';
import '../../core/money.dart';

/// Recognized real-world bill / receipt types.
enum BillType {
  grocery('Grocery Bill', 'Groceries'),
  restaurant('Restaurant / Food', 'Food & Dining'),
  pharmacy('Pharmacy / Medical', 'Healthcare'),
  hospital('Hospital / Lab Bill', 'Healthcare'),
  utility('Utility Bill', 'Utilities & Bills'),
  fuel('Fuel Receipt', 'Fuel & Transport'),
  ecommerce('Shopping Invoice', 'Shopping'),
  travel('Travel / Ride Bill', 'Travel'),
  upiTransfer('UPI Transfer', 'Miscellaneous'),
  generalReceipt('Bill / Receipt', 'Miscellaneous');

  final String displayName;
  final String defaultCategory;
  const BillType(this.displayName, this.defaultCategory);

  static BillType fromName(String raw) => BillType.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => BillType.generalReceipt,
      );
}

enum BillComponentKind {
  item('Item'),
  tax('Tax'),
  charge('Charge'),
  discount('Discount'),
  roundOff('Round Off');

  final String displayName;
  const BillComponentKind(this.displayName);

  static BillComponentKind fromName(String raw) =>
      BillComponentKind.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => BillComponentKind.item,
      );
}

/// Tracks how a bill breakdown was obtained or updated.
enum BillExtractionSource {
  mlKitLocal('On-Device OCR'),
  geminiVision('Gemini Vision'),
  textPaste('Pasted Text'),
  manualEdit('Edited');

  final String displayName;
  const BillExtractionSource(this.displayName);

  static BillExtractionSource fromName(String raw) =>
      BillExtractionSource.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => BillExtractionSource.mlKitLocal,
      );
}

/// A single reconstructed visual row from OCR with layout & font-height metadata.
class OcrRowData {
  final String text;
  final List<String> cells;
  final double top;
  final double bottom;
  final double avgHeight;
  /// Ratio of this row's height to the document's median line height.
  /// Values > 1.25 typically indicate store headers or bold grand totals.
  final double relativeHeight;

  const OcrRowData({
    required this.text,
    required this.cells,
    required this.top,
    required this.bottom,
    required this.avgHeight,
    required this.relativeHeight,
  });
}

/// Quality diagnostics produced by OCR extraction to guide retries or AI fallback.
class OcrQualityReport {
  final int rawLineCount;
  final int reconstructedRowCount;
  final double skewDegrees;
  final String scriptDetected; // latin | devanagari | mixed | empty
  final bool isLowQuality;
  final String? recommendedAction;

  const OcrQualityReport({
    required this.rawLineCount,
    required this.reconstructedRowCount,
    this.skewDegrees = 0.0,
    this.scriptDetected = 'latin',
    required this.isLowQuality,
    this.recommendedAction,
  });
}

/// A single extracted component of a bill: line item, tax, fee, discount, or round-off.
class BillComponent {
  final String name;
  final String category;
  final double quantity;
  final String unit;
  final Money? unitPrice;
  final Money amount; // Signed only for roundOff; positive for all other kinds
  final BillComponentKind kind;
  final double? taxRatePercent;
  final String meta;

  const BillComponent({
    required this.name,
    required this.category,
    this.quantity = 1.0,
    this.unit = '',
    this.unitPrice,
    required this.amount,
    this.kind = BillComponentKind.item,
    this.taxRatePercent,
    this.meta = '',
  });

  BillComponent copyWith({
    String? name,
    String? category,
    double? quantity,
    String? unit,
    Money? unitPrice,
    bool clearUnitPrice = false,
    Money? amount,
    BillComponentKind? kind,
    double? taxRatePercent,
    bool clearTaxRate = false,
    String? meta,
  }) =>
      BillComponent(
        name: name ?? this.name,
        category: category ?? this.category,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        unitPrice: clearUnitPrice ? null : (unitPrice ?? this.unitPrice),
        amount: amount ?? this.amount,
        kind: kind ?? this.kind,
        taxRatePercent: clearTaxRate ? null : (taxRatePercent ?? this.taxRatePercent),
        meta: meta ?? this.meta,
      );

  /// Human-readable quantity / rate / tax subtitle.
  String get formattedMeta {
    final parts = <String>[];
    if (meta.isNotEmpty) {
      parts.add(meta);
    }
    if (kind == BillComponentKind.item) {
      final qtyStr = quantity == quantity.roundToDouble()
          ? quantity.round().toString()
          : quantity.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
      if (unit.isNotEmpty) {
        parts.add('$qtyStr $unit');
      } else if (quantity != 1.0) {
        parts.add('Qty $qtyStr');
      }
      if (unitPrice != null &&
          unitPrice!.isPositive &&
          (quantity != 1.0 || unit.isNotEmpty)) {
        parts.add('@ ${unitPrice!.formatIndian(showDecimals: true)}');
      }
    }
    if (taxRatePercent != null && taxRatePercent! > 0) {
      final r = taxRatePercent! == taxRatePercent!.roundToDouble()
          ? taxRatePercent!.round().toString()
          : taxRatePercent!.toStringAsFixed(1);
      parts.add('$r%');
    }
    return parts.join(' • ');
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'unitPricePaise': unitPrice?.paise,
        'amountPaise': amount.paise,
        'kind': kind.name,
        'taxRatePercent': taxRatePercent,
        'meta': meta,
      };

  static BillComponent fromJson(Map<String, dynamic> json) => BillComponent(
        name: (json['name'] as String?) ?? 'Item',
        category: (json['category'] as String?) ?? 'Miscellaneous',
        quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
        unit: (json['unit'] as String?) ?? '',
        unitPrice: json['unitPricePaise'] is int
            ? Money(json['unitPricePaise'] as int)
            : null,
        amount: Money((json['amountPaise'] as int?) ?? 0),
        kind: BillComponentKind.fromName((json['kind'] as String?) ?? 'item'),
        taxRatePercent: (json['taxRatePercent'] as num?)?.toDouble(),
        meta: (json['meta'] as String?) ?? '',
      );
}

/// Complete structured representation of a scanned/parsed bill with
/// items, taxes, charges, discounts, round-off, reconciliation, and category groups.
class BillBreakdown {
  final BillType billType;
  final String merchant;
  final String invoiceNumber;
  final int? billDateMillis;
  final PaymentMethod paymentMethod;
  final List<BillComponent> components;
  final Money subtotal;
  final Money taxTotal;
  final Money chargesTotal;
  final Money discountTotal;
  final Money roundOff;
  final Money grandTotal;
  final Map<String, String> metadata; // e.g., Units: 240 kWh, Fuel: 14.5 L

  const BillBreakdown({
    required this.billType,
    required this.merchant,
    this.invoiceNumber = '',
    this.billDateMillis,
    this.paymentMethod = PaymentMethod.cash,
    required this.components,
    this.subtotal = Money.zero,
    this.taxTotal = Money.zero,
    this.chargesTotal = Money.zero,
    this.discountTotal = Money.zero,
    this.roundOff = Money.zero,
    required this.grandTotal,
    this.metadata = const {},
  });

  List<BillComponent> get items =>
      components.where((c) => c.kind == BillComponentKind.item).toList();
  List<BillComponent> get taxes =>
      components.where((c) => c.kind == BillComponentKind.tax).toList();
  List<BillComponent> get charges =>
      components.where((c) => c.kind == BillComponentKind.charge).toList();
  List<BillComponent> get discounts =>
      components.where((c) => c.kind == BillComponentKind.discount).toList();
  List<BillComponent> get roundOffs =>
      components.where((c) => c.kind == BillComponentKind.roundOff).toList();

  Money get computedTotal => Money(
        items.fold<int>(0, (s, c) => s + c.amount.paise) +
            charges.fold<int>(0, (s, c) => s + c.amount.paise) +
            taxes.fold<int>(0, (s, c) => s + c.amount.paise) -
            discounts.fold<int>(0, (s, c) => s + c.amount.paise) +
            roundOff.paise,
      );

  /// Difference between printed grand total and sum of extracted components.
  /// Zero (or <= ₹1 rounding tolerance) means the bill reconciled cleanly.
  Money get reconciliationDiff => Money(grandTotal.paise - computedTotal.paise);

  bool get hasComponents => components.isNotEmpty;

  bool get isReconciled =>
      hasComponents && reconciliationDiff.abs().paise <= 100;

  /// Groups item components by category (sorted descending by total).
  Map<String, Money> get itemTotalsByCategory {
    final raw = <String, int>{};
    for (final item in items) {
      final cat =
          item.category.isNotEmpty ? item.category : billType.defaultCategory;
      raw[cat] = (raw[cat] ?? 0) + item.amount.paise;
    }
    final sorted = raw.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in sorted) e.key: Money(e.value)};
  }

  /// Allocates the full grand total proportionally across detected categories
  /// (so taxes, charges, discounts, and round-off reconcile to the exact paisa!).
  Map<String, Money> get allocatedCategoryTotals {
    final base = itemTotalsByCategory;
    if (base.isEmpty) {
      return {billType.defaultCategory: grandTotal};
    }
    if (base.length == 1) {
      return {base.keys.first: grandTotal};
    }
    final sumBase = base.values.fold<int>(0, (s, m) => s + m.paise);
    if (sumBase <= 0) {
      return {base.keys.first: grandTotal};
    }
    final entries = base.entries.toList();
    final out = <String, Money>{};
    var remaining = grandTotal.paise;
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      if (i == entries.length - 1) {
        out[e.key] = Money(remaining < 0 ? 0 : remaining);
      } else {
        final share = ((grandTotal.paise * e.value.paise) / sumBase).round();
        final clamped = share.clamp(0, remaining);
        out[e.key] = Money(clamped);
        remaining -= clamped;
      }
    }
    out.removeWhere((_, v) => !v.isPositive);
    return out;
  }

  /// Distinct categories detected across line items.
  List<String> get detectedCategories => itemTotalsByCategory.keys.toList();

  /// True when splitting the journal entry into multiple category lines adds value.
  bool get supportsMultiCategorySplit => allocatedCategoryTotals.length >= 2;

  /// Recomputes summary totals from the current `components` list.
  /// If [syncGrandTotal] is true, sets `grandTotal` to `computedTotal` (when positive).
  BillBreakdown recalculateTotals({bool syncGrandTotal = false}) {
    final itemSum = items.fold<int>(0, (s, c) => s + c.amount.paise);
    final taxSum = taxes.fold<int>(0, (s, c) => s + c.amount.paise);
    final chargeSum = charges.fold<int>(0, (s, c) => s + c.amount.paise);
    final discSum = discounts.fold<int>(0, (s, c) => s + c.amount.paise);
    final roundSum = roundOffs.fold<int>(0, (s, c) => s + c.amount.paise);
    final computed = itemSum + taxSum + chargeSum - discSum + roundSum;
    final nextGrand =
        (syncGrandTotal && computed > 0) ? Money(computed) : grandTotal;
    return copyWith(
      subtotal: Money(itemSum),
      taxTotal: Money(taxSum),
      chargesTotal: Money(chargeSum),
      discountTotal: Money(discSum),
      roundOff: Money(roundSum),
      grandTotal: nextGrand,
    );
  }

  BillBreakdown withEditedComponent(
    int index,
    BillComponent updated, {
    bool syncGrandTotal = false,
  }) {
    if (index < 0 || index >= components.length) {
      return this;
    }
    final next = List<BillComponent>.of(components);
    next[index] = updated;
    return copyWith(components: next)
        .recalculateTotals(syncGrandTotal: syncGrandTotal);
  }

  BillBreakdown withAddedComponent(
    BillComponent added, {
    bool syncGrandTotal = false,
  }) {
    final next = [...components, added];
    return copyWith(components: next)
        .recalculateTotals(syncGrandTotal: syncGrandTotal);
  }

  BillBreakdown withRemovedComponent(
    int index, {
    bool syncGrandTotal = false,
  }) {
    if (index < 0 || index >= components.length) {
      return this;
    }
    final next = List<BillComponent>.of(components)..removeAt(index);
    return copyWith(components: next)
        .recalculateTotals(syncGrandTotal: syncGrandTotal);
  }

  String componentsToJson() =>
      jsonEncode(components.map((c) => c.toJson()).toList());
  String metadataToJson() => jsonEncode(metadata);

  static List<BillComponent> componentsFromJson(String raw) {
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(BillComponent.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Map<String, String> metadataFromJson(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return const {};
    }
  }

  BillBreakdown copyWith({
    BillType? billType,
    String? merchant,
    String? invoiceNumber,
    int? billDateMillis,
    PaymentMethod? paymentMethod,
    List<BillComponent>? components,
    Money? subtotal,
    Money? taxTotal,
    Money? chargesTotal,
    Money? discountTotal,
    Money? roundOff,
    Money? grandTotal,
    Map<String, String>? metadata,
  }) =>
      BillBreakdown(
        billType: billType ?? this.billType,
        merchant: merchant ?? this.merchant,
        invoiceNumber: invoiceNumber ?? this.invoiceNumber,
        billDateMillis: billDateMillis ?? this.billDateMillis,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        components: components ?? this.components,
        subtotal: subtotal ?? this.subtotal,
        taxTotal: taxTotal ?? this.taxTotal,
        chargesTotal: chargesTotal ?? this.chargesTotal,
        discountTotal: discountTotal ?? this.discountTotal,
        roundOff: roundOff ?? this.roundOff,
        grandTotal: grandTotal ?? this.grandTotal,
        metadata: metadata ?? this.metadata,
      );
}

/// Aggregated summary for grouping bills by BillType or Category.
class BillGroupSummary {
  final String label;
  final BillType? billType;
  final String? category;
  final Money total;
  final int billCount;
  final int reconciledCount;
  final int itemCount;
  final double sharePercent;
  final List<String> itemIds;

  const BillGroupSummary({
    required this.label,
    this.billType,
    this.category,
    required this.total,
    required this.billCount,
    this.reconciledCount = 0,
    this.itemCount = 0,
    this.sharePercent = 0.0,
    required this.itemIds,
  });
}
