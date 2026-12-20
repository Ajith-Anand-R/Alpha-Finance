import 'dart:convert';
import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/data/app_database.dart';
import 'package:alpha_finance/data/finance_repository.dart';
import 'package:alpha_finance/services/ai_service.dart';
import 'package:alpha_finance/services/security_service.dart';
import 'package:alpha_finance/services/statement_parser.dart';
import 'package:alpha_finance/services/supabase_service.dart';

void main() {
  group('Security & Cryptography Audit', () {
    test('AFBK2 Encrypt-then-MAC round-trips and rejects tampering/wrong key', () {
      const secretPayload = '{"workspace":"Family","balance_paise":14500000}';
      final archive = SecurityService.encryptJsonBackup(secretPayload, 'StrongPass#2026', iterations: 5000);
      expect(archive.startsWith('AFBK2:5000:'), isTrue);

      final decrypted = SecurityService.decryptJsonBackup(archive, 'StrongPass#2026');
      expect(decrypted, secretPayload);

      // Wrong passphrase MUST fail MAC check
      expect(
        () => SecurityService.decryptJsonBackup(archive, 'WrongPass#2026'),
        throwsA(isA<FormatException>()),
      );

      // Tampering a single character in ciphertext MUST fail MAC check
      final parts = archive.split(':');
      final tamperedCipher = parts[4].substring(0, parts[4].length - 2) + (parts[4].endsWith('AA') ? 'BB' : 'AA');
      final tampered = '${parts[0]}:${parts[1]}:${parts[2]}:${parts[3]}:$tamperedCipher:${parts[5]}';
      expect(
        () => SecurityService.decryptJsonBackup(tampered, 'StrongPass#2026'),
        throwsA(isA<FormatException>()),
      );
    });

    test('PIN hashing uses distinct salts and exponential lockout', () {
      final h1 = SecurityService.hashPinForTest('4829', 'salt_a');
      final h2 = SecurityService.hashPinForTest('4829', 'salt_b');
      expect(h1, isNot(equals(h2)));
      expect(SecurityService.lockoutMillisForFailures(4), 0);
      expect(SecurityService.lockoutMillisForFailures(5), 30000);
      expect(SecurityService.lockoutMillisForFailures(6), 60000);
      expect(SecurityService.lockoutMillisForFailures(7), 120000);
    });

    test('Supabase sync rejects insecure HTTP endpoints', () async {
      final supa = SupabaseSyncService();
      expect(
        () => supa.initialize('http://insecure.example.com', 'pub_key'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('Real Drift SQLite Double-Entry Integration & Backup Restore', () {
    late AppDatabase db;
    late FinanceRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = FinanceRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('Full household lifecycle maintains exact balances & intact SHA-256 audit chain', () async {
      final wsId = await repo.initializeHousehold(
        ownerName: 'Aarav',
        openingCash: Money.fromRupees(2000),
        bankName: 'HDFC Savings',
        openingBank: Money.fromRupees(50000),
        createFamily: true,
        loadSample: false,
      );
      final allWs = await repo.watchWorkspaces().first;
      final familyWs = allWs.firstWhere((w) => w.type == 'FAMILY');
      expect(familyWs.id, isNot(equals('ws_family')));
      expect(wsId, isNot(equals('ws_personal')));
      await repo.addMember(familyWs.id, 'Priya', WorkspaceRole.admin, 'Spouse', Money.fromRupees(20000));

      await repo.addIncome(
        workspaceId: wsId,
        amount: Money.fromRupees(100000),
        toAccountId: '${wsId}_acc_bank',
        category: 'Salary',
        source: 'Tech Corp',
        method: PaymentMethod.neft,
      );
      await repo.addTransfer(
        workspaceId: wsId,
        amount: Money.fromRupees(5000),
        fromAccountId: '${wsId}_acc_bank',
        toAccountId: '${wsId}_acc_cash',
        kind: TransactionKind.cashWithdrawal,
        title: 'ATM',
        method: PaymentMethod.cash,
      );
      await repo.addSplitExpense(
        workspaceId: wsId,
        fromAccountId: '${wsId}_acc_cash',
        merchant: 'DMart',
        method: PaymentMethod.cash,
        splits: [
          (category: 'Groceries', amount: Money.fromRupees(1500), memberId: 'mem_self'),
          (category: 'Personal Care', amount: Money.fromRupees(500), memberId: 'mem_self'),
        ],
      );

      final entries = await repo.watchEntries().first;
      final splitEntry = entries.firstWhere((e) => e.merchant == 'DMart');
      expect(splitEntry.isSplit, isTrue);

      // Refund ₹300 of the ₹2,000 DMart bill
      await repo.recordRefund(original: splitEntry, refundAmount: Money.fromRupees(300));

      // Verify exact balances!
      final rawAccs = await repo.watchAccounts().first;
      final accModels = rawAccs
          .where((a) => a.workspaceId == wsId)
          .map((a) => LedgerAccountModel(id: a.id, workspaceId: a.workspaceId, name: a.name, type: AccountType.fromName(a.type), isDefaultCash: a.isDefaultCash))
          .toList();
      final updatedEntries = (await repo.watchEntries().first).where((e) => e.workspaceId == wsId).toList();
      final now = DateTime.now();
      final sum = DoubleEntryEngine.summarize(
        accounts: accModels,
        entries: updatedEntries,
        periodStartMillis: now.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
        periodEndMillis: now.add(const Duration(days: 2)).millisecondsSinceEpoch,
      );

      // Cash: 2000 + 5000 - 2000 + 300 = 5300
      expect(sum.cashInHand, Money.fromRupees(5300));
      // Bank: 50000 + 100000 - 5000 = 145000
      expect(sum.bankAndUpi, Money.fromRupees(145000));
      // Expense: 2000 - 300 = 1700 (ATM excluded!)
      expect(sum.periodExpense, Money.fromRupees(1700));
      expect(sum.periodIncome, Money.fromRupees(100000));

      // Audit hash chain intact!
      final (ok, count) = await repo.verifyAuditIntegrity();
      expect(ok, isTrue);
      expect(count, greaterThanOrEqualTo(5));

      // Full encrypted backup & atomic restore round-trip!
      final exportedJson = await repo.exportDatabaseJson();
      final encrypted = SecurityService.encryptJsonBackup(exportedJson, 'RestoreTest#99', iterations: 3000);
      await db.wipeAllData();
      expect((await repo.watchEntries().first), isEmpty);

      final decryptedJson = SecurityService.decryptJsonBackup(encrypted, 'RestoreTest#99');
      await repo.restoreDatabaseJson(decryptedJson);
      final restoredEntries = await repo.watchEntries().first;
      expect(restoredEntries.length, updatedEntries.length);

      // Reject unbalanced backup WITHOUT destroying live data!
      final badPayload = jsonDecode(exportedJson) as Map<String, dynamic>;
      (badPayload['lines'] as List).removeLast();
      await expectLater(
        () => repo.restoreDatabaseJson(jsonEncode(badPayload)),
        throwsA(isA<FormatException>()),
      );
      expect((await repo.watchEntries().first).length, updatedEntries.length);
    });
  });

  group('Document Processing, Password PDF & Multilingual OCR', () {
    test('Detects password-protected PDF cleanly', () {
      final bytes = Uint8List.fromList(latin1.encode('%PDF-1.4\n1 0 obj << /Encrypt 2 0 R >> endobj\n%%EOF'));
      final res = StatementParser.parsePdf(bytes);
      expect(res.isPasswordProtectedPdf, isTrue);
      expect(res.items, isEmpty);
      expect(res.warnings.first.toLowerCase(), contains('password-protected'));
    });

    test('Regression: long numeric narration never throws RangeError in _cleanMerchant', () {
      const csv = 'Date,Narration,Debit,Credit\n12/12/2026,1234567890123456789012345678901234567890 AB,250.00,';
      final res = StatementParser.parseCsv(csv);
      expect(res.items.length, 1);
      expect(res.items.single.merchant, isNotEmpty);
    });

    test('Parses Hindi/multilingual receipt & skips false preamble headers', () {
      const csv = 'Date,Remark,Status\n01/12/2026,Header note,OK\nDate,Narration,Debit,Credit\n14/12/2026,DMART BANGALORE,1450.00,';
      final parsed = StatementParser.parseCsv(csv);
      expect(parsed.items.length, 1);
      expect(parsed.items.single.amount, Money.fromRupees(1450));

      const hindiReceipt = 'शर्मा किराना स्टोर\n14/12/2026\nदूध 60\nकुल राशि: ₹450.00';
      final rec = StatementParser.parseOcrText(hindiReceipt).items.single;
      expect(rec.amount, Money.fromRupees(450));
      expect(rec.category, 'Groceries');
    });
  });

  group('AI Forecast Fix, Health Score & Performance Benchmarks', () {
    test('90-day multi-month history does not inflate monthly forecast 3x', () {
      final now = DateTime.now();
      const bank = LedgerAccountModel(id: 'bank', workspaceId: 'ws', name: 'Bank', type: AccountType.bankSavings);
      const eq = LedgerAccountModel(id: 'eq', workspaceId: 'ws', name: 'Eq', type: AccountType.openingEquity);
      const sal = LedgerAccountModel(id: 'sal', workspaceId: 'ws', name: 'Sal', type: AccountType.incomeCategory);
      const exp = LedgerAccountModel(id: 'exp', workspaceId: 'ws', name: 'Exp', type: AccountType.expenseCategory);
      final accs = [bank, eq, sal, exp];

      // 3 months of ₹60k income & ₹30k expense -> true monthly net is ~+₹30k!
      final entries = <JournalEntryModel>[
        JournalEntryModel(id: 'op', workspaceId: 'ws', timestampMillis: now.subtract(const Duration(days: 89)).millisecondsSinceEpoch, kind: TransactionKind.openingBalance, title: 'Open', lines: [
          JournalLineModel(id: 'op_dr', entryId: 'op', accountId: 'bank', debit: Money.fromRupees(200000)),
          JournalLineModel(id: 'op_cr', entryId: 'op', accountId: 'eq', credit: Money.fromRupees(200000)),
        ]),
      ];
      for (final daysAgo in [85, 55, 25]) {
        final ts = now.subtract(Duration(days: daysAgo)).millisecondsSinceEpoch;
        entries.add(JournalEntryModel(id: 'inc_$daysAgo', workspaceId: 'ws', timestampMillis: ts, kind: TransactionKind.income, title: 'Sal', lines: [
          JournalLineModel(id: 'i1_$daysAgo', entryId: 'inc_$daysAgo', accountId: 'bank', debit: Money.fromRupees(60000)),
          JournalLineModel(id: 'i2_$daysAgo', entryId: 'inc_$daysAgo', accountId: 'sal', credit: Money.fromRupees(60000), category: 'Salary'),
        ]));
        entries.add(JournalEntryModel(id: 'exp_$daysAgo', workspaceId: 'ws', timestampMillis: ts, kind: TransactionKind.expense, title: 'Rent', lines: [
          JournalLineModel(id: 'e1_$daysAgo', entryId: 'exp_$daysAgo', accountId: 'exp', debit: Money.fromRupees(30000), category: 'Rent & Housing'),
          JournalLineModel(id: 'e2_$daysAgo', entryId: 'exp_$daysAgo', accountId: 'bank', credit: Money.fromRupees(30000)),
        ]));
      }

      final report = AiIntelligenceService.analyze(accounts: accs, entries: entries);
      final f30 = report.forecasts.first;
      // Projected 30d net should be roughly +₹30k (between ₹25k and ₹38k), NOT +₹90k!
      expect(f30.projectedNet.rupees, inInclusiveRange(25000, 38000));
      expect(report.healthScore.score, inInclusiveRange(60, 100));
      expect(report.healthScore.breakdown.length, 5);
    });

    test('Performance benchmark: 2,000 double-entry journals summarize & analyze under 500ms', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      const bank = LedgerAccountModel(id: 'bank', workspaceId: 'ws', name: 'Bank', type: AccountType.bankSavings);
      const exp = LedgerAccountModel(id: 'exp', workspaceId: 'ws', name: 'Groceries', type: AccountType.expenseCategory);
      final accs = [bank, exp];
      final entries = List.generate(2000, (i) => JournalEntryModel(
            id: 'bench_$i',
            workspaceId: 'ws',
            timestampMillis: now - (i * 3600000),
            kind: TransactionKind.expense,
            title: 'Merchant ${i % 25}',
            merchant: 'Merchant ${i % 25}',
            referenceId: 'UTR${100000 + i}',
            lines: [
              JournalLineModel(id: 'd_$i', entryId: 'bench_$i', accountId: 'exp', debit: const Money(45000), category: 'Groceries'),
              JournalLineModel(id: 'c_$i', entryId: 'bench_$i', accountId: 'bank', credit: const Money(45000)),
            ],
          ));

      final sw = Stopwatch()..start();
      final sum = DoubleEntryEngine.summarize(
        accounts: accs,
        entries: entries,
        periodStartMillis: now - 30 * 86400000,
        periodEndMillis: now,
      );
      final report = AiIntelligenceService.analyze(accounts: accs, entries: entries);
      sw.stop();

      // ignore: avoid_print
      print('BENCHMARK 2000 entries summarize+AI: ${sw.elapsedMilliseconds} ms (expense=${sum.periodExpense}, score=${report.healthScore.score})');
      expect(sw.elapsedMilliseconds, lessThan(500));
    });
  });
}
