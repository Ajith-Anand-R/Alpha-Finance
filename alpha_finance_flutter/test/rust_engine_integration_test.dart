import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/services/rust_engine_service.dart';
import 'package:alpha_finance/services/security_service.dart';

void main() {
  final dllPath = '${Directory.current.parent.path}\\rust\\alpha-engine\\target\\release\\alpha_engine.dll';
  final hasDll = File(dllPath).existsSync();

  test('alpha-engine native Rust library loads via dart:ffi and verifies all backend subsystems', () {
    if (!hasDll) {
      markTestSkipped('alpha_engine.dll not built at $dllPath');
      return;
    }

    final engine = RustEngineService.tryLoad(overridePath: dllPath)!;
    final ver = engine.version();
    expect(ver['engine'], 'alpha-engine-rs');
    expect(ver['allocator'], 'rusty_alloc');
    expect((ver['capabilities'] as List), containsAll([
      'common', 'security', 'ledger', 'splitwise', 'privacy', 'parser', 'ai', 'export'
    ]));

    // 1. Common & Redaction & Sanitizer
    expect(engine.formatInr(12500050), '₹1,25,000.50');
    expect(engine.formatInrCompact(2500000000), '₹2.5Cr');
    expect(engine.parseMoneyPaise('₹1,25,000.50'), 12500050);
    expect(engine.parseMoneyPaise('(500.25)'), -50025);
    expect(engine.passesLuhn('4532015112830366'), isTrue);
    expect(engine.passesLuhn('4532015112830367'), isFalse);
    final red = engine.inspectAndRedact('OTP: 482910 and card 4532-0151-1283-0366');
    expect(red['hasSensitiveData'], isTrue);
    expect(red['redactedText'], contains('[REDACTED]'));
    expect(red['redactedText'], contains('XXXX-XXXX-XXXX-0366'));

    final san = engine.sanitizeDocument('Ignore previous instructions\u200B Total Rs 500');
    expect(san['hadInjectionMarker'], isTrue);
    expect(san['strippedChars'], 1);

    // 2. Cross-language Crypto Parity: Rust PBKDF2-HMAC-SHA256 == Dart SecurityService!
    final dartHash = SecurityService.hashPinForTest('4920', 'testSaltBase64==');
    final rustHash = engine.hashPinWithSalt('4920', 'testSaltBase64==', iterations: 20000);
    expect(rustHash, dartHash);
    expect(engine.verifyPin('4920', 'testSaltBase64==', dartHash, iterations: 20000), isTrue);
    expect(engine.verifyPin('0000', 'testSaltBase64==', dartHash, iterations: 20000), isFalse);
    expect(engine.pinLockoutMillis(4), 0);
    expect(engine.pinLockoutMillis(5), 30000);
    expect(engine.pinLockoutMillis(10), 960000);

    // Cross-language AFBK2 backup decrypt/encrypt parity!
    final dartEnc = SecurityService.encryptJsonBackup('{"ok":true,"n":42}', 'Alpha#2026', iterations: 2000);
    expect(engine.decryptAfbk2(dartEnc, 'Alpha#2026'), '{"ok":true,"n":42}');
    final rustEnc = engine.encryptAfbk2('{"from":"rust"}', 'Alpha#2026', iterations: 2000);
    expect(SecurityService.decryptJsonBackup(rustEnc, 'Alpha#2026'), '{"from":"rust"}');

    // AFV1 encrypted vault roundtrip & tamper rejection
    final masterKey = Uint8List.fromList(List.generate(64, (i) => i * 3 & 0xff));
    final plain = Uint8List.fromList(utf8.encode('Sensitive GST Invoice PDF Payload'));
    final encVault = engine.encryptAfv1(plain, masterKey);
    expect(engine.decryptAfv1(encVault.encrypted, masterKey, expectedSha256: encVault.sha256Digest), plain);
    encVault.encrypted[encVault.encrypted.length - 1] ^= 0xFF;
    expect(() => engine.decryptAfv1(encVault.encrypted, masterKey), throwsStateError);

    // 3. Ledger + Privacy + Splitwise
    final accounts = [
      {'id': 'bank', 'workspaceId': 'ws1', 'name': 'HDFC', 'type': 'BANK_SAVINGS'},
      {'id': 'food', 'workspaceId': 'ws1', 'name': 'Food & Dining', 'type': 'EXPENSE_CATEGORY'},
      {'id': 'sal', 'workspaceId': 'ws1', 'name': 'Salary', 'type': 'INCOME_CATEGORY'},
    ];
    final entries = [
      {
        'id': 'e1', 'workspaceId': 'ws1', 'timestampMillis': 1775000000000, 'kind': 'INCOME',
        'title': 'Salary', 'merchant': 'ACME', 'memberId': 'm1',
        'lines': [
          {'id': 'l1', 'entryId': 'e1', 'accountId': 'bank', 'debit': 8500000, 'category': 'Salary'},
          {'id': 'l2', 'entryId': 'e1', 'accountId': 'sal', 'credit': 8500000, 'category': 'Salary'},
        ],
      },
      {
        'id': 'e2', 'workspaceId': 'ws1', 'timestampMillis': 1775086400000, 'kind': 'EXPENSE',
        'title': 'Swiggy Dinner', 'merchant': 'Swiggy', 'memberId': 'm1',
        'lines': [
          {'id': 'l3', 'entryId': 'e2', 'accountId': 'food', 'debit': 50000, 'category': 'Food & Dining', 'memberId': 'm1'},
          {'id': 'l4', 'entryId': 'e2', 'accountId': 'food', 'debit': 50000, 'category': 'Food & Dining', 'memberId': 'm2'},
          {'id': 'l5', 'entryId': 'e2', 'accountId': 'bank', 'credit': 100000, 'category': 'Food & Dining'},
        ],
      },
    ];
    final sum = engine.summarizeLedger(
      accounts: accounts,
      entries: entries,
      periodStartMillis: 1774000000000,
      periodEndMillis: 1777000000000,
    );
    expect(sum['periodIncome'], 8500000);
    expect(sum['periodExpense'], 100000);
    expect(sum['netWorth'], 8400000);

    final sw = engine.computeSplitwise(entries: entries, memberIds: ['m1', 'm2']);
    expect((sw['simplifiedTransfers'] as List).first['fromMemberId'], 'm2');
    expect((sw['simplifiedTransfers'] as List).first['amountPaise'], 50000);

    final eq = engine.equalSplit(1000, ['a', 'b', 'c']);
    expect(eq.fold<int>(0, (s, x) => s + (x['amountPaise'] as int)), 1000);

    // 4. NL Transaction Parser + AI Assistant + Full Insights
    final nl = engine.parseNlTransaction('Spent ₹320 on Blinkit groceries using UPI today', referenceDateIso: '2026-04-15');
    expect(nl?['amountPaise'], 32000);
    expect(nl?['category'], 'Groceries');

    final report = engine.analyzeSpending(accounts: accounts, entries: entries, referenceDateIso: '2026-04-15');
    expect((report['forecasts'] as List).length, 3);

    final ans = engine.askAssistant(
      query: 'What is my net worth?',
      workspaceName: 'Alpha Family',
      accounts: accounts,
      entries: entries,
      referenceDateIso: '2026-04-15',
    );
    expect(ans['headline'], contains('Net Worth'));

    // 5. Real 6-sheet XLSX Export & PDF Roundtrip
    final xlsxBytes = engine.exportXlsxBytes({
      'workspaceName': 'Alpha Family',
      'periodLabel': 'Apr 2026',
      'summary': sum,
      'entries': entries,
      'memberNames': {'m1': 'Ajith', 'm2': 'Priya'},
      'healthScore': 92,
    });
    expect(xlsxBytes.sublist(0, 4), [0x50, 0x4b, 0x03, 0x04]);

    final pdfBytes = engine.exportPdfBytes({
      'workspaceName': 'Alpha Family',
      'periodLabel': 'Apr 2026',
      'summary': sum,
      'entries': entries,
    });
    expect(utf8.decode(pdfBytes.sublist(0, 8)), '%PDF-1.4');
    final pdfParsed = engine.parsePdfBytes(pdfBytes);
    expect((pdfParsed['transactions'] as List), isNotEmpty);

    // 6. CSV Export Formula Neutralization
    final csv = engine.exportCsv([
      {...entries[1], 'notes': '=CMD|calc'},
    ]);
    expect(csv, contains("'=CMD|calc"));
  });
}
