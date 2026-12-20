import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/domain.dart';
import '../../core/double_entry_engine.dart';
import '../../core/money.dart';
import '../../core/privacy_engine.dart';
import '../../data/app_database.dart';
import '../../services/export_service.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import '../widgets/alpha_components.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  String search = '';
  TransactionKind? filterKind;
  bool unReconciledOnly = false;
  PaymentMethod? paymentMethod;
  String? accountId;
  String? memberId;
  DateTimeRange? dates;
  static final _fmt = DateFormat('dd MMM');
  static final _isoDate = DateFormat('yyyy-MM-dd');

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(householdSnapshotProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final projected = ProjectedLedgerResult(
      timelineEntries: snap.entries,
      aggregateEntries: snap.entries,
      hiddenPrivateCount: snap.hiddenPrivateCount,
    );
    final query = search.trim();
    final matches = PrivacyProjectionEngine.searchAuthorized(projected, query).map((entry) => entry.id).toSet();
    final queryAmount = Money.parseOrNull(query);
    final isoDateSearch = RegExp(r'^\d{4}-').hasMatch(query);
    final queryLower = query.toLowerCase();
    final start = dates?.start.millisecondsSinceEpoch;
    final end = dates == null ? null :
        DateTime(dates!.end.year, dates!.end.month, dates!.end.day + 1).millisecondsSinceEpoch;
    final filtered = snap.entries.where((entry) {
      final memberName = snap.memberNames[entry.memberId]?.toLowerCase();
      final date = DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis);
      final textMatch = matches.contains(entry.id) ||
          (queryAmount != null && entry.amount == queryAmount.abs()) ||
          (memberName?.contains(queryLower) ?? false) ||
          (isoDateSearch && _isoDate.format(date).contains(queryLower));
      return textMatch &&
          (filterKind == null || entry.kind == filterKind) &&
          (!unReconciledOnly || entry.reconciliationStatus != 'RECONCILED') &&
          (paymentMethod == null || entry.paymentMethod == paymentMethod) &&
          (accountId == null || entry.lines.any((line) => line.accountId == accountId)) &&
          (memberId == null || entry.memberId == memberId || entry.lines.any((line) => line.memberId == memberId)) &&
          (start == null || entry.timestampMillis >= start) &&
          (end == null || entry.timestampMillis < end);
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Double-Entry Ledger', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        Text('${filtered.length} balanced journal entries', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Split household expense',
                    icon: const Icon(Icons.call_split),
                    onPressed: () => _showSplitDialog(context, ref, snap),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Export report',
                    icon: const Icon(Icons.download_outlined),
                    onSelected: (fmt) {
                      final invs = snap.visibleInvestments
                          .map((i) => ExportInvestmentRow(
                                name: i.name,
                                type: InvestmentType.fromName(i.type).displayName,
                                quantity: i.quantity,
                                costTotal: Money((i.quantity * i.avgBuyPricePaise).round()),
                                currentTotal: Money((i.quantity * i.currentPricePaise).round()),
                              ))
                          .toList();
                      ExportService.exportAndShare(
                        format: fmt,
                        workspaceName: snap.workspaceName,
                        summary: ref.read(reportingSummaryProvider),
                        entries: ref.read(reportEntriesProvider),
                        periodLabel: ref.read(reportPeriodLabelProvider),
                        memberNames: snap.memberNames,
                        investments: invs,
                        splitwise: snap.splitwise,
                        healthScore: ref.read(reportingPeriodProvider) == null ? snap.aiReport.healthScore.score : null,
                      );
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'pdf', child: Text('Export PDF Report')),
                      PopupMenuItem(value: 'xlsx', child: Text('Export Excel 6-Sheet (.xlsx)')),
                      PopupMenuItem(value: 'csv', child: Text('Export CSV (UTF-8)')),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search merchant, amount, date, member or UTR',
                  suffixIcon: IconButton(tooltip: 'Ledger filters', icon: const Icon(Icons.tune),
                      onPressed: () => _showFilters(context, snap)),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => search = v),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(label: const Text('All'), selected: filterKind == null && !unReconciledOnly, onSelected: (_) => setState(() {
                    filterKind = null; unReconciledOnly = false;
                    paymentMethod = null; accountId = null; memberId = null; dates = null;
                  })),
                  const SizedBox(width: 6),
                  for (final k in [TransactionKind.expense, TransactionKind.income, TransactionKind.cashWithdrawal, TransactionKind.transfer]) ...[
                    ChoiceChip(label: Text(k.displayName), selected: filterKind == k, onSelected: (_) => setState(() => filterKind = filterKind == k ? null : k)),
                    const SizedBox(width: 6),
                  ],
                  ChoiceChip(label: const Text('Unreconciled'), selected: unReconciledOnly, onSelected: (_) => setState(() => unReconciledOnly = !unReconciledOnly)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: AlphaEmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No matching entries',
                          subtitle: 'Try clearing your search or filter chips, or tap + to add a transaction.',
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) {
                        final e = filtered[idx];
                        final dt = _fmt.format(DateTime.fromMillisecondsSinceEpoch(e.timestampMillis));
                        final mem = e.memberId != null ? snap.memberNames[e.memberId] : null;
                        final vis = snap.entryPrivacyMeta[e.id]?.visibility ?? VisibilityLevel.fullyShared;
                        final isIn = e.kind == TransactionKind.income || e.kind == TransactionKind.refund;
                        final col = isIn ? AlphaTheme.incomeTeal : (e.kind == TransactionKind.expense ? AlphaTheme.coral : AlphaTheme.indigo);
                        return Card(
                          child: ListTile(
                            leading: AlphaIconBadge(
                              icon: isIn ? Icons.south_west_rounded : (e.kind == TransactionKind.cashWithdrawal ? Icons.account_balance_wallet_rounded : Icons.north_east_rounded),
                              color: col,
                            ),
                            title: Row(
                              children: [
                                Expanded(child: Text(e.merchant.isNotEmpty ? e.merchant : e.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                if (vis != VisibilityLevel.fullyShared)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 4),
                                    child: Icon(
                                      vis == VisibilityLevel.privateOnly ? Icons.lock : (vis == VisibilityLevel.selective ? Icons.group_outlined : Icons.visibility_outlined),
                                      size: 14,
                                      color: vis == VisibilityLevel.privateOnly ? AlphaTheme.coral : AlphaTheme.gold,
                                    ),
                                  ),
                                if (e.isSplit) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.call_split, size: 14, color: AlphaTheme.indigo)),
                                if (e.reconciliationStatus == 'RECONCILED') const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.check_circle, size: 14, color: AlphaTheme.incomeTeal)),
                              ],
                            ),
                            subtitle: Text(
                              '${e.primaryCategory} • ${e.paymentMethod.displayName} • $dt${mem != null ? ' • $mem' : ''}${vis != VisibilityLevel.fullyShared ? ' • ${vis.displayName}' : ''}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Text(masked ? '₹ ••••' : e.amount.formatIndian(), style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 14)),
                            onTap: () => _showDetailSheet(context, ref, e, snap),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilters(BuildContext context, HouseholdSnapshot snapshot) async {
    var method = paymentMethod;
    var account = snapshot.accounts.any((item) => item.id == accountId) ? accountId : null;
    var member = snapshot.members.any((item) => item.id == memberId) ? memberId : null;
    var range = dates;
    final filters = await showDialog<(PaymentMethod?, String?, String?, DateTimeRange?)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, update) => AlertDialog(
        title: const Text('Ledger filters'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<PaymentMethod>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'Payment method'),
            items: [const DropdownMenuItem(value: null, child: Text('Any method')),
              for (final value in PaymentMethod.values)
                DropdownMenuItem(value: value, child: Text(value.displayName))],
            onChanged: (value) => update(() => method = value),
          ),
          DropdownButtonFormField<String>(
            initialValue: account,
            decoration: const InputDecoration(labelText: 'Account'),
            items: [const DropdownMenuItem(value: null, child: Text('Any account')),
              for (final value in snapshot.accounts.where((item) =>
                  item.group == AccountGroup.asset || item.group == AccountGroup.liability))
                DropdownMenuItem(value: value.id, child: Text(value.name, overflow: TextOverflow.ellipsis))],
            isExpanded: true,
            onChanged: (value) => update(() => account = value),
          ),
          DropdownButtonFormField<String>(
            initialValue: member,
            decoration: const InputDecoration(labelText: 'Member'),
            items: [const DropdownMenuItem(value: null, child: Text('Any member')),
              for (final value in snapshot.members) DropdownMenuItem(value: value.id, child: Text(value.name))],
            onChanged: (value) => update(() => member = value),
          ),
          TextButton.icon(
            icon: const Icon(Icons.date_range),
            label: Text(range == null ? 'Choose dates' :
                '${_fmt.format(range!.start)} – ${_fmt.format(range!.end)}'),
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDateRangePicker(
                context: dialogContext, firstDate: DateTime(1995), lastDate: now, initialDateRange: range,
              );
              if (dialogContext.mounted && picked != null) update(() => range = picked);
            },
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext,
              (null as PaymentMethod?, null as String?, null as String?, null as DateTimeRange?)),
              child: const Text('Clear')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, (method, account, member, range)),
              child: const Text('Apply')),
        ],
      )),
    );
    if (!mounted || filters == null) return;
    final (selectedMethod, selectedAccount, selectedMember, selectedDates) = filters;
    setState(() {
      paymentMethod = selectedMethod;
      accountId = selectedAccount;
      memberId = selectedMember;
      dates = selectedDates;
    });
  }

  Future<void> _confirmLedgerChange(
    BuildContext context,
    WidgetRef ref,
    JournalEntryModel entry, {
    required bool refund,
  }) async {
    final repository = ref.read(repositoryProvider);
    var value = entry.amount.rupees.toStringAsFixed(2);
    final amount = await showDialog<Money>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, update) {
          final parsed = Money.parseOrNull(value);
          return AlertDialog(
            title: Text(refund ? 'Record a refund?' : 'Reverse this posting?'),
            content: refund
                ? TextFormField(
                    initialValue: value,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Refund amount (₹)'),
                    onChanged: (text) => update(() => value = text),
                  )
                : Text('Create an offsetting entry for ${entry.title} and keep the audit history?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              FilledButton(
                onPressed: !refund || (parsed != null && parsed.isPositive && parsed.paise <= entry.amount.paise)
                    ? () => Navigator.pop(dialogContext, refund ? parsed : entry.amount)
                    : null,
                child: Text(refund ? 'Record refund' : 'Reverse posting'),
              ),
            ],
          );
        },
      ),
    );
    if (amount == null || !context.mounted) return;
    try {
      if (refund) {
        await repository.recordRefund(original: entry, refundAmount: amount);
      } else {
        await repository.reverseEntry(entry);
      }
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(refund ? 'Refund recorded.' : 'Posting reversed.')));
    } on StateError catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The ledger change could not be saved.')));
    }
  }

  void _showDetailSheet(BuildContext context, WidgetRef ref, JournalEntryModel e, HouseholdSnapshot snap) {
    final merchCtrl = TextEditingController(text: e.merchant.isNotEmpty ? e.merchant : e.title);
    final amtCtrl = TextEditingController(text: e.amount.rupees.toStringAsFixed(2));
    final noteCtrl = TextEditingController(text: e.notes);
    final meta = snap.entryPrivacyMeta[e.id] ?? PrivacyMeta(ownerMemberId: e.memberId ?? '');
    final isOwner = snap.ownsRecord(meta, e.workspaceId);
    var vis = meta.visibility;
    final shared = Set<String>.from(meta.sharedWithMemberIds);
    var cat = e.primaryCategory;
    final cats = e.kind == TransactionKind.income ? StandardCategories.income : StandardCategories.expense;
    if (!cats.contains(cat)) cat = cats.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${e.kind.displayName} • ${e.amount.formatIndian(showDecimals: true)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (e.referenceId.isNotEmpty) Text('Ref / UTR: ${e.referenceId}', style: const TextStyle(fontSize: 12)),
              Text('Visibility: ${vis.displayName}${isOwner ? '' : ' (read-only)'}', style: const TextStyle(fontSize: 12, color: AlphaTheme.indigo)),
              const SizedBox(height: 8),
              if (isOwner) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final v in VisibilityLevel.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(v.displayName, style: const TextStyle(fontSize: 11)),
                            selected: vis == v,
                            onSelected: (_) async {
                              setSheetState(() => vis = v);
                              await ref.read(repositoryProvider).updateEntryPrivacy(
                                    entryId: e.id,
                                    visibility: v,
                                    sharedWithMemberIds: v == VisibilityLevel.selective ? shared : const {},
                                  );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (vis == VisibilityLevel.selective && snap.members.length > 1) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final m in snap.members.where((m) => m.workspaceId == e.workspaceId && m.id != meta.ownerMemberId && m.authUserId != meta.ownerMemberId))
                        FilterChip(
                          label: Text(m.name, style: const TextStyle(fontSize: 11)),
                          selected: shared.contains(m.id) || (m.authUserId.isNotEmpty && shared.contains(m.authUserId)),
                          onSelected: (sel) async {
                            setSheetState(() {
                              if (sel) {
                                shared.add(m.authUserId.isEmpty ? m.id : m.authUserId);
                              } else {
                                shared.remove(m.id);
                                shared.remove(m.authUserId);
                              }
                            });
                            await ref.read(repositoryProvider).updateEntryPrivacy(
                                  entryId: e.id,
                                  visibility: VisibilityLevel.selective,
                                  sharedWithMemberIds: shared,
                                );
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
              ],
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Balanced Double-Entry Postings:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                    for (final l in e.lines)
                      Text(
                        l.debit.isPositive ? 'Dr ${l.category} (${l.debit.formatIndian(showDecimals: true)})' : 'Cr ${l.accountId.split('_').last} (${l.credit.formatIndian(showDecimals: true)})',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (isOwner && (e.kind == TransactionKind.expense || e.kind == TransactionKind.income) && !e.isSplit) ...[
                TextField(controller: merchCtrl, decoration: const InputDecoration(labelText: 'Merchant', isDense: true, border: OutlineInputBorder())),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: TextField(controller: amtCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (₹)', isDense: true, border: OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  Expanded(child: DropdownButtonFormField<String>(initialValue: cat, isExpanded: true, decoration: const InputDecoration(labelText: 'Category', isDense: true, border: OutlineInputBorder()), items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))], onChanged: (v) => cat = v ?? cat)),
                ]),
                const SizedBox(height: 8),
                TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Notes', isDense: true, border: OutlineInputBorder())),
                const SizedBox(height: 10),
              ],
              if (isOwner)
                StreamBuilder<List<AuditLog>>(
                  stream: ref.read(repositoryProvider).watchAuditForEntry(e.id),
                  builder: (_, s) {
                    final logs = s.data ?? [];
                    if (logs.isEmpty) return const SizedBox.shrink();
                    return ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text('SHA-256 Audit History (${logs.length})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      children: [
                        for (final log in logs)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text('${log.action}: ${log.summary}', style: const TextStyle(fontSize: 12)),
                            subtitle: Text('Hash: ${log.recordHash.substring(0, 18)}…', style: const TextStyle(fontSize: 10)),
                          ),
                      ],
                    );
                  },
                ),
              if (isOwner)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if ((e.kind == TransactionKind.expense || e.kind == TransactionKind.income) && !e.isSplit)
                      FilledButton(
                        onPressed: () {
                          final amt = Money.parseOrNull(amtCtrl.text) ?? e.amount;
                          ref.read(repositoryProvider).updateEntry(original: e, newMerchant: merchCtrl.text.trim().isEmpty ? e.merchant : merchCtrl.text.trim(), newCategory: cat, newAmount: amt, newNotes: noteCtrl.text);
                          Navigator.pop(ctx);
                        },
                        child: const Text('Save Edit'),
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.verified_outlined, size: 18),
                      label: const Text('Reconcile'),
                      onPressed: () { ref.read(repositoryProvider).markReconciled(e.id); Navigator.pop(ctx); },
                    ),
                    if (e.kind == TransactionKind.expense)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.replay, size: 18),
                        label: const Text('Refund'),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmLedgerChange(context, ref, e, refund: true);
                        },
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.undo, size: 18),
                      label: const Text('Reverse'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _confirmLedgerChange(context, ref, e, refund: false);
                      },
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline, color: AlphaTheme.coral, size: 18),
                      label: const Text('Delete', style: TextStyle(color: AlphaTheme.coral)),
                      onPressed: () { ref.read(repositoryProvider).deleteEntry(e.id); Navigator.pop(ctx); },
                    ),
                  ],
                ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  void _showSplitDialog(BuildContext context, WidgetRef ref, HouseholdSnapshot snap) {
    final payAccs = snap.accounts.where((a) => [AccountType.bankSavings, AccountType.cashInHand, AccountType.creditCard, AccountType.upiWallet].contains(a.type)).toList();
    if (payAccs.isEmpty) return;
    final merch = TextEditingController(text: 'DMart Household Bill');
    final amt1 = TextEditingController(), amt2 = TextEditingController();
    var cat1 = 'Groceries', cat2 = 'Personal Care';
    var accId = payAccs.first.id;
    String? mem1 = snap.members.firstOrNull?.id;
    String? mem2 = snap.members.length > 1 ? snap.members[1].id : mem1;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Split Expense (Multi-Line)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: merch, decoration: const InputDecoration(labelText: 'Merchant / Bill')),
              DropdownButtonFormField<String>(initialValue: accId, decoration: const InputDecoration(labelText: 'Paid From'), items: [for (final a in payAccs) DropdownMenuItem(value: a.id, child: Text(a.name))], onChanged: (v) => accId = v ?? accId),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: DropdownButtonFormField<String>(initialValue: cat1, isExpanded: true, items: [for (final c in StandardCategories.expense) DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))], onChanged: (v) => cat1 = v ?? cat1)),
                const SizedBox(width: 6),
                Expanded(child: TextField(controller: amt1, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Part 1 ₹'))),
              ]),
              Row(children: [
                Expanded(child: DropdownButtonFormField<String>(initialValue: cat2, isExpanded: true, items: [for (final c in StandardCategories.expense) DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))], onChanged: (v) => cat2 = v ?? cat2)),
                const SizedBox(width: 6),
                Expanded(child: TextField(controller: amt2, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Part 2 ₹'))),
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final m1 = Money.parseOrNull(amt1.text);
              final m2 = Money.parseOrNull(amt2.text);
              if (m1 != null && m1.isPositive && m2 != null && m2.isPositive) {
                ref.read(repositoryProvider).addSplitExpense(
                      workspaceId: snap.workspaceId,
                      fromAccountId: accId,
                      merchant: merch.text.trim().isEmpty ? 'Split Expense' : merch.text.trim(),
                      method: PaymentMethod.upi,
                      splits: [
                        (category: cat1, amount: m1, memberId: mem1),
                        (category: cat2, amount: m2, memberId: mem2),
                      ],
                    );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save Split'),
          ),
        ],
      ),
    );
  }
}
