import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/supabase_config.dart';
import '../data/app_database.dart';

class _SecureSessionStorage extends LocalStorage {
  _SecureSessionStorage(Uri server)
      : _key = 'alpha_supabase_session_${server.authority}',
        _legacyKey = 'sb-${server.host.split('.').first}-auth-token';

  static const _storage = FlutterSecureStorage();
  final String _key;
  final String _legacyKey;

  @override
  Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final previous = preferences.getString(_legacyKey);
    if (previous == null) return;
    if (await accessToken() == null) await persistSession(previous);
    await preferences.remove(_legacyKey);
  }

  @override
  Future<String?> accessToken() => _storage.read(key: _key);

  @override
  Future<bool> hasAccessToken() async => (await accessToken())?.isNotEmpty == true;

  @override
  Future<void> persistSession(String session) => _storage.write(key: _key, value: session);

  @override
  Future<void> removePersistedSession() async {
    await _storage.delete(key: _key);
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    await preferences.remove(_legacyKey);
  }
}

class SyncReport {
  final int pushedCount;
  final int pulledCount;
  final int conflictsResolved;
  final String message;

  const SyncReport({
    required this.pushedCount,
    required this.pulledCount,
    required this.conflictsResolved,
    required this.message,
  });
}

/// Offline-first two-way Supabase Auth + Postgres Household Sync Service.
/// Enforces HTTPS transport, pushes every household table cleanly, and merges
/// remote updates using deterministic timestamp Last-Write-Wins conflict resolution.
class SupabaseSyncService {
  bool _initialized = false;
  bool get isReady => _initialized;

  Future<bool> initialize(String? url, String? publishableKey) async {
    if (url == null || url.isEmpty || publishableKey == null || publishableKey.isEmpty) return false;
    if (!url.startsWith('https://')) {
      throw ArgumentError('Supabase URL must start with https://');
    }
    if (_initialized) return true;
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: publishableKey,
        authOptions: FlutterAuthClientOptions(localStorage: _SecureSessionStorage(Uri.parse(url))),
      );
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  SupabaseClient? get client => _initialized ? Supabase.instance.client : null;
  User? get currentUser => client?.auth.currentUser;

  Future<AuthResponse?> signUp(String email, String password) async =>
      client?.auth.signUp(email: email.trim(), password: password);

  Future<AuthResponse?> signIn(String email, String password) async =>
      client?.auth.signInWithPassword(email: email.trim(), password: password);

  /// Launches Google OAuth via the system browser using Supabase PKCE flow.
  /// Returns `true` if the external auth screen was launched successfully.
  Future<bool> signInWithGoogle() async {
    final c = client;
    if (c == null) throw StateError('Cloud sync is not initialized yet.');
    return c.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.oauthRedirectUrl,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    final c = client;
    if (c == null) throw StateError('Cloud sync is not initialized yet.');
    await c.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> signOut() async => client?.auth.signOut(scope: SignOutScope.local);

  /// Revokes refresh tokens on ALL signed-in devices (OWASP MASVS-AUTH).
  Future<void> signOutAllDevices() async => client?.auth.signOut(scope: SignOutScope.global);

  Future<void> deleteCloudAccount() async {
    final connection = client;
    if (connection == null || connection.auth.currentSession == null) {
      throw StateError('Sign in before deleting your cloud account.');
    }
    final response = await connection.functions.invoke(
      'delete-account', body: const {'confirm': 'DELETE'},
    );
    final data = response.data;
    if (response.status != 200 || data is! Map || data['deleted'] != true) {
      throw StateError('Supabase did not confirm account deletion.');
    }
  }

  /// Redeems a one-time hashed workspace invitation code atomically server-side.
  Future<Map<String, dynamic>> acceptInvitation(String code, String displayName) async {
    final c = client;
    if (c == null || c.auth.currentUser == null) {
      throw StateError('Sign in to Supabase before accepting an invitation.');
    }
    final res = await c.rpc('accept_workspace_invitation', params: {
      'p_invite_code': code.trim(),
      'p_display_name': displayName.trim(),
    });
    return Map<String, dynamic>.from(res as Map);
  }

  /// Subscribes to live Postgres changes on a shared household workspace so
  /// family members receive real-time updates respecting server-side RLS privacy!
  RealtimeChannel? subscribeWorkspaceChanges(String workspaceId, void Function() onUpdate) {
    final c = client;
    if (c == null) return null;
    return c
        .channel('ws_live_$workspaceId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'journal_entries',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'workspace_id', value: workspaceId),
          callback: (_) => onUpdate(),
        )
        .subscribe();
  }

  /// Resilient wrapper for unreliable mobile networks (retries transient failures
  /// with exponential backoff while preserving idempotent upserts & LWW conflict handling).
  Future<SyncReport> syncWithRetry(AppDatabase db, {int maxAttempts = 3}) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await syncBidirectional(db);
      } catch (_) {
        if (attempt < maxAttempts) {
          await Future<void>.delayed(Duration(milliseconds: 600 * (1 << (attempt - 1))));
        }
      }
    }
    return SyncReport(
      pushedCount: 0,
      pulledCount: 0,
      conflictsResolved: 0,
      message: 'Sync deferred after $maxAttempts attempts. Pending changes remain on this device.',
    );
  }

  Future<List<Map<String, dynamic>>> _readPages(
    SupabaseClient connection,
    String relation, {
    List<String>? entryIds,
  }) async {
    final rows = <Map<String, dynamic>>[];
    String? after;
    while (true) {
      var request = connection.from(relation).select();
      if (entryIds != null) request = request.inFilter('entry_id', entryIds);
      if (after != null) request = request.gt('id', after);
      final page = await request.order('id', ascending: true).limit(500);
      if (page.isEmpty) return rows;
      rows.addAll(page);
      after = page.last['id'] as String;
    }
  }

  Future<SyncReport>? _activeSync;

  Future<SyncReport> syncBidirectional(AppDatabase db) {
    final running = _activeSync;
    if (running != null) return running;
    return _activeSync = _syncBidirectional(db).whenComplete(() => _activeSync = null);
  }

  Future<SyncReport> _syncBidirectional(AppDatabase db) async {
    final c = client;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) {
      return const SyncReport(pushedCount: 0, pulledCount: 0, conflictsResolved: 0, message: 'Offline mode: sign in to Supabase to sync.');
    }

    var pushed = 0;
    var pulled = 0;
    var conflicts = 0;

    final membership = await _readPages(c, 'workspace_members');
    if (c.auth.currentUser?.id != uid) throw StateError('Sync session changed.');
    final remoteMemberIds = {
      for (final member in membership)
        if (member['user_id'] == uid && member['is_active'] != false) member['id'] as String,
    };
    final allowedUploads = {
      for (final member in membership)
        if (member['user_id'] == uid && member['is_active'] != false) member['workspace_id'] as String,
    };
    final localMembers = await db.select(db.familyMembers).get();
    for (final member in localMembers) {
      if (member.authUserId == uid && member.syncState == 'SYNCED' &&
          member.isActive && !remoteMemberIds.contains(member.id)) {
        await (db.update(db.familyMembers)..where((row) => row.id.equals(member.id)))
            .write(const FamilyMembersCompanion(isActive: Value(false)));
      }
    }
    final localWorkspaces = await db.select(db.workspaces).get();
    for (final workspace in localWorkspaces) {
      if (workspace.syncState != 'SYNCED' && !localMembers.any((member) =>
          member.workspaceId == workspace.id && member.authUserId.isNotEmpty && member.authUserId != uid)) {
        allowedUploads.add(workspace.id);
      }
    }

    // 1. Push workspaces
    final wsList = await (db.select(db.workspaces)..where((w) => w.syncState.equals('PENDING_UPLOAD') | w.syncState.equals('LOCAL_ONLY'))).get();
    for (final ws in wsList.where((row) => allowedUploads.contains(row.id))) {
      await c.from('workspaces').upsert({
        'id': ws.id, 'name': ws.name, 'type': ws.type, 'currency': ws.currency,
        'fy_start_month': ws.fyStartMonth, 'created_by': uid,
        'updated_at': DateTime.fromMillisecondsSinceEpoch(ws.updatedAt).toUtc().toIso8601String(),
      });
      await (db.update(db.workspaces)..where((w) => w.id.equals(ws.id))).write(const WorkspacesCompanion(syncState: Value('SYNCED')));
      pushed++;
    }

    // 2. Push family members
    final memList = await (db.select(db.familyMembers)..where((m) => m.syncState.equals('PENDING_UPLOAD') | m.syncState.equals('LOCAL_ONLY'))).get();
    for (final m in memList.where((row) => allowedUploads.contains(row.workspaceId))) {
      final memberUserId = m.authUserId.isNotEmpty ? m.authUserId : (m.role == 'owner' ? uid : null);
      await c.from('workspace_members').upsert({
        'id': m.id, 'workspace_id': m.workspaceId,
        'user_id': memberUserId,
        'name': m.name, 'relationship': m.relationship,
        'role': m.role.toUpperCase(), 'color_hex': m.colorHex,
        'monthly_allowance_paise': m.monthlyAllowancePaise,
        'is_active': m.isActive,
      });
      await (db.update(db.familyMembers)..where((t) => t.id.equals(m.id) & t.updatedAt.equals(m.updatedAt))).write(FamilyMembersCompanion(syncState: const Value('SYNCED'), authUserId: Value(memberUserId ?? '')));
      pushed++;
    }

    final memberUsers = {for (final member in await db.select(db.familyMembers).get())
      if (member.authUserId.isNotEmpty) member.id: member.authUserId};
    List<String> shareTargets(String csv) => csv.split(',')
        .where((id) => id.isNotEmpty).map((id) => memberUsers[id] ?? id)
        .where((id) => RegExp(r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$').hasMatch(id))
        .toSet().toList();

    // 3. Push accounts (with privacy metadata)
    final accList = await (db.select(db.accounts)..where((a) => a.syncState.equals('PENDING_UPLOAD') | a.syncState.equals('LOCAL_ONLY'))).get();
    for (final a in accList.where((row) => allowedUploads.contains(row.workspaceId))) {
      await c.from('accounts').upsert({
        'id': a.id, 'workspace_id': a.workspaceId, 'name': a.name, 'type': a.type,
        'institution': a.institution, 'last_four_digits': a.lastFourDigits,
        'credit_limit_paise': a.creditLimitPaise, 'is_default_cash': a.isDefaultCash,
        'owner_user_id': uid,
        'visibility': a.visibility,
        'shared_with_user_ids': shareTargets(a.sharedWithCsv),
      });
      await (db.update(db.accounts)..where((t) => t.id.equals(a.id) & t.updatedAt.equals(a.updatedAt))).write(const AccountsCompanion(syncState: Value('SYNCED')));
      pushed++;
    }

    // 4. Push balanced journal entries & lines atomically via `upsert_balanced_journal_entry` RPC
    final jeList = await (db.select(db.journalEntries)..where((j) => j.syncState.equals('PENDING_UPLOAD') | j.syncState.equals('LOCAL_ONLY'))).get();
    for (final e in jeList.where((row) => allowedUploads.contains(row.workspaceId))) {
      final lines = await (db.select(db.journalLines)..where((l) => l.entryId.equals(e.id))).get();
      if (lines.length < 2) continue;
      await c.rpc('upsert_balanced_journal_entry', params: {
        'p_entry': {
          'id': e.id,
          'workspace_id': e.workspaceId,
          'timestamp_millis': e.timestampMillis,
          'kind': e.kind,
          'title': e.title,
          'merchant': e.merchant,
          'payment_method': e.paymentMethod,
          'reference_id': e.referenceId,
          'notes': e.notes,
          'tags_csv': e.tagsCsv,
          'member_id': e.memberId,
          'import_source': e.importSource,
          'reconciliation_status': e.reconciliationStatus,
          'confidence_score': e.confidenceScore,
          'linked_entry_id': e.linkedEntryId,
          'content_fingerprint': e.contentFingerprint,
          'owner_user_id': uid,
          'visibility': e.visibility,
          'shared_with_user_ids': shareTargets(e.sharedWithCsv),
          'is_deleted': e.isDeleted,
          'updated_at': DateTime.fromMillisecondsSinceEpoch(e.updatedAt).toUtc().toIso8601String(),
        },
        'p_lines': [
          for (final l in lines)
            {
              'id': l.id,
              'account_id': l.accountId,
              'debit_paise': l.debitPaise,
              'credit_paise': l.creditPaise,
              'category': l.category,
              'memo': l.memo,
              'member_id': l.memberId,
            },
        ],
      });
      await (db.update(db.journalEntries)..where((t) => t.id.equals(e.id) & t.updatedAt.equals(e.updatedAt))).write(const JournalEntriesCompanion(syncState: Value('SYNCED')));
      pushed++;
    }

    final remoteBudgets = await _readPages(c, 'budgets');
    final remoteGoals = await _readPages(c, 'savings_goals');
    final remoteBills = await _readPages(c, 'bills_debts');
    final remoteInvestments = await _readPages(c, 'investments_safe');
    final planningRows = {
      'budgets': {for (final row in remoteBudgets) row['id'] as String: row},
      'savings_goals': {for (final row in remoteGoals) row['id'] as String: row},
      'bills_debts': {for (final row in remoteBills) row['id'] as String: row},
      'investments': {for (final row in remoteInvestments) row['id'] as String: row},
    };
    Future<void> pushPlanning(String table, String id, int updatedAt, Map<String, dynamic> fields) async {
      if (c.auth.currentUser?.id != uid) throw StateError('Sync session changed.');
      final remote = planningRows[table]![id];
      final modified = remote?['updated_at'] as String?;
      final timestamp = DateTime.fromMillisecondsSinceEpoch(updatedAt, isUtc: true).toIso8601String();
      if (modified == null) {
        await c.from(table).upsert({'id': id, 'updated_at': timestamp, ...fields}, ignoreDuplicates: true);
        pushed++;
      } else if (updatedAt > (DateTime.tryParse(modified)?.millisecondsSinceEpoch ?? 0)) {
        final matched = await c.from(table).update({'updated_at': timestamp, ...fields})
            .eq('id', id).eq('updated_at', modified).select('id');
        if (matched.isNotEmpty) pushed++;
      }
    }

    for (final b in (await db.select(db.budgets).get()).where((row) => allowedUploads.contains(row.workspaceId))) {
      await pushPlanning('budgets', b.id, b.updatedAt, {
        'workspace_id': b.workspaceId, 'category': b.category, 'period': b.period, 'limit_paise': b.limitPaise,
      });
    }
    for (final g in (await db.select(db.savingsGoals).get()).where((row) => allowedUploads.contains(row.workspaceId))) {
      await pushPlanning('savings_goals', g.id, g.updatedAt, {
        'workspace_id': g.workspaceId, 'name': g.name, 'target_paise': g.targetPaise,
        'saved_paise': g.savedPaise, 'target_date_millis': g.targetDateMillis,
      });
    }
    for (final bill in (await db.select(db.billsDebts).get()).where((row) => allowedUploads.contains(row.workspaceId))) {
      await pushPlanning('bills_debts', bill.id, bill.updatedAt, {
        'workspace_id': bill.workspaceId, 'name': bill.name, 'category': bill.category,
        'amount_paise': bill.amountPaise, 'due_date_millis': bill.dueDateMillis,
        'frequency': bill.frequency, 'counterparty': bill.counterparty, 'is_paid': bill.isPaid,
      });
    }
    for (final i in (await db.select(db.investments).get()).where((row) =>
        allowedUploads.contains(row.workspaceId) &&
        (row.ownerMemberId.isEmpty || (memberUsers[row.ownerMemberId] ?? row.ownerMemberId) == uid))) {
      await pushPlanning('investments', i.id, i.updatedAt, {
        'workspace_id': i.workspaceId, 'name': i.name, 'type': i.type,
        'symbol_or_folio': i.symbolOrFolio, 'quantity': i.quantity,
        'avg_buy_price_paise': i.avgBuyPricePaise, 'current_price_paise': i.currentPricePaise,
        'interest_rate_bps': i.interestRateBps, 'owner_user_id': uid,
        'visibility': i.visibility, 'shared_with_user_ids': shareTargets(i.sharedWithCsv),
      });
    }

    // 6. Pull remote workspaces & members (keeps collaborators in sync on fresh devices)
    final remoteWorkspaces = await _readPages(c, 'workspaces');
    for (final raw in remoteWorkspaces) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.workspaces)..where((w) => w.id.equals(id))).getSingleOrNull();
      if (local == null || remoteUpdated > local.updatedAt) {
        if (local != null && local.syncState == 'PENDING_UPLOAD') conflicts++;
        await db.into(db.workspaces).insertOnConflictUpdate(WorkspacesCompanion.insert(
              id: id,
              name: row['name'] as String,
              type: row['type'] as String? ?? 'FAMILY',
              currency: Value(row['currency'] as String? ?? 'INR'),
              fyStartMonth: Value((row['fy_start_month'] as num? ?? 4).toInt()),
              createdAt: local?.createdAt ?? (remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
              syncState: const Value('SYNCED'),
            ));
        pulled++;
      }
    }

    final remoteMembers = await _readPages(c, 'workspace_members');
    for (final raw in remoteMembers) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.familyMembers)..where((m) => m.id.equals(id))).getSingleOrNull();
      final authUserId = row['user_id'] as String? ?? '';
      if (local != null && local.authUserId != authUserId) {
        await (db.update(db.familyMembers)..where((m) => m.id.equals(id)))
            .write(FamilyMembersCompanion(authUserId: Value(authUserId)));
      }
      if (local == null || remoteUpdated > local.updatedAt || local.isActive != (row['is_active'] != false)) {
        await db.into(db.familyMembers).insertOnConflictUpdate(FamilyMembersCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              name: row['name'] as String,
              role: (row['role'] as String? ?? 'VIEWER').toLowerCase(),
              authUserId: Value(authUserId),
              relationship: Value(row['relationship'] as String? ?? 'Member'),
              colorHex: Value(row['color_hex'] as String? ?? '#0E7C66'),
              monthlyAllowancePaise: Value((row['monthly_allowance_paise'] as num? ?? 0).toInt()),
              isActive: Value(row['is_active'] as bool? ?? true),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
              syncState: const Value('SYNCED'),
            ));
        pulled++;
      }
    }

    // 7. Pull remote accounts from server-side redacted view with LWW conflict resolution
    final remoteAccounts = await _readPages(c, 'accounts_safe');
    for (final raw in remoteAccounts) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.accounts)..where((a) => a.id.equals(id))).getSingleOrNull();
      if (local == null || remoteUpdated > local.updatedAt ||
          (!local.isActive && local.syncState == 'SYNCED')) {
        if (local != null && local.syncState == 'PENDING_UPLOAD') conflicts++;
        final sharedIds = ((row['shared_with_user_ids'] as List?) ?? []).map((e) => e.toString()).join(',');
        await db.into(db.accounts).insertOnConflictUpdate(AccountsCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              name: row['name'] as String,
              type: row['type'] as String,
              institution: Value(row['institution'] as String? ?? ''),
              lastFourDigits: Value(row['last_four_digits'] as String? ?? ''),
              creditLimitPaise: Value((row['credit_limit_paise'] as num? ?? 0).toInt()),
              isDefaultCash: Value(row['is_default_cash'] as bool? ?? false),
              ownerMemberId: Value(row['owner_user_id']?.toString() ?? ''),
              visibility: Value(row['visibility'] as String? ?? 'FULLY_SHARED'),
              sharedWithCsv: Value(sharedIds),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
              syncState: const Value('SYNCED'),
            ));
        pulled++;
      }
    }

    // 8. Pull remote journal entries from server-side redacted view AND their balanced journal_lines atomically!
    final remoteEntries = await _readPages(c, 'journal_entries_safe');
    final updatedEntries = <String, JournalEntriesCompanion>{};
    for (final raw in remoteEntries) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.journalEntries)..where((j) => j.id.equals(id))).getSingleOrNull();
      if (local == null || remoteUpdated > local.updatedAt ||
          (local.syncState == 'SYNCED' && local.isDeleted != (row['is_deleted'] == true))) {
        if (local != null && local.syncState == 'PENDING_UPLOAD') conflicts++;
        final sharedIds = ((row['shared_with_user_ids'] as List?) ?? []).map((e) => e.toString()).join(',');
        updatedEntries[id] = JournalEntriesCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              timestampMillis: (row['timestamp_millis'] as num).toInt(),
              kind: row['kind'] as String,
              title: row['title'] as String,
              merchant: Value(row['merchant'] as String? ?? ''),
              paymentMethod: Value(row['payment_method'] as String? ?? 'upi'),
              referenceId: Value(row['reference_id'] as String? ?? ''),
              linkedEntryId: Value(row['linked_entry_id'] as String?),
              notes: Value(row['notes'] as String? ?? ''),
              tagsCsv: Value(row['tags_csv'] as String? ?? ''),
              memberId: Value(row['member_id'] as String?),
              importSource: Value(row['import_source'] as String? ?? 'manual'),
              reconciliationStatus: Value(row['reconciliation_status'] as String? ?? 'RECONCILED'),
              confidenceScore: Value((row['confidence_score'] as num? ?? 1.0).toDouble()),
              contentFingerprint: Value(row['content_fingerprint'] as String? ?? ''),
              ownerMemberId: Value(row['owner_user_id']?.toString() ?? row['member_id'] as String? ?? ''),
              visibility: Value(row['visibility'] as String? ?? 'FULLY_SHARED'),
              sharedWithCsv: Value(sharedIds),
              isDeleted: Value(row['is_deleted'] as bool? ?? false),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
              syncState: const Value('SYNCED'),
            );
      }
    }

    final updatedEntryIds = updatedEntries.keys.toList();
    // Fetch journal_lines for every newly pulled/updated entry (chunked for URL safety)
    for (var i = 0; i < updatedEntryIds.length; i += 100) {
      final chunk = updatedEntryIds.sublist(i, (i + 100).clamp(0, updatedEntryIds.length));
      final remoteLines = await _readPages(c, 'journal_lines', entryIds: chunk);
      final linesByEntry = <String, List<Map<String, dynamic>>>{};
      for (final rawLine in remoteLines) {
        final l = rawLine;
        linesByEntry.putIfAbsent(l['entry_id'] as String, () => []).add(l);
      }
      if (c.auth.currentUser?.id != uid) throw StateError('Sync session changed.');
      await db.transaction(() async {
        for (final entryId in chunk) {
          final lines = linesByEntry[entryId] ?? const [];
          if (lines.length < 2) continue;
          final dr = lines.fold<int>(0, (s, l) => s + (l['debit_paise'] as num? ?? 0).toInt());
          final cr = lines.fold<int>(0, (s, l) => s + (l['credit_paise'] as num? ?? 0).toInt());
          // Refuse unbalanced remote journal lines to protect ledger invariants!
          if (dr <= 0 || dr != cr) continue;
          final update = updatedEntries[entryId]!;
          final latest = await (db.select(db.journalEntries)
            ..where((entry) => entry.id.equals(entryId))).getSingleOrNull();
          if (latest != null && latest.syncState == 'PENDING_UPLOAD' &&
              latest.updatedAt > update.updatedAt.value) continue;
          await db.into(db.journalEntries).insertOnConflictUpdate(update);
          await (db.delete(db.journalLines)..where((l) => l.entryId.equals(entryId))).go();
          for (final l in lines) {
            await db.into(db.journalLines).insertOnConflictUpdate(JournalLinesCompanion.insert(
                  id: l['id'] as String,
                  entryId: entryId,
                  accountId: l['account_id'] as String,
                  debitPaise: Value((l['debit_paise'] as num? ?? 0).toInt()),
                  creditPaise: Value((l['credit_paise'] as num? ?? 0).toInt()),
                  category: Value(l['category'] as String? ?? ''),
                  memo: Value(l['memo'] as String? ?? ''),
                  memberId: Value(l['member_id'] as String?),
                ));
          }
          pulled++;
        }
      });
    }

    // 9. Pull planning tables (budgets, goals, bills, investments) using LWW
    final remoteWorkspaceIds = remoteWorkspaces.map((row) => row['id'] as String).toSet();
    final visibleEntryIds = remoteEntries.map((row) => row['id'] as String).toSet();
    final visibleAccountIds = remoteAccounts.map((row) => row['id'] as String).toSet();
    if (c.auth.currentUser?.id != uid) throw StateError('Sync session changed.');
    await db.transaction(() async {
      final storedEntries = await (db.select(db.journalEntries)
        ..where((row) => row.syncState.equals('SYNCED') & row.isDeleted.equals(false))).get();
      for (final entry in storedEntries) {
        if (remoteWorkspaceIds.contains(entry.workspaceId) && !visibleEntryIds.contains(entry.id)) {
          await (db.update(db.journalEntries)
            ..where((row) => row.id.equals(entry.id) & row.syncState.equals('SYNCED')))
              .write(const JournalEntriesCompanion(isDeleted: Value(true)));
        }
      }
      final storedAccounts = await (db.select(db.accounts)
        ..where((row) => row.syncState.equals('SYNCED') & row.isActive.equals(true))).get();
      for (final account in storedAccounts) {
        if (remoteWorkspaceIds.contains(account.workspaceId) && !visibleAccountIds.contains(account.id)) {
          await (db.update(db.accounts)
            ..where((row) => row.id.equals(account.id) & row.syncState.equals('SYNCED')))
              .write(const AccountsCompanion(isActive: Value(false)));
        }
      }
    });

    for (final raw in remoteBudgets) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.budgets)..where((b) => b.id.equals(id))).getSingleOrNull();
      if (local == null || remoteUpdated > local.updatedAt) {
        await db.into(db.budgets).insertOnConflictUpdate(BudgetsCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              category: row['category'] as String,
              period: row['period'] as String,
              limitPaise: (row['limit_paise'] as num).toInt(),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
            ));
        pulled++;
      }
    }

    for (final raw in remoteGoals) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.savingsGoals)..where((g) => g.id.equals(id))).getSingleOrNull();
      if (local == null || remoteUpdated > local.updatedAt) {
        await db.into(db.savingsGoals).insertOnConflictUpdate(SavingsGoalsCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              name: row['name'] as String,
              targetPaise: (row['target_paise'] as num).toInt(),
              savedPaise: Value((row['saved_paise'] as num? ?? 0).toInt()),
              targetDateMillis: (row['target_date_millis'] as num).toInt(),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
            ));
        pulled++;
      }
    }

    for (final raw in remoteBills) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.billsDebts)..where((b) => b.id.equals(id))).getSingleOrNull();
      if (local == null || remoteUpdated > local.updatedAt) {
        await db.into(db.billsDebts).insertOnConflictUpdate(BillsDebtsCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              name: row['name'] as String,
              category: row['category'] as String,
              amountPaise: (row['amount_paise'] as num).toInt(),
              dueDateMillis: (row['due_date_millis'] as num).toInt(),
              frequency: row['frequency'] as String,
              counterparty: Value(row['counterparty'] as String? ?? ''),
              isPaid: Value(row['is_paid'] as bool? ?? false),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
            ));
        pulled++;
      }
    }

    for (final raw in remoteInvestments) {
      final row = raw;
      final id = row['id'] as String;
      final remoteUpdated = DateTime.tryParse(row['updated_at']?.toString() ?? '')?.millisecondsSinceEpoch ?? 0;
      final local = await (db.select(db.investments)..where((i) => i.id.equals(id))).getSingleOrNull();
      final remoteOwner = row['owner_user_id'] as String? ?? '';
      if (local == null || remoteUpdated > local.updatedAt ||
          (remoteOwner != uid && local.visibility != (row['visibility'] as String? ?? 'FULLY_SHARED'))) {
        final sharedIds = ((row['shared_with_user_ids'] as List?) ?? []).map((e) => e.toString()).join(',');
        await db.into(db.investments).insertOnConflictUpdate(InvestmentsCompanion.insert(
              id: id,
              workspaceId: row['workspace_id'] as String,
              name: row['name'] as String,
              type: row['type'] as String,
              symbolOrFolio: Value(row['symbol_or_folio'] as String? ?? ''),
              quantity: (row['quantity'] as num).toDouble(),
              avgBuyPricePaise: (row['avg_buy_price_paise'] as num).toInt(),
              currentPricePaise: (row['current_price_paise'] as num).toInt(),
              interestRateBps: Value((row['interest_rate_bps'] as num? ?? 0).toInt()),
              ownerMemberId: Value(remoteOwner),
              visibility: Value(row['visibility'] as String? ?? 'FULLY_SHARED'),
              sharedWithCsv: Value(sharedIds),
              updatedAt: remoteUpdated > 0 ? remoteUpdated : DateTime.now().millisecondsSinceEpoch,
            ));
        pulled++;
      }
    }

    final remoteInvestmentIds = remoteInvestments.map((row) => row['id'] as String).toSet();
    final cachedInvestments = await db.select(db.investments).get();
    for (final investment in cachedInvestments) {
      final owner = memberUsers[investment.ownerMemberId] ?? investment.ownerMemberId;
      if (owner.isNotEmpty && owner != uid && remoteWorkspaceIds.contains(investment.workspaceId) &&
          !remoteInvestmentIds.contains(investment.id) && investment.visibility != 'PRIVATE') {
        await (db.update(db.investments)..where((row) => row.id.equals(investment.id) &
            row.updatedAt.equals(investment.updatedAt)))
          .write(const InvestmentsCompanion(visibility: Value('PRIVATE'), sharedWithCsv: Value('')));
      }
    }

    return SyncReport(
      pushedCount: pushed,
      pulledCount: pulled,
      conflictsResolved: conflicts,
      message: 'Synced: $pushed pushed, $pulled pulled ($conflicts conflict(s) resolved).',
    );
  }
}
