import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/domain.dart';
import '../../core/money.dart';
import '../../domain/models/bill_models.dart';
import '../theme.dart';
import 'alpha_components.dart';

IconData billTypeIcon(BillType type) => switch (type) {
      BillType.grocery => Icons.local_grocery_store_outlined,
      BillType.restaurant => Icons.restaurant_outlined,
      BillType.pharmacy => Icons.medication_outlined,
      BillType.hospital => Icons.local_hospital_outlined,
      BillType.utility => Icons.bolt_outlined,
      BillType.fuel => Icons.local_gas_station_outlined,
      BillType.ecommerce => Icons.shopping_bag_outlined,
      BillType.travel => Icons.directions_car_outlined,
      BillType.upiTransfer => Icons.qr_code_2_rounded,
      BillType.generalReceipt => Icons.receipt_long_outlined,
    };

Color billTypeColor(BillType type) => switch (type) {
      BillType.grocery => AlphaTheme.incomeTeal,
      BillType.restaurant => AlphaTheme.coral,
      BillType.pharmacy => const Color(0xFF0EA5E9),
      BillType.hospital => const Color(0xFFEF4444),
      BillType.utility => AlphaTheme.gold,
      BillType.fuel => const Color(0xFFF97316),
      BillType.ecommerce => AlphaTheme.indigo,
      BillType.travel => AlphaTheme.violet,
      BillType.upiTransfer => AlphaTheme.emerald,
      BillType.generalReceipt => AlphaTheme.slate,
    };

/// Opens a full interactive modal sheet displaying every component of a bill
/// (category groups, individual line items, taxes, charges, discounts & totals).
///
/// When [onChanged] is supplied, the user can change the bill type, edit/delete
/// components, or add missed items/taxes/charges/discounts with live recalculation.
Future<void> showBillBreakdownSheet(
  BuildContext context, {
  required BillBreakdown breakdown,
  bool masked = false,
  String? subtitle,
  ValueChanged<BillBreakdown>? onChanged,
  Future<BillBreakdown?> Function()? onEnhanceWithGemini,
}) {
  var live = breakdown;
  var enhancing = false;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            if (onEnhanceWithGemini != null) ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: enhancing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: Text(
                    enhancing ? 'Enhancing...' : 'Enhance with Gemini Vision',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: enhancing
                      ? null
                      : () async {
                          setSheetState(() => enhancing = true);
                          try {
                            final upgraded = await onEnhanceWithGemini();
                            if (upgraded != null && ctx.mounted) {
                              setSheetState(() => live = upgraded);
                              onChanged?.call(upgraded);
                            }
                          } finally {
                            if (ctx.mounted) {
                              setSheetState(() => enhancing = false);
                            }
                          }
                        },
                ),
              ),
            ],
            BillBreakdownView(
              breakdown: live,
              masked: masked,
              subtitle: subtitle,
              onChanged: onChanged == null
                  ? null
                  : (updated) {
                      setSheetState(() => live = updated);
                      onChanged(updated);
                    },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Embeddable, interactive component breakdown widget used in:
/// - Import Review Queue (before saving, editable)
/// - Ledger & Home Transaction Detail Sheet (after saving, viewable & editable)
class BillBreakdownView extends StatefulWidget {
  final BillBreakdown breakdown;
  final bool masked;
  final String? subtitle;
  final bool compact;
  final ValueChanged<BillBreakdown>? onChanged;

  const BillBreakdownView({
    super.key,
    required this.breakdown,
    this.masked = false,
    this.subtitle,
    this.compact = false,
    this.onChanged,
  });

  @override
  State<BillBreakdownView> createState() => _BillBreakdownViewState();
}

class _BillBreakdownViewState extends State<BillBreakdownView> {
  String? _selectedCategory;
  bool _editMode = false;
  static final _dateFmt = DateFormat('dd MMM yyyy');

  bool get _canEdit => widget.onChanged != null;

  String _fmt(Money m, {bool showDecimals = true, bool showSign = false}) =>
      widget.masked
          ? '₹ ••••'
          : m.formatIndian(showDecimals: showDecimals, showSign: showSign);

  void _emit(BillBreakdown updated) {
    widget.onChanged?.call(updated);
  }

  Future<void> _editOrAddComponent({
    BillComponent? existing,
    int? globalIndex,
  }) async {
    final b = widget.breakdown;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController(
      text: (existing?.quantity ?? 1.0) == (existing?.quantity ?? 1.0).roundToDouble()
          ? (existing?.quantity ?? 1.0).round().toString()
          : (existing?.quantity ?? 1.0).toString(),
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? '');
    final amtCtrl = TextEditingController(
      text: existing != null
          ? existing.amount.rupees.toStringAsFixed(2)
          : '',
    );
    var kind = existing?.kind ?? BillComponentKind.item;
    var cat = existing?.category ?? b.billType.defaultCategory;
    if (!StandardCategories.expense.contains(cat)) {
      cat = b.billType.defaultCategory;
    }

    final result = await showDialog<({BillComponent? comp, bool delete})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Add Bill Component' : 'Edit Component'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<BillComponentKind>(
                  initialValue: kind,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final k in BillComponentKind.values)
                      DropdownMenuItem(value: k, child: Text(k.displayName)),
                  ],
                  onChanged: (v) => setDlg(() => kind = v ?? kind),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Name / Description',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Amount (₹)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    if (kind == BillComponentKind.item) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Qty',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (kind == BillComponentKind.item) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: unitCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Unit (kg/L/pcs)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: cat,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final c in StandardCategories.expense)
                              DropdownMenuItem(
                                value: c,
                                child: Text(c, overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: (v) => setDlg(() => cat = v ?? cat),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, (comp: null, delete: true)),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AlphaTheme.coral),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final parsedAmt = Money.parseOrNull(amtCtrl.text);
                if (parsedAmt == null ||
                    (kind != BillComponentKind.roundOff && !parsedAmt.isPositive)) {
                  return;
                }
                final qty = (double.tryParse(qtyCtrl.text.trim()) ?? 1.0)
                    .clamp(0.01, 9999.0);
                final finalAmt = kind == BillComponentKind.roundOff
                    ? parsedAmt
                    : parsedAmt.abs();
                final comp = BillComponent(
                  name: nameCtrl.text.trim().isEmpty
                      ? kind.displayName
                      : nameCtrl.text.trim(),
                  category: cat,
                  quantity: qty,
                  unit: unitCtrl.text.trim(),
                  unitPrice: kind == BillComponentKind.item && qty > 1
                      ? Money((finalAmt.paise / qty).round())
                      : null,
                  amount: finalAmt,
                  kind: kind,
                );
                Navigator.pop(ctx, (comp: comp, delete: false));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    qtyCtrl.dispose();
    unitCtrl.dispose();
    amtCtrl.dispose();

    if (result == null || !mounted) {
      return;
    }
    if (result.delete && globalIndex != null) {
      _emit(b.withRemovedComponent(globalIndex));
    } else if (result.comp != null) {
      if (globalIndex != null) {
        _emit(b.withEditedComponent(globalIndex, result.comp!));
      } else {
        _emit(b.withAddedComponent(result.comp!));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.breakdown;
    final tint = billTypeColor(b.billType);
    final categoryTotals = b.allocatedCategoryTotals;
    final itemCatTotals = b.itemTotalsByCategory;
    final indexedItems = <({int idx, BillComponent comp})>[];
    final indexedExtras = <({int idx, BillComponent comp})>[];
    for (var i = 0; i < b.components.length; i++) {
      final c = b.components[i];
      if (c.kind == BillComponentKind.item) {
        if (_selectedCategory == null || c.category == _selectedCategory) {
          indexedItems.add((idx: i, comp: c));
        }
      } else {
        indexedExtras.add((idx: i, comp: c));
      }
    }
    final cs = Theme.of(context).colorScheme;
    final diff = b.reconciliationDiff;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Card
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AlphaIconBadge(
              icon: billTypeIcon(b.billType),
              color: tint,
              size: 46,
              iconSize: 22,
              radius: 14,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.merchant,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AlphaStatusPill(label: b.billType.displayName, color: tint),
                      if (b.hasComponents)
                        AlphaStatusPill(
                          label: b.isReconciled
                              ? 'Reconciled'
                              : 'Diff ${_fmt(diff.abs())}',
                          color: b.isReconciled
                              ? AlphaTheme.incomeTeal
                              : AlphaTheme.gold,
                          icon: b.isReconciled
                              ? Icons.verified_outlined
                              : Icons.info_outline,
                        ),
                    ],
                  ),
                  if (widget.subtitle != null ||
                      b.invoiceNumber.isNotEmpty ||
                      b.billDateMillis != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      [
                        if (widget.subtitle != null &&
                            widget.subtitle!.isNotEmpty)
                          widget.subtitle!,
                        if (b.invoiceNumber.isNotEmpty) 'Inv #${b.invoiceNumber}',
                        if (b.billDateMillis != null && b.billDateMillis! > 0)
                          _dateFmt.format(
                            DateTime.fromMillisecondsSinceEpoch(b.billDateMillis!),
                          ),
                        b.paymentMethod.displayName,
                      ].join(' • '),
                      style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            if (_canEdit)
              IconButton(
                tooltip: _editMode ? 'Done editing' : 'Edit components',
                icon: Icon(
                  _editMode ? Icons.check_circle_rounded : Icons.edit_outlined,
                  color: _editMode ? AlphaTheme.incomeTeal : cs.onSurfaceVariant,
                ),
                onPressed: () => setState(() => _editMode = !_editMode),
              ),
          ],
        ),

        // Bill Type Override Picker when editing
        if (_canEdit && _editMode) ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<BillType>(
            initialValue: b.billType,
            decoration: const InputDecoration(
              labelText: 'Bill Type',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              for (final t in BillType.values)
                DropdownMenuItem(value: t, child: Text(t.displayName)),
            ],
            onChanged: (t) {
              if (t != null) {
                _emit(b.copyWith(billType: t));
              }
            },
          ),
        ],

        // Domain Metadata (Units, Reading, Consumer #, Fuel Volume/Rate, Doctor, Distance, PNR)
        if (b.metadata.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final e in b.metadata.entries)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${e.key}: ${e.value}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],

        // Grouped by Category Breakdown (Interactive Filter)
        if (categoryTotals.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Grouped by Category',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              if (_selectedCategory != null)
                TextButton(
                  style:
                      TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => setState(() => _selectedCategory = null),
                  child: const Text('Show all', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (final entry in categoryTotals.entries)
            Builder(builder: (_) {
              final total = b.grandTotal.paise > 0 ? b.grandTotal.paise : 1;
              final pct = ((entry.value.paise / total) * 100).clamp(0, 100);
              final selected = _selectedCategory == entry.key;
              final hasItems = itemCatTotals.containsKey(entry.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: hasItems
                      ? () => setState(
                            () => _selectedCategory = selected ? null : entry.key,
                          )
                      : null,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: selected
                          ? tint.withValues(alpha: 0.14)
                          : cs.surfaceContainerHighest.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? tint : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              '${pct.toStringAsFixed(0)}%  •  ${_fmt(entry.value)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (pct / 100).clamp(0.0, 1.0),
                            minHeight: 5,
                            backgroundColor:
                                cs.outlineVariant.withValues(alpha: 0.35),
                            color: selected ? tint : tint.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],

        // Line Items List
        if (indexedItems.isNotEmpty || (_canEdit && _editMode)) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  _selectedCategory == null
                      ? 'Bill Items (${indexedItems.length})'
                      : '$_selectedCategory Items (${indexedItems.length})',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_canEdit && _editMode)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add', style: TextStyle(fontSize: 12)),
                  onPressed: () => _editOrAddComponent(),
                ),
            ],
          ),
          if (indexedItems.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < indexedItems.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 12,
                        endIndent: 12,
                        color: cs.outlineVariant.withValues(alpha: 0.4),
                      ),
                    InkWell(
                      onTap: _canEdit && _editMode
                          ? () => _editOrAddComponent(
                                existing: indexedItems[i].comp,
                                globalIndex: indexedItems[i].idx,
                              )
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    indexedItems[i].comp.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      indexedItems[i].comp.category,
                                      if (indexedItems[i]
                                          .comp
                                          .formattedMeta
                                          .isNotEmpty)
                                        indexedItems[i].comp.formattedMeta,
                                    ].join(' • '),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _fmt(indexedItems[i].comp.amount),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (_canEdit && _editMode)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(Icons.edit_outlined, size: 15),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],

        // Taxes, Charges, Discounts & Round Off
        if (indexedExtras.isNotEmpty && _selectedCategory == null) ...[
          const SizedBox(height: 14),
          const Text(
            'Taxes, Charges & Discounts',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                for (final entry in indexedExtras)
                  InkWell(
                    onTap: _canEdit && _editMode
                        ? () => _editOrAddComponent(
                              existing: entry.comp,
                              globalIndex: entry.idx,
                            )
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          AlphaStatusPill(
                            label: entry.comp.kind.displayName,
                            color: entry.comp.kind == BillComponentKind.discount
                                ? AlphaTheme.incomeTeal
                                : (entry.comp.kind == BillComponentKind.tax
                                    ? AlphaTheme.indigo
                                    : AlphaTheme.gold),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.comp.name,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            entry.comp.kind == BillComponentKind.discount
                                ? '-${_fmt(entry.comp.amount)}'
                                : (entry.comp.kind == BillComponentKind.roundOff
                                    ? _fmt(entry.comp.amount, showSign: true)
                                    : _fmt(entry.comp.amount)),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: entry.comp.kind ==
                                      BillComponentKind.discount
                                  ? AlphaTheme.incomeTeal
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // Cost Summary Footer
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tint.withValues(alpha: 0.28)),
          ),
          child: Column(
            children: [
              if (b.subtotal.isPositive)
                _summaryRow('Subtotal', _fmt(b.subtotal)),
              if (b.chargesTotal.isPositive)
                _summaryRow('Fees & Charges', _fmt(b.chargesTotal)),
              if (b.taxTotal.isPositive)
                _summaryRow('Taxes (GST / Duty)', _fmt(b.taxTotal)),
              if (b.discountTotal.isPositive)
                _summaryRow(
                  'Discounts / Savings',
                  '-${_fmt(b.discountTotal)}',
                  color: AlphaTheme.incomeTeal,
                ),
              if (!b.roundOff.isZero)
                _summaryRow('Round Off', _fmt(b.roundOff, showSign: true)),
              if (b.subtotal.isPositive ||
                  b.chargesTotal.isPositive ||
                  b.taxTotal.isPositive ||
                  b.discountTotal.isPositive ||
                  !b.roundOff.isZero)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1),
                ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Grand Total',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    _fmt(b.grandTotal),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: tint,
                    ),
                  ),
                ],
              ),
              if (_canEdit && _editMode && b.hasComponents && !b.isReconciled) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () =>
                        _emit(b.recalculateTotals(syncGrandTotal: true)),
                    child: Text(
                      'Use Sum of Components (${_fmt(b.computedTotal)})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
              if (b.hasComponents && !b.isReconciled) ...[
                const SizedBox(height: 6),
                Text(
                  'Sum of extracted components is ${_fmt(b.computedTotal)} (${_fmt(diff.abs())} difference — some lines may be faded or cropped).',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5))),
            Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      );
}
