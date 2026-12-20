import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/domain.dart';
import '../../core/money.dart';
import '../../core/privacy_engine.dart';
import '../../services/ai_service.dart';
import '../../state/app_controller.dart';

Future<void> showQuickAddSheet(BuildContext context, WidgetRef ref, {TransactionKind initialKind = TransactionKind.expense}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _QuickAddBody(initialKind: initialKind),
  );
}

class _QuickAddBody extends ConsumerStatefulWidget {
  final TransactionKind initialKind;
  const _QuickAddBody({required this.initialKind});

  @override
  ConsumerState<_QuickAddBody> createState() => _QuickAddBodyState();
}

class _QuickAddBodyState extends ConsumerState<_QuickAddBody> {
  late TransactionKind kind = widget.initialKind;
  final amountCtrl = TextEditingController();
  final merchantCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  String category = 'Groceries';
  String? aiHint;
  PaymentMethod method = PaymentMethod.upi;
  String? fromAccId;
  String? toAccId;
  String? memberId;
  VisibilityLevel visibility = VisibilityLevel.fullyShared;
  final Set<String> sharedWithIds = {};

  @override
  void initState() {
    super.initState();
    category = kind == TransactionKind.income ? 'Salary' : 'Groceries';
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    merchantCtrl.dispose();
    notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(householdSnapshotProvider);
    final learned = ref.watch(learnedMappingsProvider).value ?? {};
    final payAccounts = snap.accounts
        .where((a) => [AccountType.bankSavings, AccountType.bankCurrent, AccountType.cashInHand, AccountType.upiWallet, AccountType.creditCard].contains(a.type))
        .toList();
    if (fromAccId == null || !payAccounts.any((a) => a.id == fromAccId)) {
      fromAccId = payAccounts.where((a) => a.type == AccountType.bankSavings).firstOrNull?.id ?? payAccounts.firstOrNull?.id;
    }
    if (toAccId == null || !payAccounts.any((a) => a.id == toAccId)) {
      toAccId = payAccounts.where((a) => a.isDefaultCash).firstOrNull?.id ?? payAccounts.lastOrNull?.id;
    }
    if (memberId == null || !snap.members.any((m) => m.id == memberId)) {
      memberId = snap.members.firstOrNull?.id;
    }
    final isTransfer = [TransactionKind.cashWithdrawal, TransactionKind.cashDeposit, TransactionKind.transfer, TransactionKind.creditCardPayment].contains(kind);

    return Padding(
      padding: EdgeInsets.only(left: 18, right: 18, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Quick Record (Double-Entry)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final k in [TransactionKind.expense, TransactionKind.income, TransactionKind.cashWithdrawal, TransactionKind.cashDeposit, TransactionKind.transfer, TransactionKind.creditCardPayment])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(k.displayName),
                        selected: kind == k,
                        onSelected: (_) => setState(() {
                          kind = k;
                          category = k == TransactionKind.income ? 'Salary' : 'Groceries';
                          if (k == TransactionKind.cashWithdrawal) {
                            method = PaymentMethod.cash;
                            toAccId = payAccounts.where((a) => a.isDefaultCash).firstOrNull?.id;
                          } else if (k == TransactionKind.creditCardPayment) {
                            toAccId = payAccounts.where((a) => a.type == AccountType.creditCard).firstOrNull?.id;
                          }
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (INR)', prefixText: '₹ ', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: merchantCtrl,
              decoration: InputDecoration(
                labelText: kind == TransactionKind.income ? 'Source / Employer' : 'Merchant / Description',
                border: const OutlineInputBorder(),
              ),
              onChanged: (txt) {
                if ((kind == TransactionKind.expense || kind == TransactionKind.income) && txt.length >= 3) {
                  final pred = AiCategorizer.categorize(txt, isIncome: kind == TransactionKind.income, learned: learned);
                  if (pred.confidence >= 0.65) {
                    setState(() {
                      category = pred.category;
                      aiHint = 'AI: ${pred.category} (${(pred.confidence * 100).round()}%)';
                    });
                  }
                }
              },
            ),
            if (aiHint != null && !isTransfer)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 15, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(aiHint!, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary)),
                  ],
                ),
              ),
            if (!isTransfer) ...[
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in (kind == TransactionKind.income ? StandardCategories.income : StandardCategories.expense))
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c)),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: fromAccId,
              decoration: InputDecoration(labelText: kind == TransactionKind.income ? 'Receive Into' : 'From Account', border: const OutlineInputBorder()),
              items: [for (final a in payAccounts) DropdownMenuItem(value: a.id, child: Text(a.name))],
              onChanged: (v) => setState(() => fromAccId = v),
            ),
            if (isTransfer) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: toAccId == fromAccId ? payAccounts.where((a) => a.id != fromAccId).firstOrNull?.id : toAccId,
                decoration: const InputDecoration(labelText: 'To Account', border: OutlineInputBorder()),
                items: [for (final a in payAccounts.where((a) => a.id != fromAccId)) DropdownMenuItem(value: a.id, child: Text(a.name))],
                onChanged: (v) => setState(() => toAccId = v),
              ),
            ],
            if (snap.members.length > 1) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: memberId,
                decoration: const InputDecoration(labelText: 'Household Member', border: OutlineInputBorder()),
                items: [for (final m in snap.members) DropdownMenuItem(value: m.id, child: Text('${m.name} (${m.relationship})'))],
                onChanged: (v) => setState(() => memberId = v),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Notes (OTPs/PINs auto-redacted)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            const Text('Privacy & Sharing', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final v in VisibilityLevel.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(v.displayName, style: const TextStyle(fontSize: 11)),
                        selected: visibility == v,
                        onSelected: (_) => setState(() => visibility = v),
                      ),
                    ),
                ],
              ),
            ),
            if (visibility == VisibilityLevel.selective && snap.members.length > 1) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final m in snap.members.where((m) => m.id != memberId))
                    FilterChip(
                      label: Text(m.name, style: const TextStyle(fontSize: 11)),
                      selected: sharedWithIds.contains(m.id),
                      onSelected: (sel) => setState(() => sel ? sharedWithIds.add(m.id) : sharedWithIds.remove(m.id)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () async {
                  final amt = Money.parseOrNull(amountCtrl.text);
                  if (amt == null || !amt.isPositive || fromAccId == null) return;
                  final repo = ref.read(repositoryProvider);
                  final wsId = snap.accounts.where((a) => a.id == fromAccId).firstOrNull?.workspaceId ?? snap.workspaceId;
                  final label = merchantCtrl.text.trim().isEmpty ? (isTransfer ? kind.displayName : category) : merchantCtrl.text.trim();
                  final shared = visibility == VisibilityLevel.selective ? Set<String>.from(sharedWithIds) : const <String>{};
                  if (kind == TransactionKind.expense) {
                    await repo.addExpense(workspaceId: wsId, amount: amt, fromAccountId: fromAccId!, category: category, merchant: label, method: method, notes: notesCtrl.text, memberId: memberId, ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: shared);
                  } else if (kind == TransactionKind.income) {
                    await repo.addIncome(workspaceId: wsId, amount: amt, toAccountId: fromAccId!, category: category, source: label, method: method, notes: notesCtrl.text, memberId: memberId, ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: shared);
                  } else if (toAccId != null && toAccId != fromAccId) {
                    await repo.addTransfer(workspaceId: wsId, amount: amt, fromAccountId: fromAccId!, toAccountId: toAccId!, kind: kind, title: label, method: method, notes: notesCtrl.text, memberId: memberId, ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: shared);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Save Balanced Entry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
