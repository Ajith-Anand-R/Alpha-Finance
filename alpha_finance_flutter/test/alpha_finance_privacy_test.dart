import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/core/privacy_engine.dart';
import 'package:alpha_finance/data/app_database.dart';
import 'package:alpha_finance/data/finance_repository.dart';
import 'package:alpha_finance/services/ai_service.dart';

void main() {
  group('Multi-User Household Privacy & Anti-Leakage Engine', () {
    const wsId = 'ws_fam_privacy';
    const ownerId = 'mem_owner';
    const adminId = 'mem_admin';
    const viewerId = 'mem_viewer';

    late List<LedgerAccountModel> accounts;
    late List<JournalEntryModel> entries;
    late Map<String, PrivacyMeta> accMeta;
    late Map<String, PrivacyMeta> entryMeta;
    late int nowMs;
    late int startMs;
    late int endMs;

    setUp(() {
      nowMs = DateTime.now().millisecondsSinceEpoch;
      startMs = nowMs - 86400000 * 15;
      endMs = nowMs + 86400000;

      accounts = [
        LedgerAccountModel(id: '${wsId}_bank', workspaceId: wsId, name: 'Joint HDFC', type: AccountType.bankSavings),
        LedgerAccountModel(id: '${wsId}_priv_bank', workspaceId: wsId, name: 'Secret Personal Vault', type: AccountType.bankSavings),
        LedgerAccountModel(id: '${wsId}_cash', workspaceId: wsId, name: 'Home Cash', type: AccountType.cashInHand, isDefaultCash: true),
        LedgerAccountModel(id: '${wsId}_exp_gro', workspaceId: wsId, name: 'Groceries', type: AccountType.expenseCategory),
        LedgerAccountModel(id: '${wsId}_exp_gif', workspaceId: wsId, name: 'Gifts', type: AccountType.expenseCategory),
        LedgerAccountModel(id: '${wsId}_exp_med', workspaceId: wsId, name: 'Healthcare', type: AccountType.expenseCategory),
        LedgerAccountModel(id: '${wsId}_inc_sal', workspaceId: wsId, name: 'Salary', type: AccountType.incomeCategory),
      ];

      accMeta = {
        '${wsId}_bank': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.fullyShared),
        '${wsId}_priv_bank': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.privateOnly),
        '${wsId}_cash': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.fullyShared),
      };

      JournalEntryModel exp(String id, String accId, String merchant, String cat, int rupees, {String ref = '', String notes = ''}) => JournalEntryModel(
            id: id,
            workspaceId: wsId,
            timestampMillis: nowMs,
            kind: TransactionKind.expense,
            title: merchant,
            merchant: merchant,
            paymentMethod: PaymentMethod.upi,
            referenceId: ref,
            notes: notes,
            memberId: ownerId,
            lines: [
              JournalLineModel(id: '${id}_dr', entryId: id, accountId: '${wsId}_exp_gro', debit: Money.fromRupees(rupees), category: cat, memberId: ownerId),
              JournalLineModel(id: '${id}_cr', entryId: id, accountId: accId, credit: Money.fromRupees(rupees), category: cat, memberId: ownerId),
            ],
          );

      entries = [
        JournalEntryModel(
          id: 'e_inc',
          workspaceId: wsId,
          timestampMillis: nowMs,
          kind: TransactionKind.income,
          title: 'Salary Credit',
          merchant: 'Employer Ltd',
          paymentMethod: PaymentMethod.neft,
          memberId: ownerId,
          lines: [
            JournalLineModel(id: 'e_inc_dr', entryId: 'e_inc', accountId: '${wsId}_bank', debit: Money.fromRupees(100000), category: 'Salary', memberId: ownerId),
            JournalLineModel(id: 'e_inc_cr', entryId: 'e_inc', accountId: '${wsId}_inc_sal', credit: Money.fromRupees(100000), category: 'Salary', memberId: ownerId),
          ],
        ),
        exp('e_shared', '${wsId}_bank', 'DMart Supermart', 'Groceries', 5000),
        exp('e_private', '${wsId}_bank', 'SecretAnniversaryGift', 'Gifts', 25000, ref: 'UTRSECRET999', notes: 'Surprise diamond ring'),
        exp('e_amount_only', '${wsId}_bank', 'ConfidentialClinic', 'Healthcare', 4000, ref: 'UTRMED123', notes: 'Private checkup'),
        exp('e_summary_only', '${wsId}_bank', 'HiddenSummaryVendor', 'Groceries', 3000),
        exp('e_selective', '${wsId}_bank', 'SharedWithViewerOnly', 'Gifts', 2000),
        exp('e_hidden_acc', '${wsId}_priv_bank', 'VaultPurchase', 'Gifts', 15000),
      ];

      entryMeta = {
        'e_inc': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.fullyShared),
        'e_shared': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.fullyShared),
        'e_private': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.privateOnly),
        'e_amount_only': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.amountOnly),
        'e_summary_only': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.summaryOnly),
        'e_selective': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.selective, sharedWithMemberIds: {viewerId}),
        'e_hidden_acc': const PrivacyMeta(ownerMemberId: ownerId, visibility: VisibilityLevel.fullyShared), // account itself is PRIVATE!
      };
    });

    test('Owner sees 100% of records and exact complete totals', () {
      final projected = PrivacyProjectionEngine.projectEntries(
        viewerMemberId: ownerId,
        entries: entries,
        entryMetaById: entryMeta,
        accountMetaById: accMeta,
        isPersonalWorkspace: false,
      );
      expect(projected.timelineEntries.length, 7);
      expect(projected.hiddenPrivateCount, 0);

      final summary = PrivacyProjectionEngine.summarizeAuthorized(
        viewerMemberId: ownerId,
        accounts: accounts,
        entries: entries,
        entryMetaById: entryMeta,
        accountMetaById: accMeta,
        isPersonalWorkspace: false,
        periodStartMillis: startMs,
        periodEndMillis: endMs,
      );
      expect(summary.periodExpense.paise, Money.fromRupees(5000 + 25000 + 4000 + 3000 + 2000 + 15000).paise);
    });

    test('Family ADMIN CANNOT see PRIVATE entry, PRIVATE account tx, or unshared SELECTIVE entry', () async {
      final projected = PrivacyProjectionEngine.projectEntries(
        viewerMemberId: adminId,
        entries: entries,
        entryMetaById: entryMeta,
        accountMetaById: accMeta,
        isPersonalWorkspace: false,
      );

      final ids = projected.timelineEntries.map((e) => e.id).toSet();
      expect(ids.contains('e_shared'), isTrue);
      expect(ids.contains('e_amount_only'), isTrue);
      expect(ids.contains('e_private'), isFalse); // blocked!
      expect(ids.contains('e_selective'), isFalse); // NOT shared with adminId!
      expect(ids.contains('e_hidden_acc'), isFalse); // touches PRIVATE account!
      expect(ids.contains('e_summary_only'), isFalse); // excluded from timeline!

      // Indirect aggregate check: ADMIN total = shared(5000) + amount_only(4000) + summary_only(3000) = 12000
      final adminSummary = PrivacyProjectionEngine.summarizeAuthorized(
        viewerMemberId: adminId,
        accounts: accounts,
        entries: entries,
        entryMetaById: entryMeta,
        accountMetaById: accMeta,
        isPersonalWorkspace: false,
        periodStartMillis: startMs,
        periodEndMillis: endMs,
      );
      expect(adminSummary.periodExpense.paise, Money.fromRupees(12000).paise);
      expect(adminSummary.expenseByCategory.containsKey('Gifts'), isFalse);

      // Anti-search-oracle: searching private/redacted merchants returns ZERO hits
      expect(PrivacyProjectionEngine.searchAuthorized(projected, 'SecretAnniversaryGift'), isEmpty);
      expect(PrivacyProjectionEngine.searchAuthorized(projected, 'ConfidentialClinic'), isEmpty);
      expect(PrivacyProjectionEngine.searchAuthorized(projected, 'HiddenSummaryVendor'), isEmpty);
      expect(PrivacyProjectionEngine.searchAuthorized(projected, 'VaultPurchase'), isEmpty);
      expect(PrivacyProjectionEngine.searchAuthorized(projected, 'UTRSECRET999'), isEmpty);
      expect(PrivacyProjectionEngine.searchAuthorized(projected, 'DMart').length, 1);

      // AI Assistant isolation: NEVER mentions hidden merchant names or private amounts
      final visibleAccounts = accounts.where((a) => (accMeta[a.id] ?? const PrivacyMeta(ownerMemberId: '')).canViewerAccess(adminId, isPersonalWorkspace: false)).toList();
      final report = AiIntelligenceService.analyze(accounts: visibleAccounts, entries: projected.aggregateEntries);
      final answer = await AiIntelligenceService.askAssistant(
        query: 'How much did we spend on Gifts and SecretAnniversaryGift?',
        workspaceName: 'Family',
        accounts: visibleAccounts,
        entries: projected.aggregateEntries,
        summary: adminSummary,
        report: report,
        memberNames: const {ownerId: 'Arjun', adminId: 'Priya'},
        investmentTotal: Money.zero,
      );
      expect(answer.contains('SecretAnniversaryGift'), isFalse);
      expect(answer.contains('ConfidentialClinic'), isFalse);
      expect(answer.contains('25,000'), isFalse);
      expect(answer.contains('15,000'), isFalse);
    });

    test('AMOUNT_ONLY scrubs merchant, category, notes, and UTR while keeping exact paise', () {
      final projected = PrivacyProjectionEngine.projectEntries(
        viewerMemberId: adminId,
        entries: entries,
        entryMetaById: entryMeta,
        accountMetaById: accMeta,
        isPersonalWorkspace: false,
      );
      final redacted = projected.timelineEntries.firstWhere((e) => e.id == 'e_amount_only');
      expect(redacted.amount.paise, Money.fromRupees(4000).paise);
      expect(redacted.merchant, 'Private Item');
      expect(redacted.title, 'Private Item');
      expect(redacted.primaryCategory, 'Private (Amount Only)');
      expect(redacted.notes, isEmpty);
      expect(redacted.referenceId, isEmpty);
    });

    test('SELECTIVE entry IS visible to explicitly listed viewerId', () {
      final projected = PrivacyProjectionEngine.projectEntries(
        viewerMemberId: viewerId,
        entries: entries,
        entryMetaById: entryMeta,
        accountMetaById: accMeta,
        isPersonalWorkspace: false,
      );
      expect(projected.timelineEntries.any((e) => e.id == 'e_selective'), isTrue);
      expect(projected.timelineEntries.any((e) => e.id == 'e_private'), isFalse);
    });

    test('splitPersonalVsShared separates complete personal vs shared household totals', () {
      final split = PrivacyProjectionEngine.splitPersonalVsShared(
        ownEntries: entries,
        entryMetaById: entryMeta,
        periodStartMillis: startMs,
        periodEndMillis: endMs,
      );
      // Personal = 5000+25000+4000+3000+2000+15000 = 54000; Shared (excl PRIVATE e_private 25000) = 29000
      expect(split.personalTotal.paise, Money.fromRupees(54000).paise);
      expect(split.sharedTotal.paise, Money.fromRupees(29000).paise);
    });

    test('Repository persists privacy metadata, preserves PRIVATE on edit, and hashes invite codes', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FinanceRepository(db);

      final pId = await repo.initializeHousehold(
        ownerName: 'Arjun',
        openingCash: Money.fromRupees(5000),
        bankName: 'HDFC',
        openingBank: Money.fromRupees(50000),
        createFamily: true,
        loadSample: false,
      );

      await repo.addExpense(
        workspaceId: pId,
        amount: Money.fromRupees(7777),
        fromAccountId: '${pId}_acc_bank',
        category: 'Gifts',
        merchant: 'SecretGiftShop',
        method: PaymentMethod.upi,
        ownerMemberId: 'mem_a',
        visibility: VisibilityLevel.privateOnly,
      );

      final savedRow = (await db.select(db.journalEntries).get()).firstWhere((r) => r.merchant == 'SecretGiftShop');
      expect(savedRow.visibility, 'PRIVATE');
      expect(savedRow.ownerMemberId, 'mem_a');

      // Editing entry MUST preserve PRIVATE visibility!
      final loaded = (await repo.watchEntries().first).firstWhere((e) => e.id == savedRow.id);
      await repo.updateEntry(
        original: loaded,
        newMerchant: 'SecretGiftShopUpdated',
        newCategory: 'Gifts',
        newAmount: Money.fromRupees(7800),
        newNotes: 'Updated note',
      );
      final afterEdit = await (db.select(db.journalEntries)..where((t) => t.id.equals(savedRow.id))).getSingle();
      expect(afterEdit.visibility, 'PRIVATE');
      expect(afterEdit.ownerMemberId, 'mem_a');

      // Invitation code MUST be hashed (never stored plaintext!) & revocable
      final plainCode = await repo.createInvitation(workspaceId: pId, emailOrLabel: 'spouse@example.com', role: WorkspaceRole.admin);
      expect(plainCode.startsWith('AF-'), isTrue);
      final invRow = (await db.select(db.workspaceInvitations).get()).single;
      expect(invRow.tokenHash.length, 64); // SHA-256 hex
      expect(invRow.tokenHash.contains(plainCode), isFalse);
      expect(invRow.status, 'PENDING');

      await repo.revokeInvitation(invRow.id);
      final revoked = await (db.select(db.workspaceInvitations)..where((t) => t.id.equals(invRow.id))).getSingle();
      expect(revoked.status, 'REVOKED');
    });
  });
}
