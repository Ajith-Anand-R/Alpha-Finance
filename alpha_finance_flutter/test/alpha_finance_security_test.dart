import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/file_security_validator.dart';
import 'package:alpha_finance/services/statement_parser.dart';

void main() {
  test('FileSecurityValidator blocks spoofed PDF, XLSX, image, and oversized uploads', () {
    // Spoofed PDF (HTML/script renamed to .pdf)
    final fakePdf = Uint8List.fromList(utf8.encode('<script>alert(1)</script>'));
    expect(() => FileSecurityValidator.validatePdf(fakePdf), throwsA(isA<FormatException>()));
    expect(() => StatementParser.parsePdf(fakePdf), throwsA(isA<FormatException>()));

    // Spoofed XLSX (not a ZIP header)
    final fakeXlsx = Uint8List.fromList(utf8.encode('NOT_A_ZIP_ARCHIVE'));
    expect(() => FileSecurityValidator.validateXlsx(fakeXlsx), throwsA(isA<FormatException>()));

    // Spoofed image
    final fakeImg = Uint8List.fromList([0x00, 0x01, 0x02, 0x03]);
    expect(() => FileSecurityValidator.validateImage(fakeImg), throwsA(isA<FormatException>()));

    // Valid PNG magic header passes
    final validPng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    expect(() => FileSecurityValidator.validateImage(validPng), returnsNormally);

    // Oversized CSV rejected
    expect(() => FileSecurityValidator.validateCsvLength(11 * 1024 * 1024), throwsA(isA<FormatException>()));
  });

  test('Valid %PDF- header passes magic-byte check', () {
    final ok = Uint8List.fromList(latin1.encode('%PDF-1.4\n%%EOF'));
    expect(() => FileSecurityValidator.validatePdf(ok), returnsNormally);
  });
}
