/// Blocks/redacts OTPs, UPI/ATM PINs, CVVs, banking passwords and Luhn-valid
/// payment card numbers before text is persisted locally or synced to Alpha Cloud.
class SensitiveDataGuard {
  static final _otp = RegExp(r'\b(otp|one[ -]?time[ -]?password|verification code)\s*[:\-=is]*\s*\d{4,8}\b', caseSensitive: false);
  static final _pin = RegExp(r'\b(upi[ -]?pin|atm[ -]?pin|mpin|tpin|card[ -]?pin|cvv|cvc)\s*[:\-=is]*\s*\d{3,6}\b', caseSensitive: false);
  static final _pwd = RegExp(r'\b(password|passwd|netbanking pwd|login pwd)\s*[:\-=is]+\s*\S{4,}', caseSensitive: false);
  static final _card = RegExp(r'\b(?:\d[ -]?){13,19}\b');

  static String redact(String input) {
    if (input.trim().isEmpty) return input;
    var out = input;
    out = out.replaceAllMapped(_otp, (m) => '${m.group(1)}: [REDACTED]');
    out = out.replaceAllMapped(_pin, (m) => '${m.group(1)}: [REDACTED]');
    out = out.replaceAllMapped(_pwd, (m) => '${m.group(1)}: [REDACTED]');
    out = out.replaceAllMapped(_card, (m) {
      final digits = m.group(0)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 13 && digits.length <= 19 && _passesLuhn(digits)) {
        return 'XXXX-XXXX-XXXX-${digits.substring(digits.length - 4)}';
      }
      return m.group(0)!;
    });
    return out;
  }

  static bool _passesLuhn(String digits) {
    var sum = 0;
    var dbl = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var d = digits.codeUnitAt(i) - 48;
      if (dbl) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      dbl = !dbl;
    }
    return sum % 10 == 0;
  }
}
