import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../core/domain.dart';
import '../core/file_security_validator.dart';
import 'ocr_service.dart';
import 'statement_parser.dart';

/// Uses a complete PDF decoder, with bounded, page-by-page OCR fallback.
class PdfImportService {
  final OcrService ocr;
  final MethodChannel channel;
  PdfImportService(this.ocr, {this.channel = const MethodChannel('com.alphafinance/statement-pdf')});

  /// Detects missing, empty, or garbled text (e.g. broken ToUnicode CMap).
  static bool needsOcrFallback(String pageText) {
    final compact = pageText.replaceAll(RegExp(r'\s'), '');
    if (compact.length < 24) return true;
    final replacementOrControl = RegExp(r'[\uFFFD\uE000-\uF8FF\x00-\x08\x0B\x0C\x0E-\x1F]')
        .allMatches(compact)
        .length;
    if (replacementOrControl * 5 >= compact.length) return true;
    final readable = RegExp(r'[A-Za-z0-9\u0B80-\u0BFF\u0900-\u097F]').allMatches(compact).length;
    return readable < 12 || (readable / compact.length) < 0.45;
  }

  Future<ParseResult> read(Uint8List bytes, {
    required Future<String?> Function(int attempt) requestPassword,
    required void Function(int page, int total) onProgress,
    bool Function()? isCancelled,
    Map<String, String> learned = const {},
  }) async {
    FileSecurityValidator.validatePdf(bytes);
    Map<dynamic, dynamic>? opened;
    var password = '';
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        opened = await channel.invokeMapMethod('open', {'bytes': bytes, 'password': password});
        break;
      } on PlatformException catch (e) {
        if (e.code != 'password') rethrow;
        if (attempt == 3) throw StateError('The PDF password did not unlock this document.');
        final supplied = await requestPassword(attempt);
        if (supplied == null) {
          return const ParseResult(source: ImportSource.pdf, detectedLabel: 'Protected PDF',
            items: [], warnings: ['PDF opening was cancelled.']);
        }
        password = supplied;
      } on MissingPluginException {
        return StatementParser.parsePdf(bytes, learned: learned);
      }
    }
    final id = opened?['id'] as String?;
    if (id == null) throw StateError('Could not open this PDF.');
    final warnings = <String>[];
    final text = StringBuffer();
    final ocrPages = <int>[];
    final unreadPages = <int>[];
    var textPages = 0;
    var totalPages = 0;
    try {
      totalPages = opened!['pageCount'] as int;
      for (var index = 0; index < totalPages; index++) {
        if (isCancelled?.call() == true) {
          warnings.add('PDF reading was cancelled before page ${index + 1} of $totalPages. Remaining pages were not imported.');
          break;
        }
        onProgress(index + 1, totalPages);
        var pageText = '';
        var usedOcr = false;
        try {
          final page = await channel.invokeMapMethod('page', {'id': id, 'index': index});
          pageText = page?['text'] as String? ?? '';
        } on PlatformException {
          // A broken text map can still be rendered and recognized.
        }
        if (needsOcrFallback(pageText)) {
          final previousText = pageText;
          File? image;
          try {
            final rendered = await channel.invokeMapMethod('page',
              {'id': id, 'index': index, 'render': true});
            final pixels = rendered?['image'] as Uint8List?;
            if (pixels == null) throw StateError('Missing page image');
            final folder = await Directory((await getTemporaryDirectory()).path)
                .createTemp('finance-pdf-');
            image = File('${folder.path}/page.png');
            await image.writeAsBytes(pixels, flush: true);
            final ocrText = await ocr.recognizeImageFile(image.path);
            if (ocrText.trim().isNotEmpty) {
              pageText = ocrText;
              ocrPages.add(index + 1);
              usedOcr = true;
            } else {
              pageText = previousText;
            }
          } catch (_) {
            unreadPages.add(index + 1);
            warnings.add('Page ${index + 1} could not be read. Check this page before saving.');
          } finally {
            if (image != null) {
              final folder = image.parent;
              if (await image.exists()) await image.delete();
              if (await folder.exists()) await folder.delete();
            }
          }
        }
        if (!usedOcr && pageText.trim().isNotEmpty) {
          textPages++;
        }
        if (pageText.trim().isEmpty && !unreadPages.contains(index + 1)) {
          unreadPages.add(index + 1);
          warnings.add('Page ${index + 1} has no readable content.');
        }
        if (text.length + pageText.length > 1000000) {
          warnings.add('Extraction stopped before page ${index + 1} because the text limit was reached. Remaining pages need a separate import.');
          break;
        }
        text.writeln(pageText);
      }
    } finally {
      await channel.invokeMethod('close', {'id': id});
    }
    final parsed = StatementParser.parseExtractedPdfText(text.toString(), learned: learned);
    final summary = <String>[
      if (totalPages > 0)
        'Processed $totalPages page(s): $textPages text, ${ocrPages.length} OCR'
            '${unreadPages.isNotEmpty ? ', ${unreadPages.length} unread (${unreadPages.join(', ')})' : ''}.',
      if (ocrPages.isNotEmpty)
        'Read page(s) ${ocrPages.join(', ')} with on-device OCR. Check uncertain amounts.',
    ];
    return ParseResult(source: parsed.source, detectedLabel: parsed.detectedLabel,
      items: parsed.items, warnings: [...warnings, ...summary, ...parsed.warnings],
      closingBalance: parsed.closingBalance, hadPromptInjection: parsed.hadPromptInjection);
  }
}
