import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../data/app_database.dart';

class AlphaUser {
  final String id;
  final String email;
  const AlphaUser(this.id, this.email);
  factory AlphaUser.fromJson(Map<String, dynamic> j) => AlphaUser(j['id'] as String, j['email'] as String);
  Map<String, dynamic> toJson() => {'id': id, 'email': email};
}

class AlphaSession {
  final AlphaUser user;
  final String accessToken;
  final String? recoveryCode;
  const AlphaSession(this.user, this.accessToken, this.recoveryCode);
  factory AlphaSession.fromJson(Map<String, dynamic> j) => AlphaSession(
    AlphaUser.fromJson(Map<String, dynamic>.from(j['user'] as Map)),
    j['access_token'] as String, j['recovery_code'] as String?);
}

class SyncReport {
  final int pushedCount, pulledCount, conflictsResolved;
  final String message;
  const SyncReport({required this.pushedCount, required this.pulledCount,
    required this.conflictsResolved, required this.message});
}

/// Alpha Cloud owns authentication and sync. Tokens are stored in platform secure storage.
class AlphaSyncService {
  static const origin = String.fromEnvironment('ALPHA_CLOUD_ORIGIN',
    defaultValue: 'https://hostel-lawyers-asus-defeat.trycloudflare.com');
  static const gatewayPath = String.fromEnvironment('ALPHA_CLOUD_GATEWAY_PATH', defaultValue: '/api/finance/v1');
  static const _storage = FlutterSecureStorage();
  static const _sessionKey = 'alpha_finance_cloud_session_v1';
  static const _gatewayKey = 'alpha_finance_cloud_gateway_v1';
  final _events = StreamController<String?>.broadcast();
  final _summaryEvents = StreamController<int>.broadcast();
  List<Map<String, dynamic>> _summaries = const [];
  int _summaryRevision = 0;
  Stream<int> get summaryChanges => _summaryEvents.stream;
  List<Map<String, dynamic>> summariesFor(String workspaceId) =>
      _summaries.where((s) => s['workspaceId'] == workspaceId).toList(growable: false);
  void _setSummaries(List<Map<String, dynamic>> summaries) {
    _summaries = summaries;
    _summaryEvents.add(++_summaryRevision);
  }
  AlphaSession? _session;
  String? _gatewayCookie;
  String? _csrf;
  bool get isHostConnected => gatewayPath != '/api/finance/v1' || _gatewayCookie != null;
  Future<SyncReport>? _running;
  bool _ready = false;
  bool get isReady => _ready;
  AlphaUser? get currentUser => _session?.user;
  Stream<String?> get authChanges async* {
    yield currentUser?.id;
    yield* _events.stream;
  }

  Uri _uri(String path) {
    final u = Uri.parse(origin);
    if (u.scheme != 'https' || u.host.isEmpty || u.userInfo.isNotEmpty ||
        (u.path.isNotEmpty && u.path != '/') || u.hasQuery || u.hasFragment) {
      throw const FormatException('Alpha Cloud requires an HTTPS origin.');
    }
    return u.replace(path: '$gatewayPath/$path');
  }

  Future<void> connectHost(String username, String password, {String totp = ''}) async {
    final originUri = _uri('health').replace(path: '/api/auth/login');
    final client = http.Client();
    try {
      final request = http.Request('POST', originUri)..followRedirects = false;
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode({'username': username.trim(), 'password': password,
        if (totp.trim().isNotEmpty) 'totp_code': totp.trim()});
      final response = await http.Response.fromStream(await client.send(request).timeout(const Duration(seconds: 20)));
      if (response.statusCode != 200) throw StateError('Alpha Cloud host sign-in failed.');
      final cookie = RegExp(r'(?:^|,\s*)cloudhub_session=([^;,]+)')
          .firstMatch(response.headers['set-cookie'] ?? '')?.group(1);
      final data = jsonDecode(response.body) as Map;
      final csrf = data['csrf_token'] as String?;
      if (cookie == null || csrf == null || csrf.isEmpty) throw StateError('Cloud host session was not returned.');
      final probe = http.Request('GET', _uri('health'))..followRedirects = false;
      probe.headers['Cookie'] = 'cloudhub_session=$cookie';
      final access = await http.Response.fromStream(await client.send(probe).timeout(const Duration(seconds: 20)));
      if (access.statusCode == 403) throw StateError('This Cloud account does not have Finance access.');
      if (access.statusCode != 200) throw StateError('Finance gateway is unavailable.');
      await _storage.write(key: _gatewayKey, value: jsonEncode({'origin': origin, 'cookie': cookie, 'csrf': csrf}));
      _gatewayCookie = cookie;
      _csrf = csrf;
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> _request(String path, {Map<String, dynamic>? body,
      bool authenticated = true, String? token}) async {
    final req = http.Request(body == null ? 'GET' : 'POST', _uri(path))..followRedirects = false;
    req.headers['Accept'] = 'application/json';
    if (_gatewayCookie != null) {
      req.headers['Cookie'] = 'cloudhub_session=$_gatewayCookie';
      if (body != null && _csrf != null) req.headers['X-CSRF-Token'] = _csrf!;
    } else if (gatewayPath == '/api/finance/v1') {
      throw StateError('Connect the Alpha Cloud host first.');
    }
    final credential = token ?? (authenticated ? _session?.accessToken : null);
    if (authenticated && credential == null) throw StateError('Sign in to Alpha Cloud first.');
    if (credential != null) req.headers['Authorization'] = 'Bearer $credential';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      // The Alpha Cloud hosted-app proxy does not forward Authorization headers.
      req.body = jsonEncode({...body, if (credential != null) 'access_token': credential});
    }
    final client = http.Client();
    try {
      final response = await client.send(req).timeout(const Duration(seconds: 45));
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(const Duration(seconds: 45))) {
        if (bytes.length + chunk.length > 16 * 1024 * 1024) {
          throw StateError('Cloud response exceeds the size limit.');
        }
        bytes.addAll(chunk);
      }
      if (response.statusCode == 401) throw StateError('Invalid login credentials or expired cloud session.');
      if (response.statusCode == 409) throw StateError('Account or record conflict.');
      if (response.statusCode == 403) throw StateError('You do not have permission for this workspace.');
      if (response.statusCode == 429) throw StateError('Too many attempts. Try again later.');
      if (response.statusCode != 200) throw StateError('Alpha Cloud returned HTTP ${response.statusCode}.');
      return Map<String, dynamic>.from(jsonDecode(utf8.decode(bytes)) as Map);
    } finally {
      client.close();
    }
  }

  Future<bool> initialize() async {
    if (_ready) return true;
    _uri('health');
    final gateway = await _storage.read(key: _gatewayKey);
    if (gateway != null) {
      try {
        final data = jsonDecode(gateway) as Map;
        if (data['origin'] == origin) {
          _gatewayCookie = data['cookie'] as String;
          _csrf = data['csrf'] as String;
        }
      } catch (_) {
        await _storage.delete(key: _gatewayKey);
      }
    }
    final saved = await _storage.read(key: _sessionKey);
    if (saved != null) {
      try {
        final j = Map<String, dynamic>.from(jsonDecode(saved) as Map);
        if (j['origin'] == origin) {
          _session = AlphaSession.fromJson(Map<String, dynamic>.from(j['session'] as Map));
        }
      } catch (_) {
        await _storage.delete(key: _sessionKey);
      }
    }
    _ready = true;
    return true;
  }

  Future<AlphaSession> _authenticate(String path, String email, String password, {String? claimCode}) async {
    final health = await _request('health', authenticated: false);
    if (health['service'] != 'alpha-finance' || health['version'] != 1) {
      throw StateError('Alpha Cloud service is unavailable.');
    }
    final j = await _request(path, authenticated: false, body: {'email': email.trim(), 'password': password,
      if (claimCode != null) 'recovery_code': claimCode.trim()});
    final session = AlphaSession.fromJson(j);
    await _storage.write(key: _sessionKey, value: jsonEncode({'origin': origin,
      'session': {'user': session.user.toJson(), 'access_token': session.accessToken}}));
    _session = session;
    _setSummaries(const []);
    _events.add(session.user.id);
    return session;
  }

  Future<AlphaSession> signIn(String email, String password) => _authenticate('auth/login', email, password);
  Future<AlphaSession> signUp(String email, String password) => _authenticate('auth/register', email, password);
  Future<AlphaSession> claim(String email, String code, String password) =>
      _authenticate('auth/claim', email, password, claimCode: code);
  Future<void> recover(String email, String code, String password) async {
    await _request('auth/recover', authenticated: false,
      body: {'email': email.trim(), 'recovery_code': code.trim(), 'password': password});
  }
  Future<void> _signOut(bool all) async {
    final s = _session;
    if (s != null) {
      // Local sign-out succeeds even when offline. Remote revocation is best effort.
      try { await _request('auth/logout', token: s.accessToken, body: {'all': all}); } catch (_) {}
    }
    _session = null;
    _setSummaries(const []);
    await _storage.delete(key: _sessionKey);
    _events.add(null);
  }
  Future<void> signOut() => _signOut(false);
  Future<void> signOutAllDevices() => _signOut(true);
  Future<void> deleteCloudAccount() async {
    await _request('auth/delete', body: {'confirm': 'DELETE'});
    _session = null;
    _setSummaries(const []);
    await _storage.delete(key: _sessionKey);
    _events.add(null);
  }
  Future<String> createInvitation(String workspaceId, String role) async {
    final r = await _request('invites', body: {'workspace_id': workspaceId, 'role': role.toLowerCase()});
    return r['code'] as String;
  }
  Future<Map<String, dynamic>> acceptInvitation(String code, String name) =>
      _request('invites/accept', body: {'code': code.trim(), 'name': name.trim()});
  Future<bool> revokeInvitation(String workspaceId, String code) async {
    final result = await _request('invites/revoke', body: {'workspace_id': workspaceId, 'code': code.trim()});
    return result['revoked'] == true;
  }

  Future<SyncReport> syncWithRetry(AppDatabase db, {int maxAttempts = 3}) async {
    for (var n = 0; n < maxAttempts; n++) {
      try { return await syncBidirectional(db); } catch (_) {
        if (n + 1 < maxAttempts) await Future<void>.delayed(Duration(milliseconds: 600 * (1 << n)));
      }
    }
    return const SyncReport(pushedCount: 0, pulledCount: 0, conflictsResolved: 0,
      message: 'Sync deferred. Local records remain on this device.');
  }

  Future<SyncReport> syncBidirectional(AppDatabase db) {
    final running = _running;
    if (running != null) return running;
    return _running = _sync(db).whenComplete(() => _running = null);
  }

  Future<SyncReport> _sync(AppDatabase db) async {
    final uid = currentUser?.id;
    if (uid == null) return const SyncReport(pushedCount: 0, pulledCount: 0, conflictsResolved: 0,
      message: 'Offline mode. Sign in to Alpha Cloud to sync.');
    final members = await db.select(db.familyMembers).get();
    final owned = <String, FamilyMember>{};
    final allowed = <String>{};
    for (final m in members.where((m) => m.isActive)) {
      if (m.authUserId == uid || (m.authUserId.isEmpty && m.role.toLowerCase() == 'owner' && m.syncState != 'SYNCED')) {
        allowed.add(m.workspaceId);
        owned[m.workspaceId] = m;
      }
    }
    final workspaces = await db.select(db.workspaces).get();
    final creates = [
      for (final w in workspaces)
        if (allowed.contains(w.id) && owned[w.id]!.role.toLowerCase() == 'owner')
          {'data': w.toJson(), 'member_id': owned[w.id]!.id, 'member_name': owned[w.id]!.name},
    ];
    final changes = <Map<String, dynamic>>[];
    bool canSend(Map<String, dynamic> row) {
      final wid = row['workspaceId'] as String;
      final member = owned[wid];
      if (member == null) return false;
      final owner = row['ownerMemberId'] as String? ?? '';
      return owner.isEmpty || owner == member.id || owner == uid;
    }
    void add(String kind, Map<String, dynamic> row, [List<Map<String, dynamic>> lines = const []]) {
      if (canSend(row)) changes.add({'kind': kind, 'data': row, 'lines': lines});
    }
    for (final r in await db.select(db.accounts).get()) { add('accounts', r.toJson()); }
    final lines = <String, List<Map<String, dynamic>>>{};
    for (final l in await db.select(db.journalLines).get()) {
      lines.putIfAbsent(l.entryId, () => []).add(l.toJson());
    }
    for (final r in await db.select(db.journalEntries).get()) {
      add('entries', r.toJson(), lines[r.id] ?? const []);
    }
    for (final r in await db.select(db.budgets).get()) { add('budgets', r.toJson()); }
    for (final r in await db.select(db.savingsGoals).get()) { add('goals', r.toJson()); }
    for (final r in await db.select(db.billsDebts).get()) { add('bills', r.toJson()); }
    for (final r in await db.select(db.investments).get()) { add('investments', r.toJson()); }
    final result = await _request('sync', body: {'workspaces': creates, 'changes': changes});
    if (currentUser?.id != uid) throw StateError('Account changed during sync.');
    var pulled = 0;
    await db.transaction(() async {
      for (final raw in result['workspaces'] as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        final local = await (db.select(db.workspaces)..where((w) => w.id.equals(row['id'] as String))).getSingleOrNull();
        if (local != null && local.updatedAt > (row['updatedAt'] as int)) continue;
        await db.into(db.workspaces).insertOnConflictUpdate(Workspace.fromJson({...row, 'syncState': 'SYNCED'}));
      }
      for (final raw in result['members'] as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        await db.into(db.familyMembers).insertOnConflictUpdate(FamilyMember.fromJson(row));
      }
      // Accounts must exist before journal lines.
      final records = (result['records'] as List).map((r) => Map<String, dynamic>.from(r as Map)).toList()
        ..sort((a,b) => (a['kind'] == 'accounts' ? 0 : a['kind'] == 'entries' ? 2 : 1)
          .compareTo(b['kind'] == 'accounts' ? 0 : b['kind'] == 'entries' ? 2 : 1));
      for (final record in records) {
        final row = Map<String, dynamic>.from(record['data'] as Map);
        final id = row['id'] as String;
        final localTime = switch (record['kind']) {
          'accounts' => (await (db.select(db.accounts)..where((r) => r.id.equals(id))).getSingleOrNull())?.updatedAt,
          'entries' => (await (db.select(db.journalEntries)..where((r) => r.id.equals(id))).getSingleOrNull())?.updatedAt,
          'budgets' => (await (db.select(db.budgets)..where((r) => r.id.equals(id))).getSingleOrNull())?.updatedAt,
          'goals' => (await (db.select(db.savingsGoals)..where((r) => r.id.equals(id))).getSingleOrNull())?.updatedAt,
          'bills' => (await (db.select(db.billsDebts)..where((r) => r.id.equals(id))).getSingleOrNull())?.updatedAt,
          'investments' => (await (db.select(db.investments)..where((r) => r.id.equals(id))).getSingleOrNull())?.updatedAt,
          _ => null,
        };
        if (localTime != null && localTime > (row['updatedAt'] as int)) continue;
        switch (record['kind']) {
          case 'accounts':
            await db.into(db.accounts).insertOnConflictUpdate(Account.fromJson({...row, 'syncState': 'SYNCED'}));
          case 'entries':
            final entry = JournalEntry.fromJson({...row, 'syncState': 'SYNCED'});
            await db.into(db.journalEntries).insertOnConflictUpdate(entry);
            await (db.delete(db.journalLines)..where((l) => l.entryId.equals(entry.id))).go();
            for (final line in record['lines'] as List) {
              await db.into(db.journalLines).insert(JournalLine.fromJson(Map<String, dynamic>.from(line as Map)));
            }
          case 'budgets':
            await db.into(db.budgets).insertOnConflictUpdate(Budget.fromJson(row));
          case 'goals':
            await db.into(db.savingsGoals).insertOnConflictUpdate(SavingsGoal.fromJson(row));
          case 'bills':
            await db.into(db.billsDebts).insertOnConflictUpdate(BillsDebt.fromJson(row));
          case 'investments':
            await db.into(db.investments).insertOnConflictUpdate(Investment.fromJson(row));
        }
        pulled++;
      }
    });
    if (currentUser?.id == uid) {
      _setSummaries(((result['summaries'] as List?) ?? const [])
          .map((s) => Map<String, dynamic>.from(s as Map)).toList(growable: false));
    }
    return SyncReport(pushedCount: result['pushed'] as int, pulledCount: pulled, conflictsResolved: 0,
      message: 'Alpha Cloud synced: ${result['pushed']} uploaded, $pulled received.');
  }

  /// Explicitly link legacy owner workspaces to this new account after user confirmation.
  Future<void> migrateLocalOwners(AppDatabase db, {required String workspaceId}) async {
    final uid = currentUser?.id;
    if (uid == null) throw StateError('Sign in first.');
    await db.transaction(() async {
      final members = await db.select(db.familyMembers).get();
      for (final m in members.where((m) => m.workspaceId == workspaceId && m.isActive && m.role.toLowerCase() == 'owner')) {
        if (m.authUserId == uid) continue;
        final previous = m.authUserId;
        await (db.update(db.familyMembers)..where((r) => r.id.equals(m.id)))
          .write(FamilyMembersCompanion(authUserId: Value(uid), syncState: const Value('PENDING_UPLOAD')));
        // Map legacy auth IDs to the local member ID for owned private records.
        if (previous.isNotEmpty) {
          await (db.update(db.accounts)..where((r) => r.workspaceId.equals(m.workspaceId) & r.ownerMemberId.equals(previous)))
            .write(AccountsCompanion(ownerMemberId: Value(m.id)));
          await (db.update(db.journalEntries)..where((r) => r.workspaceId.equals(m.workspaceId) & r.ownerMemberId.equals(previous)))
            .write(JournalEntriesCompanion(ownerMemberId: Value(m.id)));
          await (db.update(db.investments)..where((r) => r.workspaceId.equals(m.workspaceId) & r.ownerMemberId.equals(previous)))
            .write(InvestmentsCompanion(ownerMemberId: Value(m.id)));
        }
      }
    });
  }
}
