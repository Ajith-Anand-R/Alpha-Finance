import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../core/domain.dart';
import '../core/double_entry_engine.dart';
import '../core/money.dart';
import '../core/privacy_engine.dart';
import '../core/sensitive_data_guard.dart';
import '../services/ai_service.dart';
import '../services/rust_engine_service.dart';
import '../services/statement_parser.dart';
import '../services/vault_service.dart';
import '../domain/models/bill_models.dart';
import 'app_database.dart';
import 'repositories/bill_breakdown_repository.dart';

class FinanceRepository {
  final AppDatabase db;
  static const _uuid = Uuid();

  FinanceRepository(this.db);

  Stream<List<Workspace>> watchWorkspaces() => db.select(db.workspaces).watch();
  Stream<List<FamilyMember>> watchMembers() => (db.select(db.familyMembers)..where((m) => m.isActive.equals(true))).watch();
  Stream<List<Account>> watchAccounts() => (db.select(db.accounts)..where((a) => a.isActive.equals(true))).watch();
  Stream<List<Budget>> watchBudgets() => db.select(db.budgets).watch();
  Stream<List<SavingsGoal>> watchGoals() => db.select(db.savingsGoals).watch();
  Stream<List<BillsDebt>> watchBills() => (db.select(db.billsDebts)..orderBy([(t) => OrderingTerm.asc(t.isPaid), (t) => OrderingTerm.asc(t.dueDateMillis)])).watch();
  Stream<List<Investment>> watchInvestments() => db.select(db.investments).watch();
  Stream<List<ImportBatche>> watchImportBatches() => (db.select(db.importBatches)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  Stream<List<WorkspaceInvitation>> watchInvitations() => (db.select(db.workspaceInvitations)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  Stream<List<VaultDocument>> watchVaultDocuments() => (db.select(db.vaultDocuments)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<String> addVaultDocument({
    required String workspaceId,
    required String title,
    required String originalFileName,
    required String category,
    required String mimeType,
    required String encryptedFilePath,
    required int fileSizeBytes,
    required String sha256Digest,
    String? linkedEntryId,
    int? expiryDateMillis,
    String notes = '',
    String ownerMemberId = '',
    VisibilityLevel visibility = VisibilityLevel.privateOnly,
    Set<String> sharedWithMemberIds = const {},
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final documentId = 'vdoc_${_uuid.v4().substring(0, 12)}';
    await db.into(db.vaultDocuments).insert(VaultDocumentsCompanion.insert(
          id: documentId,
          workspaceId: workspaceId,
          title: title.trim(),
          originalFileName: originalFileName,
          category: category,
          mimeType: mimeType,
          encryptedFilePath: encryptedFilePath,
          fileSizeBytes: fileSizeBytes,
          sha256Digest: sha256Digest,
          linkedEntryId: Value(linkedEntryId),
          expiryDateMillis: Value(expiryDateMillis),
          notes: Value(SensitiveDataGuard.redact(notes)),
          ownerMemberId: Value(ownerMemberId),
          visibility: Value(visibility.code),
          sharedWithCsv: Value(sharedWithMemberIds.join(',')),
          createdAt: now,
          updatedAt: now,
        ));
    return documentId;
  }

  Future<void> updateVaultDocumentPrivacy({
    required String id,
    required VisibilityLevel visibility,
    Set<String> sharedWithMemberIds = const {},
  }) =>
      (db.update(db.vaultDocuments)..where((d) => d.id.equals(id))).write(VaultDocumentsCompanion(
            visibility: Value(visibility.code),
            sharedWithCsv: Value(sharedWithMemberIds.join(',')),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ));

  Future<void> deleteVaultDocument(String id) =>
      (db.delete(db.vaultDocuments)..where((d) => d.id.equals(id))).go();

  /// Records a balanced Splitwise settlement transfer between two household members.
  Future<void> recordSplitwiseSettlement({
    required String workspaceId,
    required String fromAccountId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    required String title,
  }) async {
    final id = _uuid.v4();
    final entry = JournalEntryModel(
      id: id,
      workspaceId: workspaceId,
      timestampMillis: DateTime.now().millisecondsSinceEpoch,
      kind: TransactionKind.transfer,
      title: title,
      merchant: 'Splitwise Settlement',
      paymentMethod: PaymentMethod.upi,
      tags: const ['splitwise_settlement'],
      memberId: fromMemberId,
      reconciliationStatus: 'RECONCILED',
      lines: [
        JournalLineModel(id: '${id}_dr', entryId: id, accountId: fromAccountId, debit: amount, category: 'Settlement', memo: title, memberId: toMemberId),
        JournalLineModel(id: '${id}_cr', entryId: id, accountId: fromAccountId, credit: amount, category: 'Settlement', memo: title, memberId: fromMemberId),
      ],
    );
    await _saveBalanced(entry, 'SETTLED', 'Settled ${amount.formatIndian()} ($title)', ownerMemberId: fromMemberId);
  }

  Future<void> updateEntryPrivacy({
    required String entryId,
    required VisibilityLevel visibility,
    Set<String> sharedWithMemberIds = const {},
  }) =>
      (db.update(db.journalEntries)..where((e) => e.id.equals(entryId) | e.linkedEntryId.equals(entryId))).write(JournalEntriesCompanion(
            visibility: Value(visibility.code),
            sharedWithCsv: Value(sharedWithMemberIds.join(',')),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
            syncState: const Value('PENDING_UPLOAD'),
          ));

  Future<void> updateAccountPrivacy({
    required String accountId,
    required VisibilityLevel visibility,
    Set<String> sharedWithMemberIds = const {},
  }) =>
      (db.update(db.accounts)..where((a) => a.id.equals(accountId))).write(AccountsCompanion(
            visibility: Value(visibility.code),
            sharedWithCsv: Value(sharedWithMemberIds.join(',')),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
            syncState: const Value('PENDING_UPLOAD'),
          ));

  Future<void> updateInvestmentPrivacy({
    required String investmentId,
    required VisibilityLevel visibility,
    Set<String> sharedWithMemberIds = const {},
  }) =>
      (db.update(db.investments)..where((i) => i.id.equals(investmentId))).write(InvestmentsCompanion(
            visibility: Value(visibility.code),
            sharedWithCsv: Value(sharedWithMemberIds.join(',')),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ));

  /// Generates a cryptographically random 80-bit invite code (shown ONCE, full
  /// code matches server-side SHA-256 redemption RPC `accept_workspace_invitation`),
  /// storing only its SHA-256 hash in the database.
  Future<String> createInvitation({
    required String workspaceId,
    required String emailOrLabel,
    required WorkspaceRole role,
    int validDays = 7,
  }) async {
    final rng = Random.secure();
    final bytes = List<int>.generate(8, (_) => rng.nextInt(256));
    final code = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
    final hash = sha256.convert(utf8.encode('af_inv:$code')).toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.into(db.workspaceInvitations).insert(WorkspaceInvitationsCompanion.insert(
          id: 'inv_${_uuid.v4().substring(0, 8)}',
          workspaceId: workspaceId,
          invitedEmailOrLabel: emailOrLabel.trim(),
          role: role.name,
          tokenHash: hash,
          expiresAtMillis: now + validDays * 86400000,
          createdAt: now,
        ));
    return 'AF-${code.substring(0, 4)}-${code.substring(4, 8)}-${code.substring(8, 12)}-${code.substring(12, 16)}';
  }

  Future<void> revokeInvitation(String id) =>
      (db.update(db.workspaceInvitations)..where((t) => t.id.equals(id))).write(const WorkspaceInvitationsCompanion(status: Value('REVOKED')));

  Stream<Map<String, String>> watchLearnedMappings() => db.select(db.merchantLearnings).watch().map(
        (rows) => {for (final r in rows) r.normalizedMerchant: r.category},
      );

  Stream<List<JournalEntryModel>> watchEntries() {
    return (db.select(db.journalEntries)
          ..where((e) => e.isDeleted.equals(false))
          ..orderBy([(e) => OrderingTerm.desc(e.timestampMillis)]))
        .watch()
        .asyncMap((entries) async {
      if (entries.isEmpty) return <JournalEntryModel>[];
      final entryIds = entries.map((e) => e.id).toList();
      final byEntry = <String, List<JournalLineModel>>{};
      // Batch IN clause in chunks of 400 to stay well under SQLite variable limit (999)
      for (var i = 0; i < entryIds.length; i += 400) {
        final chunk = entryIds.sublist(i, (i + 400).clamp(0, entryIds.length));
        final lines = await (db.select(db.journalLines)..where((l) => l.entryId.isIn(chunk))).get();
        for (final l in lines) {
          byEntry.putIfAbsent(l.entryId, () => []).add(JournalLineModel(
                id: l.id,
                entryId: l.entryId,
                accountId: l.accountId,
                debit: Money(l.debitPaise),
                credit: Money(l.creditPaise),
                category: l.category,
                memo: l.memo,
                memberId: l.memberId,
              ));
        }
      }
      return entries
          .map((e) => JournalEntryModel(
                id: e.id,
                workspaceId: e.workspaceId,
                timestampMillis: e.timestampMillis,
                kind: TransactionKind.fromName(e.kind),
                title: e.title,
                merchant: e.merchant,
                paymentMethod: PaymentMethod.fromName(e.paymentMethod),
                referenceId: e.referenceId,
                notes: e.notes,
                tags: e.tagsCsv.split(',').where((t) => t.isNotEmpty).toList(),
                memberId: e.memberId,
                importSource: e.importSource,
                reconciliationStatus: e.reconciliationStatus,
                confidenceScore: e.confidenceScore,
                linkedEntryId: e.linkedEntryId,
                isDeleted: e.isDeleted,
                lines: byEntry[e.id] ?? [],
              ))
          .where((e) => e.lines.isNotEmpty)
          .toList();
    });
  }

  Stream<List<AuditLog>> watchAuditForEntry(String entryId) => (db.select(db.auditLogs)
        ..where((a) => a.entryId.equals(entryId))
        ..orderBy([(a) => OrderingTerm.desc(a.timestampMillis)]))
      .watch();

  Future<String> createFamilyWorkspace(String name, String ownerName) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'ws_fam_${_uuid.v4().substring(0, 8)}';
    await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
          id: id,
          name: name.trim().isEmpty ? 'Family Household' : name.trim(),
          type: 'FAMILY',
          createdAt: now,
          updatedAt: now,
          syncState: const Value('PENDING_UPLOAD'),
        ));
    await _seedAccounts(id, 'Joint Family Account');
    await addMember(id, ownerName.isEmpty ? 'Owner' : ownerName, WorkspaceRole.owner, 'Owner', Money.zero);
    return id;
  }

  Future<void> addAccount({
    required String workspaceId,
    required String name,
    required AccountType type,
    required String institution,
    required String lastFourDigits,
    required Money creditLimit,
    String ownerMemberId = '',
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
  }) async {
    final safeLast4 = lastFourDigits.replaceAll(RegExp(r'\D'), '');
    final clipped = safeLast4.length > 4 ? safeLast4.substring(safeLast4.length - 4) : safeLast4;
    await db.into(db.accounts).insert(AccountsCompanion.insert(
          id: '${workspaceId}_acc_${_uuid.v4().substring(0, 8)}',
          workspaceId: workspaceId,
          name: name.trim(),
          type: type.name,
          institution: Value(institution.trim()),
          lastFourDigits: Value(clipped),
          creditLimitPaise: Value(creditLimit.paise),
          isDefaultCash: Value(type == AccountType.cashInHand),
          ownerMemberId: Value(ownerMemberId),
          visibility: Value(visibility.code),
          sharedWithCsv: Value(sharedWithMemberIds.join(',')),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          syncState: const Value('PENDING_UPLOAD'),
        ));
  }

  Future<String> initializeHousehold({
    required String ownerName,
    required Money openingCash,
    required String bankName,
    required Money openingBank,
    required bool createFamily,
    required bool loadSample,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    // UUID-namespaced IDs prevent cross-tenant primary key collisions during cloud sync!
    final pId = 'ws_p_${_uuid.v4().substring(0, 12)}';
    final selfMemId = 'mem_${_uuid.v4().substring(0, 12)}';
    await db.into(db.workspaces).insertOnConflictUpdate(WorkspacesCompanion.insert(
          id: pId, name: 'Personal', type: 'PERSONAL', createdAt: now, updatedAt: now,
        ));
    await db.into(db.familyMembers).insertOnConflictUpdate(FamilyMembersCompanion.insert(
          id: selfMemId, workspaceId: pId, name: ownerName.isEmpty ? 'Me' : ownerName, role: 'owner', relationship: const Value('Self'), updatedAt: now,
        ));
    await _seedAccounts(pId, bankName.isEmpty ? 'HDFC Savings' : bankName);

    if (openingCash.isPositive) {
      await recordOpeningBalance(pId, '${pId}_acc_cash', AccountGroup.asset, openingCash, 'Opening Cash in Hand');
    }
    if (openingBank.isPositive) {
      await recordOpeningBalance(pId, '${pId}_acc_bank', AccountGroup.asset, openingBank, 'Opening Bank Balance');
    }

    if (createFamily || loadSample) {
      final fId = 'ws_f_${_uuid.v4().substring(0, 12)}';
      final famOwnerId = 'mem_${_uuid.v4().substring(0, 12)}';
      await db.into(db.workspaces).insertOnConflictUpdate(WorkspacesCompanion.insert(
            id: fId, name: 'Family Household', type: 'FAMILY', createdAt: now, updatedAt: now,
          ));
      await _seedAccounts(fId, 'Joint Family Bank');
      await db.into(db.familyMembers).insertOnConflictUpdate(FamilyMembersCompanion.insert(
            id: famOwnerId, workspaceId: fId, name: ownerName.isEmpty ? 'Me' : ownerName, role: 'owner', relationship: const Value('Owner'), updatedAt: now,
          ));
      if (loadSample) {
        await _seedSampleHousehold(pId, fId);
      }
    }
    return pId;
  }

  Future<void> _seedAccounts(String wsId, String primaryBank) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final base = [
      AccountsCompanion.insert(id: '${wsId}_acc_cash', workspaceId: wsId, name: 'Cash in Hand', type: AccountType.cashInHand.name, institution: const Value('Physical Cash'), isDefaultCash: const Value(true), updatedAt: now),
      AccountsCompanion.insert(id: '${wsId}_acc_bank', workspaceId: wsId, name: primaryBank, type: AccountType.bankSavings.name, institution: Value(primaryBank), lastFourDigits: const Value('4821'), updatedAt: now),
      AccountsCompanion.insert(id: '${wsId}_acc_upi', workspaceId: wsId, name: 'UPI / Wallet', type: AccountType.upiWallet.name, updatedAt: now),
      AccountsCompanion.insert(id: '${wsId}_acc_cc', workspaceId: wsId, name: 'Credit Card', type: AccountType.creditCard.name, lastFourDigits: const Value('9012'), creditLimitPaise: const Value(15000000), updatedAt: now),
      AccountsCompanion.insert(id: '${wsId}_acc_loan', workspaceId: wsId, name: 'Loans / EMIs', type: AccountType.loan.name, updatedAt: now),
      AccountsCompanion.insert(id: '${wsId}_acc_inv', workspaceId: wsId, name: 'Investments', type: AccountType.investment.name, updatedAt: now),
      AccountsCompanion.insert(id: '${wsId}_acc_equity', workspaceId: wsId, name: 'Opening Equity', type: AccountType.openingEquity.name, updatedAt: now),
    ];
    for (final c in StandardCategories.expense) {
      base.add(AccountsCompanion.insert(id: _catAccId(wsId, c, false), workspaceId: wsId, name: c, type: AccountType.expenseCategory.name, updatedAt: now));
    }
    for (final c in StandardCategories.income) {
      base.add(AccountsCompanion.insert(id: _catAccId(wsId, c, true), workspaceId: wsId, name: c, type: AccountType.incomeCategory.name, updatedAt: now));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.accounts, base));
  }

  String _catAccId(String wsId, String category, bool isIncome) {
    final slug = category.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return '${wsId}_${isIncome ? "inc" : "exp"}_$slug';
  }

  Future<String> _ensureCatAccount(String wsId, String category, bool isIncome) async {
    final id = _catAccId(wsId, category, isIncome);
    final existing = await (db.select(db.accounts)..where((a) => a.id.equals(id))).getSingleOrNull();
    if (existing == null) {
      await db.into(db.accounts).insert(AccountsCompanion.insert(
            id: id,
            workspaceId: wsId,
            name: category,
            type: isIncome ? AccountType.incomeCategory.name : AccountType.expenseCategory.name,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ));
    }
    return id;
  }

  Future<void> _saveBalanced(
    JournalEntryModel entry,
    String action,
    String summary, {
    String? ownerMemberId,
    VisibilityLevel? visibility,
    Set<String>? sharedWithMemberIds,
  }) async {
    DoubleEntryEngine.validate(entry);
    // Validate postings in the bundled Rust engine when available. Desktop
    // development and unsupported platforms retain the Dart validator.
    final engine = RustEngineService.tryLoad();
    if (engine != null) {
      engine.call('validate_entry', {
        'entry': {
          'id': entry.id,
          'workspaceId': entry.workspaceId,
          'timestampMillis': entry.timestampMillis,
          'kind': entry.kind.name,
          'title': entry.title,
          'lines': [
            for (final line in entry.lines)
              {
                'id': line.id,
                'entryId': line.entryId,
                'accountId': line.accountId,
                'debit': line.debit.paise,
                'credit': line.credit.paise,
              },
          ],
        },
      });
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final fp = DoubleEntryEngine.fingerprint(
      timestampMillis: entry.timestampMillis,
      amount: entry.amount,
      merchant: entry.merchant,
      referenceId: entry.referenceId,
    );
    await db.transaction(() async {
      // Preserve existing privacy metadata on edits when caller doesn't override it
      final existing = await (db.select(db.journalEntries)..where((e) => e.id.equals(entry.id))).getSingleOrNull();
      final effectiveOwner = ownerMemberId ?? existing?.ownerMemberId ?? entry.memberId ?? '';
      final effectiveVisibility = visibility?.code ?? existing?.visibility ?? VisibilityLevel.fullyShared.code;
      final effectiveSharedCsv = sharedWithMemberIds != null ? sharedWithMemberIds.join(',') : (existing?.sharedWithCsv ?? '');
      await db.into(db.journalEntries).insertOnConflictUpdate(JournalEntriesCompanion.insert(
            id: entry.id,
            workspaceId: entry.workspaceId,
            timestampMillis: entry.timestampMillis,
            kind: entry.kind.name,
            title: entry.title,
            merchant: Value(entry.merchant),
            paymentMethod: Value(entry.paymentMethod.name),
            referenceId: Value(entry.referenceId),
            notes: Value(SensitiveDataGuard.redact(entry.notes)),
            tagsCsv: Value(entry.tags.join(',')),
            memberId: Value(entry.memberId),
            importSource: Value(entry.importSource),
            reconciliationStatus: Value(entry.reconciliationStatus),
            confidenceScore: Value(entry.confidenceScore),
            linkedEntryId: Value(entry.linkedEntryId),
            contentFingerprint: Value(fp),
            ownerMemberId: Value(effectiveOwner),
            visibility: Value(effectiveVisibility),
            sharedWithCsv: Value(effectiveSharedCsv),
            isDeleted: Value(entry.isDeleted),
            updatedAt: now,
            syncState: const Value('PENDING_UPLOAD'),
          ));
      await (db.delete(db.journalLines)..where((l) => l.entryId.equals(entry.id))).go();
      for (final l in entry.lines) {
        await db.into(db.journalLines).insert(JournalLinesCompanion.insert(
              id: l.id,
              entryId: entry.id,
              accountId: l.accountId,
              debitPaise: Value(l.debit.paise),
              creditPaise: Value(l.credit.paise),
              category: Value(l.category),
              memo: Value(l.memo),
              memberId: Value(l.memberId),
            ));
      }
      final prevRow = await (db.select(db.auditLogs)
            ..orderBy([(t) => OrderingTerm.desc(t.timestampMillis)])
            ..limit(1))
          .getSingleOrNull();
      final prev = prevRow?.recordHash ?? DoubleEntryEngine.genesisHash;
      final auditTs = (prevRow != null && now <= prevRow.timestampMillis)
          ? prevRow.timestampMillis + 1
          : now;
      final hash = DoubleEntryEngine.computeAuditHash(
        previousHash: prev,
        entryId: entry.id,
        action: action,
        actorMemberId: entry.memberId ?? 'self',
        summary: summary,
        timestampMillis: auditTs,
      );
      await db.into(db.auditLogs).insert(AuditLogsCompanion.insert(
            id: _uuid.v4(),
            workspaceId: entry.workspaceId,
            entryId: entry.id,
            action: action,
            actorMemberId: entry.memberId ?? 'self',
            summary: summary,
            timestampMillis: auditTs,
            previousHash: prev,
            recordHash: hash,
          ));
    });
  }

  Future<void> recordOpeningBalance(String wsId, String accountId, AccountGroup group, Money amount, String title) async {
    final id = _uuid.v4();
    final eqId = '${wsId}_acc_equity';
    final drId = group == AccountGroup.asset ? accountId : eqId;
    final crId = group == AccountGroup.asset ? eqId : accountId;
    final entry = JournalEntryModel(
      id: id,
      workspaceId: wsId,
      timestampMillis: DateTime.now().millisecondsSinceEpoch,
      kind: TransactionKind.openingBalance,
      title: title,
      merchant: 'Opening Balance',
      paymentMethod: PaymentMethod.other,
      reconciliationStatus: 'RECONCILED',
      lines: [
        JournalLineModel(id: '${id}_dr', entryId: id, accountId: drId, debit: amount, category: 'Opening Balance'),
        JournalLineModel(id: '${id}_cr', entryId: id, accountId: crId, credit: amount, category: 'Opening Balance'),
      ],
    );
    await _saveBalanced(entry, 'CREATED', 'Opening balance ${amount.formatIndian()}');
  }

  Future<Money> reconcileCash({
    required String accountId,
    required Money counted,
    required Money expected,
    String? memberId,
  }) async {
    if (counted.isNegative) throw ArgumentError('Counted cash cannot be negative.');
    return db.transaction(() async {
      final account = await (db.select(db.accounts)
        ..where((row) => row.id.equals(accountId) & row.isActive.equals(true))).getSingleOrNull();
      if (account == null || AccountType.fromName(account.type) != AccountType.cashInHand) {
        throw StateError('Choose an active cash wallet.');
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final postings = await (db.select(db.journalLines).join([
        innerJoin(db.journalEntries, db.journalEntries.id.equalsExp(db.journalLines.entryId)),
      ])..where(db.journalLines.accountId.equals(accountId) &
          db.journalEntries.isDeleted.equals(false) &
          db.journalEntries.timestampMillis.isSmallerOrEqualValue(now))).get();
      final recorded = Money(postings.fold<int>(0, (total, row) {
        final line = row.readTable(db.journalLines);
        return total + line.debitPaise - line.creditPaise;
      }));
      if (recorded != expected) throw StateError('The wallet changed. Reopen reconciliation to review the new balance.');
      final difference = counted - recorded;
      if (difference.isZero) return difference;
      final equity = '${account.workspaceId}_acc_equity';
      final id = _uuid.v4();
      final amount = difference.abs();
      await _saveBalanced(
        JournalEntryModel(
          id: id, workspaceId: account.workspaceId, timestampMillis: now,
          kind: TransactionKind.cashAdjustment, title: 'Cash count: ${account.name}',
          merchant: 'Cash Reconciliation', paymentMethod: PaymentMethod.cash, memberId: memberId,
          notes: 'Counted ${counted.formatIndian()} against ${recorded.formatIndian()}',
          reconciliationStatus: 'RECONCILED',
          lines: [
            JournalLineModel(id: '${id}_dr', entryId: id,
              accountId: difference.isPositive ? accountId : equity,
              debit: amount, category: 'Cash Reconciliation', memberId: memberId),
            JournalLineModel(id: '${id}_cr', entryId: id,
              accountId: difference.isPositive ? equity : accountId,
              credit: amount, category: 'Cash Reconciliation', memberId: memberId),
          ],
        ),
        'RECONCILED', 'Cash count adjustment ${difference.formatIndian(showSign: true)}',
        ownerMemberId: account.ownerMemberId.isEmpty ? memberId : account.ownerMemberId,
        visibility: VisibilityLevel.fromCode(account.visibility),
        sharedWithMemberIds: account.sharedWithCsv.split(',').where((id) => id.isNotEmpty).toSet(),
      );
      return difference;
    });
  }

  Future<String> addExpense({
    required String workspaceId,
    required Money amount,
    required String fromAccountId,
    required String category,
    required String merchant,
    required PaymentMethod method,
    int? timestampMillis,
    String referenceId = '',
    String notes = '',
    List<String> tags = const [],
    String? memberId,
    String importSource = 'manual',
    double confidence = 1.0,
    String? ownerMemberId,
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
  }) async {
    final expAccId = await _ensureCatAccount(workspaceId, category, false);
    final id = _uuid.v4();
    final entry = JournalEntryModel(
      id: id,
      workspaceId: workspaceId,
      timestampMillis: timestampMillis ?? DateTime.now().millisecondsSinceEpoch,
      kind: TransactionKind.expense,
      title: merchant,
      merchant: merchant,
      paymentMethod: method,
      referenceId: referenceId,
      notes: notes,
      tags: tags,
      memberId: memberId,
      importSource: importSource,
      confidenceScore: confidence,
      lines: [
        JournalLineModel(id: '${id}_dr', entryId: id, accountId: expAccId, debit: amount, category: category, memo: merchant, memberId: memberId),
        JournalLineModel(id: '${id}_cr', entryId: id, accountId: fromAccountId, credit: amount, category: category, memo: merchant, memberId: memberId),
      ],
    );
    await _saveBalanced(
      entry,
      'CREATED',
      'Expense ${amount.formatIndian()} at $merchant [$category]',
      ownerMemberId: ownerMemberId ?? memberId,
      visibility: visibility,
      sharedWithMemberIds: sharedWithMemberIds,
    );
    final key = AiCategorizer.normalizeKey(merchant);
    if (key.length >= 3) {
      await db.into(db.merchantLearnings).insertOnConflictUpdate(MerchantLearningsCompanion.insert(
            normalizedMerchant: key, category: category, updatedAt: DateTime.now().millisecondsSinceEpoch,
          ));
    }
    return id;
  }

  Future<void> addIncome({
    required String workspaceId,
    required Money amount,
    required String toAccountId,
    required String category,
    required String source,
    required PaymentMethod method,
    int? timestampMillis,
    String referenceId = '',
    String notes = '',
    String? memberId,
    String importSource = 'manual',
    String? ownerMemberId,
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
  }) async {
    final incAccId = await _ensureCatAccount(workspaceId, category, true);
    final id = _uuid.v4();
    final entry = JournalEntryModel(
      id: id,
      workspaceId: workspaceId,
      timestampMillis: timestampMillis ?? DateTime.now().millisecondsSinceEpoch,
      kind: TransactionKind.income,
      title: source,
      merchant: source,
      paymentMethod: method,
      referenceId: referenceId,
      notes: notes,
      memberId: memberId,
      importSource: importSource,
      lines: [
        JournalLineModel(id: '${id}_dr', entryId: id, accountId: toAccountId, debit: amount, category: category, memo: source, memberId: memberId),
        JournalLineModel(id: '${id}_cr', entryId: id, accountId: incAccId, credit: amount, category: category, memo: source, memberId: memberId),
      ],
    );
    await _saveBalanced(
      entry,
      'CREATED',
      'Income ${amount.formatIndian()} from $source [$category]',
      ownerMemberId: ownerMemberId ?? memberId,
      visibility: visibility,
      sharedWithMemberIds: sharedWithMemberIds,
    );
  }

  Future<void> addTransfer({
    required String workspaceId,
    required Money amount,
    required String fromAccountId,
    required String toAccountId,
    required TransactionKind kind,
    required String title,
    PaymentMethod method = PaymentMethod.upi,
    int? timestampMillis,
    String notes = '',
    String referenceId = '',
    String importSource = 'manual',
    String? memberId,
    String? ownerMemberId,
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
  }) async {
    if (!amount.isPositive || fromAccountId == toAccountId) {
      throw ArgumentError('A transfer needs a positive amount and two different accounts.');
    }
    final accounts = await (db.select(db.accounts)..where((account) =>
        account.workspaceId.equals(workspaceId) & account.isActive.equals(true) &
        account.id.isIn([fromAccountId, toAccountId]))).get();
    if (accounts.length != 2) throw StateError('Both transfer accounts must be active in this workspace.');
    final id = _uuid.v4();
    final entry = JournalEntryModel(
      id: id,
      workspaceId: workspaceId,
      timestampMillis: timestampMillis ?? DateTime.now().millisecondsSinceEpoch,
      kind: kind,
      title: title,
      merchant: kind.displayName,
      paymentMethod: method,
      notes: notes,
      referenceId: referenceId,
      importSource: importSource,
      memberId: memberId,
      reconciliationStatus: 'RECONCILED',
      lines: [
        JournalLineModel(id: '${id}_dr', entryId: id, accountId: toAccountId, debit: amount, category: kind.displayName, memo: title, memberId: memberId),
        JournalLineModel(id: '${id}_cr', entryId: id, accountId: fromAccountId, credit: amount, category: kind.displayName, memo: title, memberId: memberId),
      ],
    );
    await _saveBalanced(
      entry,
      'CREATED',
      '${kind.displayName} ${amount.formatIndian()}',
      ownerMemberId: ownerMemberId ?? memberId,
      visibility: visibility,
      sharedWithMemberIds: sharedWithMemberIds,
    );
  }

  Future<void> reverseEntry(JournalEntryModel original) async {
    await db.transaction(() async {
      final stored = await (db.select(db.journalEntries)
        ..where((row) => row.id.equals(original.id) & row.isDeleted.equals(false)))
          .getSingleOrNull();
      if (stored == null || stored.kind == TransactionKind.reversal.name) {
        throw StateError('Only an active original posting can be reversed.');
      }
      final linked = await (db.select(db.journalEntries)
        ..where((row) => row.linkedEntryId.equals(stored.id) & row.isDeleted.equals(false))
        ..limit(1)).getSingleOrNull();
      if (linked != null) throw StateError('Resolve the existing refund or reversal before reversing this posting.');
      final sourceLines = await (db.select(db.journalLines)
        ..where((line) => line.entryId.equals(stored.id))).get();
      final id = _uuid.v4();
      final reversal = JournalEntryModel(
        id: id, workspaceId: stored.workspaceId,
        timestampMillis: DateTime.now().millisecondsSinceEpoch,
        kind: TransactionKind.reversal, title: 'Reversal: ${stored.title}', merchant: stored.merchant,
        paymentMethod: original.paymentMethod, linkedEntryId: stored.id, memberId: stored.memberId,
        reconciliationStatus: 'RECONCILED',
        lines: [
          for (final line in sourceLines)
            JournalLineModel(
              id: '${id}_${line.id}', entryId: id, accountId: line.accountId,
              debit: Money(line.creditPaise), credit: Money(line.debitPaise),
              category: line.category, memo: 'Reversal', memberId: line.memberId,
            ),
        ],
      );
      await _saveBalanced(
        reversal, 'REVERSED', 'Reversed ${stored.title}',
        ownerMemberId: stored.ownerMemberId, visibility: VisibilityLevel.fromCode(stored.visibility),
        sharedWithMemberIds: stored.sharedWithCsv.split(',').where((id) => id.isNotEmpty).toSet(),
      );
    });
  }

  Future<String> addSplitExpense({
    required String workspaceId,
    required String fromAccountId,
    required String merchant,
    required PaymentMethod method,
    required List<({String category, Money amount, String? memberId})> splits,
    int? timestampMillis,
    String referenceId = '',
    String notes = '',
    String importSource = 'manual',
    double confidence = 1.0,
    String? ownerMemberId,
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
  }) async {
    if (splits.length < 2) throw ArgumentError('Split expense requires at least 2 parts.');
    final id = _uuid.v4();
    var total = 0;
    final debitLines = <JournalLineModel>[];
    for (var i = 0; i < splits.length; i++) {
      final s = splits[i];
      if (!s.amount.isPositive) throw ArgumentError('All split amounts must be positive.');
      final accId = await _ensureCatAccount(workspaceId, s.category, false);
      total += s.amount.paise;
      debitLines.add(JournalLineModel(
        id: '${id}_dr_$i',
        entryId: id,
        accountId: accId,
        debit: s.amount,
        category: s.category,
        memo: merchant,
        memberId: s.memberId,
      ));
    }
    final creditLine = JournalLineModel(
      id: '${id}_cr',
      entryId: id,
      accountId: fromAccountId,
      credit: Money(total),
      category: splits.first.category,
      memo: merchant,
    );
    final entry = JournalEntryModel(
      id: id,
      workspaceId: workspaceId,
      timestampMillis: timestampMillis ?? DateTime.now().millisecondsSinceEpoch,
      kind: TransactionKind.expense,
      title: merchant,
      merchant: merchant,
      paymentMethod: method,
      referenceId: referenceId,
      notes: notes,
      memberId: ownerMemberId,
      importSource: importSource,
      confidenceScore: confidence,
      lines: [...debitLines, creditLine],
    );
    await _saveBalanced(
      entry,
      'SPLIT',
      'Split ${Money(total).formatIndian()} across ${splits.length} lines at $merchant',
      ownerMemberId: ownerMemberId,
      visibility: visibility,
      sharedWithMemberIds: sharedWithMemberIds,
    );
    return id;
  }

  Future<void> recordRefund({
    required JournalEntryModel original,
    required Money refundAmount,
  }) async {
    if (!refundAmount.isPositive || original.kind != TransactionKind.expense) {
      throw ArgumentError('A refund needs a positive amount and an original expense.');
    }
    await db.transaction(() async {
      final stored = await (db.select(db.journalEntries)
        ..where((row) => row.id.equals(original.id) & row.isDeleted.equals(false)))
          .getSingleOrNull();
      if (stored == null) throw StateError('The original expense is unavailable.');

      final purchaseLines = await (db.select(db.journalLines)
        ..where((line) => line.entryId.equals(stored.id))).get();
      final fundingLines = purchaseLines.where((line) => line.creditPaise > 0).toList();
      if (fundingLines.length != 1) {
        throw StateError('Select a purchase with a single payment account.');
      }
      final priorRefunds = await (db.select(db.journalEntries)
        ..where((row) => row.linkedEntryId.equals(stored.id) &
            row.kind.equals(TransactionKind.refund.name) & row.isDeleted.equals(false))).get();
      final priorIds = priorRefunds.map((row) => row.id).toList();
      final refundedLines = priorIds.isEmpty ? <JournalLine>[] :
          await (db.select(db.journalLines)
            ..where((line) => line.entryId.isIn(priorIds) & line.creditPaise.isBiggerThanValue(0))).get();
      final remaining = <(String, String, String?), int>{};
      for (final line in purchaseLines.where((line) => line.debitPaise > 0)) {
        final key = (line.accountId, line.category, line.memberId);
        remaining.update(key, (value) => value + line.debitPaise, ifAbsent: () => line.debitPaise);
      }
      for (final line in refundedLines) {
        final key = (line.accountId, line.category, line.memberId);
        if (remaining.containsKey(key)) {
          remaining[key] = remaining[key]! - line.creditPaise;
        }
      }
      final alreadyRefunded = refundedLines.fold<int>(0, (total, line) => total + line.creditPaise);
      if (refundAmount.paise + alreadyRefunded > fundingLines.single.creditPaise) {
        throw StateError('Refund exceeds the remaining purchase amount.');
      }

      final id = _uuid.v4();
      final lines = <JournalLineModel>[
        JournalLineModel(
          id: '${id}_dr', entryId: id, accountId: fundingLines.single.accountId,
          debit: refundAmount, memo: 'Refund', memberId: stored.memberId,
        ),
      ];
      var unallocated = refundAmount.paise;
      for (final allocation in remaining.entries) {
        final available = allocation.value;
        if (available <= 0 || unallocated == 0) continue;
        final paise = available < unallocated ? available : unallocated;
        final (accountId, category, memberId) = allocation.key;
        lines.add(JournalLineModel(
          id: '${id}_cr_${lines.length}', entryId: id, accountId: accountId,
          credit: Money(paise), category: category, memo: 'Refund', memberId: memberId,
        ));
        unallocated -= paise;
      }
      if (unallocated != 0) throw StateError('Could not allocate refund to the purchase.');
      final refund = JournalEntryModel(
        id: id, workspaceId: stored.workspaceId,
        timestampMillis: DateTime.now().millisecondsSinceEpoch,
        kind: TransactionKind.refund, title: 'Refund: ${stored.title}', merchant: stored.merchant,
        paymentMethod: original.paymentMethod, linkedEntryId: stored.id, memberId: stored.memberId,
        reconciliationStatus: 'RECONCILED', lines: lines,
      );
      await _saveBalanced(
        refund, 'REFUND', 'Refund ${refundAmount.formatIndian()} for ${stored.title}',
        ownerMemberId: stored.ownerMemberId,
        visibility: VisibilityLevel.fromCode(stored.visibility),
        sharedWithMemberIds: stored.sharedWithCsv.split(',').where((id) => id.isNotEmpty).toSet(),
      );
    });
  }

  Future<void> updateEntry({
    required JournalEntryModel original,
    required String newMerchant,
    required String newCategory,
    required Money newAmount,
    required String newNotes,
  }) async {
    if (!newAmount.isPositive) return;
    final isInc = original.kind == TransactionKind.income;
    List<JournalLineModel> updatedLines = original.lines;
    if ((original.kind == TransactionKind.expense || original.kind == TransactionKind.income) && !original.isSplit) {
      final catAccId = await _ensureCatAccount(original.workspaceId, newCategory, isInc);
      final counterId = (isInc
              ? original.lines.where((l) => l.debit.isPositive).firstOrNull?.accountId
              : original.lines.where((l) => l.credit.isPositive).firstOrNull?.accountId) ??
          catAccId;
      updatedLines = isInc
          ? [
              JournalLineModel(id: '${original.id}_dr', entryId: original.id, accountId: counterId, debit: newAmount, category: newCategory, memo: newMerchant, memberId: original.memberId),
              JournalLineModel(id: '${original.id}_cr', entryId: original.id, accountId: catAccId, credit: newAmount, category: newCategory, memo: newMerchant, memberId: original.memberId),
            ]
          : [
              JournalLineModel(id: '${original.id}_dr', entryId: original.id, accountId: catAccId, debit: newAmount, category: newCategory, memo: newMerchant, memberId: original.memberId),
              JournalLineModel(id: '${original.id}_cr', entryId: original.id, accountId: counterId, credit: newAmount, category: newCategory, memo: newMerchant, memberId: original.memberId),
            ];
    }
    final updated = JournalEntryModel(
      id: original.id,
      workspaceId: original.workspaceId,
      timestampMillis: original.timestampMillis,
      kind: original.kind,
      title: newMerchant,
      merchant: newMerchant,
      paymentMethod: original.paymentMethod,
      referenceId: original.referenceId,
      notes: newNotes,
      tags: original.tags,
      memberId: original.memberId,
      importSource: original.importSource,
      reconciliationStatus: original.reconciliationStatus,
      confidenceScore: original.confidenceScore,
      linkedEntryId: original.linkedEntryId,
      lines: updatedLines,
    );
    await _saveBalanced(updated, 'EDITED', 'Edited to $newMerchant (${newAmount.formatIndian()}, $newCategory)');
    // Keep any linked receipt breakdown grandTotal consistent with the ledger
    // entry so Alpha Cloud sync never rejects the entry for a total mismatch.
    final existingBreakdown = await (db.select(db.receiptBreakdowns)
          ..where((r) => r.entryId.equals(original.id)))
        .getSingleOrNull();
    if (existingBreakdown != null && existingBreakdown.grandTotalPaise != newAmount.paise) {
      await (db.update(db.receiptBreakdowns)..where((r) => r.entryId.equals(original.id)))
          .write(ReceiptBreakdownsCompanion(
        grandTotalPaise: Value(newAmount.paise),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ));
    }
  }

  Future<void> deleteEntry(String entryId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await (db.select(db.journalEntries)..where((e) => e.id.equals(entryId))).getSingleOrNull();
    if (existing == null) return;
    await db.transaction(() async {
      await (db.update(db.journalEntries)..where((e) => e.id.equals(entryId))).write(JournalEntriesCompanion(
            isDeleted: const Value(true),
            updatedAt: Value(now),
            syncState: const Value('PENDING_UPLOAD'),
          ));
      final prevRow = await (db.select(db.auditLogs)
            ..orderBy([(t) => OrderingTerm.desc(t.timestampMillis)])
            ..limit(1))
          .getSingleOrNull();
      final prev = prevRow?.recordHash ?? DoubleEntryEngine.genesisHash;
      final auditTs = (prevRow != null && now <= prevRow.timestampMillis)
          ? prevRow.timestampMillis + 1
          : now;
      final hash = DoubleEntryEngine.computeAuditHash(
        previousHash: prev,
        entryId: entryId,
        action: 'DELETED',
        actorMemberId: existing.memberId ?? 'self',
        summary: 'Soft-deleted ${existing.title}',
        timestampMillis: auditTs,
      );
      await db.into(db.auditLogs).insert(AuditLogsCompanion.insert(
            id: _uuid.v4(),
            workspaceId: existing.workspaceId,
            entryId: entryId,
            action: 'DELETED',
            actorMemberId: existing.memberId ?? 'self',
            summary: 'Soft-deleted ${existing.title}',
            timestampMillis: auditTs,
            previousHash: prev,
            recordHash: hash,
          ));
    });
  }

  Future<void> updateInvestmentCurrentPrice(String id, Money newCurrentPrice) =>
      (db.update(db.investments)..where((i) => i.id.equals(id))).write(InvestmentsCompanion(
            currentPricePaise: Value(newCurrentPrice.paise),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ));

  Future<void> restoreDatabaseJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final schema = decoded['schema'] as int? ?? 0;
    if (schema < 1 || schema > 3) throw const FormatException('Unsupported backup schema version.');

    final wsRaw = (decoded['workspaces'] as List? ?? []).cast<Map<String, dynamic>>();
    final accRaw = (decoded['accounts'] as List? ?? []).cast<Map<String, dynamic>>();
    final jeRaw = (decoded['entries'] as List? ?? []).cast<Map<String, dynamic>>();
    final jlRaw = (decoded['lines'] as List? ?? []).cast<Map<String, dynamic>>();
    final memRaw = (decoded['members'] as List? ?? []).cast<Map<String, dynamic>>();
    final alRaw = (decoded['audit_logs'] as List? ?? []).cast<Map<String, dynamic>>();
    final bRaw = (decoded['budgets'] as List? ?? []).cast<Map<String, dynamic>>();
    final gRaw = (decoded['goals'] as List? ?? []).cast<Map<String, dynamic>>();
    final blRaw = (decoded['bills'] as List? ?? []).cast<Map<String, dynamic>>();
    final invRaw = (decoded['investments'] as List? ?? []).cast<Map<String, dynamic>>();
    final invitesRaw = (decoded['invitations'] as List? ?? []).cast<Map<String, dynamic>>();
    final learnRaw = (decoded['merchant_learnings'] as List? ?? []).cast<Map<String, dynamic>>();
    final batchRaw = (decoded['import_batches'] as List? ?? []).cast<Map<String, dynamic>>();
    final breakdownsRaw = (decoded['receipt_breakdowns'] as List? ?? []).cast<Map<String, dynamic>>();
    final vaultRaw = (decoded['vault_documents'] as List? ?? []).cast<Map<String, dynamic>>();
    final linksRaw = (decoded['document_links'] as List? ?? []).cast<Map<String, dynamic>>();
    final deletionsRaw = (decoded['deleted_records'] as List? ?? []).cast<Map<String,dynamic>>();

    // Validate double-entry balance for every restored entry before wiping live DB!
    final linesByEntry = <String, List<Map<String, dynamic>>>{};
    for (final l in jlRaw) {
      linesByEntry.putIfAbsent(l['entryId'] as String, () => []).add(l);
    }
    for (final e in jeRaw) {
      final lines = linesByEntry[e['id'] as String] ?? [];
      final dr = lines.fold<int>(0, (s, l) => s + (l['debitPaise'] as int? ?? 0));
      final cr = lines.fold<int>(0, (s, l) => s + (l['creditPaise'] as int? ?? 0));
      if (lines.length < 2 || dr != cr) {
        throw FormatException('Backup integrity failed: unbalanced journal entry ${e['id']}.');
      }
    }

    final previousDocuments = await db.select(db.vaultDocuments).get();
    if (schema < 3 && previousDocuments.isNotEmpty) {
      throw StateError('This older backup does not include originals. Export a complete backup before replacing this device.');
    }
    final restoredDocuments = <VaultDocument>[];
    final stagedFiles = <String>[];
    var totalBytes = 0;
    try {
      for (final raw in vaultRaw) {
        final metadata = Map<String, dynamic>.from(raw['metadata'] as Map);
        final bytes = base64Decode(raw['content'] as String);
        totalBytes += bytes.length;
        if (totalBytes > 100 * 1024 * 1024) throw const FormatException('Document backup exceeds 100 MB.');
        if (sha256.convert(bytes).toString() != metadata['sha256Digest']) {
          throw const FormatException('Original document checksum failed.');
        }
        final stored = await VaultService.encryptAndStoreFile(
          sourceFileName: metadata['originalFileName'] as String, plainBytes: Uint8List.fromList(bytes));
        stagedFiles.add(stored.filePath);
        restoredDocuments.add(VaultDocument.fromJson({...metadata, 'encryptedFilePath': stored.filePath}));
      }
    await db.transaction(() async {
      // Files have been verified and re-encrypted with this device's vault key.
      await db.wipeAllData();
      for (final w in wsRaw) {
        await db.into(db.workspaces).insert(Workspace.fromJson(w));
      }
      for (final m in memRaw) {
        await db.into(db.familyMembers).insert(FamilyMember.fromJson({'authUserId': '', ...m}));
      }
      for (final a in accRaw) {
        await db.into(db.accounts).insert(Account.fromJson(a));
      }
      for (final e in jeRaw) {
        await db.into(db.journalEntries).insert(JournalEntry.fromJson(e));
      }
      for (final l in jlRaw) {
        await db.into(db.journalLines).insert(JournalLine.fromJson(l));
      }
      for (final al in alRaw) {
        await db.into(db.auditLogs).insert(AuditLog.fromJson(al));
      }
      for (final b in bRaw) {
        await db.into(db.budgets).insert(Budget.fromJson(b));
      }
      for (final g in gRaw) {
        await db.into(db.savingsGoals).insert(SavingsGoal.fromJson(g));
      }
      for (final bl in blRaw) {
        await db.into(db.billsDebts).insert(BillsDebt.fromJson(bl));
      }
      for (final inv in invRaw) {
        await db.into(db.investments).insert(Investment.fromJson(inv));
      }
      for (final iv in invitesRaw) {
        await db.into(db.workspaceInvitations).insert(WorkspaceInvitation.fromJson(iv));
      }
      for (final ml in learnRaw) {
        await db.into(db.merchantLearnings).insertOnConflictUpdate(MerchantLearning.fromJson(ml));
      }
      for (final ib in batchRaw) {
        await db.into(db.importBatches).insert(ImportBatche.fromJson(ib));
      }
      for (final rb in breakdownsRaw) {
        await db.into(db.receiptBreakdowns).insertOnConflictUpdate(ReceiptBreakdown.fromJson(rb));
      }
      for (final document in restoredDocuments) {
        await db.into(db.vaultDocuments).insert(document);
      }
      for (final link in linksRaw) {
        await db.customStatement('INSERT INTO import_document_links(document_id,entry_id) VALUES(?,?)',
          [link['document_id'], link['entry_id']]);
      }
      for (final deleted in deletionsRaw) {
        await db.customStatement('INSERT INTO sync_deleted_records(kind,id,data) VALUES(?,?,?)',
          [deleted['kind'], deleted['id'], deleted['data']]);
      }
    });
    } catch (_) {
      for (final path in stagedFiles) { await VaultService.deleteEncryptedFile(path); }
      rethrow;
    }
    for (final document in previousDocuments) {
      await VaultService.deleteEncryptedFile(document.encryptedFilePath);
    }
  }

  Future<void> markReconciled(String entryId) async {
    await (db.update(db.journalEntries)..where((e) => e.id.equals(entryId))).write(JournalEntriesCompanion(
          reconciliationStatus: const Value('RECONCILED'),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
  }

  Future<void> attachReceiptToPayment({
    required String entryId, required String workspaceId, required BillBreakdown breakdown,
    required Set<String> ownerIds, String? documentId,
  }) => db.transaction(() async {
    final entry = await (db.select(db.journalEntries)..where((e) => e.id.equals(entryId))).getSingle();
    if (entry.workspaceId != workspaceId || entry.isDeleted || entry.kind != TransactionKind.expense.name ||
        (entry.ownerMemberId.isNotEmpty && !ownerIds.contains(entry.ownerMemberId))) {
      throw StateError('This payment cannot be edited by the current member.');
    }
    final lines = await (db.select(db.journalLines)..where((l) => l.entryId.equals(entryId))).get();
    final total = lines.fold<int>(0, (sum, l) => sum + l.debitPaise);
    if (total != breakdown.grandTotal.paise) throw StateError('Receipt total must equal the selected payment.');
    await db.into(db.receiptBreakdowns).insertOnConflictUpdate(
      BillBreakdownRepository.toCompanion(entryId, breakdown));
    if (documentId != null) {
      await db.customStatement('INSERT OR IGNORE INTO import_document_links(document_id,entry_id) VALUES(?,?)',
        [documentId, entryId]);
    }
    await (db.update(db.journalEntries)..where((e) => e.id.equals(entryId))).write(
      JournalEntriesCompanion(updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        syncState: const Value('PENDING_UPLOAD')));
  });

  Future<int> commitImport(
    String wsId,
    String targetBankId,
    String fileName,
    String source,
    List<ParsedTransaction> items,
    String? memberId, {
    String? transferAccountId,
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
    Map<String, String> sourceDocumentIds = const {},
    String? commitId,
  }) async {
    final selected = items.where((item) => item.selected && !item.isFailedOrPending).toList();
    if (selected.any((item) => !item.amount.isPositive || item.dateMillis <= 0)) {
      throw ArgumentError('Each selected transaction needs an amount and a verified date.');
    }
    var count = 0;
    await db.transaction(() async {
      final normalizedCommitId = commitId?.trim();
      if (normalizedCommitId != null && normalizedCommitId.isNotEmpty) {
        final previous = await db.customSelect(
          'SELECT imported_count FROM import_commit_log WHERE commit_id=?',
          variables: [Variable(normalizedCommitId)],
        ).getSingleOrNull();
        if (previous != null) {
          count = previous.read<int>('imported_count');
          return;
        }
      }
      final targets = await (db.select(db.accounts)
        ..where((account) => account.workspaceId.equals(wsId) & account.isActive.equals(true))).get();
      final target = targets.where((account) => account.id == targetBankId).firstOrNull;
      if (target == null) throw StateError('Select an active account in this workspace.');
      final other = targets.where((account) => account.id == transferAccountId &&
          account.id != targetBankId &&
          AccountType.fromName(account.type).group == AccountGroup.asset).firstOrNull;
      final selectedRefs = selected.map((item) => item.referenceId.trim())
          .where((reference) => reference.length >= 6).toSet();
      final knownRefs = <(String, TransactionKind)>{};
      final refs = selectedRefs.toList();
      for (var offset = 0; offset < refs.length; offset += 200) {
        final end = offset + 200 < refs.length ? offset + 200 : refs.length;
        final existing = await (db.select(db.journalEntries)..where((entry) =>
            entry.workspaceId.equals(wsId) & entry.isDeleted.equals(false) &
            entry.referenceId.isIn(refs.sublist(offset, end)))).get();
        knownRefs.addAll(existing.map((entry) => (entry.referenceId.trim(), TransactionKind.fromName(entry.kind))));
      }
      for (final item in selected) {
        final reference = item.referenceId.trim();
        if (reference.length >= 6 && !knownRefs.add((reference, item.detectedKind))) continue;
        final kind = item.detectedKind;
        final targetType = AccountType.fromName(target.type);
        final cash = targets.where((account) => account.isDefaultCash &&
            AccountType.fromName(account.type) == AccountType.cashInHand).firstOrNull;
        final bank = targets.where((account) => const [AccountType.bankSavings, AccountType.bankCurrent]
            .contains(AccountType.fromName(account.type))).firstOrNull;
        final card = targets.where((account) => AccountType.fromName(account.type) == AccountType.creditCard).firstOrNull;
        final (from, to) = switch (kind) {
          TransactionKind.transfer => item.isCredit ? (other, target) : (target, other),
          TransactionKind.cashWithdrawal => targetType == AccountType.cashInHand ? (bank, target) : (target, cash),
          TransactionKind.cashDeposit => targetType == AccountType.cashInHand ? (target, bank) : (cash, target),
          TransactionKind.creditCardPayment => targetType == AccountType.creditCard ? (bank, target) : (target, card),
          _ => (null, null),
        };
        if (const {
          TransactionKind.transfer, TransactionKind.cashWithdrawal,
          TransactionKind.cashDeposit, TransactionKind.creditCardPayment,
        }.contains(kind)) {
          if (from == null || to == null || from.id == to.id ||
              AccountType.fromName(from.type).group != AccountGroup.asset ||
              (kind != TransactionKind.creditCardPayment &&
                  AccountType.fromName(to.type).group != AccountGroup.asset)) {
            throw StateError('Select matching cash, bank or card accounts for the imported transfer.');
          }
          await addTransfer(
            workspaceId: wsId, amount: item.amount, fromAccountId: from.id, toAccountId: to.id,
            kind: kind, title: item.merchant, method: item.paymentMethod,
            timestampMillis: item.dateMillis, notes: item.description, referenceId: reference,
            importSource: source, memberId: memberId, visibility: visibility,
            sharedWithMemberIds: sharedWithMemberIds,
          );
        } else if (item.detectedKind == TransactionKind.refund && item.isCredit) {
          const category = 'Unmatched Refund';
          final refundAccount = await _ensureCatAccount(wsId, category, false);
          final id = _uuid.v4();
          await _saveBalanced(
            JournalEntryModel(
              id: id, workspaceId: wsId, timestampMillis: item.dateMillis,
              kind: TransactionKind.refund, title: item.description, merchant: item.merchant,
              paymentMethod: item.paymentMethod, referenceId: item.referenceId,
              memberId: memberId, importSource: source,
              lines: [
                JournalLineModel(id: '${id}_dr', entryId: id, accountId: targetBankId, debit: item.amount),
                JournalLineModel(id: '${id}_cr', entryId: id, accountId: refundAccount,
                    credit: item.amount, category: category, memberId: memberId),
              ],
            ),
            'IMPORT', 'Imported refund ${item.amount.formatIndian()}',
            ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: sharedWithMemberIds,
          );
        } else if (item.isCredit) {
          await addIncome(workspaceId: wsId, amount: item.amount, toAccountId: targetBankId, category: item.category, source: item.merchant, method: item.paymentMethod, timestampMillis: item.dateMillis, referenceId: item.referenceId, notes: item.description, memberId: memberId, importSource: source, ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: sharedWithMemberIds);
        } else {
          final bd = item.billBreakdown;
          final String createdEntryId;
          if (bd != null && item.splitByCategory && bd.supportsMultiCategorySplit) {
            final allocs = bd.allocatedCategoryTotals;
            final splitParts = allocs.entries
                .where((e) => e.value.isPositive)
                .map((e) => (category: e.key, amount: e.value, memberId: memberId))
                .toList();
            if (splitParts.length >= 2) {
              createdEntryId = await addSplitExpense(
                workspaceId: wsId,
                fromAccountId: targetBankId,
                merchant: item.merchant,
                method: item.paymentMethod,
                splits: splitParts,
                timestampMillis: item.dateMillis,
                referenceId: item.referenceId,
                notes: item.description,
                importSource: source,
                confidence: item.confidence,
                ownerMemberId: memberId,
                visibility: visibility,
                sharedWithMemberIds: sharedWithMemberIds,
              );
            } else {
              createdEntryId = await addExpense(workspaceId: wsId, amount: item.amount, fromAccountId: targetBankId, category: item.category, merchant: item.merchant, method: item.paymentMethod, timestampMillis: item.dateMillis, referenceId: item.referenceId, notes: item.description, memberId: memberId, importSource: source, confidence: item.confidence, ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: sharedWithMemberIds);
            }
          } else {
            createdEntryId = await addExpense(workspaceId: wsId, amount: item.amount, fromAccountId: targetBankId, category: item.category, merchant: item.merchant, method: item.paymentMethod, timestampMillis: item.dateMillis, referenceId: item.referenceId, notes: item.description, memberId: memberId, importSource: source, confidence: item.confidence, ownerMemberId: memberId, visibility: visibility, sharedWithMemberIds: sharedWithMemberIds);
          }
          if (bd != null) {
            await db.into(db.receiptBreakdowns).insertOnConflictUpdate(
                  BillBreakdownRepository.toCompanion(createdEntryId, bd),
                );
          }
          final documentId = sourceDocumentIds[item.id];
          if (documentId != null) {
            await db.customStatement('INSERT OR IGNORE INTO import_document_links(document_id,entry_id) VALUES(?,?)',
              [documentId, createdEntryId]);
          }
        }
        count++;
      }
      await db.into(db.importBatches).insert(ImportBatchesCompanion.insert(
            id: _uuid.v4(),
            workspaceId: wsId,
            fileName: fileName,
            source: source,
            importedCount: count,
            duplicateCount: items.where((i) => i.status == 'DUPLICATE_FLAGGED').length,
            ownerMemberId: Value(memberId ?? ''),
            visibility: Value(visibility.code),
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ));
      if (normalizedCommitId != null && normalizedCommitId.isNotEmpty) {
        await db.customStatement(
          'INSERT INTO import_commit_log(commit_id,workspace_id,imported_count,created_at) VALUES(?,?,?,?)',
          [normalizedCommitId, wsId, count, DateTime.now().millisecondsSinceEpoch],
        );
      }
    });
    return count;
  }

  Future<void> addMember(String wsId, String name, WorkspaceRole role, String rel, Money allowance) =>
      db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
            id: 'mem_${_uuid.v4().substring(0, 8)}',
            workspaceId: wsId,
            name: name,
            role: role.name,
            relationship: Value(rel),
            monthlyAllowancePaise: Value(allowance.paise),
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ));

  Future<void> addBudget(String wsId, String category, String period, Money limit) =>
      db.into(db.budgets).insert(BudgetsCompanion.insert(
            id: _uuid.v4(), workspaceId: wsId, category: category, period: period, limitPaise: limit.paise, updatedAt: DateTime.now().millisecondsSinceEpoch,
          ));
  Future<void> deleteBudget(String id) => _deletePlanning('budgets', 'budgets', id);

  Future<void> addGoal(String wsId, String name, Money target, Money saved, {DateTime? targetDate}) =>
      db.into(db.savingsGoals).insert(SavingsGoalsCompanion.insert(
        id: _uuid.v4(), workspaceId: wsId, name: name, targetPaise: target.paise,
        savedPaise: Value(saved.paise),
        targetDateMillis: (targetDate ?? DateTime.now().add(const Duration(days: 180))).millisecondsSinceEpoch,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ));

  Future<void> contributeGoal(SavingsGoal goal, Money delta) async {
    await db.transaction(() async {
      final current = await (db.select(db.savingsGoals)
        ..where((row) => row.id.equals(goal.id))).getSingleOrNull();
      if (current == null) throw StateError('This goal was removed.');
      final balance = current.savedPaise + delta.paise;
      if (balance < 0) throw ArgumentError('A goal balance cannot be negative.');
      await (db.update(db.savingsGoals)..where((row) => row.id.equals(goal.id))).write(
        SavingsGoalsCompanion(savedPaise: Value(balance),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch)),
      );
    });
  }

  Future<void> deleteGoal(String id) => _deletePlanning('goals', 'savings_goals', id);

  Future<void> addBill(String wsId, String name, BillCategory cat, Money amount,
      String frequency, String party, {DateTime? dueDate}) async {
    if (!amount.isPositive) throw ArgumentError('Bill amount must be positive.');
    final now = DateTime.now();
    await db.into(db.billsDebts).insert(BillsDebtsCompanion.insert(
      id: _uuid.v4(), workspaceId: wsId, name: name, category: cat.name, amountPaise: amount.paise,
      dueDateMillis: (dueDate ?? now.add(const Duration(days: 7))).millisecondsSinceEpoch,
      frequency: frequency.toUpperCase(), counterparty: Value(party), updatedAt: now.millisecondsSinceEpoch,
    ));
  }

  Future<void> toggleBillPaid(String id, bool paid) async {
    await db.transaction(() async {
      final bill = await (db.select(db.billsDebts)..where((row) => row.id.equals(id))).getSingleOrNull();
      if (bill == null || bill.isPaid == paid) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      await (db.update(db.billsDebts)..where((row) => row.id.equals(id)))
          .write(BillsDebtsCompanion(isPaid: Value(paid), updatedAt: Value(now)));
      if (!paid) return;
      final due = DateTime.fromMillisecondsSinceEpoch(bill.dueDateMillis);
      final parts = bill.id.split(':cycle:');
      final anchor = DateTime.fromMillisecondsSinceEpoch(
        parts.length > 1 ? int.tryParse(parts[1]) ?? bill.dueDateMillis : bill.dueDateMillis,
      );
      final frequency = bill.frequency.toUpperCase();
      final monthOffset = switch (frequency) { 'MONTHLY' => 1, 'ANNUAL' || 'YEARLY' => 12, _ => 0 };
      DateTime? next;
      if (frequency == 'WEEKLY') {
        next = DateTime(due.year, due.month, due.day + 7);
      } else if (monthOffset != 0) {
        final month = DateTime(due.year, due.month + monthOffset);
        final lastDay = DateTime(month.year, month.month + 1, 0).day;
        next = DateTime(month.year, month.month, anchor.day <= lastDay ? anchor.day : lastDay);
      }
      if (next == null) return;
      final nextId = '${parts.first}:cycle:${anchor.millisecondsSinceEpoch}:cycle:${next.year}-${next.month}-${next.day}';
      await db.into(db.billsDebts).insert(
        BillsDebtsCompanion.insert(
          id: nextId, workspaceId: bill.workspaceId, name: bill.name, category: bill.category,
          amountPaise: bill.amountPaise, dueDateMillis: next.millisecondsSinceEpoch,
          frequency: bill.frequency, counterparty: Value(bill.counterparty), updatedAt: now,
        ), mode: InsertMode.insertOrIgnore,
      );
    });
  }

  Future<void> deleteBill(String id) => _deletePlanning('bills', 'bills_debts', id);

  Future<void> addInvestment(
    String wsId,
    String name,
    InvestmentType type,
    String symbol,
    double qty,
    Money buy,
    Money cur,
    int bps, {
    String ownerMemberId = '',
    VisibilityLevel visibility = VisibilityLevel.fullyShared,
    Set<String> sharedWithMemberIds = const {},
  }) =>
      db.into(db.investments).insert(InvestmentsCompanion.insert(
            id: _uuid.v4(),
            workspaceId: wsId,
            name: name,
            type: type.name,
            symbolOrFolio: Value(symbol),
            quantity: qty,
            avgBuyPricePaise: buy.paise,
            currentPricePaise: cur.paise,
            interestRateBps: Value(bps),
            ownerMemberId: Value(ownerMemberId),
            visibility: Value(visibility.code),
            sharedWithCsv: Value(sharedWithMemberIds.join(',')),
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ));
  Future<void> deleteInvestment(String id) => _deletePlanning('investments', 'investments', id);

  Future<void> _deletePlanning(String kind, String table, String id) => db.transaction(() async {
    const tables = {'budgets', 'savings_goals', 'bills_debts', 'investments'};
    if (!tables.contains(table)) throw ArgumentError('Invalid planning table.');
    final record = await db.customSelect('SELECT * FROM $table WHERE id=?',
      variables: [Variable(id)]).getSingleOrNull();
    if (record == null) return;
    final data = record.data;
    final tombstone = {'id': id, 'workspaceId': data['workspace_id'],
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'ownerMemberId': data['owner_member_id'] ?? '',
      'visibility': data['visibility'] ?? 'FULLY_SHARED',
      'sharedWithCsv': data['shared_with_csv'] ?? '', '_deleted': true};
    await db.customStatement('INSERT OR REPLACE INTO sync_deleted_records(kind,id,data) VALUES(?,?,?)',
      [kind, id, jsonEncode(tombstone)]);
    await db.customStatement('DELETE FROM $table WHERE id=?', [id]);
  });

  Future<(bool, int)> verifyAuditIntegrity() async {
    final rows = await db.select(db.auditLogs).get();
    final recs = rows
        .map((r) => AuditChainRecord(
              entryId: r.entryId,
              action: r.action,
              actorMemberId: r.actorMemberId,
              summary: r.summary,
              timestampMillis: r.timestampMillis,
              previousHash: r.previousHash,
              recordHash: r.recordHash,
            ))
        .toList();
    return (DoubleEntryEngine.verifyAuditChain(recs), recs.length);
  }

  Future<String> exportDatabaseJson() async {
    return db.transaction(() async {
    final documents = <Map<String, dynamic>>[];
    var totalBytes = 0;
    for (final document in await db.select(db.vaultDocuments).get()) {
      final bytes = await VaultService.readAndDecrypt(encryptedFilePath: document.encryptedFilePath,
        expectedSha256: document.sha256Digest);
      totalBytes += bytes.length;
      if (totalBytes > 100 * 1024 * 1024) throw StateError('Document backup exceeds 100 MB. Export originals separately.');
      documents.add({'metadata': document.toJson(), 'content': base64Encode(bytes)});
    }
    final data = {
      'schema': 3,
      'vault_documents': documents,
      'document_links': (await db.customSelect('SELECT document_id,entry_id FROM import_document_links').get())
          .map((r) => r.data).toList(),
      'deleted_records': (await db.customSelect('SELECT kind,id,data FROM sync_deleted_records').get())
          .map((r) => r.data).toList(),
      'exported_at': DateTime.now().millisecondsSinceEpoch,
      'workspaces': (await db.select(db.workspaces).get()).map((e) => e.toJson()).toList(),
      'members': (await db.select(db.familyMembers).get()).map((e) => e.toJson()).toList(),
      'accounts': (await db.select(db.accounts).get()).map((e) => e.toJson()).toList(),
      'entries': (await db.select(db.journalEntries).get()).map((e) => e.toJson()).toList(),
      'lines': (await db.select(db.journalLines).get()).map((e) => e.toJson()).toList(),
      'audit_logs': (await db.select(db.auditLogs).get()).map((e) => e.toJson()).toList(),
      'budgets': (await db.select(db.budgets).get()).map((e) => e.toJson()).toList(),
      'goals': (await db.select(db.savingsGoals).get()).map((e) => e.toJson()).toList(),
      'bills': (await db.select(db.billsDebts).get()).map((e) => e.toJson()).toList(),
      'investments': (await db.select(db.investments).get()).map((e) => e.toJson()).toList(),
      'invitations': (await db.select(db.workspaceInvitations).get()).map((e) => e.toJson()).toList(),
      'merchant_learnings': (await db.select(db.merchantLearnings).get()).map((e) => e.toJson()).toList(),
      'import_batches': (await db.select(db.importBatches).get()).map((e) => e.toJson()).toList(),
      'receipt_breakdowns': (await db.select(db.receiptBreakdowns).get()).map((e) => e.toJson()).toList(),
    };
    return jsonEncode(data);
    });
  }

  Future<void> _seedSampleHousehold(String pId, String fId) async {
    int ago(int days) => DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;
    await addMember(fId, 'Priya', WorkspaceRole.admin, 'Spouse', Money.fromRupees(35000));
    await addMember(fId, 'Ramesh (Dad)', WorkspaceRole.viewer, 'Father', Money.fromRupees(15000));
    await recordOpeningBalance(fId, '${fId}_acc_bank', AccountGroup.asset, Money.fromRupees(245000), 'Joint Bank Opening');
    await recordOpeningBalance(fId, '${fId}_acc_cash', AccountGroup.asset, Money.fromRupees(12000), 'Home Cash Box Opening');

    await addIncome(workspaceId: pId, amount: Money.fromRupees(115000), toAccountId: '${pId}_acc_bank', category: 'Salary', source: 'Tech Corp India', method: PaymentMethod.neft, timestampMillis: ago(15));
    await addTransfer(workspaceId: pId, amount: Money.fromRupees(5000), fromAccountId: '${pId}_acc_bank', toAccountId: '${pId}_acc_cash', kind: TransactionKind.cashWithdrawal, title: 'ATM Cash Withdrawal', method: PaymentMethod.cash, timestampMillis: ago(10));
    await addExpense(workspaceId: pId, amount: Money.fromRupees(680), fromAccountId: '${pId}_acc_cash', category: 'Groceries', merchant: 'Local Sabzi Mandi', method: PaymentMethod.cash, timestampMillis: ago(8));
    await addExpense(workspaceId: pId, amount: Money.fromRupees(540), fromAccountId: '${pId}_acc_bank', category: 'Food & Dining', merchant: 'Swiggy', method: PaymentMethod.upi, timestampMillis: ago(2), referenceId: 'UPI412987654');
    await addExpense(workspaceId: pId, amount: Money.fromRupees(649), fromAccountId: '${pId}_acc_cc', category: 'Subscriptions', merchant: 'Netflix India', method: PaymentMethod.creditCard, timestampMillis: ago(32));
    await addExpense(workspaceId: pId, amount: Money.fromRupees(649), fromAccountId: '${pId}_acc_cc', category: 'Subscriptions', merchant: 'Netflix India', method: PaymentMethod.creditCard, timestampMillis: ago(3));

    await addIncome(workspaceId: fId, amount: Money.fromRupees(85000), toAccountId: '${fId}_acc_bank', category: 'Salary', source: 'FinServe Ltd', method: PaymentMethod.imps, timestampMillis: ago(14));
    await addExpense(workspaceId: fId, amount: Money.fromRupees(28000), fromAccountId: '${fId}_acc_bank', category: 'Rent & Housing', merchant: 'NoBroker Rent', method: PaymentMethod.upi, timestampMillis: ago(12));
    await addExpense(workspaceId: fId, amount: Money.fromRupees(6450), fromAccountId: '${fId}_acc_bank', category: 'Groceries', merchant: 'DMart Supermart', method: PaymentMethod.debitCard, timestampMillis: ago(7));
    await addExpense(workspaceId: fId, amount: Money.fromRupees(3120), fromAccountId: '${fId}_acc_bank', category: 'Utilities & Bills', merchant: 'BESCOM Electricity', method: PaymentMethod.upi, timestampMillis: ago(5));

    await addBudget(pId, 'Food & Dining', 'MONTHLY', Money.fromRupees(5000));
    await addBudget(fId, 'Groceries', 'MONTHLY', Money.fromRupees(12000));
    await addGoal(fId, 'Emergency Fund (6 mo)', Money.fromRupees(450000), Money.fromRupees(245000));
    await addBill(fId, 'Home Electricity', BillCategory.electricity, Money.fromRupees(3100), 'MONTHLY', 'BESCOM');
    await addBill(pId, 'Car Loan EMI', BillCategory.emi, Money.fromRupees(14500), 'MONTHLY', 'HDFC Bank');
    await addInvestment(pId, 'Nifty 50 Index Fund', InvestmentType.mutualFund, 'UTI Nifty 50', 120, Money.fromRupees(145), Money.fromRupees(172), 0);
    await addInvestment(pId, 'Sovereign Gold Bond', InvestmentType.gold, 'SGB 2029', 10, Money.fromRupees(5400), Money.fromRupees(7850), 250);
    await addInvestment(fId, 'Family PPF', InvestmentType.ppf, 'SBI PPF', 1, Money.fromRupees(320000), Money.fromRupees(368000), 710);
  }
}
