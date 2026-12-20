import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/services/ai_service.dart';

void main() {
  group('Real-World Scalability Benchmarks (1K / 10K / 100K transactions)', () {
    List<LedgerAccountModel> buildAccounts(String wsId) => [
          LedgerAccountModel(id: '${wsId}_bank', workspaceId: wsId, name: 'HDFC Savings', type: AccountType.bankSavings),
          LedgerAccountModel(id: '${wsId}_cash', workspaceId: wsId, name: 'Cash in Hand', type: AccountType.cashInHand, isDefaultCash: true),
          LedgerAccountModel(id: '${wsId}_cc', workspaceId: wsId, name: 'Credit Card', type: AccountType.creditCard),
          LedgerAccountModel(id: '${wsId}_exp_gro', workspaceId: wsId, name: 'Groceries', type: AccountType.expenseCategory),
          LedgerAccountModel(id: '${wsId}_exp_food', workspaceId: wsId, name: 'Food & Dining', type: AccountType.expenseCategory),
          LedgerAccountModel(id: '${wsId}_exp_util', workspaceId: wsId, name: 'Utilities & Bills', type: AccountType.expenseCategory),
          LedgerAccountModel(id: '${wsId}_inc_sal', workspaceId: wsId, name: 'Salary', type: AccountType.incomeCategory),
        ];

    List<JournalEntryModel> generateEntries(String wsId, int count) {
      final base = DateTime.now().millisecondsSinceEpoch;
      final cats = ['Groceries', 'Food & Dining', 'Utilities & Bills'];
      final merchants = ['DMart', 'Swiggy', 'BESCOM', 'BigBasket', 'Zomato'];
      return List<JournalEntryModel>.generate(count, (i) {
        final ts = base - (i % 90) * 3600000;
        final isInc = i % 30 == 0;
        final amt = Money.fromRupees(isInc ? 85000 : (120 + (i % 50) * 25));
        final cat = isInc ? 'Salary' : cats[i % cats.length];
        final id = 'e_$i';
        return JournalEntryModel(
          id: id,
          workspaceId: wsId,
          timestampMillis: ts,
          kind: isInc ? TransactionKind.income : TransactionKind.expense,
          title: isInc ? 'Salary Credit' : merchants[i % merchants.length],
          merchant: isInc ? 'Employer Ltd' : merchants[i % merchants.length],
          paymentMethod: i % 5 == 0 ? PaymentMethod.cash : PaymentMethod.upi,
          memberId: i % 2 == 0 ? 'm_arjun' : 'm_priya',
          lines: isInc
              ? [
                  JournalLineModel(id: '${id}_dr', entryId: id, accountId: '${wsId}_bank', debit: amt, category: cat),
                  JournalLineModel(id: '${id}_cr', entryId: id, accountId: '${wsId}_inc_sal', credit: amt, category: cat),
                ]
              : [
                  JournalLineModel(id: '${id}_dr', entryId: id, accountId: '${wsId}_exp_gro', debit: amt, category: cat),
                  JournalLineModel(id: '${id}_cr', entryId: id, accountId: i % 5 == 0 ? '${wsId}_cash' : '${wsId}_bank', credit: amt, category: cat),
                ],
        );
      });
    }

    test('Benchmarks 1,000, 10,000, and 100,000 double-entry journals', () {
      const wsId = 'ws_scale';
      final accounts = buildAccounts(wsId);
      final now = DateTime.now().millisecondsSinceEpoch;
      final start = now - 86400000 * 30;

      for (final n in [1000, 10000, 100000]) {
        final entries = generateEntries(wsId, n);
        final sw = Stopwatch()..start();
        final summary = DoubleEntryEngine.summarize(
          accounts: accounts,
          entries: entries,
          periodStartMillis: start,
          periodEndMillis: now + 1000,
        );
        final sumMs = sw.elapsedMilliseconds;

        final swAi = Stopwatch()..start();
        final report = AiIntelligenceService.analyze(accounts: accounts, entries: entries);
        final aiMs = swAi.elapsedMilliseconds;
        expect(report.healthScore.score, inInclusiveRange(0, 100));

        // ignore: avoid_print
        print('SCALE BENCHMARK [$n entries]: summarize=${sumMs}ms, ai=${aiMs}ms, inc=${summary.periodIncome.formatIndian()}, exp=${summary.periodExpense.formatIndian()}');

        // Exact conservation: netSavings == income - expense
        expect(summary.netSavings.paise, summary.periodIncome.paise - summary.periodExpense.paise);
        expect(sumMs, lessThan(n == 100000 ? 2000 : 500));
        expect(aiMs, lessThan(n == 100000 ? 5000 : 1000));
      }
    });
  });
}
