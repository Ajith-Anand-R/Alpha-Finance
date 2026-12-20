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

  const NaturalLanguageTxDraft({
    required this.kind,
    required this.amount,
    required this.merchant,
    required this.category,
    required this.paymentMethod,
    required this.date,
    required this.rawQuery,
    required this.confidence,
  });

  String get summaryLine =>
      '${kind.displayName}: ${amount.formatIndian()} • $merchant [$category] via ${paymentMethod.displayName}';
}

/// Deterministic on-device natural language transaction entry parser for Indian English.
/// Examples:
/// - "Spent ₹150 on vegetables using cash today"
/// - "Paid 649 for Netflix on credit card"
/// - "Received ₹85,000 salary in bank yesterday"
/// - "Withdrew 5000 cash from ATM"
/// - "Add 280 Swiggy UPI"
class NaturalLanguageTxParser {
  static final _entryVerb = RegExp(
    r'^(?:please\s+)?(?:i\s+)?(spent|spend|paid|pay|bought|buy|add|log|record|received|got|earned|withdrew|withdraw|deposited|deposit)\b',
    caseSensitive: false,
  );

  static NaturalLanguageTxDraft? parseOrNull(
    String query, {
    DateTime? referenceDate,
    Map<String, String> learned = const {},
  }) {
    final trimmed = query.trim();
    if (!_entryVerb.hasMatch(trimmed)) return null;
    final lower = trimmed.toLowerCase();

    // Extract amount (₹150, Rs. 1,200.50, or bare number 150)
    final amtMatch = RegExp(r'(?:₹|rs\.?|inr)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false).firstMatch(trimmed) ??
        RegExp(r'\b([\d,]{2,}(?:\.\d{1,2})?)\b').firstMatch(trimmed);
    if (amtMatch == null) return null;
    final amount = Money.parseOrNull(amtMatch.group(1));
    if (amount == null || !amount.isPositive) return null;

    // Detect transaction kind
    final TransactionKind kind;
    if (lower.contains('withdrew') || lower.contains('withdraw') || (lower.contains('atm') && lower.contains('cash'))) {
      kind = TransactionKind.cashWithdrawal;
    } else if (lower.contains('deposit')) {
      kind = TransactionKind.cashDeposit;
    } else if (lower.contains('card bill') || lower.contains('credit card bill')) {
      kind = TransactionKind.creditCardPayment;
    } else if (lower.contains('received') || lower.contains('earned') || lower.contains('salary') || lower.contains('got ')) {
      kind = TransactionKind.income;
    } else {
      kind = TransactionKind.expense;
    }

    // Detect payment method
    final PaymentMethod method;
    if (lower.contains('cash')) {
      method = PaymentMethod.cash;
    } else if (lower.contains('credit card') || lower.contains('cc')) {
      method = PaymentMethod.creditCard;
    } else if (lower.contains('debit card')) {
      method = PaymentMethod.debitCard;
    } else if (lower.contains('neft')) {
      method = PaymentMethod.neft;
    } else if (lower.contains('imps')) {
      method = PaymentMethod.imps;
    } else if (lower.contains('net banking') || lower.contains('bank')) {
      method = kind == TransactionKind.income ? PaymentMethod.neft : PaymentMethod.upi;
    } else if (kind == TransactionKind.cashWithdrawal || kind == TransactionKind.cashDeposit) {
      method = PaymentMethod.cash;
    } else {
      method = PaymentMethod.upi;
    }

    // Detect relative date
    final now = referenceDate ?? DateTime.now();
    final DateTime date;
    if (lower.contains('yesterday')) {
      date = now.subtract(const Duration(days: 1));
    } else {
      date = now;
    }

    // Extract merchant / item description cleanly
    String merchant = '';
    final onForMatch = RegExp(r'\b(?:on|for|at|from|to)\s+([A-Za-z0-9 &\-]{2,32}?)(?=\s+(?:using|via|with|by|in|on|today|yesterday|from|upi|cash|credit|debit|card|bank|atm)\b|$)', caseSensitive: false).firstMatch(trimmed);
    if (onForMatch != null) {
      merchant = onForMatch.group(1)!.trim();
    } else {
      merchant = trimmed
          .replaceAll(RegExp(r'\b(spent|spend|paid|pay|bought|buy|add|log|record|received|got|earned|withdrew|withdraw|using|via|with|today|yesterday|upi|cash|credit card|debit card|bank|atm|rs\.?|inr)\b', caseSensitive: false), ' ')
          .replaceAll(RegExp(r'[₹\d,.]+'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    if (merchant.isEmpty) {
      merchant = kind == TransactionKind.cashWithdrawal ? 'ATM Withdrawal' : (kind == TransactionKind.income ? 'Income' : 'Expense');
    } else {
      merchant = merchant[0].toUpperCase() + merchant.substring(1);
    }

    final isIncome = kind == TransactionKind.income;
    final pred = kind == TransactionKind.cashWithdrawal
        ? const CategoryPrediction('ATM Withdrawal', 0.96)
        : AiCategorizer.categorize('$merchant $trimmed', isIncome: isIncome, learned: learned);

    final conf = (0.55 + (amtMatch.group(0)!.contains('₹') ? 0.15 : 0.05) + (merchant.length >= 3 ? 0.15 : 0) + pred.confidence * 0.15).clamp(0.45, 0.98);

    return NaturalLanguageTxDraft(
      kind: kind,
      amount: amount,
      merchant: merchant,
      category: pred.category,
      paymentMethod: method,
      date: date,
      rawQuery: trimmed,
      confidence: conf,
    );
  }
}
