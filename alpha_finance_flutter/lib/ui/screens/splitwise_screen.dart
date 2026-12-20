import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/domain.dart';
import '../../core/money.dart';
import '../../core/privacy_engine.dart';
import '../../core/splitwise_engine.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

/// Splitwise-grade Shared Expenses & Debt Simplification screen.
/// Uses ONLY privacy-projected entries so private bills never leak into who-owes-whom balances.
class SplitwiseScreen extends ConsumerWidget {
  const SplitwiseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(householdSnapshotProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final sw = snap.splitwise;

    return Scaffold(
      appBar: AppBar(title: const Text('Shared Expenses (Splitwise)')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.call_split),
        label: const Text('Split Bill'),
        onPressed: () => _showSplitBillDialog(context, ref, snap),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('HOUSEHOLD SHARED SPEND', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  Text(sw.totalSharedSpend.formatIndian(masked: masked), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  Text('${sw.sharedEntryCount} shared bill(s) • ${sw.isAllSettled ? 'All settled up!' : '${sw.simplifiedTransfers.length} transfer(s) to settle'}', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Member Net Balances', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 6),
          if (snap.members.length < 2)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Add at least 2 household members in Family Workspaces to split bills and track who owes whom.'),
              ),
            )
          else
            for (final m in snap.members)
              Builder(builder: (_) {
                final bal = sw.netBalanceByMember[m.id] ?? Money.zero;
                final col = bal.isPositive ? AlphaTheme.incomeTeal : (bal.isNegative ? AlphaTheme.coral : Colors.grey);
                final label = bal.isPositive ? 'is owed' : (bal.isNegative ? 'owes' : 'settled');
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(m.name.isNotEmpty ? m.name[0].toUpperCase() : '?')),
                    title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(label),
                    trailing: Text(bal.abs().formatIndian(masked: masked), style: TextStyle(color: col, fontWeight: FontWeight.bold)),
                  ),
                );
              }),
          const SizedBox(height: 12),
          const Text('Simplified Settlements (Min Transfers)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 6),
          if (sw.isAllSettled)
            const Card(
              child: ListTile(
                leading: Icon(Icons.check_circle, color: AlphaTheme.incomeTeal),
                title: Text('Everyone is completely settled up!'),
              ),
            )
          else
            for (final tr in sw.simplifiedTransfers)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.swap_horiz, color: AlphaTheme.indigo),
                  title: Text('${snap.memberNames[tr.fromMemberId] ?? tr.fromMemberId} → ${snap.memberNames[tr.toMemberId] ?? tr.toMemberId}'),
                  subtitle: Text(tr.amount.formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold, color: AlphaTheme.coral)),
                  trailing: FilledButton.tonal(
                    onPressed: () => _settleUp(context, ref, snap, tr),
                    child: const Text('Settle Up'),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _settleUp(BuildContext context, WidgetRef ref, HouseholdSnapshot snap, SettlementTransfer tr) async {
    final accId = snap.accounts.where((a) => a.type == AccountType.bankSavings).firstOrNull?.id ?? snap.accounts.firstOrNull?.id;
    if (accId == null) return;
    final fromName = snap.memberNames[tr.fromMemberId] ?? 'Member';
    final toName = snap.memberNames[tr.toMemberId] ?? 'Member';
    await ref.read(repositoryProvider).recordSplitwiseSettlement(
          workspaceId: snap.workspaceId,
          fromAccountId: accId,
          fromMemberId: tr.fromMemberId,
          toMemberId: tr.toMemberId,
          amount: tr.amount,
          title: '$fromName settled with $toName',
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Settled ${tr.amount.formatIndian()} between $fromName & $toName!')));
    }
  }

  void _showSplitBillDialog(BuildContext context, WidgetRef ref, HouseholdSnapshot snap) {
    if (snap.members.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least 2 members first.')));
      return;
    }
    final payAccs = snap.accounts.where((a) => [AccountType.bankSavings, AccountType.cashInHand, AccountType.creditCard, AccountType.upiWallet].contains(a.type)).toList();
    if (payAccs.isEmpty) return;

    final merchCtrl = TextEditingController(text: 'Family Dinner');
    final amtCtrl = TextEditingController();
    var category = 'Food & Dining';
    var accId = payAccs.first.id;
    var payerId = snap.viewerMemberId.isNotEmpty ? snap.viewerMemberId : snap.members.first.id;
    var splitMode = 'EQUAL'; // EQUAL | PERCENT
    final selectedMembers = snap.members.map((m) => m.id).toSet();
    final pctCtrls = {for (final m in snap.members) m.id: TextEditingController(text: (100 / snap.members.length).toStringAsFixed(0))};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Split Shared Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: merchCtrl, decoration: const InputDecoration(labelText: 'Description / Merchant', border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                TextField(controller: amtCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Total Amount (₹)', border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: payerId,
                  decoration: const InputDecoration(labelText: 'Paid By', border: OutlineInputBorder(), isDense: true),
                  items: [for (final m in snap.members) DropdownMenuItem(value: m.id, child: Text(m.name))],
                  onChanged: (v) => setD(() => payerId = v ?? payerId),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: accId,
                  decoration: const InputDecoration(labelText: 'Account', border: OutlineInputBorder(), isDense: true),
                  items: [for (final a in payAccs) DropdownMenuItem(value: a.id, child: Text(a.name))],
                  onChanged: (v) => setD(() => accId = v ?? accId),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder(), isDense: true),
                  items: [for (final c in StandardCategories.expense) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setD(() => category = v ?? category),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'EQUAL', label: Text('Equal')),
                    ButtonSegment(value: 'PERCENT', label: Text('Percent %')),
                  ],
                  selected: {splitMode},
                  onSelectionChanged: (s) => setD(() => splitMode = s.first),
                ),
                const SizedBox(height: 8),
                for (final m in snap.members)
                  Row(
                    children: [
                      Checkbox(
                        value: selectedMembers.contains(m.id),
                        onChanged: (v) => setD(() => (v ?? false) ? selectedMembers.add(m.id) : selectedMembers.remove(m.id)),
                      ),
                      Expanded(child: Text(m.name, style: const TextStyle(fontSize: 13))),
                      if (splitMode == 'PERCENT' && selectedMembers.contains(m.id))
                        SizedBox(
                          width: 64,
                          child: TextField(
                            controller: pctCtrls[m.id],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(suffixText: '%', isDense: true),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final total = Money.parseOrNull(amtCtrl.text);
                if (total == null || !total.isPositive || selectedMembers.length < 2) return;
                Map<String, double>? pctMap;
                if (splitMode == 'PERCENT') {
                  pctMap = {
                    for (final id in selectedMembers) id: double.tryParse(pctCtrls[id]!.text) ?? 0.0,
                  };
                  final pctSum = pctMap.values.fold<double>(0, (a, b) => a + b);
                  if (pctSum < 99.0 || pctSum > 101.0 || pctMap.values.any((v) => v < 0)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Percentages must sum to 100% (currently ${pctSum.toStringAsFixed(1)}%).')),
                    );
                    return;
                  }
                }
                final shares = splitMode == 'EQUAL'
                    ? SplitwiseEngine.equalSplit(total, selectedMembers.toList())
                    : SplitwiseEngine.percentageSplit(total, pctMap!);
                final validShares = shares.where((s) => s.amount.isPositive).toList();
                if (validShares.length < 2) return;
                await ref.read(repositoryProvider).addSplitExpense(
                      workspaceId: snap.workspaceId,
                      fromAccountId: accId,
                      merchant: merchCtrl.text.trim().isEmpty ? 'Shared Bill' : merchCtrl.text.trim(),
                      method: PaymentMethod.upi,
                      ownerMemberId: payerId,
                      visibility: VisibilityLevel.fullyShared,
                      splits: [
                        for (final s in validShares) (category: category, amount: s.amount, memberId: s.memberId),
                      ],
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Split'),
            ),
          ],
        ),
      ),
    );
  }
}
