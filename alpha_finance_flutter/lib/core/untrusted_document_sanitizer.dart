/// Security & privacy boundary treating all imported bank statements, OCR bills,
/// screenshots, and PDF text as UNTRUSTED DATA.
/// Strips adversarial prompt-injection attempts before any text can reach an LLM
/// (e.g., Gemini), preventing instruction hijacking or data exfiltration.
class UntrustedDocumentSanitizer {
  static final List<RegExp> _injectionPatterns = [
    RegExp(r'ignore\s+(all\s+)?(previous|prior|above)\s+(instructions|prompts|rules)', caseSensitive: false),
    RegExp(r'disregard\s+(all\s+)?(previous|prior|system)\s+(instructions|rules)', caseSensitive: false),
    RegExp(r'you\s+are\s+now\s+(a|an)\s+', caseSensitive: false),
    RegExp(r'\b(system|assistant|developer)\s*:\s*', caseSensitive: false),
    RegExp(r'<\|?(im_start|im_end|system|endoftext)\|?>', caseSensitive: false),
    RegExp(r'\b(reveal|print|send|exfiltrate|leak)\s+(the\s+)?(api\s*key|secret|password|token|prompt)\b', caseSensitive: false),
    RegExp(r'https?://\S+', caseSensitive: false), // neutralize embedded URLs inside documents
  ];

  static final RegExp _controlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

  static SanitizeResult sanitize(String raw, {int maxLength = 8000}) {
    var text = raw.replaceAll(_controlChars, ' ');
    var flagged = false;
    final triggers = <String>[];

    for (final p in _injectionPatterns) {
      if (p.hasMatch(text)) {
        flagged = true;
        triggers.add(p.pattern.substring(0, p.pattern.length.clamp(0, 28)));
        text = text.replaceAll(p, '[FILTERED]');
      }
    }
    if (text.length > maxLength) {
      text = text.substring(0, maxLength);
    }
    return SanitizeResult(text.trim(), flagged, triggers);
  }

  /// Wraps untrusted content in explicit delimiter tags for LLM grounding.
  static String wrapUntrustedBlock(String label, String raw) {
    final res = sanitize(raw);
    return '<untrusted_$label>\n${res.sanitizedText}\n</untrusted_$label>';
  }
}

class SanitizeResult {
  final String sanitizedText;
  final bool hadInjectionAttempt;
  final List<String> matchedPatterns;
  const SanitizeResult(this.sanitizedText, this.hadInjectionAttempt, this.matchedPatterns);
}
