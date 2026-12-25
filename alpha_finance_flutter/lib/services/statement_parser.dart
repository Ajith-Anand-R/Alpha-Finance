import 'dart:convert';
import 'dart:io' show zlib;
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:uuid/uuid.dart';
import '../core/domain.dart';
import '../core/double_entry_engine.dart';
import '../core/file_security_validator.dart';
import '../core/money.dart';
import '../core/sensitive_data_guard.dart';
import '../core/untrusted_document_sanitizer.dart';
import 'ai_service.dart';
import 'bill_intelligence.dart';
import 'ocr_service.dart';

class _BoundedPdfStream extends ByteConversionSink {
  _BoundedPdfStream(this.limit);

  final int limit;
  final bytes = BytesBuilder();

  @override
  void add(List<int> chunk) {
    if (bytes.length + chunk.length > limit) {
      throw const FormatException('PDF content exceeds the local extraction limit.');
    }
    bytes.add(chunk);
  }

  @override
  void close() {}
}

class ReceiptLineItem {
  final String name;
  final double quantity;
  final Money totalPrice;
  const ReceiptLineItem({required this.name, this.quantity = 1.0, required this.totalPrice});
}

class ParsedTransaction {
  final String id;
  final int dateMillis;
  final Money amount;
  final bool isCredit;
  final TransactionKind detectedKind;
  final String merchant;
  final String description;
  final String category;
  final PaymentMethod paymentMethod;
  final String referenceId;
  final ImportSource source;
  final double confidence;
  final List<String> uncertainFields;
  final String status; // PENDING | UNCERTAIN | DUPLICATE_FLAGGED | FAILED_PAYMENT
  final String? duplicateReason;
  final bool selected;
  final Money? taxAmount;
  final Money? discountAmount;
  final List<ReceiptLineItem> lineItems;
  final BillBreakdown? billBreakdown;
  final bool splitByCategory;
  final bool isFailedOrPending;
  final String rawOcrText;
  final String sourceImagePath;
  final BillExtractionSource extractionSource;

  const ParsedTransaction({
    required this.id,
    required this.dateMillis,
    required this.amount,
    required this.isCredit,
    required this.detectedKind,
    required this.merchant,
    required this.description,
    required this.category,
    required this.paymentMethod,
    this.referenceId = '',
    required this.source,
    required this.confidence,
    this.uncertainFields = const [],
    this.status = 'PENDING',
    this.duplicateReason,
    this.selected = true,
    this.taxAmount,
    this.discountAmount,
    this.lineItems = const [],
    this.billBreakdown,
    this.splitByCategory = false,
    this.isFailedOrPending = false,
    this.rawOcrText = '',
    this.sourceImagePath = '',
    this.extractionSource = BillExtractionSource.mlKitLocal,
  });

  ParsedTransaction copyWith({
    int? dateMillis,
    Money? amount,
    List<String>? uncertainFields,
    String? category,
    String? merchant,
    bool? isCredit,
    bool? selected,
    String? status,
    String? duplicateReason,
    Money? taxAmount,
    Money? discountAmount,
    BillBreakdown? billBreakdown,
    bool? splitByCategory,
    String? rawOcrText,
    String? sourceImagePath,
    BillExtractionSource? extractionSource,
  }) =>
      ParsedTransaction(
        id: id,
        dateMillis: dateMillis ?? this.dateMillis,
        amount: amount ?? this.amount,
        isCredit: isCredit ?? this.isCredit,
        detectedKind: detectedKind,
        merchant: merchant ?? this.merchant,
        description: description,
        category: category ?? this.category,
        paymentMethod: paymentMethod,
        referenceId: referenceId,
        source: source,
        confidence: confidence,
        uncertainFields: uncertainFields ?? this.uncertainFields,
        status: status ?? this.status,
        duplicateReason: duplicateReason ?? this.duplicateReason,
        selected: selected ?? this.selected,
        taxAmount: taxAmount ?? this.taxAmount,
        discountAmount: discountAmount ?? this.discountAmount,
        lineItems: lineItems,
        billBreakdown: billBreakdown ?? this.billBreakdown,
        splitByCategory: splitByCategory ?? this.splitByCategory,
        isFailedOrPending: isFailedOrPending,
        rawOcrText: rawOcrText ?? this.rawOcrText,
        sourceImagePath: sourceImagePath ?? this.sourceImagePath,
        extractionSource: extractionSource ?? this.extractionSource,
      );
}

class ParseResult {
  final ImportSource source;
  final String detectedLabel;
  final List<ParsedTransaction> items;
  final List<String> warnings;
  final bool isPasswordProtectedPdf;
  final bool hadPromptInjection;
  final ({DateTime date, Money amount})? closingBalance;

  const ParseResult({
    required this.source,
    required this.detectedLabel,
    required this.items,
    this.warnings = const [],
    this.isPasswordProtectedPdf = false,
    this.hadPromptInjection = false,
    this.closingBalance,
  });
}

/// Canonical Indian merchant normalizer stripping payment gateway prefixes,
/// store numbers, legal suffixes, and UPI handles.
class MerchantNormalizer {
  static const Map<String, String> _aliases = {
    'swiggy': 'Swiggy',
    'bundl technologies': 'Swiggy',
    'zomato': 'Zomato',
    'blinkit': 'Blinkit',
    'grofers': 'Blinkit',
    'zepto': 'Zepto',
    'bigbasket': 'BigBasket',
    'innovative retail': 'BigBasket',
    'dmart': 'DMart',
    'avenue supermarts': 'DMart',
    'amazon': 'Amazon',
    'flipkart': 'Flipkart',
    'myntra': 'Myntra',
    'netflix': 'Netflix',
    'spotify': 'Spotify',
    'hotstar': 'Disney+ Hotstar',
    'bescom': 'BESCOM',
    'msedcl': 'MSEDCL',
    'tata power': 'Tata Power',
    'tangedco': 'TANGEDCO',
    'tneb': 'TANGEDCO',
    'jio': 'Jio',
    'airtel': 'Airtel',
    'uber': 'Uber',
    'ola': 'Ola',
    'rapido': 'Rapido',
    'irctc': 'IRCTC',
    'indianoil': 'IndianOil',
    'bpcl': 'Bharat Petroleum',
    'hpcl': 'HP Petrol',
    'apollo': 'Apollo Pharmacy',
    '1mg': 'Tata 1mg',
    'nobroker': 'NoBroker',
    'bookmyshow': 'BookMyShow',
    'zerodha': 'Zerodha',
    'groww': 'Groww',
  };

  static String normalize(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'(upi|paytmqr|razorpay|cashfree|bharatpe|p2m|p2a|okicici|okhdfcbank|okaxis|oksbi|ybl|ibl|axl|pvt|ltd|private|limited|verified|completed|successful|paid)', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'@\S+'), ' ')
        .replaceAll(RegExp(r'\b\d{6,}\b'), ' ')
        .replaceAll(RegExp(r'[*#|/_]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final lower = cleaned.toLowerCase();
    for (final entry in _aliases.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    if (cleaned.isEmpty) return 'Unknown Merchant';
    return cleaned.length > 36 ? cleaned.substring(0, 36).trim() : cleaned;
  }
}

class StatementParser {
  static const _uuid = Uuid();

  static final RegExp _failedPaymentPattern = RegExp(
    r'\b(payment\s+failed|transaction\s+failed|failed|declined|unsuccessful|cancelled|canceled|timed\s*out|pending\s+at\s+bank|not\s+debited|தோல்வி|असफल)\b',
    caseSensitive: false,
  );

  static ParseResult parseCsv(String raw, {Map<String, String> learned = const {}}) {
    FileSecurityValidator.validateCsvLength(utf8.encode(raw).length);
    final sanitized = UntrustedDocumentSanitizer.sanitize(raw.replaceFirst('\uFEFF', ''), maxLength: 500000);
    final rows = _parseCsvRows(sanitized.sanitizedText);
    final res = _parseTabular(rows, ImportSource.csv, learned);
    return ParseResult(
      source: res.source,
      detectedLabel: res.detectedLabel,
      items: res.items,
      warnings: res.warnings,
      closingBalance: res.closingBalance,
      hadPromptInjection: sanitized.hadInjectionAttempt,
    );
  }

  static ParseResult parseExcel(Uint8List bytes, {Map<String, String> learned = const {}}) {
    try {
      FileSecurityValidator.validateXlsx(bytes);
      final workbook = Excel.decodeBytes(bytes);
      final sheetName = workbook.tables.keys.firstOrNull;
      if (sheetName == null) {
        return const ParseResult(source: ImportSource.excel, detectedLabel: 'Excel', items: [], warnings: ['No worksheet found.']);
      }
      final sheet = workbook.tables[sheetName]!;
      final rows = sheet.rows
          .map((r) => r.map((c) => UntrustedDocumentSanitizer.sanitize(c?.value?.toString().trim() ?? '').sanitizedText).toList())
          .where((r) => r.any((c) => c.isNotEmpty))
          .toList();
      return _parseTabular(rows, ImportSource.excel, learned);
    } catch (e) {
      return ParseResult(source: ImportSource.excel, detectedLabel: 'Excel', items: const [], warnings: ['Excel parse error: $e']);
    }
  }

  static ParseResult parsePdf(Uint8List pdfBytes, {Map<String, String> learned = const {}}) {
    FileSecurityValidator.validatePdf(pdfBytes);
    final latin = latin1.decode(pdfBytes, allowInvalid: true);
    if (latin.contains('/Encrypt')) {
      return const ParseResult(
        source: ImportSource.pdf,
        detectedLabel: 'Protected PDF',
        items: [],
        isPasswordProtectedPdf: true,
        warnings: [
          'This PDF statement is password-protected (common for HDFC/ICICI/SBI/Axis e-statements). '
              'Enter the statement password locally on Android 15 or newer, or use the bank’s CSV or Excel export.',
        ],
      );
    }

    final textBuf = StringBuffer();
    var pos = 0;
    var expandedBytes = 0;
    var streamCount = 0;
    const expansionLimit = 32 * 1024 * 1024;
    while (pos < latin.length && textBuf.length < 300000) {
      if (streamCount++ >= 2048) {
        throw const FormatException('PDF contains too many streams for local extraction.');
      }
      final sIdx = latin.indexOf('stream', pos);
      if (sIdx < 0) break;
      var dataStart = sIdx + 6;
      if (dataStart < pdfBytes.length && pdfBytes[dataStart] == 13) dataStart++;
      if (dataStart < pdfBytes.length && pdfBytes[dataStart] == 10) dataStart++;
      final eIdx = latin.indexOf('endstream', dataStart);
      if (eIdx < 0) break;
      var dataEnd = eIdx;
      while (dataEnd > dataStart && (pdfBytes[dataEnd - 1] == 10 || pdfBytes[dataEnd - 1] == 13)) {
        dataEnd--;
      }
      final dictStart = (sIdx - 320).clamp(0, sIdx);
      final dict = latin.substring(dictStart, sIdx);
      final slice = Uint8List.sublistView(pdfBytes, dataStart, dataEnd);
      String decoded = '';
      if (dict.contains('/FlateDecode')) {
        try {
          final bounded = _BoundedPdfStream(expansionLimit - expandedBytes);
          final decoder = zlib.decoder.startChunkedConversion(bounded);
          decoder.add(slice);
          decoder.close();
          final inflated = bounded.bytes.takeBytes();
          expandedBytes += inflated.length;
          if (inflated.length < 15 * 1024 * 1024) {
            decoded = latin1.decode(inflated, allowInvalid: true);
          }
        } on FormatException catch (error) {
          if (error.message == 'PDF content exceeds the local extraction limit.') rethrow;
        }
      } else {
        decoded = latin1.decode(slice, allowInvalid: true);
      }
      if (decoded.contains('Tj') || decoded.contains('TJ')) {
        _extractPdfOperators(decoded, textBuf);
      }
      pos = eIdx + 9;
    }

    final sanitized = UntrustedDocumentSanitizer.sanitize(textBuf.toString(), maxLength: 300000);
    if (sanitized.sanitizedText.isEmpty) {
      return const ParseResult(
        source: ImportSource.pdf,
        detectedLabel: 'PDF Statement',
        items: [],
        warnings: ['The basic PDF reader could not extract text. Open this file on Android to use page rendering and OCR.'],
      );
    }
    final res = _parsePdfTextLines(sanitized.sanitizedText, learned);
    return ParseResult(
      source: res.source,
      detectedLabel: res.detectedLabel,
      items: res.items,
      warnings: res.warnings,
      hadPromptInjection: sanitized.hadInjectionAttempt,
    );
  }

  static ParseResult parseExtractedPdfText(String text, {Map<String, String> learned = const {}}) {
    final sanitized = UntrustedDocumentSanitizer.sanitize(text, maxLength: 300000);
    final result = _parsePdfTextLines(sanitized.sanitizedText, learned);
    return ParseResult(
      source: result.source, detectedLabel: result.detectedLabel, items: result.items,
      warnings: result.warnings, hadPromptInjection: sanitized.hadInjectionAttempt,
    );
  }

  static ParseResult _parsePdfTextLines(String text, Map<String, String> learned) {
    if (RegExp(r'(tax\s*invoice|cash\s*memo|qty|quantity|retail\s*invoice)', caseSensitive: false).hasMatch(text) &&
        RegExp(r'(grand\s*total|net\s*(?:amount|payable)|bill\s*total)', caseSensitive: false).hasMatch(text) &&
        !RegExp(r'(account\s*statement|transaction\s*statement|google\s*pay)', caseSensitive: false).hasMatch(text)) {
      return parseOcrText(text, learned: learned, extractionSource: BillExtractionSource.textPaste);
    }
    if (RegExp(r'google\s*pay|gpay', caseSensitive: false).hasMatch(text) &&
        RegExp(r'paid to|sent to|received from', caseSensitive: false).hasMatch(text)) {
      return _parsePaymentStatement(text, learned);
    }
    final bank = _detectIndianBank(text);
    final items = <ParsedTransaction>[];
    final amtReg = RegExp(r'(?:₹|Rs\.?|INR)?\s*([\d,]+\.\d{2})', caseSensitive: false);
    for (final rawLine in text.split('\n')) {
      final line = SensitiveDataGuard.redact(rawLine.trim());
      if (line.length < 10) continue;
      final dt = _extractDate(line);
      if (dt == null) continue;
      final matches = amtReg.allMatches(line).toList();
      if (matches.isEmpty) continue;
      final chosen = matches.length >= 2 ? matches[matches.length - 2] : matches.last;
      final amt = Money.parseOrNull(chosen.group(1));
      if (amt == null || !amt.isPositive) continue;
      final isCredit = RegExp(r'\b(cr|credit|credited|deposit|salary|refund)\b', caseSensitive: false).hasMatch(line) &&
          !RegExp(r'\b(dr|debit|debited|paid|withdrawal)\b', caseSensitive: false).hasMatch(line);
      final isFailed = _failedPaymentPattern.hasMatch(line);
      final merchant = MerchantNormalizer.normalize(_cleanMerchant(line));
      final pred = AiCategorizer.categorize('$merchant $line', isIncome: isCredit, learned: learned);
      final uncertain = <String>[if (matches.length >= 2) 'amount', if (pred.confidence < 0.6) 'category'];
      items.add(ParsedTransaction(
        id: _uuid.v4(),
        dateMillis: dt.millisecondsSinceEpoch,
        amount: amt,
        isCredit: isCredit,
        detectedKind: AiCategorizer.detectKind(line, isCredit),
        merchant: merchant,
        description: line,
        category: pred.category,
        paymentMethod: _detectMethod(line),
        referenceId: _extractRef(line),
        source: ImportSource.pdf,
        confidence: isFailed ? 0.90 : (uncertain.isEmpty ? 0.86 : 0.64),
        uncertainFields: uncertain,
        status: isFailed ? 'FAILED_PAYMENT' : (uncertain.isEmpty ? 'PENDING' : 'UNCERTAIN'),
        selected: !isFailed,
        isFailedOrPending: isFailed,
      ));
    }
    return ParseResult(
      source: ImportSource.pdf,
      detectedLabel: '$bank PDF',
      items: items,
      warnings: items.isEmpty ? ['Extracted PDF text, but no structured transaction lines matched.'] : [],
    );
  }

  static ParseResult _parsePaymentStatement(String text, Map<String, String> learned) {
    final pageHeaderFooter = RegExp(
      r'^(?:page\s+\d+\s*(?:of|/)\s*\d+|generated\s+on\b|transaction\s+statement\s+period\b)',
      caseSensitive: false,
    );
    final startsDatePat = RegExp(
      r'^(?:\d{1,2}[/.-]\d{1,2}[/.-]\d{2,4}|\d{1,2}\s+[A-Za-z]{3,9},?\s+\d{4}|[A-Za-z]{3,9}\s+\d{1,2},?\s+\d{4}|\d{4}-\d{2}-\d{2})\b',
    );
    final paymentCue = RegExp(r'paid to|sent to|received from', caseSensitive: false);
    final pendingPat = RegExp(r'\b(?:processing|pending\s+(?:at\s+bank|confirmation)|in\s+progress)\b', caseSensitive: false);
    final currencyAmtPat = RegExp(r'(?:₹|INR|Rs\.?)[ \t]*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false);
    final fallbackAmtPat = RegExp(r'(?<![\d/:.-])([\d]{1,3}(?:,\d{2,3})*\.\d{2}|\d+\.\d{2})(?![\d])');
    final lines = text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && !pageHeaderFooter.hasMatch(s))
        .toList();
    final blocks = <String>[];
    var current = <String>[];
    for (final line in lines) {
      if (startsDatePat.hasMatch(line) && current.isNotEmpty) {
        if (current.any((s) => paymentCue.hasMatch(s))) {
          blocks.add(current.join('\n'));
        }
        current = [];
      }
      current.add(line);
    }
    if (current.isNotEmpty) blocks.add(current.join('\n'));
    final items = <ParsedTransaction>[];
    var unread = 0;
    for (final block in blocks) {
      if (!paymentCue.hasMatch(block)) continue;
      final date = _extractDate(block);
      var amounts = currencyAmtPat.allMatches(block).toList();
      var usedFallbackAmount = false;
      if (amounts.isEmpty) {
        amounts = fallbackAmtPat.allMatches(block).toList();
        usedFallbackAmount = amounts.isNotEmpty;
      }
      if (date == null || amounts.isEmpty) {
        unread++;
        continue;
      }
      final amount = Money.parseOrNull(amounts.first.group(1));
      if (amount == null || !amount.isPositive) {
        unread++;
        continue;
      }
      final credit = RegExp(r'received from', caseSensitive: false).hasMatch(block);
      final merchant = MerchantNormalizer.normalize(_extractMerchant(block, credit));
      final predicted = AiCategorizer.categorize(merchant, isIncome: credit, learned: learned);
      final failed = _failedPaymentPattern.hasMatch(block);
      final pending = !failed && pendingPat.hasMatch(block);
      final excluded = failed || pending;
      final reference = _extractRef(block);
      items.add(ParsedTransaction(
        id: _uuid.v4(),
        dateMillis: date.millisecondsSinceEpoch,
        amount: amount,
        isCredit: credit,
        detectedKind: AiCategorizer.detectKind(block, credit),
        merchant: merchant,
        description: SensitiveDataGuard.redact(block),
        category: predicted.category,
        paymentMethod: PaymentMethod.upi,
        referenceId: reference,
        source: ImportSource.gpay,
        confidence: usedFallbackAmount ? 0.65 : 0.8,
        uncertainFields: [
          if (usedFallbackAmount || amounts.length > 1) 'amount',
          if (reference.isEmpty) 'referenceId',
          if (pending) 'status',
        ],
        status: failed
            ? 'FAILED_PAYMENT'
            : pending
                ? 'PENDING_PAYMENT'
                : 'UNCERTAIN',
        selected: !excluded,
        isFailedOrPending: excluded,
      ));
    }
    return ParseResult(source: ImportSource.gpay, detectedLabel: 'Google Pay statement',
      items: items, warnings: [
        if (unread > 0) '$unread payment blocks need manual review because a date or amount could not be read.',
        if (items.isEmpty) 'No complete Google Pay payment records were found. Review the source pages.',
      ]);
  }

  static void _extractPdfOperators(String stream, StringBuffer out) {
    final chunks = stream.split(RegExp(r'(?:Td|TD|T\*|Tm)'));
    final tj = RegExp(r'\(([^()\\]*(?:\\.[^()\\]*)*)\)\s*Tj');
    final tjArr = RegExp(r'\[(.*?)\]\s*TJ', dotAll: true);
    for (final c in chunks) {
      final line = StringBuffer();
      for (final m in tj.allMatches(c)) {
        line.write(m.group(1)!.replaceAll(r'\(', '(').replaceAll(r'\)', ')').replaceAll(r'\\', r'\'));
        line.write(' ');
      }
      for (final m in tjArr.allMatches(c)) {
        for (final inner in RegExp(r'\(([^()\\]*(?:\\.[^()\\]*)*)\)').allMatches(m.group(1)!)) {
          line.write(inner.group(1)!.replaceAll(r'\(', '(').replaceAll(r'\)', ')'));
        }
        line.write(' ');
      }
      final cleaned = line.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (cleaned.isNotEmpty) out.writeln(cleaned);
    }
  }

  /// Parses layout-aware structured OCR output (preserving row heights & columns).
  static ParseResult parseStructuredOcr(
    OcrExtractionResult extraction, {
    Map<String, String> learned = const {},
    String sourceImagePath = '',
    BillExtractionSource extractionSource = BillExtractionSource.mlKitLocal,
  }) =>
      parseOcrText(
        extraction.text,
        learned: learned,
        rowData: extraction.rowData,
        sourceImagePath: sourceImagePath,
        extractionSource: extractionSource,
      );

  /// Universal OCR text parser supporting:
  /// - Google Pay, PhonePe, Paytm, Amazon Pay, BHIM UPI
  /// - English, Hindi (Devanagari) & Tamil shopping bills/invoices
  /// - Taxes (CGST/SGST/IGST/VAT), discounts, and individual line items
  /// - Failed/declined payment auto-exclusion
  /// - Prompt-injection sanitization
  static ParseResult parseOcrText(
    String rawText, {
    Map<String, String> learned = const {},
    List<OcrRowData>? rowData,
    String sourceImagePath = '',
    BillExtractionSource extractionSource = BillExtractionSource.mlKitLocal,
  }) {
    final normalizedRaw = OcrService.normalizeOcrText(rawText);
    final sanitized = UntrustedDocumentSanitizer.sanitize(normalizedRaw);
    final safe = SensitiveDataGuard.redact(sanitized.sanitizedText);
    if (safe.trim().isEmpty) {
      return const ParseResult(source: ImportSource.billPhoto, detectedLabel: 'Empty', items: [], warnings: ['No readable text found. Try better lighting or crop the receipt.']);
    }

    final isFailed = _failedPaymentPattern.hasMatch(safe);
    final lower = safe.toLowerCase();
    final source = lower.contains('google pay') || lower.contains('google transaction id') || lower.contains('@ok')
        ? ImportSource.gpay
        : lower.contains('phonepe') || lower.contains('utr:')
            ? ImportSource.phonepe
            : lower.contains('paytm') || (lower.contains('order id') && lower.contains('upi ref'))
                ? ImportSource.paytm
                : lower.contains('amazon pay') || lower.contains('amazon pay upi')
                    ? ImportSource.amazonPay
                    : lower.contains('bhim') || lower.contains('@upi')
                        ? ImportSource.bhim
                        : (lower.contains('a/c') || lower.contains('debited by') || lower.contains('credited with'))
                            ? ImportSource.smsText
                            : ImportSource.billPhoto;

    final isCredit = RegExp(r'(received from|credited|money received|refund received|जमा|வரவு)', caseSensitive: false).hasMatch(safe) &&
        !RegExp(r'(paid to|sent to|debited from|grand total|net payable|कुल|राशि|மொத்தம்|தொகை)', caseSensitive: false).hasMatch(safe);

    final date = _extractDate(safe);
    final merchantRaw = _extractMerchant(safe, isCredit);
    final merchant = MerchantNormalizer.normalize(merchantRaw);
    final ref = _extractRef(safe);

    // Detect the TRUE bill type before assuming payment-app headers mean UPI-only transfer!
    final billType = BillIntelligence.detectBillType(safe, merchant: merchant);
    final paymentMethod = _detectMethodFromOcr(safe, source);
    final fallbackAmt = _extractBestAmount(safe, billType == BillType.upiTransfer ? source : ImportSource.billPhoto);

    final breakdown = billType == BillType.upiTransfer
        ? null
        : BillIntelligence.analyze(
            safe,
            merchant: merchant,
            fallbackTotal: fallbackAmt,
            dateMillis: date?.millisecondsSinceEpoch,
            paymentMethod: paymentMethod,
            forcedBillType: billType,
            rowData: rowData,
            learned: learned,
          );

    final amount = (breakdown != null && breakdown.grandTotal.isPositive)
        ? breakdown.grandTotal
        : fallbackAmt;
    if (amount == null || !amount.isPositive) {
      return ParseResult(
        source: source,
        detectedLabel: billType == BillType.upiTransfer ? source.displayName : billType.displayName,
        items: const [],
        warnings: const ['Could not detect a clear INR amount (image may be blurry or rotated).'],
        hadPromptInjection: sanitized.hadInjectionAttempt,
      );
    }

    final finalBreakdown = breakdown?.copyWith(grandTotal: amount);
    final tax = (finalBreakdown != null && finalBreakdown.taxTotal.isPositive)
        ? finalBreakdown.taxTotal
        : _extractTax(safe);
    final discount = (finalBreakdown != null && finalBreakdown.discountTotal.isPositive)
        ? finalBreakdown.discountTotal
        : _extractDiscount(safe);
    final lineItems = finalBreakdown != null && finalBreakdown.items.isNotEmpty
        ? finalBreakdown.items
            .map((c) => ReceiptLineItem(name: c.name, quantity: c.quantity, totalPrice: c.amount))
            .toList()
        : (billType != BillType.upiTransfer ? _extractLineItems(safe) : const <ReceiptLineItem>[]);

    // Categorize using component-grouped totals FIRST, then merchant, then bill type, then full text.
    final merchantPred = AiCategorizer.categorize(merchant, isIncome: isCredit, learned: learned);
    final String bestCategory;
    final double catConfidence;
    if (!isCredit && finalBreakdown != null && finalBreakdown.itemTotalsByCategory.isNotEmpty) {
      bestCategory = finalBreakdown.itemTotalsByCategory.keys.first;
      catConfidence = 0.90;
    } else if (merchantPred.confidence >= 0.65) {
      bestCategory = merchantPred.category;
      catConfidence = merchantPred.confidence;
    } else if (!isCredit && billType != BillType.upiTransfer && billType != BillType.generalReceipt) {
      bestCategory = billType.defaultCategory;
      catConfidence = 0.80;
    } else {
      final fallbackPred = AiCategorizer.categorize('$merchant $safe', isIncome: isCredit, learned: learned);
      bestCategory = fallbackPred.category;
      catConfidence = fallbackPred.confidence;
    }

    final kind = AiCategorizer.detectKind('$merchant $safe', isCredit);
    final uncertainFields = <String>[
      if (date == null) 'date',
      if (merchant == 'Unknown Merchant') 'merchant',
      if (catConfidence < 0.6) 'category',
      if (billType == BillType.upiTransfer && ref.isEmpty) 'referenceId',
    ];
    final compBonus = (finalBreakdown?.hasComponents ?? false) ? 0.14 : 0.0;
    final conf = (0.40 +
            (date != null ? 0.14 : 0) +
            (ref.isNotEmpty ? 0.12 : 0) +
            (merchant != 'Unknown Merchant' ? 0.12 : 0) +
            catConfidence * 0.10 +
            compBonus)
        .clamp(0.35, 0.99);

    final warnings = <String>[];
    if (sanitized.hadInjectionAttempt) {
      warnings.add('Suspicious instruction-like text inside document was sanitized for safety.');
    }
    if (isFailed) {
      warnings.add('Detected a failed/declined payment — auto-unchecked so it will not affect your balance.');
    }
    if (finalBreakdown != null && finalBreakdown.hasComponents && !finalBreakdown.isReconciled && finalBreakdown.items.length >= 2) {
      final diff = finalBreakdown.reconciliationDiff;
      warnings.add(
        '${finalBreakdown.billType.displayName}: extracted ${finalBreakdown.items.length} item(s), '
        'differs from printed total by ${diff.abs().formatIndian(showDecimals: true)} — tap the bill to inspect all components.',
      );
    }

    final detectedLabel = (billType != BillType.upiTransfer && billType != BillType.generalReceipt)
        ? billType.displayName
        : source.displayName;
    final effectiveSource = (billType != BillType.upiTransfer && billType != BillType.generalReceipt)
        ? ImportSource.billPhoto
        : source;

    return ParseResult(
      source: effectiveSource,
      detectedLabel: detectedLabel,
      warnings: warnings,
      hadPromptInjection: sanitized.hadInjectionAttempt,
      items: [
        ParsedTransaction(
          id: _uuid.v4(),
          dateMillis: date?.millisecondsSinceEpoch ?? 0,
          amount: amount,
          isCredit: isCredit,
          detectedKind: kind,
          merchant: merchant,
          description: _buildRichDescription(effectiveSource, merchant, tax, discount, lineItems, billType: finalBreakdown?.billType),
          category: bestCategory,
          paymentMethod: paymentMethod,
          referenceId: ref,
          source: effectiveSource,
          confidence: conf,
          uncertainFields: uncertainFields,
          status: isFailed ? 'FAILED_PAYMENT' : (uncertainFields.isEmpty ? 'PENDING' : 'UNCERTAIN'),
          selected: !isFailed && date != null,
          taxAmount: tax,
          discountAmount: discount,
          lineItems: lineItems,
          billBreakdown: finalBreakdown,
          splitByCategory: finalBreakdown?.supportsMultiCategorySplit ?? false,
          isFailedOrPending: isFailed,
          rawOcrText: safe,
          sourceImagePath: sourceImagePath,
          extractionSource: extractionSource,
        ),
      ],
    );
  }

  static List<ParsedTransaction> reconcileDuplicates(
    List<ParsedTransaction> candidates,
    List<JournalEntryModel> existing,
  ) {
    // Index existing entries by UTR/referenceId and exact amount (paise) for O(candidates + existing) scaling.
    final byRef = <String, JournalEntryModel>{};
    final byAmount = <int, List<JournalEntryModel>>{};
    for (final e in existing) {
      if (e.isDeleted) continue;
      if (e.referenceId.length >= 6) {
        byRef[e.referenceId.toLowerCase()] = e;
      }
      byAmount.putIfAbsent(e.amount.paise, () => []).add(e);
    }

    final seenByRef = <String, ParsedTransaction>{};
    final seenByAmount = <int, List<ParsedTransaction>>{};
    return candidates.map((item) {
      if (item.isFailedOrPending || item.dateMillis <= 0) return item.copyWith(selected: false);
      final normRef = item.referenceId.toLowerCase();
      if (normRef.length >= 6) {
        final match = byRef[normRef];
        if (match != null && match.kind == item.detectedKind) {
          return item.copyWith(status: 'DUPLICATE_FLAGGED', selected: false, duplicateReason: 'Exact UTR/Ref match with "${match.title}"');
        }
      }
      final amountBucket = byAmount[item.amount.paise];
      if (amountBucket != null) {
        final fuzzy = amountBucket.where((e) =>
            e.kind == item.detectedKind &&
            (e.timestampMillis - item.dateMillis).abs() <= 2 * 86400000 &&
            _tokenOverlap(e.merchant.isNotEmpty ? e.merchant : e.title, item.merchant) >= 0.4).firstOrNull;
        if (fuzzy != null) {
          return item.copyWith(status: 'DUPLICATE_FLAGGED', selected: false, duplicateReason: 'Cross-source match with "${fuzzy.title}"');
        }
      }
      if (normRef.length >= 6 && seenByRef[normRef]?.detectedKind == item.detectedKind) {
        return item.copyWith(status: 'DUPLICATE_FLAGGED', selected: false, duplicateReason: 'Duplicate in this import batch');
      }
      final seenBucket = seenByAmount[item.amount.paise];
      if (seenBucket != null) {
        final batchDup = seenBucket.where((p) =>
            p.detectedKind == item.detectedKind &&
            p.isCredit == item.isCredit &&
            (p.dateMillis - item.dateMillis).abs() <= 86400000 &&
            _tokenOverlap(p.merchant, item.merchant) >= 0.6).firstOrNull;
        if (batchDup != null) {
          return item.copyWith(status: 'DUPLICATE_FLAGGED', selected: false, duplicateReason: 'Duplicate in this import batch');
        }
      }
      if (normRef.length >= 6) seenByRef[normRef] = item;
      seenByAmount.putIfAbsent(item.amount.paise, () => []).add(item);
      return item;
    }).toList();
  }

  static ParseResult _parseTabular(List<List<String>> rows, ImportSource source, Map<String, String> learned) {
    if (rows.isEmpty) {
      return ParseResult(source: source, detectedLabel: source.displayName, items: const [], warnings: ['File is empty.']);
    }
    var headerIdx = -1;
    int? dIdx, descIdx, refIdx, drIdx, crIdx, amtIdx, typeIdx;
    var balanceIndex = -1;
    for (var i = 0; i < rows.length && i < 30; i++) {
      final norm = rows[i].map((c) => c.toLowerCase().trim()).toList();
      final d = norm.indexWhere((c) => c.contains('date') && !c.contains('value'));
      final desc = norm.indexWhere((c) => c.contains('narration') || c.contains('description') || c.contains('particular') || c.contains('remark'));
      final dr = norm.indexWhere((c) => c.contains('debit') || c.contains('withdrawal') || c == 'dr');
      final cr = norm.indexWhere((c) => c.contains('credit') || c.contains('deposit') || c == 'cr');
      final amt = norm.indexWhere((c) => c == 'amount' || c.contains('txn amount'));
      if (d >= 0 && desc >= 0 && (dr >= 0 || cr >= 0 || amt >= 0)) {
        headerIdx = i;
        dIdx = d;
        descIdx = desc;
        refIdx = norm.indexWhere((c) => c.contains('ref') || c.contains('utr') || c.contains('chq'));
        drIdx = dr;
        crIdx = cr;
        amtIdx = amt;
        typeIdx = norm.indexWhere((c) => c.contains('type') || c.contains('dr/cr'));
        balanceIndex = norm.indexWhere((c) => c == 'balance' || c.contains('running balance') ||
            c.contains('closing balance') || c.contains('available balance'));
        break;
      }
    }
    if (headerIdx < 0 || dIdx == null || descIdx == null) {
      return ParseResult(source: source, detectedLabel: source.displayName, items: const [], warnings: ['Could not detect Date/Narration/Amount columns.']);
    }

    final bank = _detectIndianBank(rows.take(12).expand((r) => r).join(' '));
    final items = <ParsedTransaction>[];
    final balances = <({DateTime date, Money balance, Money movement})>[];
    var incompleteRows = 0;
    for (var i = headerIdx + 1; i < rows.length; i++) {
      final row = rows[i];
      if (dIdx >= row.length || descIdx >= row.length) continue;
      final dt = _extractDate(row[dIdx]);

      final desc = SensitiveDataGuard.redact(row[descIdx]);
      if (desc.isEmpty || desc.toLowerCase().contains('opening balance') || desc.toLowerCase().contains('closing balance')) continue;

      Money? amt;
      bool isCredit = false;
      if (drIdx != null && drIdx >= 0 && drIdx < row.length) {
        final dr = Money.parseOrNull(row[drIdx])?.abs();
        if (dr != null && dr.isPositive) {
          amt = dr;
          isCredit = false;
        }
      }
      if (amt == null && crIdx != null && crIdx >= 0 && crIdx < row.length) {
        final cr = Money.parseOrNull(row[crIdx])?.abs();
        if (cr != null && cr.isPositive) {
          amt = cr;
          isCredit = true;
        }
      }
      if (amt == null && amtIdx != null && amtIdx >= 0 && amtIdx < row.length) {
        final rawAmt = row[amtIdx];
        final parsed = Money.parseOrNull(rawAmt);
        if (parsed != null && !parsed.isZero) {
          amt = parsed.abs();
          final t = (typeIdx != null && typeIdx >= 0 && typeIdx < row.length) ? row[typeIdx].toLowerCase() : '';
          isCredit = t.contains('credit') || t == 'cr' ||
              rawAmt.trim().toUpperCase().endsWith('CR') ||
              (rawAmt.trim().startsWith('+') && !t.contains('debit') && t != 'dr');
        }
      }
      if (amt == null || !amt.isPositive) continue;

      final isFailed = _failedPaymentPattern.hasMatch(desc);
      if (dt == null) incompleteRows++;
      if (dt != null && !isFailed && balanceIndex >= 0 && balanceIndex < row.length) {
        final balance = Money.parseOrNull(row[balanceIndex]);
        if (balance != null) balances.add((date: dt, balance: balance, movement: isCredit ? amt : -amt));
      }
      final ref = (refIdx != null && refIdx >= 0 && refIdx < row.length ? row[refIdx].trim() : '').isNotEmpty
          ? row[refIdx!].trim()
          : _extractRef(desc);
      final merchant = MerchantNormalizer.normalize(_cleanMerchant(desc));
      final pred = AiCategorizer.categorize('$merchant $desc', isIncome: isCredit, learned: learned);
      final uncertain = <String>[if (dt == null) 'date', if (pred.confidence < 0.6) 'category'];

      items.add(ParsedTransaction(
        id: _uuid.v4(),
        dateMillis: dt?.millisecondsSinceEpoch ?? 0,
        amount: amt,
        isCredit: isCredit,
        detectedKind: AiCategorizer.detectKind(desc, isCredit),
        merchant: merchant,
        description: desc,
        category: pred.category,
        paymentMethod: _detectMethod(desc),
        referenceId: ref,
        source: source,
        confidence: pred.confidence.clamp(0.55, 0.96),
        uncertainFields: uncertain,
        status: isFailed ? 'FAILED_PAYMENT' : (uncertain.isEmpty ? 'PENDING' : 'UNCERTAIN'),
        selected: !isFailed && dt != null,
        isFailedOrPending: isFailed,
      ));
    }
    var mismatches = 0;
    var verifiedOrder = true;
    final verifiedRows = balances.isNotEmpty && balances.first.date.isAfter(balances.last.date)
        ? balances.reversed.toList() : balances;
    if (verifiedRows.length == items.where((item) => !item.isFailedOrPending).length) {
      for (var i = 1; i < verifiedRows.length; i++) {
        final previous = verifiedRows[i - 1];
        final current = verifiedRows[i];
        if (current.date.isBefore(previous.date)) verifiedOrder = false;
        if (previous.balance + current.movement != current.balance) mismatches++;
      }
    } else {
      verifiedOrder = false;
    }
    final last = verifiedOrder ? verifiedRows.lastOrNull : null;
    return ParseResult(
      source: source, detectedLabel: bank, items: items,
      closingBalance: last == null || mismatches != 0 ? null : (date: last.date, amount: last.balance),
      warnings: [
        if (incompleteRows > 0) '$incompleteRows transaction(s) need an explicit date.',
        if (verifiedOrder && mismatches > 0)
          'Statement running balances disagree with $mismatches transaction amount(s). Review omitted lines and debit/credit direction.',
      ],
    );
  }

  static String _detectIndianBank(String text) {
    final l = text.toLowerCase();
    if (l.contains('hdfc')) return 'HDFC Bank';
    if (l.contains('icici')) return 'ICICI Bank';
    if (l.contains('sbi') || l.contains('state bank')) return 'SBI';
    if (l.contains('axis')) return 'Axis Bank';
    if (l.contains('kotak')) return 'Kotak Bank';
    if (l.contains('pnb') || l.contains('punjab national')) return 'PNB';
    if (l.contains('canara')) return 'Canara Bank';
    if (l.contains('indian bank')) return 'Indian Bank';
    if (l.contains('union bank')) return 'Union Bank';
    if (l.contains('bank of baroda')) return 'Bank of Baroda';
    if (l.contains('idfc')) return 'IDFC First';
    return 'Bank Statement';
  }

  static Money? _extractTax(String text) {
    final matches = RegExp(r'(?:cgst|sgst|igst|gst|vat|tax)\s*(?:@\s*\d+%?)?\s*[:\-=₹rs.\s]*([\d,]+\.\d{1,2})', caseSensitive: false).allMatches(text);
    var totalPaise = 0;
    for (final m in matches) {
      final p = Money.parseOrNull(m.group(1));
      if (p != null && p.isPositive) totalPaise += p.paise;
    }
    return totalPaise > 0 ? Money(totalPaise) : null;
  }

  static Money? _extractDiscount(String text) {
    final m = RegExp(r'(?:discount|savings|you\s*saved|off|தள்ளுபடி|छूट)\s*[:\-=₹rs.\s]*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false).firstMatch(text);
    return m != null ? Money.parseOrNull(m.group(1))?.abs() : null;
  }

  static List<ReceiptLineItem> _extractLineItems(String text) {
    final items = <ReceiptLineItem>[];
    final skip = RegExp(r'(total|subtotal|cgst|sgst|igst|gst|tax|discount|round|cash|change|card|upi|invoice|gstin|date|balance|कुल|மொத்தம்)', caseSensitive: false);
    final linePat = RegExp(r'^([A-Za-z\u0900-\u097F\u0B80-\u0BFF][A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF .\-]{1,28}?)\s+(?:(\d+(?:\.\d+)?)\s*[xX*]?\s+)?₹?\s*([\d,]+\.\d{2})$');
    for (final raw in text.split('\n')) {
      final l = raw.trim();
      if (l.isEmpty || skip.hasMatch(l)) continue;
      final m = linePat.firstMatch(l);
      if (m != null) {
        final name = m.group(1)!.trim();
        final qty = double.tryParse(m.group(2) ?? '1') ?? 1.0;
        final price = Money.parseOrNull(m.group(3));
        if (price != null && price.isPositive) {
          items.add(ReceiptLineItem(name: name, quantity: qty, totalPrice: price));
        }
      }
      if (items.length >= 25) break;
    }
    return items;
  }

  static String _buildRichDescription(ImportSource source, String merchant, Money? tax, Money? discount, List<ReceiptLineItem> items, {BillType? billType}) {
    final prefix = (billType != null && billType != BillType.upiTransfer && billType != BillType.generalReceipt)
        ? billType.displayName
        : source.displayName;
    final parts = ['$prefix: $merchant'];
    if (items.isNotEmpty) parts.add('${items.length} item(s)');
    if (tax != null) parts.add('Tax ${tax.formatIndian(showDecimals: true)}');
    if (discount != null) parts.add('Discount ${discount.formatIndian(showDecimals: true)}');
    return parts.join(' • ');
  }

  static PaymentMethod _detectMethodFromOcr(String text, ImportSource source) {
    final l = text.toLowerCase();
    if (l.contains('upi') || source != ImportSource.billPhoto && source != ImportSource.smsText) {
      return PaymentMethod.upi;
    }
    if (l.contains('credit card') || l.contains('visa') || l.contains('mastercard') || l.contains('rupay')) {
      return PaymentMethod.creditCard;
    }
    if (l.contains('debit card') || l.contains('pos')) return PaymentMethod.debitCard;
    if (l.contains('cash')) return PaymentMethod.cash;
    if (l.contains('wallet') || l.contains('amazon pay')) return PaymentMethod.wallet;
    return source == ImportSource.billPhoto ? PaymentMethod.cash : PaymentMethod.upi;
  }

  static List<List<String>> _parseCsvRows(String csv) {
    final rows = <List<String>>[];
    final row = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < csv.length; i++) {
      final ch = csv[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < csv.length && csv[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        row.add(buf.toString().trim());
        buf.clear();
      } else if ((ch == '\n' || ch == '\r') && !inQuotes) {
        if (ch == '\r' && i + 1 < csv.length && csv[i + 1] == '\n') i++;
        row.add(buf.toString().trim());
        buf.clear();
        if (row.any((c) => c.isNotEmpty)) rows.add(List.of(row));
        row.clear();
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty || row.isNotEmpty) {
      row.add(buf.toString().trim());
      if (row.any((c) => c.isNotEmpty)) rows.add(row);
    }
    return rows;
  }

  static Money? _extractBestAmount(String text, ImportSource source) {
    // 1. Bill/invoice total labels (English, Hindi, Tamil)
    if (source == ImportSource.billPhoto) {
      final m = RegExp(
        r'(?:grand\s*total|net\s*payable|total\s*amount|bill\s*total|amount\s*payable|total\s*due|total|कुल\s*राशि|कुल|राशि|மொத்தம்|தொகை)\s*[:\-=₹?rs.\s]*([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false,
      ).allMatches(text);
      final list = m.map((x) => Money.parseOrNull(x.group(1))).whereType<Money>().where((e) => e.isPositive).toList();
      if (list.isNotEmpty) return list.reduce((a, b) => a.paise > b.paise ? a : b);
    }

    // 2. Explicit currency symbol / OCR-garbled rupee prefix (₹, Rs., INR, R, ?, ¥, £)
    final cur = RegExp(r'(?:₹|Rs\.?|INR|¥|\?)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false).allMatches(text);
    final vals = cur.map((x) => Money.parseOrNull(x.group(1))).whereType<Money>().where((e) => e.paise >= 100 && e.paise <= 10000000000).toList();
    if (vals.isNotEmpty) {
      return source == ImportSource.billPhoto ? vals.reduce((a, b) => a.paise > b.paise ? a : b) : vals.first;
    }

    // 3. Payment-verb context without symbol (common when ML Kit Latin drops ₹!)
    final verbAmt = RegExp(
      r'(?:paid|sent|received|debited|credited|amount|payment\s+of|pay\s+again)\s*(?:by|of|for|:|-|₹|rs\.?|inr)?\s*([\d,]+(?:\.\d{1,2})?)\b',
      caseSensitive: false,
    ).allMatches(text);
    for (final m in verbAmt) {
      final rawNum = m.group(1)?.replaceAll(',', '') ?? '';
      if (rawNum.length >= 10) continue; // skip UTR / phone numbers
      final p = Money.parseOrNull(rawNum);
      if (p != null && p.paise >= 100 && p.paise <= 10000000000) return p;
    }

    // 4. Standalone decimal or crisp amount line (e.g., ML Kit reads big GPay "500" or "1,250.00" on its own line)
    final standaloneCandidates = <Money>[];
    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      final m = RegExp(r'^[₹?RrFfZz]?\s*([\d]{1,3}(?:,\d{2,3})*(?:\.\d{1,2})|[\d]{2,6})$').firstMatch(line);
      if (m == null) continue;
      final digitsOnly = m.group(1)!.replaceAll(RegExp(r'[^\d]'), '');
      // Skip years (2020..2035) and phone/UTR lengths
      if (digitsOnly.length >= 10) continue;
      final asInt = int.tryParse(digitsOnly);
      if (asInt != null && !m.group(1)!.contains('.') && asInt >= 2000 && asInt <= 2039) continue;
      final p = Money.parseOrNull(m.group(1));
      if (p != null && p.paise >= 100 && p.paise <= 1000000000) {
        standaloneCandidates.add(p);
      }
    }
    if (standaloneCandidates.isNotEmpty) {
      return source == ImportSource.billPhoto
          ? standaloneCandidates.reduce((a, b) => a.paise > b.paise ? a : b)
          : standaloneCandidates.first;
    }
    return null;
  }

  static DateTime? _extractDate(String text) {
    DateTime? checkedDate(int year, int month, int day) {
      if (year < 1995 || year > 2040 || month < 1 || month > 12 || day < 1) return null;
      final date = DateTime(year, month, day);
      return date.month == month && date.day == day ? date : null;
    }
    final m1 = RegExp(r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b').firstMatch(text);
    if (m1 != null) {
      final d = int.parse(m1.group(1)!), mo = int.parse(m1.group(2)!);
      var y = int.parse(m1.group(3)!);
      if (y < 100) y += 2000;
      return checkedDate(y, mo, d);
    }
    final m2 = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b').firstMatch(text);
    if (m2 != null) {
      return checkedDate(int.parse(m2.group(1)!), int.parse(m2.group(2)!), int.parse(m2.group(3)!));
    }
    const months = {'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, 'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12};
    final m3 = RegExp(r'\b(\d{1,2})\s+([A-Za-z]{3,9}),?\s+(\d{2,4})\b').firstMatch(text);
    if (m3 != null) {
      final mo = months[m3.group(2)!.substring(0, 3).toLowerCase()];
      var y = int.parse(m3.group(3)!);
      if (y < 100) y += 2000;
      if (mo != null) return checkedDate(y, mo, int.parse(m3.group(1)!));
    }
    final m4 = RegExp(r'\b([A-Za-z]{3,9})\s+(\d{1,2}),?\s+(\d{2,4})\b').firstMatch(text);
    if (m4 != null) {
      final mo = months[m4.group(1)!.substring(0, 3).toLowerCase()];
      var y = int.parse(m4.group(3)!);
      if (y < 100) y += 2000;
      if (mo != null) return checkedDate(y, mo, int.parse(m4.group(2)!));
    }
    return null;
  }

  static String _extractMerchant(String text, bool isCredit) {
    final pat = isCredit
        ? RegExp(r'(?:received from|from)\s*[:\-]?\s*([^\n₹]{2,42})', caseSensitive: false)
        : RegExp(r'(?:paid to|sent to|payment to|sold by|merchant|store)\s*[:\-]?\s*([^\n₹]{2,42})', caseSensitive: false);
    final m = pat.firstMatch(text);
    if (m != null) {
      final c = m.group(1)!.replaceAll(RegExp(r'(verified|completed|successful|@\w+)', caseSensitive: false), '').trim();
      if (c.length >= 2 && !RegExp(r'^(tax invoice|invoice|bill|cash memo)', caseSensitive: false).hasMatch(c)) {
        return c;
      }
    }
    final skip = RegExp(
      r'^(?:tax\s*invoice|cash\s*memo|retail\s*invoice|bill\s*of\s*supply|receipt|invoice|original|duplicate|'
      r'gstin|fssai|cin|pan|date|time|phone|tel|mob|www\.|https?://|order\s*id|bhim|amazon\s*pay|google\s*pay|phonepe|paytm|'
      r'[-=_*.\d\s:/]+$)',
      caseSensitive: false,
    );
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.length >= 3 && !skip.hasMatch(l) && RegExp(r'[A-Za-z\u0900-\u097F\u0B80-\u0BFF]{2,}').hasMatch(l));
    return lines.firstOrNull ?? 'Unknown Merchant';
  }

  static String _extractRef(String text) {
    final pats = [
      RegExp(r'(?:upi\s*(?:transaction\s*id|ref\s*(?:no\.?|id)?)|utr|order\s*id|ref\s*no|rrn)\s*[:\-#/]?\s*([A-Za-z0-9]{8,24})', caseSensitive: false),
      RegExp(r'\b\d{12}\b'),
    ];
    for (final p in pats) {
      final m = p.firstMatch(text);
      if (m != null) return (m.groupCount >= 1 ? m.group(1) : m.group(0)) ?? '';
    }
    return '';
  }

  static String _cleanMerchant(String desc) {
    if (desc.toUpperCase().startsWith('UPI')) {
      final parts = desc.split(RegExp(r'[/|]'));
      for (final p in parts) {
        final t = p.trim();
        if (t.length >= 3 && t.length <= 28 && t.toUpperCase() != 'UPI' && !RegExp(r'^\d+$').hasMatch(t) && !t.contains('@')) {
          return t;
        }
      }
    }
    final cleaned = desc.replaceAll(RegExp(r'\b\d{8,}\b'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.length > 36 ? cleaned.substring(0, 36).trim() : (cleaned.isEmpty ? 'Bank Entry' : cleaned);
  }

  static PaymentMethod _detectMethod(String desc) {
    final l = desc.toLowerCase();
    if (l.contains('upi') || l.contains('@') || l.contains('bhim')) return PaymentMethod.upi;
    if (l.contains('atm') || l.contains('cwdr') || l.contains('cash') || l.contains('नकद') || l.contains('பணம்')) return PaymentMethod.cash;
    if (l.contains('neft')) return PaymentMethod.neft;
    if (l.contains('imps')) return PaymentMethod.imps;
    if (l.contains('credit card')) return PaymentMethod.creditCard;
    if (l.contains('pos') || l.contains('debit card')) return PaymentMethod.debitCard;
    if (l.contains('nach') || l.contains('auto')) return PaymentMethod.autoDebit;
    return PaymentMethod.netBanking;
  }

  static double _tokenOverlap(String a, String b) {
    final sA = a.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').split(RegExp(r'\s+')).where((t) => t.length >= 2).toSet();
    final sB = b.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').split(RegExp(r'\s+')).where((t) => t.length >= 2).toSet();
    if (sA.isEmpty || sB.isEmpty) return 0;
    return sA.intersection(sB).length / sA.union(sB).length;
  }
}
