import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'domain.dart';
import 'money.dart';

class LedgerAccountModel {
  final String id;
  final String workspaceId;
  final String name;
  final AccountType type;
  final String institution;
  final String lastFourDigits;
  final Money creditLimit;
  final bool isDefaultCash;

  const LedgerAccountModel({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.type,
    this.institution = '',
    this.lastFourDigits = '',
    this.creditLimit = Money.zero,
    this.isDefaultCash = false,
  });

  AccountGroup get group => type.group;
}

class JournalLineModel {
  final String id;
  final String entryId;
  final String accountId;
  final Money debit;
  final Money credit;
  final String category;
  final String memo;
  final String? memberId;

  JournalLineModel({
    required this.id,
    required this.entryId,
    required this.accountId,
    this.debit = Money.zero,
    this.credit = Money.zero,
    this.category = '',
    this.memo = '',
    this.memberId,
  }) {
    if (debit.isNegative || credit.isNegative) {
      throw ArgumentError('Debit/credit must be non-negative');
    }
    if (!((debit.isPositive && credit.isZero) || (credit.isPositive && debit.isZero))) {
      throw ArgumentError('Journal line must have exactly one positive side');
    }
  }
}

class JournalEntryModel {
  final String id;
  final String workspaceId;
  final int timestampMillis;
  final TransactionKind kind;
  final String title;
  final String merchant;
  final PaymentMethod paymentMethod;
  final String referenceId;
  final String notes;
  final List<String> tags;
  final String? memberId;
  final String importSource;
  final String reconciliationStatus;
  final double confidenceScore;
  final String? linkedEntryId;
  final bool isDeleted;
  final List<JournalLineModel> lines;

  const JournalEntryModel({
    required this.id,
    required this.workspaceId,
    required this.timestampMillis,
    required this.kind,
    required this.title,
    this.merchant = '',
    this.paymentMethod = PaymentMethod.upi,
    this.referenceId = '',
    this.notes = '',
    this.tags = const [],
    this.memberId,
    this.importSource = 'manual',
    this.reconciliationStatus = 'PENDING',
    this.confidenceScore = 1.0,
    this.linkedEntryId,
    this.isDeleted = false,
    required this.lines,
  });

  Money get totalDebits => Money(lines.fold(0, (s, l) => s + l.debit.paise));
  Money get totalCredits => Money(lines.fold(0, (s, l) => s + l.credit.paise));
  Money get amount => totalDebits;
  bool get isBalanced => lines.length >= 2 && totalDebits == totalCredits && totalDebits.isPositive;

  String get primaryCategory {
    for (final l in lines) {
      if (l.category.isNotEmpty) return l.category;
    }
    return kind.displayName;
  }

  /// True when an expense entry is split across multiple expense categories or members.
  bool get isSplit => lines.where((l) => l.debit.isPositive).length > 1;
}

class FinancialSummary {
  final Money totalAssets;
  final Money totalLiabilities;
  final Money netWorth;
  final Money cashInHand;
  final Money bankAndUpi;
  final Money creditCardDue;
  final Money loansDue;
  final Money investmentLedger;
  final Money periodIncome;
  final Money periodExpense;
  final Money netSavings;
  final double savingsRatePercent;
  final Map<String, Money> expenseByCategory;
  final Map<String, Money> expenseByMember;
  final Map<String, Money> expenseByMerchant;

  const FinancialSummary({
    required this.totalAssets,
    required this.totalLiabilities,
    required this.netWorth,
    required this.cashInHand,
    required this.bankAndUpi,
    required this.creditCardDue,
    required this.loansDue,
    required this.investmentLedger,
    required this.periodIncome,
    required this.periodExpense,
    required this.netSavings,
    required this.savingsRatePercent,
    required this.expenseByCategory,
    required this.expenseByMember,
    required this.expenseByMerchant,
  });

  static const empty = FinancialSummary(
    totalAssets: Money.zero,
    totalLiabilities: Money.zero,
    netWorth: Money.zero,
    cashInHand: Money.zero,
    bankAndUpi: Money.zero,
    creditCardDue: Money.zero,
    loansDue: Money.zero,
    investmentLedger: Money.zero,
    periodIncome: Money.zero,
    periodExpense: Money.zero,
    netSavings: Money.zero,
    savingsRatePercent: 0,
    expenseByCategory: {},
    expenseByMember: {},
    expenseByMerchant: {},
  );
}

class AuditChainRecord {
  final String entryId;
  final String action;
  final String actorMemberId;
  final String summary;
  final int timestampMillis;
  final String previousHash;
  final String recordHash;

  const AuditChainRecord({
    required this.entryId,
    required this.action,
    required this.actorMemberId,
    required this.summary,
    required this.timestampMillis,
    required this.previousHash,
    required this.recordHash,
  });
}

/// Core Double-Entry Accounting Engine enforcing strict debit == credit invariants
/// in exact integer paise across every household financial flow.
class DoubleEntryEngine {
  static const genesisHash = '0000000000000000000000000000000000000000000000000000000000000000';

  static void validate(JournalEntryModel entry) {
    if (!entry.isBalanced) {
      throw StateError(
        'Unbalanced journal entry "${entry.title}": '
        'dr=${entry.totalDebits.paise}, cr=${entry.totalCredits.paise}, lines=${entry.lines.length}',
      );
    }
  }

  static Map<String, Money> computeAccountBalances(
    List<LedgerAccountModel> accounts,
    List<JournalEntryModel> entries,
  ) {
    final accMap = {for (final a in accounts) a.id: a};
    final net = <String, int>{};
    for (final e in entries) {
      if (e.isDeleted) continue;
      for (final l in e.lines) {
        final acc = accMap[l.accountId];
        if (acc == null) continue;
        final delta = (acc.group == AccountGroup.asset || acc.group == AccountGroup.expense)
            ? (l.debit.paise - l.credit.paise)
            : (l.credit.paise - l.debit.paise);
        net[acc.id] = (net[acc.id] ?? 0) + delta;
      }
    }
    return {for (final a in accounts) a.id: Money(net[a.id] ?? 0)};
  }

  static FinancialSummary summarize({
    required List<LedgerAccountModel> accounts,
    required List<JournalEntryModel> entries,
    required int periodStartMillis,
    required int periodEndMillis,
  }) {
    final accMap = {for (final a in accounts) a.id: a};
    final bals = computeAccountBalances(accounts, entries);

    var assets = 0, liabs = 0, cash = 0, bank = 0, cc = 0, loans = 0, inv = 0;
    for (final a in accounts) {
      final b = bals[a.id]?.paise ?? 0;
      if (a.group == AccountGroup.asset) {
        assets += b;
        if (a.type == AccountType.cashInHand) cash += b;
        if (a.type == AccountType.bankSavings || a.type == AccountType.bankCurrent || a.type == AccountType.upiWallet) {
          bank += b;
        }
        if (a.type == AccountType.investment || a.type == AccountType.fixedDeposit || a.type == AccountType.epfPpf || a.type == AccountType.goldSilver) {
          inv += b;
        }
      } else if (a.group == AccountGroup.liability) {
        liabs += b;
        if (a.type == AccountType.creditCard) cc += b;
        if (a.type == AccountType.loan) loans += b;
      }
    }

    var inc = 0, exp = 0;
    final byCat = <String, int>{};
    final byMem = <String, int>{};
    final byMerch = <String, int>{};

    for (final e in entries) {
      if (e.isDeleted) continue;
      if (e.timestampMillis < periodStartMillis || e.timestampMillis > periodEndMillis) continue;
      for (final l in e.lines) {
        final acc = accMap[l.accountId];
        if (acc == null) continue;
        if (acc.group == AccountGroup.expense) {
          final delta = l.debit.paise - l.credit.paise;
          exp += delta;
          final cat = l.category.isNotEmpty ? l.category : acc.name;
          byCat[cat] = (byCat[cat] ?? 0) + delta;
          final mem = l.memberId ?? e.memberId ?? 'Self';
          byMem[mem] = (byMem[mem] ?? 0) + delta;
          final merch = e.merchant.isNotEmpty ? e.merchant : e.title;
          byMerch[merch] = (byMerch[merch] ?? 0) + delta;
        } else if (acc.group == AccountGroup.income) {
          inc += l.credit.paise - l.debit.paise;
        }
      }
    }

    // Also include receivable/payable clarity for period net savings without double counting transfers.
    final savings = inc - exp;
    final sr = inc > 0 ? (savings / inc) * 100.0 : 0.0;

    Map<String, Money> sortedPositive(Map<String, int> m) {
      final list = m.entries.where((e) => e.value > 0).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return {for (final e in list) e.key: Money(e.value)};
    }

    return FinancialSummary(
      totalAssets: Money(assets),
      totalLiabilities: Money(liabs),
      netWorth: Money(assets - liabs),
      cashInHand: Money(cash),
      bankAndUpi: Money(bank),
      creditCardDue: Money(cc),
      loansDue: Money(loans),
      investmentLedger: Money(inv),
      periodIncome: Money(inc),
      periodExpense: Money(exp),
      netSavings: Money(savings),
      savingsRatePercent: sr,
      expenseByCategory: sortedPositive(byCat),
      expenseByMember: sortedPositive(byMem),
      expenseByMerchant: sortedPositive(byMerch),
    );
  }

  static String computeAuditHash({
    required String previousHash,
    required String entryId,
    required String action,
    required String actorMemberId,
    required String summary,
    required int timestampMillis,
  }) {
    final payload = '$previousHash|$entryId|$action|$actorMemberId|$summary|$timestampMillis';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  static bool verifyAuditChain(List<AuditChainRecord> records) {
    final sorted = [...records]..sort((a, b) => a.timestampMillis.compareTo(b.timestampMillis));
    var expectedPrev = genesisHash;
    for (final r in sorted) {
      if (r.previousHash != expectedPrev) return false;
      final recomputed = computeAuditHash(
        previousHash: r.previousHash,
        entryId: r.entryId,
        action: r.action,
        actorMemberId: r.actorMemberId,
        summary: r.summary,
        timestampMillis: r.timestampMillis,
      );
      if (recomputed != r.recordHash) return false;
      expectedPrev = r.recordHash;
    }
    return true;
  }

  static String fingerprint({
    required int timestampMillis,
    required Money amount,
    required String merchant,
    required String referenceId,
  }) {
    final normRef = referenceId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final dayBucket = timestampMillis ~/ 86400000;
    final normMerch = merchant.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final raw = normRef.isNotEmpty ? 'ref:$normRef:${amount.paise}' : 'fp:$dayBucket:${amount.paise}:$normMerch';
    return sha256.convert(utf8.encode(raw)).toString().substring(0, 24);
  }
}
