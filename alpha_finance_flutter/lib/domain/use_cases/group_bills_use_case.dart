import '../../core/domain.dart';
import '../../core/double_entry_engine.dart';
import '../../core/money.dart';
import '../../services/statement_parser.dart';
import '../models/bill_models.dart';

/// Pure domain use case for grouping bills and ledger entries by bill type or
/// component-level category (so mixed bills contribute accurately to every category).
class GroupBillsUseCase {
  const GroupBillsUseCase();

  List<BillGroupSummary> groupParsedByType(List<ParsedTransaction> items) {
    final buckets = <String, _MutableGroup>{};
    var grandTotal = 0;

    for (final item in items) {
      final bType = item.billBreakdown?.billType;
      final label = bType != null ? bType.displayName : item.source.displayName;
      final bucket = buckets.putIfAbsent(
        label,
        () => _MutableGroup(label: label, billType: bType),
      );
      bucket.totalPaise += item.amount.paise;
      bucket.billCount++;
      bucket.itemIds.add(item.id);
      if (item.billBreakdown != null) {
        bucket.itemCount += item.billBreakdown!.items.length;
        if (item.billBreakdown!.isReconciled) {
          bucket.reconciledCount++;
        }
      }
      grandTotal += item.amount.paise;
    }

    return _finalize(buckets.values, grandTotal);
  }

  List<BillGroupSummary> groupParsedByCategory(List<ParsedTransaction> items) {
    final buckets = <String, _MutableGroup>{};
    var grandTotal = 0;

    for (final item in items) {
      final bd = item.billBreakdown;
      final allocs = (bd != null && bd.items.isNotEmpty)
          ? bd.allocatedCategoryTotals
          : {item.category: item.amount};

      for (final entry in allocs.entries) {
        final bucket = buckets.putIfAbsent(
          entry.key,
          () => _MutableGroup(label: entry.key, category: entry.key),
        );
        bucket.totalPaise += entry.value.paise;
        bucket.billCount++;
        if (!bucket.itemIds.contains(item.id)) {
          bucket.itemIds.add(item.id);
        }
        if (bd != null) {
          bucket.itemCount +=
              bd.items.where((c) => c.category == entry.key).length;
          if (bd.isReconciled) {
            bucket.reconciledCount++;
          }
        }
        grandTotal += entry.value.paise;
      }
    }

    return _finalize(buckets.values, grandTotal);
  }

  List<BillGroupSummary> groupEntriesByBillType(
    List<JournalEntryModel> entries,
    Map<String, BillBreakdown> breakdownsByEntryId,
  ) {
    final buckets = <String, _MutableGroup>{};
    var grandTotal = 0;

    for (final entry in entries) {
      if (entry.kind == TransactionKind.transfer ||
          entry.kind == TransactionKind.openingBalance ||
          entry.kind == TransactionKind.cashAdjustment ||
          entry.kind == TransactionKind.reversal) {
        continue;
      }
      final bd = breakdownsByEntryId[entry.id];
      final bType = bd?.billType ?? _inferBillTypeFromEntry(entry);
      final key = bd != null ? bType.name : 'other_${bType.name}';
      final label = bType.displayName;
      final bucket = buckets.putIfAbsent(
        key,
        () => _MutableGroup(label: label, billType: bType),
      );
      bucket.totalPaise += entry.amount.paise;
      bucket.billCount++;
      bucket.itemIds.add(entry.id);
      if (bd != null) {
        bucket.itemCount += bd.items.length;
        if (bd.isReconciled) {
          bucket.reconciledCount++;
        }
      }
      grandTotal += entry.amount.paise;
    }

    // Merge buckets that ended up with the same display label
    final merged = <String, _MutableGroup>{};
    for (final b in buckets.values) {
      final m = merged.putIfAbsent(
        b.label,
        () => _MutableGroup(label: b.label, billType: b.billType),
      );
      m.totalPaise += b.totalPaise;
      m.billCount += b.billCount;
      m.reconciledCount += b.reconciledCount;
      m.itemCount += b.itemCount;
      m.itemIds.addAll(b.itemIds);
    }

    return _finalize(merged.values, grandTotal);
  }

  List<BillGroupSummary> groupEntriesByCategory(
    List<JournalEntryModel> entries,
    Map<String, BillBreakdown> breakdownsByEntryId,
  ) {
    final buckets = <String, _MutableGroup>{};
    var grandTotal = 0;

    for (final entry in entries) {
      if (entry.kind != TransactionKind.expense) {
        continue;
      }
      final bd = breakdownsByEntryId[entry.id];
      final Map<String, Money> allocs;
      if (bd != null && bd.items.isNotEmpty) {
        allocs = bd.allocatedCategoryTotals;
      } else if (entry.isSplit) {
        final map = <String, int>{};
        for (final line in entry.lines.where((l) => l.debit.isPositive)) {
          final cat = line.category.isNotEmpty ? line.category : 'Miscellaneous';
          map[cat] = (map[cat] ?? 0) + line.debit.paise;
        }
        allocs = {for (final e in map.entries) e.key: Money(e.value)};
      } else {
        allocs = {entry.primaryCategory: entry.amount};
      }

      for (final alloc in allocs.entries) {
        final bucket = buckets.putIfAbsent(
          alloc.key,
          () => _MutableGroup(label: alloc.key, category: alloc.key),
        );
        bucket.totalPaise += alloc.value.paise;
        if (!bucket.itemIds.contains(entry.id)) {
          bucket.itemIds.add(entry.id);
          bucket.billCount++;
        }
        if (bd != null) {
          bucket.itemCount +=
              bd.items.where((c) => c.category == alloc.key).length;
          if (bd.isReconciled) {
            bucket.reconciledCount++;
          }
        }
        grandTotal += alloc.value.paise;
      }
    }

    return _finalize(buckets.values, grandTotal);
  }

  BillType _inferBillTypeFromEntry(JournalEntryModel entry) {
    switch (entry.primaryCategory) {
      case 'Groceries':
        return BillType.grocery;
      case 'Food & Dining':
        return BillType.restaurant;
      case 'Healthcare':
        return BillType.pharmacy;
      case 'Utilities & Bills':
        return BillType.utility;
      case 'Fuel & Transport':
        return BillType.fuel;
      case 'Shopping':
        return BillType.ecommerce;
      case 'Travel':
        return BillType.travel;
      default:
        return BillType.generalReceipt;
    }
  }

  List<BillGroupSummary> _finalize(
    Iterable<_MutableGroup> groups,
    int grandTotalPaise,
  ) {
    final sorted = groups.toList()
      ..sort((a, b) => b.totalPaise.compareTo(a.totalPaise));
    return sorted
        .map((g) => BillGroupSummary(
              label: g.label,
              billType: g.billType,
              category: g.category,
              total: Money(g.totalPaise),
              billCount: g.billCount,
              reconciledCount: g.reconciledCount,
              itemCount: g.itemCount,
              sharePercent: grandTotalPaise > 0
                  ? (g.totalPaise / grandTotalPaise) * 100.0
                  : 0.0,
              itemIds: List<String>.unmodifiable(g.itemIds),
            ))
        .toList();
  }
}

class _MutableGroup {
  final String label;
  final BillType? billType;
  final String? category;
  int totalPaise = 0;
  int billCount = 0;
  int reconciledCount = 0;
  int itemCount = 0;
  final List<String> itemIds = [];

  _MutableGroup({
    required this.label,
    this.billType,
    this.category,
  });
}
