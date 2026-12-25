import 'package:drift/drift.dart' show Variable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/double_entry_engine.dart';
import '../../core/money.dart';
import '../../core/privacy_engine.dart';
import '../../data/app_database.dart';
import '../../data/repositories/bill_breakdown_repository.dart';
import '../../domain/models/bill_models.dart';
import '../../state/app_controller.dart';
import '../widgets/bill_breakdown_sheet.dart';
import 'original_document_screen.dart';
import 'vault_screen.dart';

/// A single unit-preserving item price observation from a saved receipt.
class ReceiptPricePoint {
  final String itemName;
  final String normalizedUnit;
  final String merchant;
  final int timestampMillis;
  final double quantity;
  final Money unitPrice;
  final Money lineTotal;

  const ReceiptPricePoint({
    required this.itemName,
    required this.normalizedUnit,
    required this.merchant,
    required this.timestampMillis,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  /// Comparison key keeps distinct units / package sizes separate per brief.
  String get comparisonKey =>
      '${ReceiptHistoryScreen.normalizeItemName(itemName)}|$normalizedUnit';
}

class ReceiptHistoryScreen extends ConsumerStatefulWidget {
  const ReceiptHistoryScreen({super.key});

  /// Normalizes item text for search/comparison while callers retain original labels.
  static String normalizeItemName(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0B80-\u0BFF\u0900-\u097F]+'), ' ').trim();

  /// Normalizes unit labels so e.g. `kg` != `g` and `500ml` != `1l`.
  static String normalizeUnit(String raw) {
    final clean = raw.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) return 'unit';
    return clean;
  }

  /// Extracts price observations without merging differing units or package sizes.
  static List<ReceiptPricePoint> buildPriceHistory(
    List<JournalEntryModel> entries,
    Map<String, BillBreakdown> stored, {
    String? query,
  }) {
    final q = (query ?? '').trim().toLowerCase();
    final points = <ReceiptPricePoint>[];
    for (final entry in entries) {
      final raw = stored[entry.id];
      if (raw == null) continue;
      final bill = BillBreakdownRepository.hydrateWithEntry(raw, entry);
      for (final item in bill.items) {
        if (q.isNotEmpty &&
            !item.name.toLowerCase().contains(q) &&
            !bill.merchant.toLowerCase().contains(q)) {
          continue;
        }
        final unitPrice = item.unitPrice ??
            (item.quantity > 0
                ? Money((item.amount.paise / item.quantity).round())
                : item.amount);
        points.add(ReceiptPricePoint(
          itemName: item.name,
          normalizedUnit: normalizeUnit(item.unit),
          merchant: bill.merchant,
          timestampMillis: entry.timestampMillis,
          quantity: item.quantity,
          unitPrice: unitPrice,
          lineTotal: item.amount,
        ));
      }
    }
    points.sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));
    return points;
  }

  @override
  ConsumerState<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends ConsumerState<ReceiptHistoryScreen> {
  static final _isoDate = DateFormat('yyyy-MM-dd');
  static final _humanDate = DateFormat.yMMMd();
  String query = '';
  bool latestOnly = true;

  Future<void> _openOriginal(String entryId) async {
    final snapshot = ref.read(householdSnapshotProvider);
    final db = ref.read(databaseProvider);
    final links = await db.customSelect(
      'SELECT document_id FROM import_document_links WHERE entry_id=?',
      variables: [Variable(entryId)],
    ).get();
    final ids = links.map((r) => r.read<String>('document_id')).toSet();
    final documents = (await db.select(db.vaultDocuments).get())
        .where((doc) =>
            (ids.contains(doc.id) || doc.linkedEntryId == entryId) &&
            snapshot.canReadDocument(doc))
        .toList();
    if (!mounted) return;
    if (documents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No original is linked to this receipt yet.')),
      );
      return;
    }
    final document = documents.length == 1
        ? documents.single
        : await showDialog<VaultDocument>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: const Text('Original documents'),
              children: [
                for (final doc in documents)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, doc),
                    child: Text(doc.originalFileName),
                  ),
              ],
            ),
          );
    if (document != null && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OriginalDocumentScreen(document: document)),
      );
    }
  }

  void _showPriceComparisons(
    List<JournalEntryModel> entries,
    Map<String, BillBreakdown> stored,
    bool masked,
  ) {
    final points = ReceiptHistoryScreen.buildPriceHistory(
      entries,
      stored,
      query: query,
    );
    final grouped = <String, List<ReceiptPricePoint>>{};
    for (final p in points) {
      grouped.putIfAbsent(p.comparisonKey, () => []).add(p);
    }
    final groups = grouped.values.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const Text(
              'Item price comparison',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Different units and package sizes are kept separate.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (groups.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No saved item prices match this search.')),
              ),
            for (final group in groups) ...[
              Card(
                child: ExpansionTile(
                  title: Text('${group.first.itemName} (${group.first.normalizedUnit})'),
                  subtitle: Text(
                    '${group.length} purchase(s) • Latest ${group.first.unitPrice.formatIndian(masked: masked, showDecimals: true)}/${group.first.normalizedUnit}',
                  ),
                  children: [
                    for (final p in group)
                      ListTile(
                        dense: true,
                        title: Text(p.merchant),
                        subtitle: Text(
                          '${_humanDate.format(DateTime.fromMillisecondsSinceEpoch(p.timestampMillis))} • Qty ${p.quantity == p.quantity.roundToDouble() ? p.quantity.round() : p.quantity} ${p.normalizedUnit}',
                        ),
                        trailing: Text(
                          '${p.unitPrice.formatIndian(masked: masked, showDecimals: true)}/${p.normalizedUnit}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(householdSnapshotProvider);
    final stored = ref.watch(receiptBreakdownsProvider).value ?? {};
    final masked = ref.watch(privacyMaskedProvider);
    final entries = snapshot.entries
        .where((entry) => stored.containsKey(entry.id))
        .toList()
      ..sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));
    final seen = <String>{};
    final q = query.toLowerCase().trim();
    final qAmount = Money.parseOrNull(query.trim());
    final filtered = entries.where((entry) {
      final bill = BillBreakdownRepository.hydrateWithEntry(stored[entry.id]!, entry);
      final merchant = bill.merchant.trim().toLowerCase();
      final dt = DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis);
      final searchable = [
        bill.merchant,
        bill.invoiceNumber,
        bill.billType.displayName,
        _isoDate.format(dt),
        _humanDate.format(dt),
        ...bill.components.map((c) => '${c.name} ${c.unit}'),
      ].join(' ').toLowerCase();
      final matchesText = q.isEmpty ||
          searchable.contains(q) ||
          (qAmount != null && bill.grandTotal == qAmount.abs());
      if (!matchesText) {
        return false;
      }
      return !latestOnly || seen.add(merchant);
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt history'),
        actions: [
          IconButton(
            tooltip: 'Compare item prices',
            icon: const Icon(Icons.compare_arrows_rounded),
            onPressed: () => _showPriceComparisons(entries, stored, masked),
          ),
          IconButton(
            tooltip: 'Original documents',
            icon: const Icon(Icons.folder_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const VaultScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search shop, item, date, amount or invoice #',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => query = value),
            ),
          ),
          SwitchListTile(
            title: const Text('Latest receipt from each shop'),
            value: latestOnly,
            onChanged: (value) => setState(() => latestOnly = value),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('Saved receipt items will appear here.'))
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final entry = filtered[index];
                      final bill = BillBreakdownRepository.hydrateWithEntry(
                        stored[entry.id]!,
                        entry,
                      );
                      final meta = snapshot.entryPrivacyMeta[entry.id] ??
                          PrivacyMeta(ownerMemberId: entry.memberId ?? '');
                      final isOwner = snapshot.ownsRecord(meta, entry.workspaceId);
                      return ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(bill.merchant),
                        subtitle: Text(
                          '${_humanDate.format(DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis))} · ${bill.items.length} items',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(bill.grandTotal.formatIndian(masked: masked)),
                            IconButton(
                              tooltip: 'Open original bill',
                              icon: const Icon(Icons.image_outlined),
                              onPressed: () => _openOriginal(entry.id),
                            ),
                          ],
                        ),
                        onTap: () => showBillBreakdownSheet(
                          context,
                          breakdown: bill,
                          masked: masked,
                          subtitle: bill.invoiceNumber.isNotEmpty
                              ? 'Invoice ${bill.invoiceNumber}'
                              : null,
                          onChanged: isOwner
                              ? (updated) async {
                                  try {
                                    await ref
                                        .read(billBreakdownRepositoryProvider)
                                        .saveBreakdown(entry.id, updated);
                                  } on StateError catch (err) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err.message)),
                                      );
                                    }
                                  }
                                }
                              : null,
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
