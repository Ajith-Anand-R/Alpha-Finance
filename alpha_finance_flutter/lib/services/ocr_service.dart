import 'dart:math' as math;
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../domain/models/bill_models.dart';

/// Public bounding-box token produced by ML Kit or unit tests.
class OcrBoxedLine {
  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;
  /// Baseline angle in radians estimated from ML Kit `cornerPoints`.
  final double angleRadians;

  const OcrBoxedLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    this.angleRadians = 0.0,
  });

  double get centerX => (left + right) / 2.0;
  double get centerY => (top + bottom) / 2.0;
  double get height => (bottom - top).abs().clamp(6.0, 400.0);
}

/// Output of layout-aware, deskewed on-device OCR reconstruction.
class OcrExtractionResult {
  /// Text reconstructed in visual top-to-bottom, left-to-right table rows.
  final String text;

  /// Individual reconstructed visual rows (useful for tabular bill parsing).
  final List<String> rows;

  /// Structured row objects preserving column cells & relative font heights.
  final List<OcrRowData> rowData;

  /// Total raw ML Kit text lines detected.
  final int rawLineCount;

  /// True when very little readable text was detected (blurry/dark/cropped image).
  final bool isLowQuality;

  /// Detailed OCR quality metrics (skew angle, script, recommended action).
  final OcrQualityReport quality;

  const OcrExtractionResult({
    required this.text,
    required this.rows,
    this.rowData = const [],
    required this.rawLineCount,
    required this.isLowQuality,
    required this.quality,
  });
}

/// 100% On-Device Google ML Kit Text Recognition (Latin + lazy Devanagari)
/// with corner-point deskew, IQR-trimmed spatial row clustering, column-gap
/// detection, relative font-height tagging, and OCR numeric/tax cleanup.
class OcrService {
  TextRecognizer? _latinRecognizer;
  TextRecognizer? _devanagariRecognizer;

  Future<String> recognizeImageFile(String filePath) async {
    final extracted = await recognizeStructuredImage(filePath);
    return extracted.text;
  }

  Future<OcrExtractionResult> recognizeStructuredImage(String filePath) async {
    List<dynamic> tiles = const [];
    try {
      tiles = await const MethodChannel('com.alphafinance/receipt-image')
          .invokeListMethod<dynamic>('tiles', {'path': filePath}) ?? const [];
    } on MissingPluginException {
      // Non-Android callers use the recognizer directly.
    }
    if (tiles.isEmpty) return _recognizeOne(filePath);
    final rows = <OcrRowData>[];
    final scripts = <String>{};
    try {
      for (final tile in tiles) {
        final extracted = await _recognizeOne(tile['path'] as String);
        scripts.add(extracted.quality.scriptDetected);
        final offset = (tile['offset'] as num).toDouble();
        for (final row in extracted.rowData) {
          final top = row.top + offset;
          if (rows.any((previous) => (previous.top - top).abs() < row.avgHeight &&
              previous.text.trim() == row.text.trim())) {
            continue;
          }
          rows.add(OcrRowData(text: row.text, cells: row.cells, top: top,
            bottom: row.bottom + offset, avgHeight: row.avgHeight, relativeHeight: row.relativeHeight));
        }
      }
      rows.sort((a, b) => a.top.compareTo(b.top));
      final text = rows.map((r) => r.text).join('\n');
      return OcrExtractionResult(text: text, rows: rows.map((r) => r.text).toList(),
        rowData: rows, rawLineCount: rows.length, isLowQuality: text.length < 24,
        quality: OcrQualityReport(rawLineCount: rows.length, reconstructedRowCount: rows.length,
          scriptDetected: scripts.length == 1 ? scripts.single : 'mixed',
          isLowQuality: text.length < 24,
          recommendedAction: text.length < 24 ? 'Very little text could be read. Review the original or retake the photo.' : null));
    } finally {
      for (final tile in tiles) {
        final image = File(tile['path'] as String);
        if (await image.exists()) await image.delete();
      }
      final folder = File(tiles.first['path'] as String).parent;
      if (await folder.exists()) await folder.delete();
    }
  }

  Future<OcrExtractionResult> _recognizeOne(String filePath) async {
    final inputImage = InputImage.fromFilePath(filePath);
    _latinRecognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
    final latinResult = await _latinRecognizer!.processImage(inputImage);

    var bestResult = latinResult;
    var bestBoxed = _extractBoxedLines(latinResult);
    final latinChars = _countMeaningfulChars(latinResult.text);
    final hasNonLatinHint =
        RegExp(r'[\u0900-\u097F]').hasMatch(latinResult.text) ||
            (latinChars < 24 && latinResult.blocks.length >= 2);

    // Lazily invoke Devanagari recognizer when Latin output is sparse or Hindi-heavy.
    var scriptDetected = 'latin';
    if (hasNonLatinHint) {
      try {
        _devanagariRecognizer ??=
            TextRecognizer(script: TextRecognitionScript.devanagiri);
        final devResult = await _devanagariRecognizer!.processImage(inputImage);
        final devText = devResult.text;
        final devChars = RegExp(r'[\u0900-\u097F]').allMatches(devText).length;
        if (devChars >= 4) {
          final devBoxed = _extractBoxedLines(devResult);
          if (latinChars < 24 && devBoxed.length >= bestBoxed.length) {
            bestResult = devResult;
            bestBoxed = devBoxed;
            scriptDetected = 'devanagari';
          } else {
            // Merge Devanagari lines into Latin boxes where they don't duplicate
            bestBoxed = _mergeScriptBoxes(bestBoxed, devBoxed);
            scriptDetected = 'mixed';
          }
        }
      } catch (_) {
        // Keep Latin output if Devanagari model is unavailable offline.
      }
    }

    if (bestBoxed.isEmpty) {
      final fallback = normalizeOcrText(bestResult.text.trim());
      final fallbackRows = fallback.isEmpty
          ? const <String>[]
          : fallback
              .split('\n')
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toList();
      final low = fallback.length < 18;
      return OcrExtractionResult(
        text: fallback,
        rows: fallbackRows,
        rowData: [
          for (var i = 0; i < fallbackRows.length; i++)
            OcrRowData(
              text: fallbackRows[i],
              cells: [fallbackRows[i]],
              top: i * 16.0,
              bottom: (i + 1) * 16.0,
              avgHeight: 16.0,
              relativeHeight: 1.0,
            ),
        ],
        rawLineCount: fallbackRows.length,
        isLowQuality: low,
        quality: OcrQualityReport(
          rawLineCount: fallbackRows.length,
          reconstructedRowCount: fallbackRows.length,
          scriptDetected: fallback.isEmpty ? 'empty' : scriptDetected,
          isLowQuality: low,
          recommendedAction: low
              ? 'Very little text was detected. Retake in bright lighting, flatten the bill, or use Enhance with Gemini.'
              : null,
        ),
      );
    }

    final table = reconstructTableFromBoxes(bestBoxed);
    final rows = table.rows.map((r) => normalizeOcrText(r.text)).toList();
    final rowData = table.rows
        .map((r) => OcrRowData(
              text: normalizeOcrText(r.text),
              cells: r.cells.map(normalizeOcrText).toList(),
              top: r.top,
              bottom: r.bottom,
              avgHeight: r.avgHeight,
              relativeHeight: r.relativeHeight,
            ))
        .toList();
    final joined = rows.join('\n');
    final skewDeg = (table.skewRadians * 180.0 / math.pi).abs();
    final isLow = rows.length < 2 && joined.length < 22;
    String? advice;
    if (isLow) {
      advice =
          'Photo looks blurry, dark, or cropped. Retake straight-on in good light or try Enhance with Gemini.';
    } else if (skewDeg >= 8.0) {
      advice =
          'Receipt was tilted (~${skewDeg.round()}°). Auto-deskewed, but verify item prices match their rows.';
    }

    return OcrExtractionResult(
      text: joined,
      rows: rows,
      rowData: rowData,
      rawLineCount: bestBoxed.length,
      isLowQuality: isLow,
      quality: OcrQualityReport(
        rawLineCount: bestBoxed.length,
        reconstructedRowCount: rows.length,
        skewDegrees: double.parse(skewDeg.toStringAsFixed(1)),
        scriptDetected: scriptDetected,
        isLowQuality: isLow,
        recommendedAction: advice,
      ),
    );
  }

  List<OcrBoxedLine> _extractBoxedLines(RecognizedText result) {
    final boxed = <OcrBoxedLine>[];
    for (final block in result.blocks) {
      for (final line in block.lines) {
        final t = line.text.trim();
        if (t.isEmpty) {
          continue;
        }
        final box = line.boundingBox;
        var angle = 0.0;
        final pts = line.cornerPoints;
        if (pts.length >= 2) {
          final dx = (pts[1].x - pts[0].x).toDouble();
          final dy = (pts[1].y - pts[0].y).toDouble();
          if (dx.abs() > 16) {
            final a = math.atan2(dy, dx);
            if (a.abs() < 0.6) {
              angle = a; // ignore 90° rotated artifacts
            }
          }
        }
        boxed.add(OcrBoxedLine(
          text: t,
          left: box.left.toDouble(),
          top: box.top.toDouble(),
          right: box.right.toDouble(),
          bottom: box.bottom.toDouble(),
          angleRadians: angle,
        ));
      }
    }
    return boxed;
  }

  List<OcrBoxedLine> _mergeScriptBoxes(
    List<OcrBoxedLine> primary,
    List<OcrBoxedLine> secondary,
  ) {
    final merged = List<OcrBoxedLine>.of(primary);
    for (final line in secondary) {
      final hasDevanagari = RegExp(r'[\u0900-\u097F]').hasMatch(line.text);
      if (!hasDevanagari) {
        continue;
      }
      final overlaps = merged.any((p) =>
          (p.centerY - line.centerY).abs() < p.height * 0.5 &&
          p.left < line.right &&
          p.right > line.left);
      if (!overlaps) {
        merged.add(line);
      }
    }
    return merged;
  }

  int _countMeaningfulChars(String text) =>
      RegExp(r'[A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF]').allMatches(text).length;

  /// Pure spatial row reconstructor (backward-compatible helper for unit tests).
  static List<String> reconstructRowsFromBoxes(
    List<({String text, double left, double top, double right, double bottom})>
        lines,
  ) =>
      reconstructRows(
        lines
            .map((l) => OcrBoxedLine(
                  text: l.text,
                  left: l.left,
                  top: l.top,
                  right: l.right,
                  bottom: l.bottom,
                ))
            .toList(),
      );

  /// Backward-compatible public row reconstructor taking [OcrBoxedLine].
  static List<String> reconstructRows(List<OcrBoxedLine> rawLines) =>
      reconstructTableFromBoxes(rawLines).rows.map((r) => r.text).toList();

  /// Deskews bounding boxes by median baseline angle, clusters tokens into visual
  /// table rows using IQR-trimmed line heights, preserves column cell splits, and
  /// computes relative font height per row.
  static ({List<OcrRowData> rows, double skewRadians})
      reconstructTableFromBoxes(List<OcrBoxedLine> rawLines) {
    if (rawLines.isEmpty) {
      return (rows: const <OcrRowData>[], skewRadians: 0.0);
    }

    // 1. Estimate document skew from wide line angles (median is outlier-robust).
    final wideAngles = rawLines
        .where((l) => (l.right - l.left) >= 40 && l.angleRadians.abs() > 0.004)
        .map((l) => l.angleRadians)
        .toList()
      ..sort();
    final skew = wideAngles.isNotEmpty
        ? wideAngles[wideAngles.length ~/ 2].clamp(-0.45, 0.45)
        : 0.0;

    // Rotate line centers back to horizontal if skew is noticeable (> ~1°).
    final deskewed = skew.abs() > 0.017
        ? rawLines.map((l) {
            final cosA = math.cos(-skew);
            final sinA = math.sin(-skew);
            final cx = l.centerX;
            final cy = l.centerY;
            final rx = cx * cosA - cy * sinA;
            final ry = cx * sinA + cy * cosA;
            final halfW = (l.right - l.left).abs() / 2.0;
            final halfH = l.height / 2.0;
            return OcrBoxedLine(
              text: l.text,
              left: rx - halfW,
              right: rx + halfW,
              top: ry - halfH,
              bottom: ry + halfH,
            );
          }).toList()
        : rawLines;

    // 2. IQR-trimmed median height avoids huge logos or big ₹ totals distorting tolerance.
    final heights = deskewed.map((l) => l.height).toList()..sort();
    final q1 = heights[(heights.length * 0.25).floor()];
    final q3 = heights[((heights.length - 1) * 0.75).floor()];
    final trimmed = heights.where((h) => h >= q1 * 0.8 && h <= q3 * 1.35).toList();
    final refHeights = trimmed.isNotEmpty ? trimmed : heights;
    final medianH = refHeights[refHeights.length ~/ 2].clamp(8.0, 200.0);
    final rowTolerance = (medianH * 0.56).clamp(7.0, 44.0);

    // 3. Sort top-to-bottom, then left-to-right, and cluster into visual rows.
    final sorted = List<OcrBoxedLine>.from(deskewed)
      ..sort((a, b) {
        final cy = a.centerY.compareTo(b.centerY);
        return cy != 0 ? cy : a.left.compareTo(b.left);
      });

    final grouped = <List<OcrBoxedLine>>[];
    final rowCenters = <double>[];

    for (final line in sorted) {
      var bestIdx = -1;
      var bestDist = double.infinity;
      for (var i = grouped.length - 1; i >= 0 && i >= grouped.length - 8; i--) {
        final dist = (line.centerY - rowCenters[i]).abs();
        if (dist <= rowTolerance && dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }
      if (bestIdx >= 0) {
        grouped[bestIdx].add(line);
        final sum = grouped[bestIdx].fold<double>(0, (s, x) => s + x.centerY);
        rowCenters[bestIdx] = sum / grouped[bestIdx].length;
      } else {
        grouped.add([line]);
        rowCenters.add(line.centerY);
      }
    }

    // 4. Re-sort final groups by average Y and tokens inside each row by X.
    final order = List<int>.generate(grouped.length, (i) => i)
      ..sort((a, b) => rowCenters[a].compareTo(rowCenters[b]));

    final out = <OcrRowData>[];
    for (final idx in order) {
      final row = grouped[idx]..sort((a, b) => a.left.compareTo(b.left));
      final buf = StringBuffer();
      final cells = <String>[];
      final cellBuf = StringBuffer();
      var minTop = double.infinity;
      var maxBottom = double.negativeInfinity;
      var heightSum = 0.0;

      for (var i = 0; i < row.length; i++) {
        final tok = row[i];
        minTop = math.min(minTop, tok.top);
        maxBottom = math.max(maxBottom, tok.bottom);
        heightSum += tok.height;

        if (i > 0) {
          final gap = tok.left - row[i - 1].right;
          final isColumnBreak = gap > medianH * 1.25;
          buf.write(isColumnBreak ? '  ' : ' ');
          if (isColumnBreak) {
            final c = cellBuf.toString().trim();
            if (c.isNotEmpty) {
              cells.add(c);
            }
            cellBuf.clear();
          } else {
            cellBuf.write(' ');
          }
        }
        buf.write(tok.text);
        cellBuf.write(tok.text);
      }
      final lastCell = cellBuf.toString().trim();
      if (lastCell.isNotEmpty) {
        cells.add(lastCell);
      }
      final text = buf.toString().trim();
      if (text.isNotEmpty) {
        final avgH = heightSum / row.length;
        out.add(OcrRowData(
          text: text,
          cells: cells,
          top: minTop.isFinite ? minTop : 0.0,
          bottom: maxBottom.isFinite ? maxBottom : avgH,
          avgHeight: avgH,
          relativeHeight: (avgH / medianH).clamp(0.4, 4.0),
        ));
      }
    }
    return (rows: out, skewRadians: skew);
  }

  /// Repairs common ML Kit thermal-receipt OCR errors in numeric & tax contexts
  /// without altering merchant or product words.
  static String normalizeOcrText(String raw) {
    if (raw.isEmpty) {
      return raw;
    }
    final lines = raw.split('\n').map((line) {
      var s = line
          .replaceAll('\u00A0', ' ')
          .replaceAll('—', '-')
          .replaceAll('–', '-')
          .replaceAll('−', '-');

      // Broken tax headers: "C GST" -> "CGST", "S GST" -> "SGST", "I GST" -> "IGST"
      s = s.replaceAllMapped(
        RegExp(r'\b([CSIUT])\s+GST\b', caseSensitive: false),
        (m) => '${m.group(1)!.toUpperCase()}GST',
      );
      s = s.replaceAll(RegExp(r'\bG\s*S\s*T\s*I\s*N\b', caseSensitive: false), 'GSTIN');
      s = s.replaceAll(RegExp(r'\bSUB\s+TOTAL\b', caseSensitive: false), 'Subtotal');

      // Fix garbled rupee symbol before digits: "R 240.00", "¥240.00", "£450.00"
      s = s.replaceAllMapped(
        RegExp(r'(?:^|\s)[¥£€](\s*\d)'),
        (m) => ' ₹${m.group(1)!.trim()}',
      );
      s = s.replaceAllMapped(
        RegExp(r'(?:^|\s)R\.?\s+(?=\d{1,3}(?:,\d{2,3})*\.\d{2}\b)'),
        (_) => ' ₹',
      );

      // Fix letter O / l / I inside numeric tokens: "1O5.00" -> "105.00", "45.l0" -> "45.10"
      s = s.replaceAllMapped(
        RegExp(r'\b([\d,]*[0-9])[Oo](\d*[.,]\d{2}|\d{1,3})\b'),
        (m) => '${m.group(1)}0${m.group(2)}',
      );
      s = s.replaceAllMapped(
        RegExp(r'\b(\d{1,6})\.([0-9])[Oo]\b'),
        (m) => '${m.group(1)}.${m.group(2)}0',
      );
      s = s.replaceAllMapped(
        RegExp(r'\b(\d{1,6})\.[Oo]([0-9])\b'),
        (m) => '${m.group(1)}.0${m.group(2)}',
      );
      s = s.replaceAllMapped(
        RegExp(r'\b(\d{1,6})\.[Oo]{2}\b'),
        (m) => '${m.group(1)}.00',
      );
      s = s.replaceAllMapped(
        RegExp(r'\b(\d{1,6})\.[lI](\d)\b'),
        (m) => '${m.group(1)}.1${m.group(2)}',
      );
      s = s.replaceAllMapped(
        RegExp(r'\b(\d{1,6})\.(\d)[lI]\b'),
        (m) => '${m.group(1)}.${m.group(2)}1',
      );

      // Fix space-separated decimals at end of row: "240 00" -> "240.00"
      s = s.replaceAllMapped(
        RegExp(r'(\b\d{1,5})\s+(\d{2})(\s*/-)?\s*$'),
        (m) {
          final whole = int.tryParse(m.group(1)!) ?? 0;
          if (whole >= 1990 && whole <= 2040) {
            return m.group(0)!;
          }
          return '${m.group(1)}.${m.group(2)}${m.group(3) ?? ''}';
        },
      );

      // Normalize European/thermal comma decimal at end: "125,50" -> "125.50"
      s = s.replaceAllMapped(
        RegExp(r'(\b\d{1,5}),(\d{2})(\s*/-)?\s*$'),
        (m) => '${m.group(1)}.${m.group(2)}${m.group(3) ?? ''}',
      );

      return s.trimRight();
    });
    return lines.join('\n');
  }

  Future<void> dispose() async {
    await _latinRecognizer?.close();
    await _devanagariRecognizer?.close();
  }
}
