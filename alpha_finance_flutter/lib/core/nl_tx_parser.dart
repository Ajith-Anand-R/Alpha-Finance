import 'domain.dart';
import 'money.dart';
import '../services/ai_service.dart';

/// Parsed natural-language transaction draft. ALWAYS presented to the user
/// for explicit confirmation before modifying the double-entry ledger!
class NaturalLanguageTxDraft {
  final TransactionKind kind;
  final Money amount;
  final String merchant;
  final String category;
  final PaymentMethod paymentMethod;
  final DateTime date;
  final String rawQuery;
  final double confidence;
  final String? accountHint;

  const NaturalLanguageTxDraft({
    required this.kind,
    required this.amount,
    required this.merchant,
    required this.category,
    required this.paymentMethod,
    required this.date,
    required this.rawQuery,
    required this.confidence,
    this.accountHint,
  });

  NaturalLanguageTxDraft copyWith({
    TransactionKind? kind,
    Money? amount,
    String? merchant,
    String? category,
    PaymentMethod? paymentMethod,
    DateTime? date,
    String? accountHint,
  }) =>
      NaturalLanguageTxDraft(
        kind: kind ?? this.kind,
        amount: amount ?? this.amount,
        merchant: merchant ?? this.merchant,
        category: category ?? this.category,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        date: date ?? this.date,
        rawQuery: rawQuery,
        confidence: confidence,
        accountHint: accountHint ?? this.accountHint,
      );

  String get summaryLine {
    final now = DateTime.now();
    final sameDay = date.year == now.year && date.month == now.month && date.day == now.day;
    final yest = now.subtract(const Duration(days: 1));
    final isYest = date.year == yest.year && date.month == yest.month && date.day == yest.day;
    final dateLabel = sameDay ? 'Today' : (isYest ? 'Yesterday' : '${date.day}/${date.month}/${date.year}');
    return '${kind.displayName}: ${amount.formatIndian()} • $merchant [$category] via ${paymentMethod.displayName} • $dateLabel';
  }
}

enum AssistantTaskKind { transaction, setBudget, addGoal, addBill }

/// A structured action proposed by Alpha AI Assistant (always confirmed before saving).
class AssistantTaskDraft {
  final AssistantTaskKind taskKind;
  final String rawQuery;
  final NaturalLanguageTxDraft? transaction;
  final String? name;
  final String? category;
  final String? period;
  final Money? amount;
  final DateTime? dueDate;

  AssistantTaskDraft.transaction(NaturalLanguageTxDraft tx)
      : taskKind = AssistantTaskKind.transaction,
        rawQuery = tx.rawQuery,
        transaction = tx,
        name = null,
        category = null,
        period = null,
        amount = null,
        dueDate = null;

  const AssistantTaskDraft.budget({
    required this.rawQuery,
    required this.category,
    required this.amount,
    this.period = 'MONTHLY',
  })  : taskKind = AssistantTaskKind.setBudget,
        transaction = null,
        name = null,
        dueDate = null;

  const AssistantTaskDraft.goal({
    required this.rawQuery,
    required this.name,
    required this.amount,
  })  : taskKind = AssistantTaskKind.addGoal,
        transaction = null,
        category = null,
        period = null,
        dueDate = null;

  const AssistantTaskDraft.bill({
    required this.rawQuery,
    required this.name,
    required this.amount,
    this.period = 'MONTHLY',
    this.dueDate,
  })  : taskKind = AssistantTaskKind.addBill,
        transaction = null,
        category = null;

  String get title => switch (taskKind) {
        AssistantTaskKind.transaction => 'Confirm Transaction Draft',
        AssistantTaskKind.setBudget => 'Confirm Budget',
        AssistantTaskKind.addGoal => 'Confirm Savings Goal',
        AssistantTaskKind.addBill => 'Confirm Bill / Reminder',
      };

  String get summaryLine => switch (taskKind) {
        AssistantTaskKind.transaction => transaction!.summaryLine,
        AssistantTaskKind.setBudget => 'Budget: ${amount!.formatIndian()} / $period for $category',
        AssistantTaskKind.addGoal => 'Savings Goal: $name — target ${amount!.formatIndian()}',
        AssistantTaskKind.addBill => 'Bill: $name — ${amount!.formatIndian()} ($period)',
      };
}

/// Deterministic on-device natural language parser for Indian English & Tanglish.
/// Understands BOTH verb-led and natural shorthand entries:
/// - "snacks today 120 from gpay"
/// - "chai 20 cash"
/// - "Spent ₹150 on vegetables using cash today"
/// - "Paid 649 for Netflix on credit card"
/// - "Received ₹85,000 salary in bank yesterday"
/// - "Withdrew 5000 cash from ATM"
/// - "Set grocery budget 8000"
/// - "Add goal laptop 60000"
/// - "Add electricity bill 1500"
class NaturalLanguageTxParser {
  static final _entryVerb = RegExp(
    r'^(?:please\s+)?(?:i\s+)?(spent|spend|paid|pay|bought|buy|add|log|record|entered?|received|got|earned|withdrew|withdraw|deposited|deposit)\b',
    caseSensitive: false,
  );

  static final _questionGuard = RegExp(
    r'(?:\?\s*$|^(?:how|what|why|when|where|who|which|can|could|should|would|is|are|do|does|did|show|list|compare|tell|find|search|check|calculate|give|summarize|explain|forecast|audit|ask\s+gemini)\b)',
    caseSensitive: false,
  );

  static final _planningKeywords = RegExp(
    r'\b(budget|goal|goals|afford|next\s+month|last\s+month|last\s+week|last\s+year|this\s+year|financial\s+year|price\s+history|last\s+time)\b',
    caseSensitive: false,
  );

  static final _paymentWords = RegExp(
    r'\b(g\s*pay|gpay|google\s*pay|phone\s*pe|phonepe|paytm|bhim|amazon\s*pay|upi|cash|credit\s*card|debit\s*card|cc|dc|card|net\s*banking|neft|imps|wallet|bank|atm)\b',
    caseSensitive: false,
  );

  static final _bankNames = RegExp(
    r'\b(canara|hdfc|sbi|icici|axis|kotak|bob|iob|indian\s*bank|federal|union\s*bank|pnb|indusind)\b',
    caseSensitive: false,
  );

  static final _dateWords = RegExp(
    r'\b(today|yesterday|day\s+before\s+yesterday|\d{1,2}\s+days?\s+ago|\d{1,2}[/\-.]\d{1,2}(?:[/\-.]\d{2,4})?|\d{1,2}\s+(?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*(?:\s+\d{2,4})?)\b',
    caseSensitive: false,
  );

  static final _fillerWords = RegExp(
    r'\b(please|i|spent|spend|paid|pay|bought|buy|add|log|record|enter|entered|received|got|earned|withdrew|withdraw|deposited|deposit|using|via|with|by|in|on|at|for|from|to|the|my|of|a|an|rupees?|rs\.?|inr|only|account|acc|bill)\b',
    caseSensitive: false,
  );

  /// Parses either a transaction draft OR a planning task draft (budget/goal/bill).
  static AssistantTaskDraft? parseTaskOrNull(
    String query, {
    DateTime? referenceDate,
    Map<String, String> learned = const {},
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();

    // Do not intercept explicit questions.
    if (RegExp(r'^(?:how|what|why|when|where|who|which|can|could|should|would|is|are|do|does|did|show|list|compare|tell|find|search|check|my|am|ask\s+gemini)\b', caseSensitive: false)
            .hasMatch(trimmed) ||
        trimmed.endsWith('?')) {
      return null;
    }

    // 1. Set / create budget: "set grocery budget 8000", "budget 5000 for dining monthly"
    if (RegExp(r'\bbudget\b', caseSensitive: false).hasMatch(lower) &&
        RegExp(r'\d').hasMatch(trimmed)) {
      final amt = _extractAmount(trimmed);
      if (amt != null && amt.isPositive) {
        final period = lower.contains('weekly') || lower.contains('week')
            ? 'WEEKLY'
            : lower.contains('daily') || lower.contains('day')
                ? 'DAILY'
                : lower.contains('annual') || lower.contains('yearly') || lower.contains('year')
                    ? 'ANNUAL'
                    : 'MONTHLY';
        final stripped = trimmed
            .replaceAll(RegExp(r'\b(set|create|add|make|update|monthly|weekly|daily|annual|yearly|budget|for|of|to|rs\.?|inr|rupees?)\b', caseSensitive: false), ' ')
            .replaceAll(RegExp(r'[₹\d,.]+'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        final cat = _resolveExpenseCategory(stripped.isEmpty ? trimmed : stripped, learned);
        return AssistantTaskDraft.budget(
          rawQuery: trimmed,
          category: cat,
          amount: amt,
          period: period,
        );
      }
    }

    // 2. Add savings goal: "add goal laptop 60000", "save 50000 for vacation"
    if (RegExp(r'\b(goal|target)\b', caseSensitive: false).hasMatch(lower) &&
        RegExp(r'\d').hasMatch(trimmed)) {
      final amt = _extractAmount(trimmed);
      if (amt != null && amt.isPositive) {
        final name = trimmed
            .replaceAll(RegExp(r'\b(add|create|new|set|savings?|goal|target|for|of|to|rs\.?|inr|rupees?)\b', caseSensitive: false), ' ')
            .replaceAll(RegExp(r'[₹\d,.]+'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (name.length >= 2) {
          return AssistantTaskDraft.goal(
            rawQuery: trimmed,
            name: _titleCase(name),
            amount: amt,
          );
        }
      }
    }

    // 3. Add bill / reminder: "add electricity bill 1500", "remind rent 12000 monthly"
    if (RegExp(r'\b(remind(?:er)?|add\s+(?:a\s+)?bill|new\s+bill)\b', caseSensitive: false).hasMatch(lower) &&
        RegExp(r'\d').hasMatch(trimmed)) {
      final amt = _extractAmount(trimmed);
      if (amt != null && amt.isPositive) {
        final period = lower.contains('yearly') || lower.contains('annual')
            ? 'YEARLY'
            : lower.contains('quarterly')
                ? 'QUARTERLY'
                : lower.contains('one') || lower.contains('once')
                    ? 'ONE_TIME'
                    : 'MONTHLY';
        final name = trimmed
            .replaceAll(RegExp(r'\b(add|create|new|remind(?:er)?|me|bill|monthly|yearly|annual|quarterly|once|one|time|for|of|due|rs\.?|inr|rupees?)\b', caseSensitive: false), ' ')
            .replaceAll(RegExp(r'[₹\d,.]+'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (name.length >= 2) {
          return AssistantTaskDraft.bill(
            rawQuery: trimmed,
            name: _titleCase(name),
            amount: amt,
            period: period,
          );
        }
      }
    }

    // 4. Transaction entry (verb-led OR natural shorthand like "snacks today 120 from gpay")
    final tx = parseOrNull(trimmed, referenceDate: referenceDate, learned: learned);
    return tx == null ? null : AssistantTaskDraft.transaction(tx);
  }

  static NaturalLanguageTxDraft? parseOrNull(
    String query, {
    DateTime? referenceDate,
    Map<String, String> learned = const {},
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();

    final hasVerb = _entryVerb.hasMatch(trimmed);
    if (!hasVerb) {
      // Shorthand mode: reject questions and analytics/planning sentences.
      if (_questionGuard.hasMatch(trimmed) || _planningKeywords.hasMatch(lower)) {
        return null;
      }
      // Must contain both a standalone monetary amount and at least one alpha word.
      if (!RegExp(r'[A-Za-z\u0900-\u097F\u0B80-\u0BFF]{2,}').hasMatch(trimmed)) {
        return null;
      }
    }

    final amt = _extractAmount(trimmed);
    if (amt == null || !amt.isPositive) return null;

    // Detect transaction kind
    final TransactionKind kind;
    if (lower.contains('withdrew') || lower.contains('withdraw') || (lower.contains('atm') && lower.contains('cash'))) {
      kind = TransactionKind.cashWithdrawal;
    } else if (lower.contains('deposit')) {
      kind = TransactionKind.cashDeposit;
    } else if (lower.contains('card bill') || lower.contains('credit card bill')) {
      kind = TransactionKind.creditCardPayment;
    } else if (RegExp(r'\b(received|earned|salary|got\s+paid|credited|bonus|dividend|cashback|refund)\b', caseSensitive: false).hasMatch(lower)) {
      kind = TransactionKind.income;
    } else {
      kind = TransactionKind.expense;
    }

    // Detect payment method & optional account hint
    final PaymentMethod method;
    String? accountHint;
    final bankMatch = _bankNames.firstMatch(lower);
    if (bankMatch != null) {
      accountHint = bankMatch.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    if (RegExp(r'\b(g\s*pay|gpay|google\s*pay|phone\s*pe|phonepe|paytm|bhim|amazon\s*pay|upi)\b', caseSensitive: false).hasMatch(lower)) {
      method = PaymentMethod.upi;
      accountHint ??= RegExp(r'\b(g\s*pay|gpay|google\s*pay|phone\s*pe|phonepe|paytm)\b', caseSensitive: false).firstMatch(lower)?.group(1)?.replaceAll(' ', '').toLowerCase();
    } else if (lower.contains('cash')) {
      method = PaymentMethod.cash;
    } else if (lower.contains('credit card') || RegExp(r'\bcc\b').hasMatch(lower)) {
      method = PaymentMethod.creditCard;
    } else if (lower.contains('debit card') || RegExp(r'\bdc\b').hasMatch(lower)) {
      method = PaymentMethod.debitCard;
    } else if (lower.contains('neft')) {
      method = PaymentMethod.neft;
    } else if (lower.contains('imps')) {
      method = PaymentMethod.imps;
    } else if (lower.contains('net banking')) {
      method = PaymentMethod.netBanking;
    } else if (lower.contains('card')) {
      method = PaymentMethod.creditCard;
    } else if (lower.contains('bank')) {
      method = kind == TransactionKind.income ? PaymentMethod.neft : PaymentMethod.upi;
    } else if (kind == TransactionKind.cashWithdrawal || kind == TransactionKind.cashDeposit) {
      method = PaymentMethod.cash;
    } else {
      method = PaymentMethod.upi;
    }

    // Detect date (today / yesterday / N days ago / dd/mm / "18 dec")
    final now = referenceDate ?? DateTime.now();
    final date = _extractDate(lower, now);

    // Build clean merchant/item text by stripping date, payment app, bank name, amount & filler words.
    var cleaned = trimmed
        .replaceAll(_dateWords, ' ')
        .replaceAll(_paymentWords, ' ')
        .replaceAll(_bankNames, ' ')
        .replaceAll(RegExp(r'(?:₹|rs\.?|inr)\s*[\d,]+(?:\.\d{1,2})?', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\b\d+(?:,\d{2,3})*(?:\.\d{1,2})?\b'), ' ')
        .replaceAll(_fillerWords, ' ')
        .replaceAll(RegExp(r'[^A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF &\-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Remove stray single letters except meaningful units attached earlier (e.g. L/g)
    cleaned = cleaned.split(' ').where((w) => w.length >= 2 || RegExp(r'^[\u0900-\u097F\u0B80-\u0BFF]$').hasMatch(w)).join(' ').trim();

    if (!hasVerb && cleaned.isEmpty) {
      return null;
    }

    final merchant = cleaned.isEmpty
        ? (kind == TransactionKind.cashWithdrawal ? 'ATM Withdrawal' : (kind == TransactionKind.income ? 'Income' : 'Expense'))
        : _titleCase(cleaned);

    final isIncome = kind == TransactionKind.income;
    final pred = kind == TransactionKind.cashWithdrawal
        ? const CategoryPrediction('ATM Withdrawal', 0.96)
        : AiCategorizer.categorize('$merchant $trimmed', isIncome: isIncome, learned: learned);

    final conf = (0.55 +
            (hasVerb ? 0.1 : 0.05) +
            (RegExp(r'(?:₹|rs\.?|inr)', caseSensitive: false).hasMatch(trimmed) ? 0.12 : 0.04) +
            (merchant.length >= 3 && merchant != 'Expense' ? 0.13 : 0.0) +
            pred.confidence * 0.10)
        .clamp(0.45, 0.98);

    return NaturalLanguageTxDraft(
      kind: kind,
      amount: amt,
      merchant: merchant,
      category: pred.category,
      paymentMethod: method,
      date: date,
      rawQuery: trimmed,
      confidence: conf,
      accountHint: accountHint,
    );
  }

  static Money? _extractAmount(String trimmed) {
    final currency = RegExp(r'(?:₹|rs\.?|inr)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false).firstMatch(trimmed);
    if (currency != null) return Money.parseOrNull(currency.group(1));
    // Remove date tokens so "18 dec 2026" or "2 days ago" aren't mistaken for rupee amounts.
    final withoutDates = trimmed.replaceAll(_dateWords, ' ');
    final matches = RegExp(r'(?<![A-Za-z])(\d+(?:,\d{2,3})*(?:\.\d{1,2})?)(?![A-Za-z])').allMatches(withoutDates).toList();
    if (matches.isEmpty) return null;
    // Prefer the largest reasonable bare number (e.g. "milk 2 128" -> 128).
    Money? best;
    for (final m in matches) {
      final parsed = Money.parseOrNull(m.group(1));
      if (parsed == null || !parsed.isPositive || parsed.paise > 10000000000) continue;
      if (best == null || parsed.paise > best.paise) best = parsed;
    }
    return best;
  }

  static DateTime _extractDate(String lower, DateTime now) {
    if (lower.contains('day before yesterday')) {
      return now.subtract(const Duration(days: 2));
    }
    if (lower.contains('yesterday')) {
      return now.subtract(const Duration(days: 1));
    }
    final daysAgo = RegExp(r'\b(\d{1,2})\s+days?\s+ago\b').firstMatch(lower);
    if (daysAgo != null) {
      final n = int.tryParse(daysAgo.group(1)!) ?? 0;
      if (n > 0 && n <= 365) return now.subtract(Duration(days: n));
    }
    final dmy = RegExp(r'\b(\d{1,2})[/\-.](\d{1,2})(?:[/\-.](\d{2,4}))?\b').firstMatch(lower);
    if (dmy != null) {
      final d = int.parse(dmy.group(1)!);
      final mo = int.parse(dmy.group(2)!);
      var y = dmy.group(3) != null ? int.parse(dmy.group(3)!) : now.year;
      if (y < 100) y += 2000;
      if (mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
        final dt = DateTime(y, mo, d);
        if (dt.month == mo && dt.day == d) return dt;
      }
    }
    const months = {'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, 'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12};
    final dMon = RegExp(r'\b(\d{1,2})\s+(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*(?:\s+(\d{2,4}))?\b').firstMatch(lower);
    if (dMon != null) {
      final d = int.parse(dMon.group(1)!);
      final mo = months[dMon.group(2)!.substring(0, 3)]!;
      var y = dMon.group(3) != null ? int.parse(dMon.group(3)!) : now.year;
      if (y < 100) y += 2000;
      final dt = DateTime(y, mo, d);
      if (dt.month == mo && dt.day == d) return dt;
    }
    return now;
  }

  static String _resolveExpenseCategory(String text, Map<String, String> learned) {
    final lower = text.toLowerCase();
    for (final cat in StandardCategories.expense) {
      if (lower.contains(cat.toLowerCase())) return cat;
    }
    return AiCategorizer.categorize(text, isIncome: false, learned: learned).category;
  }

  static String _titleCase(String s) => s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}
