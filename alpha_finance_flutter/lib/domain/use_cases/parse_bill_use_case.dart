import '../../services/gemini_bill_vision_service.dart';
import '../../services/ocr_service.dart';
import '../../services/statement_parser.dart';
import '../models/bill_models.dart';

class BillParseOutput {
  final OcrExtractionResult ocrResult;
  final ParseResult parseResult;

  const BillParseOutput({
    required this.ocrResult,
    required this.parseResult,
  });
}

/// Coordinates on-device structured OCR extraction, normalization, multi-bill
/// parsing, and optional user-consented Gemini Vision enhancement.
class ParseBillUseCase {
  final OcrService ocrService;

  const ParseBillUseCase({required this.ocrService});

  Future<BillParseOutput> scanImageFile(
    String imagePath, {
    Map<String, String> learned = const {},
  }) async {
    final ocrResult = await ocrService.recognizeStructuredImage(imagePath);
    final parsed = StatementParser.parseStructuredOcr(
      ocrResult,
      learned: learned,
      sourceImagePath: imagePath,
    );
    final warnings = <String>[
      if (ocrResult.quality.recommendedAction != null)
        ocrResult.quality.recommendedAction!,
      ...parsed.warnings,
    ];
    return BillParseOutput(
      ocrResult: ocrResult,
      parseResult: ParseResult(
        source: parsed.source,
        detectedLabel: parsed.detectedLabel,
        items: parsed.items,
        warnings: warnings,
        isPasswordProtectedPdf: parsed.isPasswordProtectedPdf,
        hadPromptInjection: parsed.hadPromptInjection,
        closingBalance: parsed.closingBalance,
      ),
    );
  }

  ParseResult parseText(
    String rawText, {
    Map<String, String> learned = const {},
  }) =>
      StatementParser.parseOcrText(
        rawText,
        learned: learned,
        extractionSource: BillExtractionSource.textPaste,
      );

  /// Explicit opt-in upgrade using Gemini Vision / structured JSON extraction.
  /// Returns `null` if unavailable, declined, or invalid — never mutates silently.
  Future<BillBreakdown?> enhanceWithGemini({
    required String apiKey,
    required ParsedTransaction item,
  }) =>
      GeminiBillVisionService.parseBill(
        apiKey: apiKey,
        imagePath: item.sourceImagePath.isNotEmpty ? item.sourceImagePath : null,
        ocrText: item.rawOcrText.isNotEmpty ? item.rawOcrText : null,
        fallback: item.billBreakdown,
      );
}
