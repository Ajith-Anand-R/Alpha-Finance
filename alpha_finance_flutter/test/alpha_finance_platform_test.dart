import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/core/privacy_engine.dart';
import 'package:alpha_finance/core/splitwise_engine.dart';
import 'package:alpha_finance/data/app_database.dart';
import 'package:alpha_finance/data/finance_repository.dart';
import 'package:alpha_finance/services/export_service.dart';
import 'package:alpha_finance/services/vault_service.dart';

void main() {
  group('Splitwise Shared Expense & Debt Simplification Engine', () {
    test('Equal split conserves exact paise (₹100 / 3 = ₹33.34 + ₹33.33 + ₹33.33)', () {
      final shares = SplitwiseEngine.equalSplit(Money.fromRupees(100), ['a', 'b', 'c']);
      final sum = shares.fold<int>(0, (s, x) => s + x.amount.paise);
      expect(sum, 10000);
      expect(shares[0].amount.paise, 3334);
      expect(shares[1].amount.paise, 3333);
      expect(shares[2].amount.paise, 3333);
    });

    test('Percentage split conserves exact paise', () {
      final shares = SplitwiseEngine.percentageSplit(Money.fromRupees(1000), {'a': 50, 'b': 30, 'c': 20});
      expect(shares.fold<int>(0, (s, x) => s + x.amount.paise), 100000);
      expect(shares[0].amount.paise, 50000);
      expect(shares[1].amount.paise, 30000);
      expect(shares[2].amount.paise, 20000);
    });

    test('Simplifies multi-member bills & settles to zero in Drift SQLite', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final wsId = await repo.initializeHousehold(
        ownerName: 'Arjun',
        openingCash: Money.fromRupees(2000),
        bankName: 'HDFC',
        openingBank: Money.fromRupees(50000),
        createFamily: false,
        loadSample: false,
      );
      await repo.addMember(wsId, 'Priya', WorkspaceRole.editor, 'Spouse', Money.zero);
      await repo.addMember(wsId, 'Ramesh', WorkspaceRole.viewer, 'Father', Money.zero);
      final members = await repo.watchMembers().first;
      final a = members[0].id;
      final b = members[1].id;
      final c = members[2].id;

      // Arjun pays ₹3,000 dinner split equally (each owes ₹1,000 → Priya owes Arjun ₹1,000, Ramesh owes Arjun ₹1,000)
      await repo.addSplitExpense(
        workspaceId: wsId,
        fromAccountId: '${wsId}_acc_bank',
        merchant: 'Family Dinner',
        method: PaymentMethod.upi,
        ownerMemberId: a,
        splits: [
          (category: 'Food & Dining', amount: Money.fromRupees(1000), memberId: a),
          (category: 'Food & Dining', amount: Money.fromRupees(1000), memberId: b),
          (category: 'Food & Dining', amount: Money.fromRupees(1000), memberId: c),
        ],
      );

      var entries = await repo.watchEntries().first;
      var sw = SplitwiseEngine.compute(authorizedEntries: entries, memberIds: {a, b, c});
      expect(sw.netBalanceByMember[a]!.paise, Money.fromRupees(2000).paise);
      expect(sw.netBalanceByMember[b]!.paise, -Money.fromRupees(1000).paise);
      expect(sw.netBalanceByMember[c]!.paise, -Money.fromRupees(1000).paise);
      expect(sw.simplifiedTransfers.length, 2);

      // Priya & Ramesh settle up
      for (final tr in sw.simplifiedTransfers) {
        await repo.recordSplitwiseSettlement(
          workspaceId: wsId,
          fromAccountId: '${wsId}_acc_bank',
          fromMemberId: tr.fromMemberId,
          toMemberId: tr.toMemberId,
          amount: tr.amount,
          title: 'Settle Up',
        );
      }
      entries = await repo.watchEntries().first;
      sw = SplitwiseEngine.compute(authorizedEntries: entries, memberIds: {a, b, c});
      expect(sw.isAllSettled, isTrue);
    });
  });

  group('Zero-Knowledge Encrypted Digital Financial Vault', () {
    test('AFV1 encrypts/decrypts round-trip, rejects tampering & wrong key, blocks unsafe extensions', () async {
      final key = Uint8List.fromList(List<int>.generate(64, (i) => (i * 7 + 13) & 0xff));
      final wrongKey = Uint8List.fromList(List<int>.generate(64, (i) => (i * 3 + 1) & 0xff));
      VaultService.setTestMasterKey(key);
      addTearDown(() => VaultService.setTestMasterKey(null));

      final tempDir = await Directory.systemTemp.createTemp('af_vault_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      final plain = Uint8List.fromList(utf8.encode('Policy No: LIC-99887766 | Sum Assured: ₹50,00,000'));
      final blob = await VaultService.encryptAndStoreFile(
        sourceFileName: 'lic_policy.pdf',
        plainBytes: plain,
        overrideDir: tempDir,
      );

      // On-disk file MUST NOT contain plaintext!
      final diskBytes = await File(blob.filePath).readAsBytes();
      expect(utf8.decode(diskBytes, allowMalformed: true).contains('LIC-99887766'), isFalse);

      // Valid decrypt succeeds & verifies SHA-256
      final restored = await VaultService.readAndDecrypt(
        encryptedFilePath: blob.filePath,
        expectedSha256: blob.sha256Digest,
      );
      expect(restored, plain);

      // Wrong key MUST fail HMAC check
      expect(() => VaultService.decryptBytes(diskBytes, wrongKey), throwsA(isA<FormatException>()));

      // Flipping 1 byte in ciphertext MUST fail HMAC check
      final tampered = Uint8List.fromList(diskBytes);
      tampered[25] ^= 0xff;
      expect(() => VaultService.decryptBytes(tampered, key), throwsA(isA<FormatException>()));

      // Blocked file extensions & oversized files rejected
      expect(() => VaultService.validateUpload(fileName: 'malware.exe', byteLength: 100), throwsA(isA<FormatException>()));
      expect(() => VaultService.validateUpload(fileName: 'empty.pdf', byteLength: 0), throwsA(isA<FormatException>()));
      expect(() => VaultService.validateUpload(fileName: 'huge.pdf', byteLength: 30 * 1024 * 1024), throwsA(isA<FormatException>()));

      // Drift VaultDocuments defaults to PRIVATE!
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);
      final wsId = await repo.initializeHousehold(ownerName: 'Arjun', openingCash: Money.zero, bankName: 'HDFC', openingBank: Money.zero, createFamily: false, loadSample: false);
      await repo.addVaultDocument(
        workspaceId: wsId,
        title: 'LIC Jeevan Anand',
        originalFileName: 'lic_policy.pdf',
        category: VaultCategory.insurance.name,
        mimeType: 'application/pdf',
        encryptedFilePath: blob.filePath,
        fileSizeBytes: blob.originalSizeBytes,
        sha256Digest: blob.sha256Digest,
        ownerMemberId: 'mem_owner',
      );
      final docs = await repo.watchVaultDocuments().first;
      expect(docs.single.visibility, VisibilityLevel.privateOnly.code);
    });
  });

  group('Multi-Sheet Excel Workbook Export', () {
    test('Builds valid 6-sheet .xlsx workbook containing all pillars', () {
      final summary = FinancialSummary(
        totalAssets: Money.fromRupees(500000),
        totalLiabilities: Money.fromRupees(50000),
        netWorth: Money.fromRupees(450000),
        cashInHand: Money.fromRupees(12000),
        bankAndUpi: Money.fromRupees(238000),
        creditCardDue: Money.fromRupees(10000),
        loansDue: Money.fromRupees(40000),
        investmentLedger: Money.fromRupees(250000),
        periodIncome: Money.fromRupees(120000),
        periodExpense: Money.fromRupees(45000),
        netSavings: Money.fromRupees(75000),
        savingsRatePercent: 62.5,
        expenseByCategory: {'Groceries': Money.fromRupees(15000)},
        expenseByMember: {'m1': Money.fromRupees(45000)},
        expenseByMerchant: {'DMart': Money.fromRupees(15000)},
      );

      final bytes = ExportService.buildExcelBytes(
        workspaceName: 'Family Household',
        summary: summary,
        entries: const [],
        memberNames: const {'m1': 'Arjun', 'm2': 'Priya'},
        investments: [
          ExportInvestmentRow(
            name: 'Nifty 50 Index',
            type: 'Mutual Fund',
            quantity: 100,
            costTotal: Money.fromRupees(15000),
            currentTotal: Money.fromRupees(18500),
          ),
        ],
        splitwise: SplitwiseSummary(
          netBalanceByMember: {'m1': Money.fromRupees(1000), 'm2': -Money.fromRupees(1000)},
          simplifiedTransfers: [
            SettlementTransfer(fromMemberId: 'm2', toMemberId: 'm1', amount: Money.fromRupees(1000)),
          ],
          totalSharedSpend: Money.fromRupees(2000),
          sharedEntryCount: 1,
        ),
        healthScore: 84,
      );

      final decoded = Excel.decodeBytes(bytes);
      for (final sheet in ['Summary', 'Transactions', 'Categories', 'Members', 'Investments', 'Settlements']) {
        expect(decoded.tables.containsKey(sheet), isTrue, reason: 'Missing sheet: $sheet');
      }
      expect(decoded.tables['Investments']!.rows.length, 2);
      expect(decoded.tables['Settlements']!.rows.length, 2);
    });
  });
}
