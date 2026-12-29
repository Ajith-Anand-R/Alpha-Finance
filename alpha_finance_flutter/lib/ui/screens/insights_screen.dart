import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/domain.dart';
import '../../core/money.dart';
import '../../core/privacy_engine.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/reporting_period_picker.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(householdSnapshotProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final period = ref.watch(reportingPeriodProvider);
    final reportSummary = ref.watch(reportingSummaryProvider);
    bool inScope(String workspaceId) => snap.viewerIdentityByWorkspace.containsKey(workspaceId);
    final goals = (ref.watch(goalsProvider).value ?? []).where((goal) => inScope(goal.workspaceId)).toList();
    final bills = (ref.watch(billsProvider).value ?? []).where((bill) => inScope(bill.workspaceId)).toList();
    final invs = snap.visibleInvestments;
    final totalCardLimitPaise = snap.accounts.where((a) => a.type == AccountType.creditCard).fold<int>(0, (s, a) => s + a.creditLimit.paise);
    final totalUnpaidBillsPaise = bills.where((b) => !b.isPaid).fold<int>(0, (s, b) => s + b.amountPaise);
    final totalBudgetLimit = snap.budgetProgress.fold<int>(0, (s, b) => s + b.limit.paise);
    final totalBudgetSpent = snap.budgetProgress.fold<int>(0, (s, b) => s + b.spent.paise);

    // Single-pass 6-month income/expense bucketing (6x faster than calling summarize() per month)
    final now = DateTime.now();
    final mFmt = DateFormat('MMM');
    final monthKeys = <String, int>{};
    final monthLabels = <String>[];
    final incPaise = List<int>.filled(6, 0);
    final expPaise = List<int>.filled(6, 0);
    for (var i = 5; i >= 0; i--) {
      final refDate = DateTime(now.year, now.month - i, 1);
      final key = '${refDate.year}-${refDate.month}';
      monthKeys[key] = 5 - i;
      monthLabels.add(mFmt.format(refDate));
    }
    final groups = {for (final account in snap.accounts) account.id: account.group};
    final heatmap = <String, Money>{};
    final nowMillis = now.millisecondsSinceEpoch;
    for (final entry in snap.aggregateEntries) {
      if (entry.isDeleted || entry.timestampMillis > nowMillis) continue;
      final date = DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis);
      final index = monthKeys['${date.year}-${date.month}'];
      if (index == null) continue;
      var expense = 0;
      for (final line in entry.lines) {
        final group = groups[line.accountId];
        if (group == AccountGroup.income) incPaise[index] += line.credit.paise - line.debit.paise;
        if (group == AccountGroup.expense) expense += line.debit.paise - line.credit.paise;
      }
      expPaise[index] += expense;
      if (expense != 0) {
        final day = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        heatmap.update(day, (value) => value + Money(expense), ifAbsent: () => Money(expense));
      }
    }
    final bars = <(String, Money, Money)>[
      for (var i = 0; i < 6; i++)
        (monthLabels[i], Money(incPaise[i]), Money(expPaise[i] < 0 ? 0 : expPaise[i])),
    ];

    final hs = snap.aiReport.healthScore;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Insights & Wealth', style: TextStyle(fontWeight: FontWeight.bold)),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Analytics'),
              Tab(text: 'Budgets'),
              Tab(text: 'Bills & Debt'),
              Tab(text: 'Investments'),
              Tab(text: 'AI Insights'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // 1. FL Chart Analytics + Member Breakdown
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                const ReportingPeriodPicker(),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Category Spending', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      CategoryFlDonut(
                        data: reportSummary.expenseByCategory, masked: masked,
                        onCategorySelected: (category) {
                          final start = period?.$1 ?? DateTime(now.year, now.month);
                          final endDay = period?.$2 ?? now;
                          final end = DateTime(endDay.year, endDay.month, endDay.day + 1);
                          final accounts = {for (final account in snap.accounts)
                            if (account.group == AccountGroup.expense) account.id: account.name};
                          final matches = snap.entries.where((entry) =>
                            !entry.isDeleted && entry.timestampMillis >= start.millisecondsSinceEpoch &&
                            entry.timestampMillis < end.millisecondsSinceEpoch &&
                            entry.timestampMillis <= now.millisecondsSinceEpoch)
                            .map((entry) {
                              final amount = entry.lines.where((line) => accounts.containsKey(line.accountId) &&
                                  (line.category.isEmpty ? accounts[line.accountId] : line.category) == category)
                                .fold<int>(0, (total, line) => total + line.debit.paise - line.credit.paise);
                              return (entry, Money(amount));
                            }).where((item) => item.$2 != Money.zero).toList();
                          showModalBottomSheet<void>(context: context, showDragHandle: true,
                            builder: (sheetContext) => SafeArea(
                              child: ListView.builder(itemCount: matches.length + 1, itemBuilder: (context, index) {
                                if (index == 0) {
                                  return ListTile(
                                  title: Text(category),
                                  subtitle: Text(matches.isEmpty
                                      ? 'No individually visible transactions in this period.'
                                      : 'Visible ledger postings for the selected period'),
                                );
                                }
                                final (entry, amount) = matches[index - 1];
                                return ListTile(
                                  title: Text(entry.merchant.isEmpty ? entry.title : entry.merchant),
                                  subtitle: Text(MaterialLocalizations.of(context).formatShortDate(
                                      DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis))),
                                  trailing: Text(amount.formatIndian(masked: masked)),
                                );
                              }),
                            ),
                          );
                        },
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Income vs Expenses (6 Months)', style: TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 12), MonthlyIncomeExpenseFlBar(bars: bars)]))),
                const SizedBox(height: 12),
                Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Net Savings Trend', style: TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 8), SavingsTrendFlLine(values: [for (var i = 0; i < 6; i++) Money(incPaise[i] - expPaise[i]).rupees])]))),
                const SizedBox(height: 12),
                Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('28-Day Spending Heatmap', style: TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 10), SpendingHeatmapGrid(byIsoDay: heatmap)]))),
                if (snap.budgetProgress.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Budget Utilization Overview', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Builder(builder: (_) {
                            final util = totalBudgetLimit > 0 ? (totalBudgetSpent / totalBudgetLimit) : 0.0;
                            final col = util >= 1.0 ? AlphaTheme.coral : (util >= 0.8 ? AlphaTheme.gold : AlphaTheme.incomeTeal);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LinearProgressIndicator(value: util.clamp(0.0, 1.0), minHeight: 9, color: col, borderRadius: BorderRadius.circular(4)),
                                const SizedBox(height: 6),
                                Text('${Money(totalBudgetSpent).formatIndian(masked: masked)} / ${Money(totalBudgetLimit).formatIndian(masked: masked)} (${(util * 100).round()}% utilized across ${snap.budgetProgress.length} budgets)', style: const TextStyle(fontSize: 12)),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
                if (reportSummary.expenseByMember.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Member-wise Household Spending', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          for (final e in reportSummary.expenseByMember.entries)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [Expanded(child: Text(snap.memberNames[e.key] ?? e.key)), Text(e.value.formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold))]),
                                  const SizedBox(height: 3),
                                  LinearProgressIndicator(value: (e.value.percentageOf(reportSummary.periodExpense) / 100.0).clamp(0.0, 1.0)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),

            // 2. Period-Accurate Budgets & Goals
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                Row(children: [const Expanded(child: Text('Budgets', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), TextButton(onPressed: () => _addBudgetDialog(context, ref, snap.workspaceId), child: const Text('+ Add'))]),
                for (final bp in snap.budgetProgress)
                  Card(
                    child: ListTile(
                      title: Text('${bp.budget.category} (${bp.budget.period})'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          LinearProgressIndicator(value: bp.ratio.clamp(0.0, 1.0), color: bp.ratio >= 1 ? AlphaTheme.coral : (bp.ratio >= 0.8 ? AlphaTheme.gold : AlphaTheme.incomeTeal)),
                          Text('${bp.spent.formatIndian(masked: masked)} / ${bp.limit.formatIndian(masked: masked)} (${(bp.ratio * 100).round()}%)'),
                        ],
                      ),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => ref.read(repositoryProvider).deleteBudget(bp.budget.id)),
                    ),
                  ),
                const SizedBox(height: 10),
                Row(children: [const Expanded(child: Text('Savings Goals', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), TextButton(onPressed: () => _addGoalDialog(context, ref, snap.workspaceId), child: const Text('+ Add'))]),
                for (final g in goals)
                  Card(
                    child: ListTile(
                      title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LinearProgressIndicator(value: g.targetPaise > 0 ? (g.savedPaise / g.targetPaise).clamp(0.0, 1.0) : 0),
                          Text('${Money(g.savedPaise).formatIndian(masked: masked)} / ${Money(g.targetPaise).formatIndian(masked: masked)}'),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(onPressed: () => ref.read(repositoryProvider).contributeGoal(g, Money.fromRupees(2000)), child: const Text('+₹2K')),
                          IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: () => ref.read(repositoryProvider).deleteGoal(g.id)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // 3. Bills & Debt Analysis
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Debt Analysis & Credit Utilization', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(child: Text('Card Dues: ${snap.summary.creditCardDue.formatIndian(masked: masked)}', style: const TextStyle(fontSize: 12))),
                          Text('Loans: ${snap.summary.loansDue.formatIndian(masked: masked)}', style: const TextStyle(fontSize: 12)),
                        ]),
                        if (totalCardLimitPaise > 0) ...[
                          const SizedBox(height: 6),
                          Builder(builder: (_) {
                            final util = snap.summary.creditCardDue.paise / totalCardLimitPaise;
                            final col = util > 0.3 ? AlphaTheme.coral : AlphaTheme.incomeTeal;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LinearProgressIndicator(value: util.clamp(0.0, 1.0), color: col, minHeight: 7, borderRadius: BorderRadius.circular(4)),
                                const SizedBox(height: 3),
                                Text('Credit Utilization: ${(util * 100).round()}% of ${Money(totalCardLimitPaise).formatIndian(masked: masked)} limit', style: const TextStyle(fontSize: 11)),
                              ],
                            );
                          }),
                        ],
                        const SizedBox(height: 4),
                        Text('Pending Bills & EMIs: ${Money(totalUnpaidBillsPaise).formatIndian(masked: masked)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [const Expanded(child: Text('Bills, EMIs, Loans & Dues', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), TextButton(onPressed: () => _addBillDialog(context, ref, snap.workspaceId), child: const Text('+ Add'))]),
                for (final b in bills)
                  Card(
                    child: ListTile(
                      leading: Checkbox(value: b.isPaid, onChanged: (v) => ref.read(repositoryProvider).toggleBillPaid(b.id, v ?? false)),
                      title: Text(b.name),
                      subtitle: Text('${b.counterparty} • ${b.frequency}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(Money(b.amountPaise).formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold)),
                          IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: () => ref.read(repositoryProvider).deleteBill(b.id)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // 4. Investments (with Live Price Update & Delete)
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('PORTFOLIO VALUE (PRIVACY-FILTERED)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        Text(snap.investmentCurrentTotal.formatIndian(masked: masked), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                        Builder(builder: (_) {
                          final pnl = snap.investmentCurrentTotal - snap.investmentCostTotal;
                          final pct = snap.investmentCostTotal.isPositive ? (pnl.paise / snap.investmentCostTotal.paise * 100).toStringAsFixed(1) : '0.0';
                          return Text('P&L: ${pnl.formatIndian(showSign: true, masked: masked)} ($pct%)');
                        }),
                      ],
                    ),
                  ),
                ),
                if (invs.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Asset Allocation (Groww-style)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          Builder(builder: (_) {
                            final byType = <String, int>{};
                            var grand = 0;
                            for (final i in invs) {
                              final val = (i.quantity * i.currentPricePaise).round();
                              final label = InvestmentType.fromName(i.type).displayName;
                              byType[label] = (byType[label] ?? 0) + val;
                              grand += val;
                            }
                            return Column(
                              children: [
                                for (final e in byType.entries)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
                                          Text('${grand > 0 ? (e.value / grand * 100).toStringAsFixed(1) : '0.0'}% • ${Money(e.value).formatCompact(masked: masked)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                        ]),
                                        const SizedBox(height: 3),
                                        LinearProgressIndicator(value: grand > 0 ? (e.value / grand).clamp(0.0, 1.0) : 0, minHeight: 6, borderRadius: BorderRadius.circular(3)),
                                      ],
                                    ),
                                  ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calculate_outlined, size: 18),
                  label: const Text('SIP Return Estimator'),
                  onPressed: () => _showSipDialog(context),
                ),
                Row(children: [const Expanded(child: Text('Holdings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), TextButton(onPressed: () => _addInvestmentDialog(context, ref, snap.workspaceId), child: const Text('+ Add'))]),
                for (final i in invs)
                  Builder(builder: (_) {
                    final cur = Money((i.quantity * i.currentPricePaise).round());
                    final pnl = cur - Money((i.quantity * i.avgBuyPricePaise).round());
                    return Card(
                      child: ListTile(
                        title: Row(
                          children: [
                            Expanded(child: Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                            if (VisibilityLevel.fromCode(i.visibility) != VisibilityLevel.fullyShared)
                              Icon(Icons.lock_outline, size: 14, color: VisibilityLevel.fromCode(i.visibility) == VisibilityLevel.privateOnly ? AlphaTheme.coral : AlphaTheme.gold),
                          ],
                        ),
                        subtitle: Text('${InvestmentType.fromName(i.type).displayName} • Qty ${i.quantity} • ${VisibilityLevel.fromCode(i.visibility).displayName}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(cur.formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(pnl.formatIndian(showSign: true, masked: masked), style: TextStyle(fontSize: 11, color: pnl.isNegative ? AlphaTheme.coral : AlphaTheme.incomeTeal)),
                              ],
                            ),
                            IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: () => ref.read(repositoryProvider).deleteInvestment(i.id)),
                          ],
                        ),
                        onTap: () => _updatePriceDialog(context, ref, i.id, i.name, Money(i.currentPricePaise)),
                      ),
                    );
                  }),
              ],
            ),

            // 5. AI Insights + Financial Health Score + Cash-Flow Forecast
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text('Financial Health Score: ${hs.score}/100', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                          const Spacer(),
                          Chip(label: Text(hs.grade)),
                        ]),
                        const SizedBox(height: 8),
                        for (final p in hs.breakdown.entries)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(children: [Expanded(child: Text(p.key, style: const TextStyle(fontSize: 12))), Text('${p.value} pts', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12))]),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Automated Multi-Period Summaries (Daily, Weekly, Monthly, Annual FY)
                const Text('Automated Period Summaries', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ps in snap.aiReport.periodSummaries)
                      SizedBox(
                        width: 158,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ps.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                Text('In: ${ps.income.formatCompact(masked: masked)}', style: const TextStyle(fontSize: 11, color: AlphaTheme.incomeTeal)),
                                Text('Out: ${ps.expense.formatCompact(masked: masked)}', style: const TextStyle(fontSize: 11, color: AlphaTheme.coral)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Essential vs Discretionary • Income Stability ${snap.aiReport.incomeStabilityScore.round()}%', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        Builder(builder: (_) {
                          final total = snap.aiReport.essentialSpend + snap.aiReport.discretionarySpend;
                          final essRatio = total.isPositive ? (snap.aiReport.essentialSpend.paise / total.paise).clamp(0.0, 1.0) : 0.0;
                          return Column(
                            children: [
                              LinearProgressIndicator(value: essRatio, minHeight: 8, color: AlphaTheme.emerald, borderRadius: BorderRadius.circular(4)),
                              const SizedBox(height: 4),
                              Row(children: [
                                Expanded(child: Text('Essential: ${snap.aiReport.essentialSpend.formatIndian(masked: masked)}', style: const TextStyle(fontSize: 12))),
                                Text('Discretionary: ${snap.aiReport.discretionarySpend.formatIndian(masked: masked)}', style: const TextStyle(fontSize: 12)),
                              ]),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Cash-Flow Forecast (30 / 60 / 90 Days)', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final f in snap.aiReport.forecasts)
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Text('${f.days}d', style: const TextStyle(fontSize: 11)),
                                Text(f.projectedBalance.formatCompact(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(f.projectedNet.formatCompact(masked: masked), style: TextStyle(fontSize: 11, color: f.projectedNet.isNegative ? AlphaTheme.coral : AlphaTheme.incomeTeal)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final ins in snap.aiReport.insights)
                  Card(
                    child: ListTile(
                      leading: Icon(ins.severity == 'POSITIVE' ? Icons.check_circle : Icons.auto_awesome, color: ins.severity == 'CRITICAL' ? AlphaTheme.coral : AlphaTheme.emerald),
                      title: Text(ins.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(ins.detail),
                    ),
                  ),
                if (snap.aiReport.recurringAlerts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Auto-Detected Recurring Expenses', style: TextStyle(fontWeight: FontWeight.bold)),
                  for (final r in snap.aiReport.recurringAlerts) Card(child: ListTile(leading: const Icon(Icons.repeat), title: Text(r))),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSipDialog(BuildContext context) {
    final monthlyCtrl = TextEditingController(text: '10000');
    final rateCtrl = TextEditingController(text: '12');
    final yrsCtrl = TextEditingController(text: '10');
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final p = double.tryParse(monthlyCtrl.text) ?? 0;
          final r = (double.tryParse(rateCtrl.text) ?? 0) / 100 / 12;
          final n = ((double.tryParse(yrsCtrl.text) ?? 0) * 12).round();
          final invested = p * n;
          final fv = (r > 0 && n > 0) ? p * ((math.pow(1 + r, n) - 1) / r) * (1 + r) : invested;
          final gains = fv - invested;
          return AlertDialog(
            title: const Text('SIP Return Estimator'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: monthlyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly SIP (₹)'), onChanged: (_) => setD(() {})),
                  TextField(controller: rateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Expected Annual Return (%)'), onChanged: (_) => setD(() {})),
                  TextField(controller: yrsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duration (Years)'), onChanged: (_) => setD(() {})),
                  const SizedBox(height: 12),
                  Text('Total Invested: ${Money((invested * 100).round()).formatIndian()}', style: const TextStyle(fontSize: 13)),
                  Text('Est. Gains: ${Money((gains * 100).round()).formatIndian()}', style: const TextStyle(fontSize: 13, color: AlphaTheme.incomeTeal)),
                  Text('Projected Value: ${Money((fv * 100).round()).formatIndian()}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Illustration only — market returns are not guaranteed.', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
          );
        },
      ),
    );
  }

  void _updatePriceDialog(BuildContext context, WidgetRef ref, String id, String name, Money current) {
    final ctrl = TextEditingController(text: current.rupees.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Price: $name'),
        content: TextField(controller: ctrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Current Unit Price (₹)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final m = Money.parseOrNull(ctrl.text);
              if (m != null && m.isPositive) ref.read(repositoryProvider).updateInvestmentCurrentPrice(id, m);
              Navigator.pop(ctx);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _addBudgetDialog(BuildContext context, WidgetRef ref, String wsId) {
    final amt = TextEditingController();
    var cat = 'Groceries';
    var period = 'MONTHLY';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Budget Limit'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(initialValue: cat, items: [for (final c in StandardCategories.expense) DropdownMenuItem(value: c, child: Text(c))], onChanged: (v) => cat = v ?? cat),
          DropdownButtonFormField<String>(initialValue: period, items: const [DropdownMenuItem(value: 'DAILY', child: Text('Daily')), DropdownMenuItem(value: 'WEEKLY', child: Text('Weekly')), DropdownMenuItem(value: 'MONTHLY', child: Text('Monthly')), DropdownMenuItem(value: 'ANNUAL', child: Text('Annual'))], onChanged: (v) => period = v ?? period),
          TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Limit (₹)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () { final m = Money.parseOrNull(amt.text); if (m != null && m.isPositive) ref.read(repositoryProvider).addBudget(wsId, cat, period, m); Navigator.pop(ctx); }, child: const Text('Save')),
        ],
      ),
    );
  }

  void _addGoalDialog(BuildContext context, WidgetRef ref, String wsId) {
    final n = TextEditingController(), t = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Savings Goal'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: n, decoration: const InputDecoration(labelText: 'Goal Name')), TextField(controller: t, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target (₹)'))]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () { final m = Money.parseOrNull(t.text); if (n.text.trim().isNotEmpty && m != null && m.isPositive) { ref.read(repositoryProvider).addGoal(wsId, n.text.trim(), m, Money.zero); Navigator.pop(ctx); } }, child: const Text('Save')),
        ],
      ),
    );
  }

  Future<void> _addBillDialog(BuildContext context, WidgetRef ref, String wsId) async {
    var name = '', amount = '', payee = '', frequency = 'ONCE';
    var category = BillCategory.electricity;
    var due = DateTime.now().add(const Duration(days: 7));
    final repository = ref.read(repositoryProvider);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
        final parsed = Money.parseOrNull(amount);
        return AlertDialog(
          title: const Text('New bill or repayment'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(onChanged: (value) => update(() => name = value),
              decoration: const InputDecoration(labelText: 'Bill name')),
            DropdownButtonFormField<BillCategory>(
              initialValue: category, decoration: const InputDecoration(labelText: 'Category'),
              items: [for (final item in BillCategory.values) DropdownMenuItem(value: item, child: Text(item.displayName))],
              onChanged: (value) => update(() => category = value ?? category),
            ),
            TextField(onChanged: (value) => update(() => amount = value),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (₹)')),
            TextField(onChanged: (value) => payee = value,
              decoration: const InputDecoration(labelText: 'Biller or lender')),
            DropdownButtonFormField<String>(
              initialValue: frequency,
              decoration: const InputDecoration(labelText: 'Repeats'),
              items: const [
                DropdownMenuItem(value: 'ONCE', child: Text('One time')),
                DropdownMenuItem(value: 'WEEKLY', child: Text('Weekly')),
                DropdownMenuItem(value: 'MONTHLY', child: Text('Monthly')),
                DropdownMenuItem(value: 'YEARLY', child: Text('Yearly')),
              ],
              onChanged: (value) => update(() => frequency = value ?? frequency),
            ),
            TextButton.icon(
              icon: const Icon(Icons.event),
              label: Text('Due ${MaterialLocalizations.of(ctx).formatCompactDate(due)}'),
              onPressed: () async {
                final picked = await showDatePicker(context: ctx, initialDate: due,
                    firstDate: DateTime(1995), lastDate: DateTime(2100));
                if (ctx.mounted && picked != null) update(() => due = picked);
              },
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: name.trim().isEmpty || parsed == null || !parsed.isPositive ? null : () async {
                await repository.addBill(wsId, name.trim(), category, parsed, frequency, payee.trim(), dueDate: due);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      }),
    );
  }

  void _addInvestmentDialog(BuildContext context, WidgetRef ref, String wsId) {
    final n = TextEditingController(), q = TextEditingController(text: '1'), b = TextEditingController(), c = TextEditingController();
    var type = InvestmentType.mutualFund;
    var vis = VisibilityLevel.fullyShared;
    final ownerId = ref.read(householdSnapshotProvider).viewerMemberId;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Investment Holding'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: n, decoration: const InputDecoration(labelText: 'Asset Name')),
            DropdownButtonFormField<InvestmentType>(initialValue: type, items: [for (final t in InvestmentType.values) DropdownMenuItem(value: t, child: Text(t.displayName))], onChanged: (v) => type = v ?? type),
            DropdownButtonFormField<VisibilityLevel>(initialValue: vis, decoration: const InputDecoration(labelText: 'Privacy Visibility'), items: [for (final v in VisibilityLevel.values) DropdownMenuItem(value: v, child: Text(v.displayName))], onChanged: (v) => vis = v ?? vis),
            TextField(controller: q, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity / Grams')),
            TextField(controller: b, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Avg Cost (₹)')),
            TextField(controller: c, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Current Price (₹)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final buy = Money.parseOrNull(b.text);
            final cur = Money.parseOrNull(c.text) ?? buy;
            final qty = double.tryParse(q.text) ?? 0;
            if (n.text.trim().isNotEmpty && buy != null && cur != null && qty > 0 && !buy.isNegative && !cur.isNegative) {
              ref.read(repositoryProvider).addInvestment(wsId, n.text.trim(), type, '', qty, buy, cur, 0, ownerMemberId: ownerId, visibility: vis);
              Navigator.pop(ctx);
            }
          }, child: const Text('Save')),
        ],
      ),
    );
  }
}
