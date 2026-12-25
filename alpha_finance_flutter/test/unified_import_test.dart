import 'dart:io';
import 'dart:convert';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:alpha_finance/data/app_database.dart';
import 'package:alpha_finance/data/finance_repository.dart';
import 'package:alpha_finance/data/repositories/bill_breakdown_repository.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/nl_tx_parser.dart';
import 'package:alpha_finance/domain/models/bill_models.dart';
import 'package:alpha_finance/services/vault_service.dart';
import 'package:alpha_finance/services/import_draft_store.dart';
import 'package:alpha_finance/ui/screens/receipt_history_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/services/ocr_service.dart';
import 'package:alpha_finance/services/pdf_import_service.dart';
import 'package:alpha_finance/services/statement_parser.dart';

class _PageOcr extends OcrService {
  @override
  Future<String> recognizeImageFile(String filePath) async =>
      'Google Pay\n18 Dec 2026\nPaid to Saravana Stores\n₹250.00\nUPI transaction ID: 123456789012';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Original documents and receipt items survive verified backup and draft recovery', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = FinanceRepository(db);
    final directory = await Directory.systemTemp.createTemp('finance-import-test-');
    VaultService.setTestMasterKey(Uint8List.fromList(List.generate(64, (i) => i)));
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(paths, (_) async => directory.path);
    try {
      final wid = await repo.initializeHousehold(ownerName: 'Test', openingCash: Money.zero,
        bankName: 'Bank', openingBank: Money.zero, createFamily: false, loadSample: false);
      final member = (await db.select(db.familyMembers).get()).first;
      final entry = await repo.addExpense(workspaceId: wid, amount: const Money(12800),
        fromAccountId: '${wid}_acc_bank', category: 'Groceries', merchant: 'Saravana Stores',
        method: PaymentMethod.upi, timestampMillis: DateTime(2026,12,18).millisecondsSinceEpoch,
        ownerMemberId: member.id);
      final bill = BillBreakdown(billType: BillType.grocery, merchant: 'Saravana Stores',
        components: [const BillComponent(name: 'Milk', category: 'Groceries',
          quantity: 2, unitPrice: Money(6400), amount: Money(12800))],
        subtotal: const Money(12800), grandTotal: const Money(12800));
      final bytes = Uint8List.fromList('Milk 2 x 64.00 = 128.00'.codeUnits);
      final blob = await VaultService.encryptAndStoreFile(sourceFileName: 'receipt.txt',
        plainBytes: bytes, overrideDir: directory);
      final doc = await repo.addVaultDocument(workspaceId: wid, title: 'Receipt',
        originalFileName: 'receipt.txt', category: 'receipt', mimeType: 'text/plain',
        encryptedFilePath: blob.filePath, fileSizeBytes: bytes.length,
        sha256Digest: blob.sha256Digest, ownerMemberId: member.id);
      final count = (await db.select(db.journalEntries).get()).length;
      await repo.attachReceiptToPayment(entryId: entry, workspaceId: wid, breakdown: bill,
        ownerIds: {member.id}, documentId: doc);
      expect((await db.select(db.journalEntries).get()).length, count);
      final draft = ImportDraftStore(db);
      final parsed = ParsedTransaction(id: 'draft', dateMillis: 1, amount: const Money(12800),
        isCredit: false, detectedKind: TransactionKind.expense, merchant: bill.merchant,
        description: 'Receipt', category: 'Groceries', paymentMethod: PaymentMethod.upi,
        source: ImportSource.billPhoto, confidence: 0.8, billBreakdown: bill);
      await draft.save('test/$wid', ImportDraft([parsed], {'draft':doc}, [], 'Receipt', 'photo'));
      expect((await draft.load('test/$wid'))!.items.single.billBreakdown!.items.single.quantity, 2);
      final backup = await repo.exportDatabaseJson();
      final broken = Map<String,dynamic>.from(jsonDecode(backup) as Map);
      (broken['vault_documents'] as List).first['content'] = base64Encode([1,2,3]);
      await expectLater(repo.restoreDatabaseJson(jsonEncode(broken)), throwsFormatException);
      expect((await db.select(db.journalEntries).get()).length, count);
      await repo.restoreDatabaseJson(backup);
      final restored = (await db.select(db.vaultDocuments).get()).single;
      expect(await VaultService.readAndDecrypt(encryptedFilePath: restored.encryptedFilePath,
        expectedSha256: restored.sha256Digest), bytes);
      expect((await db.select(db.receiptBreakdowns).get()).single.grandTotalPaise, 12800);
      expect((await db.customSelect('SELECT * FROM import_document_links').get()).length, 1);
    } finally {
      await db.close();
      VaultService.setTestMasterKey(null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(paths,null);
      await directory.delete(recursive: true);
    }
  });

  test('Google Pay multiline transactions preserve direction, amount and dates', () {
    final result = StatementParser.parseExtractedPdfText('''
Google Pay
01 Jun 2026 to 31 Dec 2026
18 Dec 2026
Paid to Saravana Stores
₹1,250.50
UPI transaction ID: 123456789012
19 Dec 2026
Received from Arun
₹500
UPI transaction ID: 123456789013
20 Dec 2026
Paid to Failed Shop
₹100
Payment failed
''');
    expect(result.items.length, 3);
    expect(result.items[0].amount.paise, 125050);
    expect(result.items[0].dateMillis, DateTime(2026, 12, 18).millisecondsSinceEpoch);
    expect(result.items[1].isCredit, true);
    expect(result.items[1].amount.paise, 50000);
    expect(result.items[2].selected, false);
  });

  test('PDF service renders a page with no text and closes the native session', () async {
    const channel = MethodChannel('test.finance.pdf');
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'open': return {'id': 'test-session', 'pageCount': 1};
          case 'page':
            return (call.arguments as Map)['render'] == true
              ? {'image': Uint8List.fromList([1, 2, 3])} : {'text': ''};
          case 'close': return null;
        }
        throw PlatformException(code: 'unexpected');
      });
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(paths, (_) async => '.');
    try {
      final result = await PdfImportService(_PageOcr(), channel: channel).read(
        Uint8List.fromList('%PDF-1.4\n'.codeUnits),
        requestPassword: (_) async => null, onProgress: (_, _) {});
      expect(result.items.single.amount.paise, 25000);
      expect(calls, ['open', 'page', 'page', 'close']);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(paths, null);
    }
  });

  test('Garbled PDF text triggers OCR fallback and reports page accounting', () async {
    expect(PdfImportService.needsOcrFallback('\uFFFD\uFFFD\uFFFD\uE001\uE002\uE003' * 10), true);
    expect(PdfImportService.needsOcrFallback('18 Dec 2026 Paid to Saravana Stores ₹250.00'), false);
    const channel = MethodChannel('test.finance.pdf.garbled');
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'open': return {'id': 'garbled-session', 'pageCount': 1};
          case 'page':
            return (call.arguments as Map)['render'] == true
              ? {'image': Uint8List.fromList([1, 2, 3])}
              : {'text': '\uFFFD\uE001\uE002' * 20};
          case 'close': return null;
        }
        throw PlatformException(code: 'unexpected');
      });
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(paths, (_) async => '.');
    try {
      final result = await PdfImportService(_PageOcr(), channel: channel).read(
        Uint8List.fromList('%PDF-1.4\n'.codeUnits),
        requestPassword: (_) async => null,
        onProgress: (_, _) {},
      );
      expect(result.items.single.amount.paise, 25000);
      expect(calls, ['open', 'page', 'page', 'close']);
      expect(result.warnings.any((w) => w.contains('1 OCR')), true);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(paths, null);
    }
  });

  test('Google Pay handles month-first dates, dropped rupee sign, page footers and pending payments', () {
    final result = StatementParser.parseExtractedPdfText('''
Google Pay
Page 1 of 6
Dec 18, 2026
Paid to Saravana Stores
1,250.50
Page 2 of 6
Dec 19, 2026
Paid to Pending Vendor
₹300.00
Processing
''');
    expect(result.items.length, 2);
    expect(result.items[0].amount.paise, 125050);
    expect(result.items[0].dateMillis, DateTime(2026, 12, 18).millisecondsSinceEpoch);
    expect(result.items[0].uncertainFields.contains('amount'), true);
    expect(result.items[1].status, 'PENDING_PAYMENT');
    expect(result.items[1].selected, false);
  });

  test('Idempotent commitImport, receipt breakdown sync invariant, and unit-safe price history', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = FinanceRepository(db);
    final breakdowns = BillBreakdownRepository(db);
    try {
      final wid = await repo.initializeHousehold(
        ownerName: 'Test',
        openingCash: Money.zero,
        bankName: 'Bank',
        openingBank: Money.zero,
        createFamily: false,
        loadSample: false,
      );
      final member = (await db.select(db.familyMembers).get()).first;
      final item = ParsedTransaction(
        id: 'grocery-1',
        dateMillis: DateTime(2026, 12, 18).millisecondsSinceEpoch,
        amount: const Money(12800),
        isCredit: false,
        detectedKind: TransactionKind.expense,
        merchant: 'Saravana Stores',
        description: 'Grocery receipt',
        category: 'Groceries',
        paymentMethod: PaymentMethod.upi,
        source: ImportSource.billPhoto,
        confidence: 0.9,
        billBreakdown: const BillBreakdown(
          billType: BillType.grocery,
          merchant: 'Saravana Stores',
          components: [
            BillComponent(
              name: 'Rice',
              category: 'Groceries',
              quantity: 1,
              unit: 'kg',
              unitPrice: Money(6400),
              amount: Money(6400),
            ),
            BillComponent(
              name: 'Rice',
              category: 'Groceries',
              quantity: 500,
              unit: 'g',
              unitPrice: Money(6400),
              amount: Money(6400),
            ),
          ],
          subtotal: Money(12800),
          grandTotal: Money(12800),
        ),
      );
      // Committing twice with the same commitId must create only ONE entry.
      final first = await repo.commitImport(
        wid,
        '${wid}_acc_bank',
        'Saravana Receipt',
        'bill_photo',
        [item],
        member.id,
        commitId: 'commit-abc',
      );
      final second = await repo.commitImport(
        wid,
        '${wid}_acc_bank',
        'Saravana Receipt',
        'bill_photo',
        [item],
        member.id,
        commitId: 'commit-abc',
      );
      expect(first, 1);
      expect(second, 1);
      final entries = await db.select(db.journalEntries).get();
      expect(entries.length, 1);

      final entryRow = entries.single;
      // Saving a mismatched breakdown total must fail instead of breaking sync.
      await expectLater(
        breakdowns.saveBreakdown(
          entryRow.id,
          const BillBreakdown(
            billType: BillType.grocery,
            merchant: 'Saravana Stores',
            components: [],
            grandTotal: Money(99900),
          ),
        ),
        throwsStateError,
      );

      // Editing the entry amount must keep receiptBreakdowns.grandTotalPaise aligned.
      final lines = await db.select(db.journalLines).get();
      final model = JournalEntryModel(
        id: entryRow.id,
        workspaceId: wid,
        timestampMillis: entryRow.timestampMillis,
        kind: TransactionKind.expense,
        title: entryRow.title,
        merchant: entryRow.merchant,
        paymentMethod: PaymentMethod.upi,
        memberId: member.id,
        lines: lines
            .map((l) => JournalLineModel(
                  id: l.id,
                  entryId: l.entryId,
                  accountId: l.accountId,
                  debit: Money(l.debitPaise),
                  credit: Money(l.creditPaise),
                  category: l.category,
                  memo: l.memo,
                  memberId: l.memberId,
                ))
            .toList(),
      );
      await repo.updateEntry(
        original: model,
        newMerchant: 'Saravana Stores',
        newCategory: 'Groceries',
        newAmount: const Money(13000),
        newNotes: 'Updated total',
      );
      final updatedBreakdown = await breakdowns.getBreakdown(entryRow.id);
      expect(updatedBreakdown!.grandTotal.paise, 13000);

      // Price comparison keeps differing units separate (kg vs g).
      final points = ReceiptHistoryScreen.buildPriceHistory(
        [model],
        {entryRow.id: updatedBreakdown},
        query: 'rice',
      );
      expect(points.map((p) => p.comparisonKey).toSet().length, 2);
    } finally {
      await db.close();
    }
  });

  test('Intelligent NL assistant parses shorthand entries, tasks, and guards questions', () {
    final now = DateTime(2026, 12, 26);

    final snacks = NaturalLanguageTxParser.parseTaskOrNull(
      'snacks today 120 from gpay',
      referenceDate: now,
    )!;
    expect(snacks.taskKind, AssistantTaskKind.transaction);
    expect(snacks.transaction!.kind, TransactionKind.expense);
    expect(snacks.transaction!.amount.paise, 12000);
    expect(snacks.transaction!.merchant, 'Snacks');
    expect(snacks.transaction!.category, 'Food & Dining');
    expect(snacks.transaction!.paymentMethod, PaymentMethod.upi);
    expect(snacks.transaction!.accountHint, 'gpay');

    final chai = NaturalLanguageTxParser.parseOrNull('chai 20 cash', referenceDate: now)!;
    expect(chai.amount.paise, 2000);
    expect(chai.merchant, 'Chai');
    expect(chai.category, 'Food & Dining');
    expect(chai.paymentMethod, PaymentMethod.cash);

    final saravana = NaturalLanguageTxParser.parseOrNull(
      'saravana stores 1250 yesterday gpay',
      referenceDate: now,
    )!;
    expect(saravana.amount.paise, 125000);
    expect(saravana.category, 'Groceries');
    expect(saravana.date.day, 25);

    final budget = NaturalLanguageTxParser.parseTaskOrNull('set grocery budget 8000', referenceDate: now)!;
    expect(budget.taskKind, AssistantTaskKind.setBudget);
    expect(budget.category, 'Groceries');
    expect(budget.amount!.paise, 800000);

    final goal = NaturalLanguageTxParser.parseTaskOrNull('add goal laptop 60000', referenceDate: now)!;
    expect(goal.taskKind, AssistantTaskKind.addGoal);
    expect(goal.name, 'Laptop');
    expect(goal.amount!.paise, 6000000);

    final bill = NaturalLanguageTxParser.parseTaskOrNull('remind electricity bill 1500', referenceDate: now)!;
    expect(bill.taskKind, AssistantTaskKind.addBill);
    expect(bill.name, 'Electricity');
    expect(bill.amount!.paise, 150000);

    // Questions must NEVER turn into transaction drafts
    expect(NaturalLanguageTxParser.parseTaskOrNull('how much did I spend today?', referenceDate: now), isNull);
    expect(NaturalLanguageTxParser.parseTaskOrNull('last time milk price', referenceDate: now), isNull);
    expect(NaturalLanguageTxParser.parseTaskOrNull('my budgets', referenceDate: now), isNull);
    expect(NaturalLanguageTxParser.parseTaskOrNull('unpaid bills', referenceDate: now), isNull);
  });

  test('Assistant chat history persists scoped by user/workspace and clears on wipe', () async {
    final db = AppDatabase(NativeDatabase.memory());
    try {
      await db.customStatement(
        'INSERT INTO assistant_messages(scope,is_user,text,created_at) VALUES(?,?,?,?)',
        ['userA/ws1', 1, 'snacks today 120 from gpay', 1],
      );
      await db.customStatement(
        'INSERT INTO assistant_messages(scope,is_user,text,created_at) VALUES(?,?,?,?)',
        ['userB/ws1', 1, 'private message', 2],
      );
      final rowsA = await db.customSelect(
        'SELECT text FROM assistant_messages WHERE scope=? ORDER BY id ASC',
        variables: [Variable('userA/ws1')],
      ).get();
      expect(rowsA.map((r) => r.read<String>('text')).toList(), ['snacks today 120 from gpay']);
      await db.wipeAllData();
      final remaining = await db.customSelect('SELECT COUNT(*) AS cnt FROM assistant_messages').getSingle();
      expect(remaining.read<int>('cnt'), 0);
    } finally {
      await db.close();
    }
  });
}
