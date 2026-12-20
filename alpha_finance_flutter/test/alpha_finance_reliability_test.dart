import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/file_security_validator.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/core/privacy_engine.dart';
import 'package:alpha_finance/data/app_database.dart';
import 'package:alpha_finance/data/finance_repository.dart';
import 'package:alpha_finance/main.dart';
import 'package:alpha_finance/services/statement_parser.dart';
import 'package:alpha_finance/services/supabase_service.dart';
import 'package:alpha_finance/state/app_controller.dart';
import 'package:alpha_finance/ui/screens/auth_screen.dart';
import 'package:alpha_finance/ui/screens/onboarding_screen.dart';

class _SignedInSyncService extends SupabaseSyncService {
  @override
  User get currentUser => const User(
    id: 'user-a', appMetadata: {}, userMetadata: {}, aud: 'authenticated', createdAt: '',
  );
}

void main() {
  group('Reliability & Data Integrity Regressions', () {
    test('Rapid atomic commitImport preserves monotonic SHA-256 audit chain & restores learnings/batches', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);

      final wsId = await repo.initializeHousehold(
        ownerName: 'Meera',
        openingCash: Money.fromRupees(5000),
        bankName: 'ICICI Savings',
        openingBank: Money.fromRupees(100000),
        createFamily: false,
        loadSample: false,
      );

      final baseMs = DateTime.now().millisecondsSinceEpoch;
      final items = List.generate(
        25,
        (i) => ParsedTransaction(
          id: 'imp_$i',
          dateMillis: baseMs - i * 60000,
          amount: Money.fromRupees(100 + i),
          isCredit: false,
          detectedKind: TransactionKind.expense,
          merchant: 'RapidMart $i',
          description: 'UPI RapidMart $i',
          category: 'Groceries',
          paymentMethod: PaymentMethod.upi,
          referenceId: 'UTR999000$i',
          source: ImportSource.csv,
          confidence: 0.9,
        ),
      );

      final imported = await repo.commitImport(wsId, '${wsId}_acc_bank', 'icici.csv', 'csv', items, null);
      expect(imported, 25);

      final (auditOk, auditCount) = await repo.verifyAuditIntegrity();
      expect(auditOk, isTrue, reason: 'Rapid imports within the same ms must keep SHA-256 chain strictly valid');
      expect(auditCount, greaterThanOrEqualTo(27));

      // Export & restore preserves merchant_learnings and import_batches
      final exported = await repo.exportDatabaseJson();
      await db.wipeAllData();
      expect(await repo.watchImportBatches().first, isEmpty);

      await repo.restoreDatabaseJson(exported);
      final batches = await repo.watchImportBatches().first;
      expect(batches.length, 1);
      expect(batches.single.importedCount, 25);
      final learnings = await repo.watchLearnedMappings().first;
      expect(learnings, isNotEmpty);
    });

    test('imported cash deposits move paise from cash to bank without income', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final workspace = await repo.initializeHousehold(
        ownerName: 'Meera',
        openingCash: Money.fromRupees(5000),
        bankName: 'Savings',
        openingBank: Money.fromRupees(10000),
        createFamily: false,
        loadSample: false,
      );
      final bank = '${workspace}_acc_bank';
      final now = DateTime.now().millisecondsSinceEpoch;
      final deposit = ParsedTransaction(
        id: 'deposit',
        dateMillis: now,
        amount: Money.fromRupees(1500),
        isCredit: true,
        detectedKind: TransactionKind.cashDeposit,
        merchant: 'Cash deposit',
        description: 'CASH DEPOSIT',
        category: 'Transfer',
        paymentMethod: PaymentMethod.cash,
        referenceId: '',
        source: ImportSource.csv,
        confidence: 1,
      );
      expect(await repo.commitImport(workspace, bank, 'bank.csv', 'csv', [deposit], null), 1);
      final accounts = (await repo.watchAccounts().first).map((account) =>
        LedgerAccountModel(id: account.id, workspaceId: account.workspaceId,
          name: account.name, type: AccountType.fromName(account.type))).toList();
      final entries = await repo.watchEntries().first;
      final summary = DoubleEntryEngine.summarize(
        accounts: accounts, entries: entries, periodStartMillis: 0, periodEndMillis: now,
      );
      expect(summary.cashInHand, Money.fromRupees(3500));
      expect(summary.bankAndUpi, Money.fromRupees(11500));
      expect(summary.periodIncome, Money.zero);
      expect(summary.periodExpense, Money.zero);
    });

    test('combined dashboard excludes another signed-in account’s cached workspace', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final first = await repo.createFamilyWorkspace('Authorized household', 'A');
      final second = await repo.createFamilyWorkspace('Other cached household', 'B');
      await db.customStatement(
        "update family_members set auth_user_id = ?, sync_state = 'SYNCED' where workspace_id = ?",
        ['user-a', first],
      );
      await db.customStatement(
        "update family_members set auth_user_id = ?, sync_state = 'SYNCED' where workspace_id = ?",
        ['user-b', second],
      );
      await repo.addExpense(
        workspaceId: second, amount: Money.fromRupees(400), fromAccountId: '${second}_acc_bank',
        category: 'Shopping', merchant: 'Other household payment', method: PaymentMethod.upi,
      );
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        supabaseProvider.overrideWithValue(_SignedInSyncService()),
      ]);
      addTearDown(container.dispose);
      container.listen(householdSnapshotProvider, (_, _) {});
      await Future.wait([
        container.read(workspacesProvider.future),
        container.read(membersProvider.future),
        container.read(accountsProvider.future),
        container.read(entriesProvider.future),
        container.read(rawJournalEntriesProvider.future),
      ]).timeout(const Duration(seconds: 5));
      container.read(combinedViewProvider.notifier).set(true);
      final snapshot = container.read(householdSnapshotProvider);
      expect(snapshot.availableWorkspaces.map((workspace) => workspace.id), [first]);
      expect(snapshot.accounts.every((account) => account.workspaceId == first), isTrue);
      expect(snapshot.entries.any((entry) => entry.workspaceId == second), isFalse);
    });

    test('monthly bills retain the original due day after a short month', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final workspace = await repo.initializeHousehold(
        ownerName: 'Meera', openingCash: Money.zero, bankName: 'Savings',
        openingBank: Money.zero, createFamily: false, loadSample: false,
      );
      await repo.addBill(workspace, 'Electricity', BillCategory.electricity,
          Money.fromRupees(800), 'MONTHLY', 'Utility', dueDate: DateTime(2026, 1, 31));
      final jan = (await repo.watchBills().first).single;
      await repo.toggleBillPaid(jan.id, true);
      await repo.toggleBillPaid(jan.id, true);
      final feb = (await repo.watchBills().first).singleWhere((bill) => !bill.isPaid);
      expect(DateTime.fromMillisecondsSinceEpoch(feb.dueDateMillis), DateTime(2026, 2, 28));
      await repo.toggleBillPaid(feb.id, true);
      final march = (await repo.watchBills().first).singleWhere((bill) => !bill.isPaid);
      expect(DateTime.fromMillisecondsSinceEpoch(march.dueDateMillis), DateTime(2026, 3, 31));
    });

    test('counting cash changes only the selected wallet and does not create income', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final workspace = await repo.initializeHousehold(
        ownerName: 'Meera', openingCash: Money.fromRupees(500), bankName: 'Savings',
        openingBank: Money.fromRupees(1000), createFamily: false, loadSample: false,
      );
      final wallet = '${workspace}_acc_cash';
      final expected = Money.fromRupees(500);
      final counted = Money.fromRupees(475);
      expect(await repo.reconcileCash(accountId: wallet, counted: counted, expected: expected),
          Money.fromRupees(-25));
      await expectLater(repo.reconcileCash(accountId: wallet, counted: counted, expected: expected),
          throwsStateError);
      final rows = await repo.watchEntries().first;
      final adjustment = rows.singleWhere((entry) => entry.kind == TransactionKind.cashAdjustment);
      expect(adjustment.lines, hasLength(2));
      expect(adjustment.totalDebits, adjustment.totalCredits);
      expect(adjustment.lines.singleWhere((line) => line.accountId == wallet).credit, Money.fromRupees(25));
    });

    test('linked refunds preserve privacy and cannot exceed the original payment', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final workspace = await repo.initializeHousehold(
        ownerName: 'Meera', openingCash: Money.zero, bankName: 'Savings',
        openingBank: Money.fromRupees(10000), createFamily: false, loadSample: false,
      );
      final member = (await repo.watchMembers().first).first;
      await repo.addExpense(
        workspaceId: workspace, fromAccountId: '${workspace}_acc_bank',
        amount: Money.fromRupees(1000), category: 'Shopping', merchant: 'Store',
        method: PaymentMethod.upi, memberId: member.id, visibility: VisibilityLevel.privateOnly,
      );
      final purchase = (await repo.watchEntries().first)
          .singleWhere((entry) => entry.kind == TransactionKind.expense);
      await repo.recordRefund(original: purchase, refundAmount: Money.fromRupees(400));
      await expectLater(
        repo.recordRefund(original: purchase, refundAmount: Money.fromRupees(601)),
        throwsStateError,
      );
      await expectLater(repo.reverseEntry(purchase), throwsStateError);
      await repo.recordRefund(original: purchase, refundAmount: Money.fromRupees(600));
      final refunds = (await db.select(db.journalEntries).get())
          .where((entry) => entry.kind == TransactionKind.refund.name).toList();
      expect(refunds, hasLength(2));
      expect(refunds.every((entry) => entry.visibility == VisibilityLevel.privateOnly.code &&
          entry.ownerMemberId == member.id && entry.linkedEntryId == purchase.id), isTrue);
    });

    test('statement running balances validate signed paise and expose consistent close', () {
      final valid = StatementParser.parseCsv(
        'Date,Narration,Debit,Credit,Balance\n'
        '01/05/2026,Purchase,100.01,,899.99\n'
        '02/05/2026,Refund,,20.02,920.01',
      );
      expect(valid.closingBalance?.amount, const Money(92001));
      expect(valid.closingBalance?.date, DateTime(2026, 5, 2));

      final mismatch = StatementParser.parseCsv(
        'Date,Narration,Debit,Credit,Balance\n'
        '01/05/2026,Purchase,100.01,,899.99\n'
        '02/05/2026,Refund,,20.02,921.00',
      );
      expect(mismatch.closingBalance, isNull);
      expect(mismatch.warnings.single, contains('running balances disagree'));
      expect(Money.parseOrNull('₹-1,23,456.78'), const Money(-12345678));
      expect(Money.parseOrNull('10.005'), const Money(1001));
      expect(Money.parseOrNull('1-00'), isNull);
    });

    test('undated OCR transactions need an explicit date before import', () {
      final result = StatementParser.parseOcrText('Google Pay\nPaid to Swiggy\n₹250\n31/02/2026');
      final item = result.items.single;
      expect(item.dateMillis, 0);
      expect(item.selected, isFalse);
      expect(item.uncertainFields, contains('date'));
    });

    test('splitPersonalVsShared subtracts refunds accurately', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final entries = [
        JournalEntryModel(
          id: 'e1',
          workspaceId: 'ws',
          timestampMillis: now,
          kind: TransactionKind.expense,
          title: 'Amazon',
          merchant: 'Amazon',
          lines: [
            JournalLineModel(id: 'e1d', entryId: 'e1', accountId: 'exp', debit: Money.fromRupees(2000), category: 'Shopping'),
            JournalLineModel(id: 'e1c', entryId: 'e1', accountId: 'bank', credit: Money.fromRupees(2000)),
          ],
        ),
        JournalEntryModel(
          id: 'r1',
          workspaceId: 'ws',
          timestampMillis: now + 1,
          kind: TransactionKind.refund,
          title: 'Refund: Amazon',
          merchant: 'Amazon',
          lines: [
            JournalLineModel(id: 'r1d', entryId: 'r1', accountId: 'bank', debit: Money.fromRupees(500), category: 'Shopping'),
            JournalLineModel(id: 'r1c', entryId: 'r1', accountId: 'exp', credit: Money.fromRupees(500)),
          ],
        ),
        JournalEntryModel(
          id: 'p1',
          workspaceId: 'ws',
          timestampMillis: now + 2,
          kind: TransactionKind.expense,
          title: 'Private Gift',
          merchant: 'Boutique',
          lines: [
            JournalLineModel(id: 'p1d', entryId: 'p1', accountId: 'exp', debit: Money.fromRupees(1000), category: 'Gifts & Charity'),
            JournalLineModel(id: 'p1c', entryId: 'p1', accountId: 'bank', credit: Money.fromRupees(1000)),
          ],
        ),
      ];
      final meta = {
        'e1': const PrivacyMeta(ownerMemberId: 'm1', visibility: VisibilityLevel.fullyShared),
        'r1': const PrivacyMeta(ownerMemberId: 'm1', visibility: VisibilityLevel.fullyShared),
        'p1': const PrivacyMeta(ownerMemberId: 'm1', visibility: VisibilityLevel.privateOnly),
      };
      final split = PrivacyProjectionEngine.splitPersonalVsShared(
        ownEntries: entries,
        entryMetaById: meta,
        periodStartMillis: now - 1000,
        periodEndMillis: now + 1000,
      );
      expect(split.personalTotal, Money.fromRupees(2500)); // 2000 - 500 + 1000
      expect(split.sharedTotal, Money.fromRupees(1500)); // 2000 - 500
    });

    test('Indexed reconcileDuplicates handles 10,000 existing entries quickly and accurately', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final existing = List.generate(
        10000,
        (i) => JournalEntryModel(
          id: 'ex_$i',
          workspaceId: 'ws',
          timestampMillis: now - i * 3600000,
          kind: TransactionKind.expense,
          title: 'Swiggy $i',
          merchant: 'Swiggy',
          referenceId: 'UTR${100000 + i}',
          lines: [
            JournalLineModel(id: 'd_$i', entryId: 'ex_$i', accountId: 'exp', debit: Money.fromRupees(250 + (i % 40)), category: 'Food & Dining'),
            JournalLineModel(id: 'c_$i', entryId: 'ex_$i', accountId: 'bank', credit: Money.fromRupees(250 + (i % 40))),
          ],
        ),
      );
      final candidates = List.generate(
        500,
        (i) => ParsedTransaction(
          id: 'cand_$i',
          dateMillis: now - i * 3600000,
          amount: Money.fromRupees(250 + (i % 40)),
          isCredit: false,
          detectedKind: TransactionKind.expense,
          merchant: 'Swiggy',
          description: 'Swiggy Order',
          category: 'Food & Dining',
          paymentMethod: PaymentMethod.upi,
          referenceId: i < 100 ? 'UTR${100000 + i}' : 'NEWREF$i',
          source: ImportSource.csv,
          confidence: 0.9,
        ),
      );

      final sw = Stopwatch()..start();
      final result = StatementParser.reconcileDuplicates(candidates, existing);
      sw.stop();

      // ignore: avoid_print
      print('DUP CHECK BENCHMARK [500 vs 10000]: ${sw.elapsedMilliseconds}ms');
      expect(result.take(100).every((r) => r.status == 'DUPLICATE_FLAGGED' && !r.selected), isTrue);
      expect(sw.elapsedMilliseconds, lessThan(500));
    });

    testWidgets('AlphaFinanceApp compiles and renders splash frame cleanly', (tester) async {
      final testDb = AppDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(testDb)],
          child: const AlphaFinanceApp(),
        ),
      );
      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.text('Alpha Finance'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 50));
      await testDb.close();
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('AuthScreen renders Sign In, Create Account toggle & Continue Offline cleanly', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AuthScreen(
              onAuthenticated: () {},
              onContinueOffline: () {},
            ),
          ),
        ),
      );
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Continue Offline (Local Only)'), findsOneWidget);
      expect(find.text('Confirm Password'), findsNothing);

      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Password'), findsOneWidget);
    });

    testWidgets('OnboardingScreen advances cleanly from Step 1 to Step 2', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(home: OnboardingScreen(onDone: () {})),
        ),
      );
      expect(find.text('Step 1 of 2'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.text('Launch Alpha Finance'), findsOneWidget);
    });

    test('FileSecurityValidator accepts Samsung HEIC/HEIF photos and rejects spoofed ftyp', () {
      final heic = Uint8List.fromList([
        0x00, 0x00, 0x00, 0x18,
        0x66, 0x74, 0x79, 0x70, // "ftyp"
        0x68, 0x65, 0x69, 0x63, // "heic"
      ]);
      expect(() => FileSecurityValidator.validateImage(heic), returnsNormally);

      final fakeFtyp = Uint8List.fromList([
        0x00, 0x00, 0x00, 0x18,
        0x66, 0x74, 0x79, 0x70,
        0x6D, 0x70, 0x34, 0x32, // "mp42" video, not image
      ]);
      expect(() => FileSecurityValidator.validateImage(fakeFtyp), throwsA(isA<FormatException>()));
    });

    test('StatementParser extracts amounts even when ML Kit Latin drops or garbles rupee symbol', () {
      const gpayDropped = 'Paid to Swiggy\nswiggy@okaxis\n450.00\nCompleted\n14 Dec 2026\nUPI transaction ID\n432198765432';
      final r1 = StatementParser.parseOcrText(gpayDropped);
      expect(r1.items.length, 1);
      expect(r1.items.single.amount, Money.fromRupees(450));
      expect(r1.items.single.merchant, 'Swiggy');

      const phonePeGarbled = 'PhonePe\nTransaction Successful\nPaid to DMart\n?1,250\nUTR: 412345678901\n18 Dec 2026';
      final r2 = StatementParser.parseOcrText(phonePeGarbled);
      expect(r2.items.length, 1);
      expect(r2.items.single.amount, Money.fromRupees(1250));
      expect(r2.items.single.merchant, 'DMart');

      const bareContext = 'Google Pay\nSent to Uber\n540\nCompleted';
      final r3 = StatementParser.parseOcrText(bareContext);
      expect(r3.items.length, 1);
      expect(r3.items.single.amount, Money.fromRupees(540));
    });
  });
}
