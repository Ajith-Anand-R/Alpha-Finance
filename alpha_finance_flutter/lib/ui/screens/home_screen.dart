import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/domain.dart';
import '../../core/money.dart';
import '../../data/repositories/bill_breakdown_repository.dart';
import '../../domain/models/bill_models.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import '../labels.dart';
import '../widgets/alpha_components.dart';
import '../widgets/bill_breakdown_sheet.dart';
import '../widgets/quick_add_sheet.dart';
import '../widgets/reporting_period_picker.dart';

class HomeScreen extends ConsumerWidget {
  final VoidCallback onOpenImport;
  final VoidCallback onOpenLedger;
  final VoidCallback onOpenInsights;
  final VoidCallback onOpenHub;

  const HomeScreen({
    super.key,
    required this.onOpenImport,
    required this.onOpenLedger,
    required this.onOpenInsights,
    required this.onOpenHub,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeId = ref.watch(activeWorkspaceIdProvider);
    final combined = ref.watch(combinedViewProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final snap = ref.watch(householdSnapshotProvider);
    final breakdowns = ref.watch(receiptBreakdownsProvider).value ?? const <String, BillBreakdown>{};
    final workspaces = snap.availableWorkspaces;
    final periodSummary = ref.watch(reportingSummaryProvider);
    final isSignedIn = ref.watch(alphaSyncProvider).currentUser != null;
    final bills = (ref.watch(billsProvider).value ?? [])
        .where((b) => !b.isPaid && snap.viewerIdentityByWorkspace.containsKey(b.workspaceId))
        .toList();
    final fy = IndianFinancialYear.current().label;
    final hs = snap.aiReport.healthScore;

    // Include both unrealized gains AND losses so net worth is never overstated.
    final netWorthTotal = snap.summary.netWorth +
        (snap.investmentCurrentTotal - snap.summary.investmentLedger);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
          children: [
            // Header
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/brand/alpha_finance_logo_1024.png', width: 38, height: 38),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Alpha Finance', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19)),
                      Text(
                        '${snap.workspaceName} • $fy',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                AlphaStatusPill(
                  label: isSignedIn ? 'Synced' : 'Local',
                  color: isSignedIn ? AlphaTheme.incomeTeal : AlphaTheme.slate,
                  icon: isSignedIn ? Icons.cloud_done_outlined : Icons.offline_pin_outlined,
                  onTap: onOpenHub,
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: masked ? 'Show amounts' : 'Mask amounts',
                  icon: Icon(masked ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 22),
                  onPressed: () => ref.read(privacyMaskedProvider.notifier).toggle(),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Workspace Switcher
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final ws in workspaces)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(
                          ws.type.toUpperCase() == 'FAMILY' ? Icons.family_restroom_rounded : Icons.person_outline_rounded,
                          size: 16,
                        ),
                        label: Text(ws.name),
                        selected: !combined && activeId == ws.id,
                        onSelected: (_) {
                          ref.read(activeWorkspaceIdProvider.notifier).set(ws.id);
                          ref.read(combinedViewProvider.notifier).set(false);
                        },
                      ),
                    ),
                  if (workspaces.length > 1)
                    ChoiceChip(
                      avatar: const Icon(Icons.layers_outlined, size: 16),
                      label: const Text('All Combined'),
                      selected: combined,
                      onSelected: (_) => ref.read(combinedViewProvider.notifier).set(true),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            const ReportingPeriodPicker(),
            const SizedBox(height: 8),

            // Elevated Net Worth Hero Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: AlphaTheme.heroGradient,
                boxShadow: [
                  BoxShadow(
                    color: AlphaTheme.emeraldDeep.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'NET WORTH',
                          style: TextStyle(color: Color(0xFFB7D6CF), fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.0),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Savings ${snap.summary.savingsRatePercent.round()}%',
                          style: const TextStyle(color: AlphaTheme.goldSoft, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    netWorthTotal.formatIndian(masked: masked),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _heroStat(FinanceLabel.income.of(context), periodSummary.periodIncome.formatCompact(masked: masked), const Color(0xFF7BE8C6), Icons.south_west_rounded),
                      const SizedBox(width: 8),
                      _heroStat(FinanceLabel.expenses.of(context), periodSummary.periodExpense.formatCompact(masked: masked), const Color(0xFFFFB4BE), Icons.north_east_rounded),
                      const SizedBox(width: 8),
                      _heroStat(FinanceLabel.savings.of(context), periodSummary.netSavings.formatCompact(masked: masked), AlphaTheme.goldSoft, Icons.savings_outlined),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Quick Actions
            Row(
              children: [
                _actionTile(context, Icons.add_rounded, 'Add', AlphaTheme.emerald, () => showQuickAddSheet(context, ref)),
                const SizedBox(width: 8),
                _actionTile(context, Icons.document_scanner_rounded, 'Scan', AlphaTheme.indigo, onOpenImport),
                const SizedBox(width: 8),
                _actionTile(context, Icons.account_balance_wallet_rounded, 'ATM Cash', AlphaTheme.gold, () => showQuickAddSheet(context, ref, initialKind: TransactionKind.cashWithdrawal)),
                const SizedBox(width: 8),
                _actionTile(context, Icons.auto_awesome_rounded, 'Ask AI', AlphaTheme.violet, onOpenHub),
              ],
            ),
            const SizedBox(height: 14),

            // 2×2 Balance Cards
            Row(
              children: [
                Expanded(child: _balanceCard(context, 'Cash in Hand', snap.summary.cashInHand.formatIndian(masked: masked), Icons.payments_outlined, AlphaTheme.emerald)),
                const SizedBox(width: 10),
                Expanded(child: _balanceCard(context, 'Bank & UPI', snap.summary.bankAndUpi.formatIndian(masked: masked), Icons.account_balance_outlined, AlphaTheme.indigo)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _balanceCard(context, 'Card Dues', snap.summary.creditCardDue.formatIndian(masked: masked), Icons.credit_card_outlined, AlphaTheme.coral)),
                const SizedBox(width: 10),
                Expanded(child: _balanceCard(context, 'Investments', snap.investmentCurrentTotal.formatIndian(masked: masked), Icons.trending_up_rounded, AlphaTheme.gold)),
              ],
            ),
            const SizedBox(height: 10),

            // Personal vs Shared Strip
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PERSONAL COMPLETE (MO)', style: Theme.of(context).textTheme.labelSmall),
                              const SizedBox(height: 3),
                              Text(snap.personalCompleteExpense.formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 34, color: Theme.of(context).dividerTheme.color),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('SHARED HOUSEHOLD (MO)', style: Theme.of(context).textTheme.labelSmall),
                              const SizedBox(height: 3),
                              Text(snap.sharedHouseholdExpense.formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AlphaTheme.emerald)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (snap.hiddenPrivateCount > 0) ...[
                      const SizedBox(height: 10),
                      AlphaStatusPill(
                        label: '${snap.hiddenPrivateCount} private record(s) excluded from view & totals',
                        color: AlphaTheme.indigo,
                        icon: Icons.lock_outline,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Financial Health Score Card
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onOpenInsights,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 54,
                        height: 54,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: (hs.score / 100.0).clamp(0.0, 1.0),
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                              color: hs.score >= 70 ? AlphaTheme.incomeTeal : (hs.score >= 45 ? AlphaTheme.gold : AlphaTheme.coral),
                            ),
                            Text('${hs.score}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Health Score: ${hs.grade}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15)),
                            const SizedBox(height: 3),
                            Text(
                              snap.aiReport.insights.isNotEmpty
                                  ? snap.aiReport.insights.first.title
                                  : 'Add entries to unlock personalized AI guidance.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),

            if (snap.budgetProgress.isNotEmpty) ...[
              AlphaSectionHeader(title: 'Budget Pulse', actionLabel: 'Manage', onAction: onOpenInsights),
              for (final bp in snap.budgetProgress.take(3))
                Builder(builder: (_) {
                  final col = bp.ratio >= 1 ? AlphaTheme.coral : (bp.ratio >= 0.8 ? AlphaTheme.gold : AlphaTheme.incomeTeal);
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text('${bp.budget.category} (${bp.budget.period})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                              Text('${bp.spent.formatCompact(masked: masked)} / ${bp.limit.formatCompact(masked: masked)}', style: TextStyle(color: col, fontSize: 12, fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(value: bp.ratio.clamp(0.0, 1.0), color: col, minHeight: 7),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],

            if (bills.isNotEmpty) ...[
              AlphaSectionHeader(title: 'Upcoming Bills & EMIs', actionLabel: 'See all', onAction: onOpenInsights),
              for (final bill in bills.take(3))
                Card(
                  child: ListTile(
                    leading: const AlphaIconBadge(icon: Icons.event_note_rounded, color: AlphaTheme.gold),
                    title: Text(bill.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text('${bill.counterparty} • ${bill.frequency}', style: const TextStyle(fontSize: 12)),
                    trailing: Text(Money(bill.amountPaise).formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                ),
            ],

            AlphaSectionHeader(title: 'Recent Transactions', actionLabel: 'See Ledger', onAction: onOpenLedger),
            if (snap.entries.isEmpty)
              AlphaEmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'Your ledger is ready',
                subtitle: 'Tap Add to log your first expense, income, or ATM withdrawal — or Scan a bank statement.',
                actionLabel: 'Record First Entry',
                onAction: () => showQuickAddSheet(context, ref),
              )
            else
              for (final e in snap.entries.take(5))
                Builder(builder: (_) {
                  final rawBd = breakdowns[e.id];
                  final bd = rawBd == null
                      ? null
                      : BillBreakdownRepository.hydrateWithEntry(rawBd, e);
                  final isIncome = e.kind == TransactionKind.income || e.kind == TransactionKind.refund;
                  final isCash = e.kind == TransactionKind.cashWithdrawal || e.kind == TransactionKind.cashDeposit;
                  final tint = bd != null
                      ? billTypeColor(bd.billType)
                      : (isIncome ? AlphaTheme.incomeTeal : (isCash ? AlphaTheme.indigo : (e.kind == TransactionKind.expense ? AlphaTheme.coral : AlphaTheme.slate)));
                  final amountColor = isIncome ? AlphaTheme.incomeTeal : (isCash ? AlphaTheme.indigo : (e.kind == TransactionKind.expense ? AlphaTheme.coral : AlphaTheme.slate));
                  return Card(
                    child: ListTile(
                      leading: AlphaIconBadge(
                        icon: bd != null
                            ? billTypeIcon(bd.billType)
                            : (isIncome ? Icons.south_west_rounded : (isCash ? Icons.account_balance_wallet_rounded : Icons.north_east_rounded)),
                        color: tint,
                      ),
                      title: Text(e.merchant.isNotEmpty ? e.merchant : e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(
                        [
                          if (bd != null) bd.billType.displayName else e.primaryCategory,
                          if (bd != null && bd.items.isNotEmpty) '${bd.items.length} item(s)',
                          e.paymentMethod.displayName,
                        ].join(' • '),
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        masked ? '₹ ••••' : '${isIncome ? '+' : (e.kind == TransactionKind.expense ? '-' : '')}${e.amount.formatIndian()}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: amountColor),
                      ),
                      onTap: bd != null
                          ? () => showBillBreakdownSheet(
                                context,
                                breakdown: bd,
                                masked: masked,
                                subtitle: e.referenceId.isNotEmpty ? 'Ref ${e.referenceId}' : null,
                              )
                          : onOpenLedger,
                    ),
                  );
                }),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(String label, String val, Color col, IconData icon) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: col, size: 12),
                  const SizedBox(width: 3),
                  Expanded(child: Text(label, style: const TextStyle(color: Color(0xFFB7D6CF), fontSize: 10, fontWeight: FontWeight.w600), maxLines: 1)),
                ],
              ),
              const SizedBox(height: 3),
              Text(val, style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );

  Widget _actionTile(BuildContext context, IconData icon, String label, Color tint, VoidCallback onTap) => Expanded(
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  AlphaIconBadge(icon: icon, color: tint, size: 38, iconSize: 20, radius: 12),
                  const SizedBox(height: 6),
                  Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700), maxLines: 1),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _balanceCard(BuildContext context, String label, String val, IconData icon, Color tint) => Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AlphaIconBadge(icon: icon, color: tint, size: 30, iconSize: 16, radius: 9),
                  const SizedBox(width: 8),
                  Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 10),
              Text(val, style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
            ],
          ),
        ),
      );
}
