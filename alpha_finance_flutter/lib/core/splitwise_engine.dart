import 'domain.dart';
import 'double_entry_engine.dart';
import 'money.dart';

/// A single simplified settlement transfer ("fromMember pays toMember amount").
class SettlementTransfer {
  final String fromMemberId;
  final String toMemberId;
  final Money amount;

  const SettlementTransfer({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });
}

class SplitwiseSummary {
  /// Positive = member is owed money; Negative = member owes money.
  final Map<String, Money> netBalanceByMember;
  final List<SettlementTransfer> simplifiedTransfers;
  final Money totalSharedSpend;
  final int sharedEntryCount;

  const SplitwiseSummary({
    required this.netBalanceByMember,
    required this.simplifiedTransfers,
    required this.totalSharedSpend,
    required this.sharedEntryCount,
  });

  bool get isAllSettled => simplifiedTransfers.isEmpty;
}

/// Splitwise-grade shared expense & minimal-transfer debt simplification engine.
/// Operates exclusively on privacy-authorized [JournalEntryModel]s and exact integer paise.
class SplitwiseEngine {
  static SplitwiseSummary compute({
    required List<JournalEntryModel> authorizedEntries,
    required Set<String> memberIds,
  }) {
    final netPaise = <String, int>{for (final id in memberIds) id: 0};
    var sharedSpendPaise = 0;
    var sharedCount = 0;

    for (final e in authorizedEntries) {
      if (e.isDeleted) continue;

      // Explicit settlement entries carry `payer -> payee` in tags/notes? Better:
      // Any `transfer` with tag `splitwise_settlement` and `notes`? We track settlements
      // directly via `memberId` (payer who paid back) + line `memberId` (recipient)!
      if (e.kind == TransactionKind.transfer && e.tags.contains('splitwise_settlement')) {
        final payer = e.memberId;
        final recipient = e.lines.where((l) => l.debit.isPositive && l.memberId != null && l.memberId != payer).firstOrNull?.memberId;
        if (payer != null && recipient != null && netPaise.containsKey(payer) && netPaise.containsKey(recipient)) {
          netPaise[payer] = netPaise[payer]! + e.amount.paise;
          netPaise[recipient] = netPaise[recipient]! - e.amount.paise;
        }
        continue;
      }

      if (e.kind != TransactionKind.expense) continue;
      final payer = e.memberId;
      if (payer == null || payer.isEmpty || !memberIds.contains(payer)) continue;

      // Debit lines represent each member's assigned share of the bill
      final shareLines = e.lines.where((l) => l.debit.isPositive && l.memberId != null && memberIds.contains(l.memberId)).toList();
      if (shareLines.isEmpty) continue;

      // Only treat as shared if split across >=2 distinct members OR paid on behalf of another member
      final involved = {payer, ...shareLines.map((l) => l.memberId!)};
      if (involved.length < 2) continue;

      sharedCount++;
      sharedSpendPaise += e.amount.paise;

      // Payer is credited with the full amount they paid for share lines
      final assignedTotal = shareLines.fold<int>(0, (s, l) => s + l.debit.paise);
      netPaise[payer] = (netPaise[payer] ?? 0) + assignedTotal;

      // Each share holder owes their exact share
      for (final l in shareLines) {
        final m = l.memberId!;
        netPaise[m] = (netPaise[m] ?? 0) - l.debit.paise;
      }
    }

    final transfers = simplifyDebts(netPaise);
    return SplitwiseSummary(
      netBalanceByMember: {for (final e in netPaise.entries) e.key: Money(e.value)},
      simplifiedTransfers: transfers,
      totalSharedSpend: Money(sharedSpendPaise),
      sharedEntryCount: sharedCount,
    );
  }

  /// Greedy minimal-transfer algorithm matching largest debtor with largest creditor.
  static List<SettlementTransfer> simplifyDebts(Map<String, int> netPaiseByMember) {
    final creditors = <({String id, int paise})>[];
    final debtors = <({String id, int paise})>[];

    for (final e in netPaiseByMember.entries) {
      if (e.value > 0) {
        creditors.add((id: e.key, paise: e.value));
      } else if (e.value < 0) {
        debtors.add((id: e.key, paise: -e.value));
      }
    }

    creditors.sort((a, b) => b.paise.compareTo(a.paise));
    debtors.sort((a, b) => b.paise.compareTo(a.paise));

    final result = <SettlementTransfer>[];
    var ci = 0;
    var di = 0;
    while (ci < creditors.length && di < debtors.length) {
      final cred = creditors[ci];
      final debt = debtors[di];
      final settled = cred.paise < debt.paise ? cred.paise : debt.paise;
      if (settled > 0) {
        result.add(SettlementTransfer(
          fromMemberId: debt.id,
          toMemberId: cred.id,
          amount: Money(settled),
        ));
      }
      final cRem = cred.paise - settled;
      final dRem = debt.paise - settled;
      if (cRem == 0) {
        ci++;
      } else {
        creditors[ci] = (id: cred.id, paise: cRem);
      }
      if (dRem == 0) {
        di++;
      } else {
        debtors[di] = (id: debt.id, paise: dRem);
      }
    }
    return result;
  }

  /// Splits [total] evenly across [memberIds], assigning leftover paise deterministically
  /// to the first participants so the sum matches [total] to the exact paisa!
  static List<({String memberId, Money amount})> equalSplit(Money total, List<String> memberIds) {
    if (memberIds.isEmpty) return const [];
    final base = total.paise ~/ memberIds.length;
    var rem = total.paise % memberIds.length;
    return [
      for (final id in memberIds)
        (memberId: id, amount: Money(base + (rem-- > 0 ? 1 : 0))),
    ];
  }

  /// Splits [total] by percentages (must sum close to 100%); adjusts final item for exact paise sum.
  static List<({String memberId, Money amount})> percentageSplit(Money total, Map<String, double> pctByMember) {
    if (pctByMember.isEmpty) return const [];
    final entries = pctByMember.entries.toList();
    var assigned = 0;
    final out = <({String memberId, Money amount})>[];
    for (var i = 0; i < entries.length; i++) {
      final amt = i == entries.length - 1
          ? total.paise - assigned
          : (total.paise * entries[i].value / 100.0).round();
      assigned += amt;
      out.add((memberId: entries[i].key, amount: Money(amt < 0 ? 0 : amt)));
    }
    return out;
  }
}
