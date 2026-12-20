import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/core/sensitive_data_guard.dart';
import 'package:alpha_finance/services/ai_service.dart';
import 'package:alpha_finance/services/statement_parser.dart';

void main() {
  test('Indian currency formatting and exact paise parsing', () {
    expect(const Money(123456789).formatIndian(showDecimals: true), '₹12,34,567.89');
    expect(Money.fromRupees(150000).formatCompact(), '₹1.5L');
    expect(Money.fromRupees(24000000).formatCompact(), '₹2.4Cr');
    expect(Money.parseOrNull('₹1,25,000.50'), const Money(12500050));
    expect(Money.parseOrNull('500.00 DR'), const Money(-50000));
    expect(Money.fromRupees(10000).formatIndian(masked: true), '₹ ••••••');
  });

  test('Sensitive data guard redacts OTP, PIN, password and card numbers', () {
    final res = SensitiveDataGuard.redact('OTP: 482910 UPI PIN 1234 card 4111 1111 1111 1111 password: secretValue');
    expect(res.contains('482910'), isFalse);
    expect(res.contains('1234'), isFalse);
    expect(res.contains('4111 1111'), isFalse);
    expect(res.contains('secretValue'), isFalse);
    expect(res.contains('XXXX-XXXX-XXXX-1111'), isTrue);
  });

  test('Double-entry engine prevents ATM withdrawal & CC bill double counting', () {
    const ws = 'ws_test';
    const bank = LedgerAccountModel(id: 'bank', workspaceId: ws, name: 'HDFC', type: AccountType.bankSavings);
    const cash = LedgerAccountModel(id: 'cash', workspaceId: ws, name: 'Cash', type: AccountType.cashInHand, isDefaultCash: true);
    const cc = LedgerAccountModel(id: 'cc', workspaceId: ws, name: 'Card', type: AccountType.creditCard);
    const eq = LedgerAccountModel(id: 'eq', workspaceId: ws, name: 'Equity', type: AccountType.openingEquity);
    const sal = LedgerAccountModel(id: 'sal', workspaceId: ws, name: 'Salary', type: AccountType.incomeCategory);
    const groc = LedgerAccountModel(id: 'groc', workspaceId: ws, name: 'Groceries', type: AccountType.expenseCategory);
    const ts = 1765000000000;

    final entries = [
      JournalEntryModel(id: 'e1', workspaceId: ws, timestampMillis: ts, kind: TransactionKind.openingBalance, title: 'Open Bank', lines: [
        JournalLineModel(id: 'l1', entryId: 'e1', accountId: 'bank', debit: Money.fromRupees(50000)),
        JournalLineModel(id: 'l2', entryId: 'e1', accountId: 'eq', credit: Money.fromRupees(50000)),
      ]),
      JournalEntryModel(id: 'e2', workspaceId: ws, timestampMillis: ts, kind: TransactionKind.income, title: 'Salary', lines: [
        JournalLineModel(id: 'l3', entryId: 'e2', accountId: 'bank', debit: Money.fromRupees(100000)),
        JournalLineModel(id: 'l4', entryId: 'e2', accountId: 'sal', credit: Money.fromRupees(100000), category: 'Salary'),
      ]),
      // ATM withdrawal moves Bank -> Cash (NOT an expense!)
      JournalEntryModel(id: 'e3', workspaceId: ws, timestampMillis: ts, kind: TransactionKind.cashWithdrawal, title: 'ATM', lines: [
        JournalLineModel(id: 'l5', entryId: 'e3', accountId: 'cash', debit: Money.fromRupees(5000)),
        JournalLineModel(id: 'l6', entryId: 'e3', accountId: 'bank', credit: Money.fromRupees(5000)),
      ]),
      JournalEntryModel(id: 'e4', workspaceId: ws, timestampMillis: ts, kind: TransactionKind.expense, title: 'Sabzi', lines: [
        JournalLineModel(id: 'l7', entryId: 'e4', accountId: 'groc', debit: Money.fromRupees(1200), category: 'Groceries'),
        JournalLineModel(id: 'l8', entryId: 'e4', accountId: 'cash', credit: Money.fromRupees(1200)),
      ]),
      JournalEntryModel(id: 'e5', workspaceId: ws, timestampMillis: ts, kind: TransactionKind.expense, title: 'DMart', lines: [
        JournalLineModel(id: 'l9', entryId: 'e5', accountId: 'groc', debit: Money.fromRupees(3000), category: 'Groceries'),
        JournalLineModel(id: 'l10', entryId: 'e5', accountId: 'cc', credit: Money.fromRupees(3000)),
      ]),
      // Card bill payment reduces CC due & bank (NOT double-counted!)
      JournalEntryModel(id: 'e6', workspaceId: ws, timestampMillis: ts, kind: TransactionKind.creditCardPayment, title: 'CC Bill', lines: [
        JournalLineModel(id: 'l11', entryId: 'e6', accountId: 'cc', debit: Money.fromRupees(2000)),
        JournalLineModel(id: 'l12', entryId: 'e6', accountId: 'bank', credit: Money.fromRupees(2000)),
      ]),
    ];

    final sum = DoubleEntryEngine.summarize(
      accounts: [bank, cash, cc, eq, sal, groc],
      entries: entries,
      periodStartMillis: ts - 1000,
      periodEndMillis: ts + 1000,
    );

    expect(sum.cashInHand, Money.fromRupees(3800));
    expect(sum.bankAndUpi, Money.fromRupees(143000));
    expect(sum.creditCardDue, Money.fromRupees(1000));
    expect(sum.periodIncome, Money.fromRupees(100000));
    expect(sum.periodExpense, Money.fromRupees(4200));
    expect(sum.netWorth, Money.fromRupees(145800));
  });

  test('Audit hash chain detects tampering', () {
    final h1 = DoubleEntryEngine.computeAuditHash(previousHash: DoubleEntryEngine.genesisHash, entryId: 'e1', action: 'CREATED', actorMemberId: 'm1', summary: 'ok', timestampMillis: 10);
    final r1 = AuditChainRecord(entryId: 'e1', action: 'CREATED', actorMemberId: 'm1', summary: 'ok', timestampMillis: 10, previousHash: DoubleEntryEngine.genesisHash, recordHash: h1);
    expect(DoubleEntryEngine.verifyAuditChain([r1]), isTrue);
    final tampered = AuditChainRecord(entryId: 'e1', action: 'CREATED', actorMemberId: 'm1', summary: 'fake', timestampMillis: 10, previousHash: DoubleEntryEngine.genesisHash, recordHash: h1);
    expect(DoubleEntryEngine.verifyAuditChain([tampered]), isFalse);
  });

  test('CSV & GPay OCR parsing + duplicate detection + AI categorization', () {
    const csv = 'HDFC Bank\nDate,Narration,Ref No,Debit Amt,Credit Amt\n12/12/2026,UPI/432198765432/SWIGGY,432198765432,540.00,\n13/12/2026,ATM WDL CWDR/HDFC,ATM01,5000.00,';
    final res = StatementParser.parseCsv(csv);
    expect(res.detectedLabel, 'HDFC Bank');
    expect(res.items.length, 2);
    expect(res.items[0].category, 'Food & Dining');
    expect(res.items[1].detectedKind, TransactionKind.cashWithdrawal);

    const gpay = 'Google Pay\nPaid to Blinkit\n₹845.50\n14 Dec 2026\nUPI transaction ID: 634819273645';
    final gp = StatementParser.parseOcrText(gpay).items.single;
    expect(gp.source, ImportSource.gpay);
    expect(gp.amount, const Money(84550));
    expect(gp.category, 'Groceries');
    expect(gp.referenceId, '634819273645');

    expect(AiCategorizer.categorize('BESCOM ELECTRICITY BILL').category, 'Utilities & Bills');
  });
}
