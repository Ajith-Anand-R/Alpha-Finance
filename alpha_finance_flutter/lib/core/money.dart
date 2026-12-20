/// Exact monetary value stored in integer paise (1 INR = 100 paise).
/// Eliminates floating-point drift across all ledger, tax, budget, and sync math.
class Money implements Comparable<Money> {
  final int paise;

  const Money(this.paise);

  static const Money zero = Money(0);

  factory Money.fromRupees(num rupees) => Money((rupees * 100).round());

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);
  Money abs() => Money(paise.abs());

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  double get rupees => paise / 100.0;

  double percentageOf(Money total) =>
      total.paise == 0 ? 0.0 : (paise / total.paise) * 100.0;

  /// Formats using the Indian numbering system: ₹12,34,567.89
  String formatIndian({
    bool showDecimals = false,
    bool showSign = false,
    bool masked = false,
    String symbol = '₹',
  }) {
    if (masked) return '$symbol ••••••';
    final isNeg = paise < 0;
    final absP = paise.abs();
    final r = absP ~/ 100 + (!showDecimals && absP % 100 >= 50 ? 1 : 0);
    final dec = (absP % 100).toString().padLeft(2, '0');
    final sign = isNeg
        ? '-'
        : (showSign && paise > 0)
            ? '+'
            : '';
    final grouped = _groupIndian(r.toString());
    return showDecimals ? '$sign$symbol$grouped.$dec' : '$sign$symbol$grouped';
  }

  String formatCompact({bool masked = false, String symbol = '₹'}) {
    if (masked) return '$symbol •••';
    final isNeg = paise < 0;
    final r = paise.abs() / 100.0;
    final sign = isNeg ? '-' : '';
    if (r >= 10000000) return '$sign$symbol${_trim(r / 10000000)}Cr';
    if (r >= 100000) return '$sign$symbol${_trim(r / 100000)}L';
    if (r >= 1000) return '$sign$symbol${_trim(r / 1000)}K';
    return formatIndian(masked: false, symbol: symbol);
  }

  static Money? parseOrNull(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final text = trimmed.replaceFirstMapped(
      RegExp(r'^([+-]?)\s*(?:rs\.?|inr|₹)\s*', caseSensitive: false),
      (match) => match.group(1) ?? '',
    );
    final match = RegExp(
      r'^([+-]?)\s*(\()?\s*((?:\d{1,3}(?:,\d{2,3})+|\d+)?)(?:\.(\d+))?'
      r'\s*(\))?\s*(?:/-)?\s*(cr|dr|debited|credited)?$',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null || (match.group(2) == null) != (match.group(5) == null)) return null;
    final whole = (match.group(3) ?? '').replaceAll(',', '');
    final fraction = match.group(4) ?? '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    if (whole.length > 17 || fraction.length > 20) return null;
    final padded = fraction.padRight(3, '0');
    final cents = int.parse(padded.substring(0, 2));
    final roundUp = int.parse(padded[2]) >= 5 ? 1 : 0;
    final exact = BigInt.parse(whole.isEmpty ? '0' : whole) * BigInt.from(100) +
        BigInt.from(cents + roundUp);
    if (exact > BigInt.from(0x7fffffffffffffff)) return null;
    final suffix = match.group(6)?.toLowerCase();
    final negative = match.group(1) == '-' || match.group(2) != null ||
        suffix == 'dr' || suffix == 'debited';
    return Money(negative ? -exact.toInt() : exact.toInt());
  }

  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},$last3';
  }

  static String _trim(double v) {
    final s = v.toStringAsFixed(2);
    return s.replaceAll(RegExp(r'\.?0+$'), '');
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => formatIndian(showDecimals: true);
}
