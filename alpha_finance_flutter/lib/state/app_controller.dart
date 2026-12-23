import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/domain.dart';
import '../core/double_entry_engine.dart';
import '../core/money.dart';
import '../core/privacy_engine.dart';
import '../core/splitwise_engine.dart';
import '../data/app_database.dart';
import '../data/finance_repository.dart';
import '../data/repositories/bill_breakdown_repository.dart';
import '../domain/models/bill_models.dart';
import '../domain/use_cases/group_bills_use_case.dart';
import '../services/ai_service.dart';
import '../services/security_service.dart';
import '../services/supabase_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final repositoryProvider = Provider<FinanceRepository>((ref) => FinanceRepository(ref.watch(databaseProvider)));
final billBreakdownRepositoryProvider = Provider<BillBreakdownRepository>((ref) => BillBreakdownRepository(ref.watch(databaseProvider)));
final groupBillsUseCaseProvider = Provider<GroupBillsUseCase>((ref) => const GroupBillsUseCase());
final securityProvider = Provider<SecurityService>((ref) => SecurityService());
final supabaseProvider = Provider<SupabaseSyncService>((ref) => SupabaseSyncService());

final workspacesProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchWorkspaces());
final membersProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchMembers());
final accountsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchAccounts());
final entriesProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchEntries());
final budgetsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchBudgets());
final goalsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchGoals());
final billsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchBills());
final investmentsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchInvestments());
final learnedMappingsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchLearnedMappings());
final importBatchesProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchImportBatches());
final invitationsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchInvitations());
final vaultDocumentsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchVaultDocuments());
final receiptBreakdownsProvider = StreamProvider<Map<String, BillBreakdown>>((ref) => ref.watch(billBreakdownRepositoryProvider).watchAllBreakdowns());
final rawAccountsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchAccounts());
final rawJournalEntriesProvider = StreamProvider((ref) => (ref.watch(databaseProvider).select(ref.watch(databaseProvider).journalEntries)).watch());

class SimpleFlagNotifier extends Notifier<String> {
  final String initial;
  SimpleFlagNotifier(this.initial);
  @override
  String build() => initial;
  void set(String value) => state = value;
}

class BoolNotifier extends Notifier<bool> {
  final bool initial;
  BoolNotifier(this.initial);
  @override
  bool build() => initial;
  void set(bool value) => state = value;
  void toggle() => state = !state;
}

final activeWorkspaceIdProvider = NotifierProvider<SimpleFlagNotifier, String>(() => SimpleFlagNotifier('ws_personal'));
final combinedViewProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final privacyMaskedProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final darkModeProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final amoledModeProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final languageProvider = NotifierProvider<SimpleFlagNotifier, String>(() => SimpleFlagNotifier('en'));
final unlockedProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final supabaseReadyProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final authChoiceDoneProvider = NotifierProvider<BoolNotifier, bool>(() => BoolNotifier(false));
final authSessionChangesProvider = StreamProvider<String?>((ref) {
  ref.watch(supabaseReadyProvider);
  ref.watch(authChoiceDoneProvider);
  final connection = ref.watch(supabaseProvider).client;
  return connection?.auth.onAuthStateChange.map((event) => event.session?.user.id) ??
      Stream.value(null);
});


class BudgetProgress {
  final Budget budget;
  final Money spent;
  final Money limit;
  final double ratio;
  const BudgetProgress(this.budget, this.spent, this.limit, this.ratio);
}

class HouseholdSnapshot {
  final String workspaceId;
  final String workspaceName;
  final String viewerMemberId;
  final Map<String, String> viewerIdentityByWorkspace;
  final List<Workspace> availableWorkspaces;
  final List<Investment> visibleInvestments;
  final Map<String, String> memberAuthIdentities;

  bool canReadDocument(VaultDocument document) {
    final viewer = viewerIdentityByWorkspace[document.workspaceId];
    if (viewer == null) return false;
    final owner = memberAuthIdentities[document.ownerMemberId] ?? document.ownerMemberId;
    if (owner.isNotEmpty && owner == viewer) return true;
    final personal = availableWorkspaces.any((workspace) => workspace.id == document.workspaceId &&
        workspace.type.toUpperCase() == 'PERSONAL');
    if (personal) return owner.isEmpty;
    final visibility = VisibilityLevel.fromCode(document.visibility);
    if (visibility == VisibilityLevel.fullyShared) return true;
    return visibility == VisibilityLevel.selective && document.sharedWithCsv.split(',')
        .any((id) => (memberAuthIdentities[id] ?? id).isNotEmpty && (memberAuthIdentities[id] ?? id) == viewer);
  }

  bool ownsRecord(PrivacyMeta meta, String workspaceId) =>
      viewerIdentityByWorkspace.containsKey(workspaceId) &&
      (meta.ownerMemberId.isEmpty || meta.ownerMemberId == viewerIdentityByWorkspace[workspaceId]);
  final List<LedgerAccountModel> accounts;
  final List<JournalEntryModel> entries;
  final List<JournalEntryModel> aggregateEntries;
  final List<FamilyMember> members;
  final Map<String, String> memberNames;
  final Map<String, PrivacyMeta> entryPrivacyMeta;
  final Map<String, PrivacyMeta> accountPrivacyMeta;
  final FinancialSummary summary;
  final Money personalCompleteExpense;
  final Money sharedHouseholdExpense;
  final int hiddenPrivateCount;
  final AiIntelligenceReport aiReport;
  final List<BudgetProgress> budgetProgress;
  final Money investmentCurrentTotal;
  final Money investmentCostTotal;
  final SplitwiseSummary splitwise;

  const HouseholdSnapshot({
    required this.workspaceId,
    required this.workspaceName,
    required this.viewerMemberId,
    required this.viewerIdentityByWorkspace,
    required this.availableWorkspaces,
    required this.visibleInvestments,
    required this.memberAuthIdentities,
    required this.accounts,
    required this.entries,
    required this.aggregateEntries,
    required this.members,
    required this.memberNames,
    required this.entryPrivacyMeta,
    required this.accountPrivacyMeta,
    required this.summary,
    required this.personalCompleteExpense,
    required this.sharedHouseholdExpense,
    required this.hiddenPrivateCount,
    required this.aiReport,
    required this.budgetProgress,
    required this.investmentCurrentTotal,
    required this.investmentCostTotal,
    required this.splitwise,
  });
}

final householdSnapshotProvider = Provider<HouseholdSnapshot>((ref) {
  final workspaces = ref.watch(workspacesProvider).value ?? [];
  final rawAccounts = ref.watch(accountsProvider).value ?? [];
  final rawEntries = ref.watch(entriesProvider).value ?? [];
  final rawEntryRows = ref.watch(rawJournalEntriesProvider).value ?? [];
  final rawMembers = ref.watch(membersProvider).value ?? [];
  final rawBudgets = ref.watch(budgetsProvider).value ?? [];
  final rawInvestments = ref.watch(investmentsProvider).value ?? [];
  final activeId = ref.watch(activeWorkspaceIdProvider);
  ref.watch(authSessionChangesProvider);
  final authUserId = ref.watch(supabaseProvider).currentUser?.id;
  final combined = ref.watch(combinedViewProvider);

  final ownMembers = <String, FamilyMember>{
    for (final member in rawMembers)
      if (authUserId == null
          ? member.authUserId.isEmpty && member.syncState != 'SYNCED' &&
              member.role.toLowerCase() == 'owner'
          : member.authUserId == authUserId)
        member.workspaceId: member,
  };
  final allowedWorkspaces = {
    for (final workspace in workspaces)
      if (ownMembers.containsKey(workspace.id) ||
          (workspace.syncState != 'SYNCED' &&
              !rawMembers.any((member) => member.workspaceId == workspace.id &&
                  member.authUserId.isNotEmpty)))
        workspace.id: workspace,
  };
  final activeWs = allowedWorkspaces[activeId] ?? allowedWorkspaces.values.firstOrNull;
  final wsId = activeWs?.id ?? 'ws_personal';
  final scope = combined ? allowedWorkspaces.keys.toSet() : {if (activeWs != null) wsId};
  final scopedMembers = rawMembers.where((member) => scope.contains(member.workspaceId)).toList();
  final effectiveViewerId = ownMembers[wsId]?.id ??
      (activeWs != null && activeWs.syncState != 'SYNCED'
          ? scopedMembers.where((member) => member.workspaceId == wsId &&
              member.role.toLowerCase() == 'owner' && member.authUserId.isEmpty).firstOrNull?.id
          : null) ?? '';
  String viewerFor(String workspaceId) => authUserId ?? ownMembers[workspaceId]?.id ?? '';
  bool isPersonal(String workspaceId) => allowedWorkspaces[workspaceId]?.type.toUpperCase() == 'PERSONAL';
  final ownerIds = {
    for (final member in rawMembers)
      if (member.authUserId.isNotEmpty) member.id: member.authUserId
      else if (authUserId != null && allowedWorkspaces[member.workspaceId]?.syncState != null &&
          allowedWorkspaces[member.workspaceId]?.syncState != 'SYNCED' &&
          !ownMembers.containsKey(member.workspaceId) && member.role.toLowerCase() == 'owner')
        member.id: authUserId,
  };
  String privacyId(String id) => authUserId == null ? id : ownerIds[id] ?? id;

  // Build authoritative privacy metadata maps from Drift v3 columns
  final accountMeta = <String, PrivacyMeta>{
    for (final a in rawAccounts)
      a.id: PrivacyMeta(
        ownerMemberId: privacyId(a.ownerMemberId),
        visibility: VisibilityLevel.fromCode(a.visibility),
        sharedWithMemberIds: a.sharedWithCsv.split(',').where((s) => s.isNotEmpty).map(privacyId).toSet(),
      ),
  };
  final entryMeta = <String, PrivacyMeta>{
    for (final row in rawEntryRows)
      row.id: PrivacyMeta(
        ownerMemberId: privacyId(row.ownerMemberId.isNotEmpty ? row.ownerMemberId : (row.memberId ?? '')),
        visibility: VisibilityLevel.fromCode(row.visibility),
        sharedWithMemberIds: row.sharedWithCsv.split(',').where((s) => s.isNotEmpty).map(privacyId).toSet(),
      ),
  };

  final scopedRawAccounts = rawAccounts.where((a) => scope.contains(a.workspaceId));
  final visibleAccounts = scopedRawAccounts
      .where((a) => (accountMeta[a.id] ?? const PrivacyMeta(ownerMemberId: '')).canViewerAccess(viewerFor(a.workspaceId), isPersonalWorkspace: isPersonal(a.workspaceId)))
      .map((a) => LedgerAccountModel(
            id: a.id,
            workspaceId: a.workspaceId,
            name: a.name,
            type: AccountType.fromName(a.type),
            institution: a.institution,
            lastFourDigits: a.lastFourDigits,
            creditLimit: Money(a.creditLimitPaise),
            isDefaultCash: a.isDefaultCash,
          ))
      .toList();

  final readableAccountIds = visibleAccounts.map((account) => account.id).toSet();
  final entriesByWorkspace = <String, List<JournalEntryModel>>{};
  for (final entry in rawEntries) {
    if (scope.contains(entry.workspaceId) && entryMeta.containsKey(entry.id) &&
        entry.lines.length >= 2 && entry.lines.every((line) => readableAccountIds.contains(line.accountId))) {
      entriesByWorkspace.putIfAbsent(entry.workspaceId, () => []).add(entry);
    }
  }
  final timelineEntries = <JournalEntryModel>[];
  final aggregateEntries = <JournalEntryModel>[];
  var hiddenPrivateCount = 0;
  for (final workspace in entriesByWorkspace.entries) {
    final projection = PrivacyProjectionEngine.projectEntries(
      viewerMemberId: viewerFor(workspace.key),
      entries: workspace.value,
      entryMetaById: entryMeta,
      accountMetaById: accountMeta,
      isPersonalWorkspace: isPersonal(workspace.key),
    );
    timelineEntries.addAll(projection.timelineEntries);
    aggregateEntries.addAll(projection.aggregateEntries);
    hiddenPrivateCount += projection.hiddenPrivateCount;
  }
  timelineEntries.sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));

  final scopedInv = rawInvestments.where((investment) =>
      scope.contains(investment.workspaceId) &&
      PrivacyMeta(
        ownerMemberId: privacyId(investment.ownerMemberId),
        visibility: VisibilityLevel.fromCode(investment.visibility),
        sharedWithMemberIds: investment.sharedWithCsv.split(',')
            .where((id) => id.isNotEmpty).map(privacyId).toSet(),
      ).canViewerAccess(viewerFor(investment.workspaceId),
          isPersonalWorkspace: isPersonal(investment.workspaceId)));
  final memberNames = {for (final member in scopedMembers) member.id: member.name};
  final scopedBudgets = rawBudgets.where((budget) => scope.contains(budget.workspaceId));
  final expenseAccountIds = {
    for (final account in visibleAccounts)
      if (account.group == AccountGroup.expense) account.id,
  };

  final now = DateTime.now();
  final (mStart, mEnd) = IndianFinancialYear.monthRange(now);
  final summary = DoubleEntryEngine.summarize(
    accounts: visibleAccounts,
    entries: aggregateEntries,
    periodStartMillis: mStart.millisecondsSinceEpoch,
    periodEndMillis: now.millisecondsSinceEpoch,
  );

  final splitTotals = PrivacyProjectionEngine.splitPersonalVsShared(
    ownEntries: aggregateEntries.where((entry) {
      final owner = entryMeta[entry.id]?.ownerMemberId ?? '';
      final viewer = viewerFor(entry.workspaceId);
      return owner == viewer || (owner.isEmpty && isPersonal(entry.workspaceId));
    }).toList(),
    entryMetaById: entryMeta,
    periodStartMillis: mStart.millisecondsSinceEpoch,
    periodEndMillis: now.millisecondsSinceEpoch,
  );

  final monthlyBudgetLimits = <String, Money>{};
  for (final budget in scopedBudgets.where((budget) => budget.period.toUpperCase() == 'MONTHLY')) {
    monthlyBudgetLimits.update(budget.category, (total) => total + Money(budget.limitPaise),
        ifAbsent: () => Money(budget.limitPaise));
  }
  final aiReport = AiIntelligenceService.analyze(
    accounts: visibleAccounts,
    entries: aggregateEntries,
    monthlyBudgetLimits: monthlyBudgetLimits,
  );
  final invCur = Money(scopedInv.fold(0, (s, i) => s + (i.quantity * i.currentPricePaise).round()));
  final invCost = Money(scopedInv.fold(0, (s, i) => s + (i.quantity * i.avgBuyPricePaise).round()));
  final splitwise = SplitwiseEngine.compute(
    authorizedEntries: timelineEntries,
    memberIds: scopedMembers.map((m) => m.id).toSet(),
  );

  final todayStart = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
  final weekStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)).millisecondsSinceEpoch;
  final fy = IndianFinancialYear.current();
  final fyStart = fy.startDate.millisecondsSinceEpoch;
  final fyEnd = fy.endDate.add(const Duration(days: 1)).millisecondsSinceEpoch - 1;

  final budgetProgress = scopedBudgets.map((b) {
    final (startMs, endMs) = switch (b.period.toUpperCase()) {
      'DAILY' => (todayStart, now.millisecondsSinceEpoch),
      'WEEKLY' => (weekStart, now.millisecondsSinceEpoch),
      'ANNUAL' => (fyStart, fyEnd),
      _ => (mStart.millisecondsSinceEpoch, mEnd.millisecondsSinceEpoch),
    };
    final spentPaise = aggregateEntries
        .where((entry) => entry.workspaceId == b.workspaceId &&
            entry.timestampMillis >= startMs && entry.timestampMillis <= endMs)
        .expand((entry) => entry.lines)
        .where((line) => expenseAccountIds.contains(line.accountId) &&
            line.category.toLowerCase() == b.category.toLowerCase())
        .fold<int>(0, (total, line) => total + line.debit.paise - line.credit.paise);
    final limit = Money(b.limitPaise);
    final ratio = limit.isPositive ? spentPaise / limit.paise : 0.0;
    return BudgetProgress(b, Money(spentPaise), limit, ratio);
  }).toList();

  return HouseholdSnapshot(
    workspaceId: wsId,
    workspaceName: combined ? 'All Households' : (activeWs?.name ?? 'Personal'),
    viewerMemberId: effectiveViewerId,
    viewerIdentityByWorkspace: {for (final id in scope) id: viewerFor(id)},
    availableWorkspaces: allowedWorkspaces.values.toList(),
    visibleInvestments: scopedInv.toList(),
    memberAuthIdentities: authUserId == null ? const {} : ownerIds,
    accounts: visibleAccounts,
    entries: timelineEntries,
    aggregateEntries: aggregateEntries,
    members: scopedMembers,
    memberNames: memberNames,
    entryPrivacyMeta: entryMeta,
    accountPrivacyMeta: accountMeta,
    summary: summary,
    personalCompleteExpense: splitTotals.personalTotal,
    sharedHouseholdExpense: splitTotals.sharedTotal,
    hiddenPrivateCount: hiddenPrivateCount,
    aiReport: aiReport,
    budgetProgress: budgetProgress,
    investmentCurrentTotal: invCur,
    investmentCostTotal: invCost,
    splitwise: splitwise,
  );
});

class ReportingPeriodNotifier extends Notifier<(DateTime, DateTime)?> {
  @override
  (DateTime, DateTime)? build() => null;

  void select((DateTime, DateTime)? period) => state = period;
}

final reportingPeriodProvider = NotifierProvider<ReportingPeriodNotifier, (DateTime, DateTime)?>(
  ReportingPeriodNotifier.new,
);

final reportingSummaryProvider = Provider<FinancialSummary>((ref) {
  final snapshot = ref.watch(householdSnapshotProvider);
  final period = ref.watch(reportingPeriodProvider);
  if (period == null) return snapshot.summary;
  final (start, end) = period;
  final now = DateTime.now().millisecondsSinceEpoch;
  final inclusiveEnd = DateTime(end.year, end.month, end.day + 1).millisecondsSinceEpoch - 1;
  return DoubleEntryEngine.summarize(
    accounts: snapshot.accounts,
    entries: snapshot.aggregateEntries,
    periodStartMillis: start.millisecondsSinceEpoch,
    periodEndMillis: inclusiveEnd > now ? now : inclusiveEnd,
  );
});

final reportEntriesProvider = Provider<List<JournalEntryModel>>((ref) {
  final snapshot = ref.watch(householdSnapshotProvider);
  final now = DateTime.now();
  final (start, endDay) = ref.watch(reportingPeriodProvider) ??
      (DateTime(now.year, now.month), now);
  final end = DateTime(endDay.year, endDay.month, endDay.day + 1).millisecondsSinceEpoch;
  return snapshot.entries.where((entry) =>
      entry.timestampMillis >= start.millisecondsSinceEpoch &&
      entry.timestampMillis < end && entry.timestampMillis <= now.millisecondsSinceEpoch).toList();
});

final reportPeriodLabelProvider = Provider<String>((ref) {
  final now = DateTime.now();
  final (start, end) = ref.watch(reportingPeriodProvider) ?? (DateTime(now.year, now.month), now);
  String label(DateTime date) => '${date.day}/${date.month}/${date.year}';
  return '${label(start)} – ${label(end)}';
});
