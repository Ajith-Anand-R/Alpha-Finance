import '../core/double_entry_engine.dart';
import '../core/money.dart';

/// Granular visibility modes enforced at DB, API, Sync, Analytics, AI, Search,
/// Notification, Attachment, and Report Export levels.
enum VisibilityLevel {
  fullyShared('FULLY_SHARED', 'Fully Shared', 'Visible to all family members'),
  amountOnly('AMOUNT_ONLY', 'Amount Only', 'Family sees amount, not merchant/notes/category'),
  summaryOnly('SUMMARY_ONLY', 'Summary Only', 'Included in totals only; hidden from timelines'),
  privateOnly('PRIVATE', 'Completely Private', 'Hidden from everyone, including family admins'),
  selective('SELECTIVE', 'Selectively Shared', 'Visible only to chosen family members');

  final String code;
  final String displayName;
  final String description;
  const VisibilityLevel(this.code, this.displayName, this.description);

  static VisibilityLevel fromCode(String? raw) {
    final norm = (raw ?? '').toUpperCase();
    for (final v in VisibilityLevel.values) {
      if (v.code == norm) return v;
    }
    return VisibilityLevel.fullyShared;
  }
}

/// Metadata attached to any privacy-controlled financial record.
class PrivacyMeta {
  final String ownerMemberId;
  final VisibilityLevel visibility;
  final Set<String> sharedWithMemberIds;

  const PrivacyMeta({
    required this.ownerMemberId,
    this.visibility = VisibilityLevel.fullyShared,
    this.sharedWithMemberIds = const {},
  });

  bool canViewerAccess(String viewerMemberId, {required bool isPersonalWorkspace}) {
    if (isPersonalWorkspace) return ownerMemberId == viewerMemberId || ownerMemberId.isEmpty;
    if (ownerMemberId.isEmpty || ownerMemberId == viewerMemberId) return true;
    // CRITICAL INVARIANT: Even family OWNER/ADMIN CANNOT bypass PRIVATE or unshared SELECTIVE!
    return switch (visibility) {
      VisibilityLevel.privateOnly => false,
      VisibilityLevel.selective => sharedWithMemberIds.contains(viewerMemberId),
      VisibilityLevel.fullyShared || VisibilityLevel.amountOnly || VisibilityLevel.summaryOnly => true,
    };
  }
}

class ProjectedLedgerResult {
  final List<JournalEntryModel> timelineEntries; // excludes SUMMARY_ONLY, PRIVATE, unshared SELECTIVE
  final List<JournalEntryModel> aggregateEntries; // includes SUMMARY_ONLY for totals ONLY; never PRIVATE/unshared
  final int hiddenPrivateCount; // internal diagnostic (NEVER exposed as amount!)

  const ProjectedLedgerResult({
    required this.timelineEntries,
    required this.aggregateEntries,
    required this.hiddenPrivateCount,
  });
}

/// Single authoritative Privacy Projection Layer preventing direct OR indirect
/// leakage across Dashboards, Timelines, Search, Analytics, AI Assistant,
/// Notifications, and PDF/Excel/CSV Exports.
class PrivacyProjectionEngine {
  static bool canAccessAccount({
    required String viewerMemberId,
    required PrivacyMeta meta,
    required bool isPersonalWorkspace,
  }) =>
      meta.canViewerAccess(viewerMemberId, isPersonalWorkspace: isPersonalWorkspace);

  /// Projects journal entries for a specific viewer.
  /// - `owner` always sees 100% of their own records (exact personal totals).
  /// - Any non-owner (including family ADMIN/OWNER) has:
  ///   - `PRIVATE` & unshared `SELECTIVE` completely dropped (zero aggregate leakage!).
  ///   - `AMOUNT_ONLY` scrubbed: merchant/title/category/notes/reference/receipt masked.
  ///   - `SUMMARY_ONLY` dropped from individual timelines, retained only for aggregate sums.
  ///   - Entries touching a viewer-inaccessible account completely dropped!
  static ProjectedLedgerResult projectEntries({
    required String viewerMemberId,
    required List<JournalEntryModel> entries,
    required Map<String, PrivacyMeta> entryMetaById,
    required Map<String, PrivacyMeta> accountMetaById,
    required bool isPersonalWorkspace,
  }) {
    final timeline = <JournalEntryModel>[];
    final aggregates = <JournalEntryModel>[];
    var hidden = 0;

    for (final e in entries) {
      if (e.isDeleted) continue;
      final meta = entryMetaById[e.id] ?? PrivacyMeta(ownerMemberId: e.memberId ?? '');

      // Check account-level privacy for every account touched by the entry
      final touchesHiddenAccount = e.lines.any((l) {
        final accMeta = accountMetaById[l.accountId];
        if (accMeta == null) return false;
        return !accMeta.canViewerAccess(viewerMemberId, isPersonalWorkspace: isPersonalWorkspace);
      });

      final canSeeEntry = meta.canViewerAccess(viewerMemberId, isPersonalWorkspace: isPersonalWorkspace);
      if (touchesHiddenAccount || !canSeeEntry) {
        hidden++;
        continue;
      }

      final isOwner = meta.ownerMemberId.isEmpty || meta.ownerMemberId == viewerMemberId;
      if (isOwner) {
        timeline.add(e);
        aggregates.add(e);
        continue;
      }

      switch (meta.visibility) {
        case VisibilityLevel.fullyShared:
        case VisibilityLevel.selective:
          timeline.add(e);
          aggregates.add(e);
        case VisibilityLevel.amountOnly:
          final redacted = _scrubToAmountOnly(e);
          timeline.add(redacted);
          aggregates.add(redacted);
        case VisibilityLevel.summaryOnly:
          // Strictly excluded from timeline/search/drill-down; safe aggregate-only copy
          aggregates.add(_scrubToSummaryOnly(e));
        case VisibilityLevel.privateOnly:
          hidden++;
      }
    }

    return ProjectedLedgerResult(
      timelineEntries: timeline,
      aggregateEntries: aggregates,
      hiddenPrivateCount: hidden,
    );
  }

  /// Projects aggregate totals strictly from `aggregateEntries` so hidden items
  /// can NEVER leak indirectly via Net Worth, Cash-in-Hand, Category totals, or AI prompts!
  static FinancialSummary summarizeAuthorized({
    required String viewerMemberId,
    required List<LedgerAccountModel> accounts,
    required List<JournalEntryModel> entries,
    required Map<String, PrivacyMeta> entryMetaById,
    required Map<String, PrivacyMeta> accountMetaById,
    required bool isPersonalWorkspace,
    required int periodStartMillis,
    required int periodEndMillis,
  }) {
    final visibleAccounts = accounts
        .where((a) => (accountMetaById[a.id] ?? const PrivacyMeta(ownerMemberId: '')).canViewerAccess(viewerMemberId, isPersonalWorkspace: isPersonalWorkspace))
        .toList();
    final projected = projectEntries(
      viewerMemberId: viewerMemberId,
      entries: entries,
      entryMetaById: entryMetaById,
      accountMetaById: accountMetaById,
      isPersonalWorkspace: isPersonalWorkspace,
    );
    return DoubleEntryEngine.summarize(
      accounts: visibleAccounts,
      entries: projected.aggregateEntries,
      periodStartMillis: periodStartMillis,
      periodEndMillis: periodEndMillis,
    );
  }

  /// Anti-search-oracle filter: searching a hidden merchant must NEVER return a hit.
  static List<JournalEntryModel> searchAuthorized(
    ProjectedLedgerResult projected,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return projected.timelineEntries;
    return projected.timelineEntries.where((e) {
      return e.title.toLowerCase().contains(q) ||
          e.merchant.toLowerCase().contains(q) ||
          e.primaryCategory.toLowerCase().contains(q) ||
          e.referenceId.toLowerCase().contains(q) ||
          e.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  static JournalEntryModel _scrubToAmountOnly(JournalEntryModel e) => JournalEntryModel(
        id: e.id,
        workspaceId: e.workspaceId,
        timestampMillis: e.timestampMillis,
        kind: e.kind,
        title: 'Private Item',
        merchant: 'Private Item',
        paymentMethod: e.paymentMethod,
        referenceId: '',
        notes: '',
        tags: const [],
        memberId: e.memberId,
        importSource: 'redacted',
        reconciliationStatus: e.reconciliationStatus,
        confidenceScore: e.confidenceScore,
        lines: [
          for (final l in e.lines)
            JournalLineModel(
              id: l.id,
              entryId: l.entryId,
              accountId: l.accountId,
              debit: l.debit,
              credit: l.credit,
              category: l.debit.isPositive ? 'Private (Amount Only)' : '',
              memo: '',
              memberId: l.memberId,
            ),
        ],
      );

  static JournalEntryModel _scrubToSummaryOnly(JournalEntryModel e) => JournalEntryModel(
        id: e.id,
        workspaceId: e.workspaceId,
        timestampMillis: e.timestampMillis,
        kind: e.kind,
        title: 'Shared Summary Item',
        merchant: 'Shared Summary Item',
        paymentMethod: e.paymentMethod,
        referenceId: '',
        notes: '',
        tags: const [],
        memberId: e.memberId,
        importSource: 'summary_only',
        reconciliationStatus: e.reconciliationStatus,
        lines: [
          for (final l in e.lines)
            JournalLineModel(
              id: l.id,
              entryId: l.entryId,
              accountId: l.accountId,
              debit: l.debit,
              credit: l.credit,
              category: l.category,
              memo: '',
              memberId: l.memberId,
            ),
        ],
      );

  /// Computes crisp distinction between a user's Complete Personal Total and Shared Household Total.
  static ({Money personalTotal, Money sharedTotal}) splitPersonalVsShared({
    required List<JournalEntryModel> ownEntries,
    required Map<String, PrivacyMeta> entryMetaById,
    required int periodStartMillis,
    required int periodEndMillis,
  }) {
    var personalPaise = 0;
    var sharedPaise = 0;
    for (final e in ownEntries) {
      if (e.isDeleted) continue;
      if (e.timestampMillis < periodStartMillis || e.timestampMillis > periodEndMillis) continue;
      final isExpense = e.kind.name == 'expense';
      final isRefund = e.kind.name == 'refund';
      if (!isExpense && !isRefund) continue;
      final delta = isRefund ? -e.amount.paise : e.amount.paise;
      personalPaise += delta;
      final meta = entryMetaById[e.id];
      if (meta == null || meta.visibility != VisibilityLevel.privateOnly) {
        sharedPaise += delta;
      }
    }
    return (personalTotal: Money(personalPaise), sharedTotal: Money(sharedPaise));
  }
}
