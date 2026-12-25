import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Workspaces extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // PERSONAL | FAMILY
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  IntColumn get fyStartMonth => integer().withDefault(const Constant(4))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get syncState => text().withDefault(const Constant('LOCAL_ONLY'))();

  @override
  Set<Column> get primaryKey => {id};
}

class FamilyMembers extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get role => text()(); // owner | admin | editor | viewer
  TextColumn get authUserId => text().withDefault(const Constant(''))();
  TextColumn get relationship => text().withDefault(const Constant('Self'))();
  TextColumn get colorHex => text().withDefault(const Constant('#0E7C66'))();
  IntColumn get monthlyAllowancePaise => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get updatedAt => integer()();
  TextColumn get syncState => text().withDefault(const Constant('LOCAL_ONLY'))();

  @override
  Set<Column> get primaryKey => {id};
}

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get institution => text().withDefault(const Constant(''))();
  TextColumn get lastFourDigits => text().withDefault(const Constant(''))();
  IntColumn get creditLimitPaise => integer().withDefault(const Constant(0))();
  BoolColumn get isDefaultCash => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get ownerMemberId => text().withDefault(const Constant(''))();
  TextColumn get visibility => text().withDefault(const Constant('FULLY_SHARED'))();
  TextColumn get sharedWithCsv => text().withDefault(const Constant(''))();
  IntColumn get updatedAt => integer()();
  TextColumn get syncState => text().withDefault(const Constant('LOCAL_ONLY'))();

  @override
  Set<Column> get primaryKey => {id};
}

class JournalEntries extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  IntColumn get timestampMillis => integer()();
  TextColumn get kind => text()();
  TextColumn get title => text()();
  TextColumn get merchant => text().withDefault(const Constant(''))();
  TextColumn get paymentMethod => text().withDefault(const Constant('upi'))();
  TextColumn get referenceId => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get tagsCsv => text().withDefault(const Constant(''))();
  TextColumn get memberId => text().nullable()();
  TextColumn get ownerMemberId => text().withDefault(const Constant(''))();
  TextColumn get visibility => text().withDefault(const Constant('FULLY_SHARED'))();
  TextColumn get sharedWithCsv => text().withDefault(const Constant(''))();
  TextColumn get importSource => text().withDefault(const Constant('manual'))();
  TextColumn get reconciliationStatus => text().withDefault(const Constant('PENDING'))();
  RealColumn get confidenceScore => real().withDefault(const Constant(1.0))();
  TextColumn get linkedEntryId => text().nullable()();
  TextColumn get contentFingerprint => text().withDefault(const Constant(''))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();
  TextColumn get syncState => text().withDefault(const Constant('LOCAL_ONLY'))();

  @override
  Set<Column> get primaryKey => {id};
}

class JournalLines extends Table {
  TextColumn get id => text()();
  TextColumn get entryId => text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get accountId => text().references(Accounts, #id, onDelete: KeyAction.restrict)();
  IntColumn get debitPaise => integer().withDefault(const Constant(0))();
  IntColumn get creditPaise => integer().withDefault(const Constant(0))();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get memo => text().withDefault(const Constant(''))();
  TextColumn get memberId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class AuditLogs extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get entryId => text()();
  TextColumn get action => text()();
  TextColumn get actorMemberId => text()();
  TextColumn get summary => text()();
  IntColumn get timestampMillis => integer()();
  TextColumn get previousHash => text()();
  TextColumn get recordHash => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get category => text()();
  TextColumn get period => text()(); // DAILY | WEEKLY | MONTHLY | ANNUAL
  IntColumn get limitPaise => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class SavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get targetPaise => integer()();
  IntColumn get savedPaise => integer().withDefault(const Constant(0))();
  IntColumn get targetDateMillis => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class BillsDebts extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get category => text()();
  IntColumn get amountPaise => integer()();
  IntColumn get dueDateMillis => integer()();
  TextColumn get frequency => text()();
  TextColumn get counterparty => text().withDefault(const Constant(''))();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class Investments extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get symbolOrFolio => text().withDefault(const Constant(''))();
  RealColumn get quantity => real()();
  IntColumn get avgBuyPricePaise => integer()();
  IntColumn get currentPricePaise => integer()();
  IntColumn get interestRateBps => integer().withDefault(const Constant(0))();
  TextColumn get ownerMemberId => text().withDefault(const Constant(''))();
  TextColumn get visibility => text().withDefault(const Constant('FULLY_SHARED'))();
  TextColumn get sharedWithCsv => text().withDefault(const Constant(''))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class MerchantLearnings extends Table {
  TextColumn get normalizedMerchant => text()();
  TextColumn get category => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {normalizedMerchant};
}

class ImportBatches extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get fileName => text()();
  TextColumn get source => text()();
  IntColumn get importedCount => integer()();
  IntColumn get duplicateCount => integer()();
  TextColumn get ownerMemberId => text().withDefault(const Constant(''))();
  TextColumn get visibility => text().withDefault(const Constant('FULLY_SHARED'))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class WorkspaceInvitations extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get invitedEmailOrLabel => text()();
  TextColumn get role => text()(); // admin | editor | viewer
  TextColumn get tokenHash => text()(); // SHA-256 of invite code (never plaintext!)
  TextColumn get status => text().withDefault(const Constant('PENDING'))(); // PENDING | ACCEPTED | REVOKED
  IntColumn get expiresAtMillis => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class VaultDocuments extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get originalFileName => text()();
  TextColumn get category => text()(); // VaultCategory.name
  TextColumn get mimeType => text()();
  TextColumn get encryptedFilePath => text()();
  IntColumn get fileSizeBytes => integer()();
  TextColumn get sha256Digest => text()();
  TextColumn get linkedEntryId => text().nullable()();
  IntColumn get expiryDateMillis => integer().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get ownerMemberId => text().withDefault(const Constant(''))();
  TextColumn get visibility => text().withDefault(const Constant('PRIVATE'))(); // Privacy-first default!
  TextColumn get sharedWithCsv => text().withDefault(const Constant(''))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class ReceiptBreakdowns extends Table {
  TextColumn get entryId => text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get billType => text()(); // BillType.name
  TextColumn get invoiceNumber => text().withDefault(const Constant(''))();
  IntColumn get subtotalPaise => integer().withDefault(const Constant(0))();
  IntColumn get taxPaise => integer().withDefault(const Constant(0))();
  IntColumn get chargesPaise => integer().withDefault(const Constant(0))();
  IntColumn get discountPaise => integer().withDefault(const Constant(0))();
  IntColumn get roundOffPaise => integer().withDefault(const Constant(0))();
  IntColumn get grandTotalPaise => integer()();
  TextColumn get componentsJson => text().withDefault(const Constant('[]'))();
  TextColumn get metaJson => text().withDefault(const Constant('{}'))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {entryId};
}

@DriftDatabase(tables: [
  Workspaces,
  FamilyMembers,
  Accounts,
  JournalEntries,
  JournalLines,
  AuditLogs,
  Budgets,
  SavingsGoals,
  BillsDebts,
  Investments,
  MerchantLearnings,
  ImportBatches,
  WorkspaceInvitations,
  VaultDocuments,
  ReceiptBreakdowns,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createPerformanceIndices();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await _createPerformanceIndices();
          }
          if (from < 3) {
            await m.addColumn(accounts, accounts.ownerMemberId);
            await m.addColumn(accounts, accounts.visibility);
            await m.addColumn(accounts, accounts.sharedWithCsv);
            await m.addColumn(journalEntries, journalEntries.ownerMemberId);
            await m.addColumn(journalEntries, journalEntries.visibility);
            await m.addColumn(journalEntries, journalEntries.sharedWithCsv);
            await m.addColumn(investments, investments.ownerMemberId);
            await m.addColumn(investments, investments.visibility);
            await m.addColumn(investments, investments.sharedWithCsv);
            await m.addColumn(importBatches, importBatches.ownerMemberId);
            await m.addColumn(importBatches, importBatches.visibility);
            await m.createTable(workspaceInvitations);
            await _createPerformanceIndices();
          }
          if (from < 4) {
            await m.createTable(vaultDocuments);
            await _createPerformanceIndices();
          }
          if (from < 5) {
            await m.addColumn(familyMembers, familyMembers.authUserId);
          }
          if (from < 6) {
            await m.createTable(receiptBreakdowns);
          }
          if (from < 7) {
            await _createPerformanceIndices();
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
          await customStatement('PRAGMA synchronous = NORMAL');
          await customStatement('PRAGMA cache_size = -8000'); // 8 MB page cache
          await _createPerformanceIndices();
        },
      );

  Future<void> _createPerformanceIndices() async {
    await customStatement('CREATE TABLE IF NOT EXISTS import_document_links (document_id TEXT NOT NULL REFERENCES vault_documents(id) ON DELETE CASCADE, entry_id TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE, PRIMARY KEY(document_id,entry_id))');
    await customStatement('CREATE TABLE IF NOT EXISTS import_commit_log (commit_id TEXT PRIMARY KEY, workspace_id TEXT NOT NULL, imported_count INTEGER NOT NULL, created_at INTEGER NOT NULL)');
    await customStatement('CREATE TABLE IF NOT EXISTS cloud_document_state (local_id TEXT NOT NULL, remote_id TEXT NOT NULL, user_id TEXT NOT NULL, workspace_id TEXT NOT NULL, PRIMARY KEY(remote_id,user_id))');
    await customStatement('CREATE TABLE IF NOT EXISTS sync_deleted_records (kind TEXT NOT NULL, id TEXT NOT NULL, data TEXT NOT NULL, PRIMARY KEY(kind,id))');
    await customStatement('CREATE TABLE IF NOT EXISTS import_drafts (scope TEXT PRIMARY KEY, data TEXT NOT NULL, updated_at INTEGER NOT NULL)');
    await customStatement('CREATE TABLE IF NOT EXISTS assistant_messages (id INTEGER PRIMARY KEY AUTOINCREMENT, scope TEXT NOT NULL, is_user INTEGER NOT NULL, text TEXT NOT NULL, created_at INTEGER NOT NULL)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_assistant_scope_id ON assistant_messages(scope, id DESC)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_je_ws_ts ON journal_entries(workspace_id, timestamp_millis DESC)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_je_ws_del_ts ON journal_entries(workspace_id, is_deleted, timestamp_millis DESC)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_je_ref ON journal_entries(reference_id)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_je_fp ON journal_entries(content_fingerprint)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_je_sync ON journal_entries(sync_state)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_jl_entry ON journal_lines(entry_id)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_jl_account ON journal_lines(account_id)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_audit_ts ON audit_logs(timestamp_millis)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_bills_due ON bills_debts(is_paid, due_date_millis)');
  }

  Future<void> wipeAllData() async {
    await transaction(() async {
      await customStatement('DELETE FROM cloud_document_state');
      await customStatement('DELETE FROM sync_deleted_records');
      await customStatement('DELETE FROM import_drafts');
      await customStatement('DELETE FROM import_commit_log');
      await customStatement('DELETE FROM assistant_messages');
      for (final table in allTables.toList().reversed) {
        await delete(table).go();
      }
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'alpha_finance.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
