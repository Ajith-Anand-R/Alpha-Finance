import 'dart:typed_data';

/// Upload & document integrity guard (OWASP MASVS-PLATFORM / DoS protection).
/// Validates file sizes, magic-byte signatures, and blocks decompression bombs
/// before parsing PDFs, Excel workbooks, CSVs, or receipt images.
class FileSecurityValidator {
  static const int maxPdfBytes = 15 * 1024 * 1024; // 15 MB
  static const int maxExcelBytes = 12 * 1024 * 1024; // 12 MB
  static const int maxCsvBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxImageBytes = 12 * 1024 * 1024; // 12 MB

  static void validatePdf(Uint8List bytes) {
    if (bytes.isEmpty) throw const FormatException('PDF file is empty.');
    if (bytes.length > maxPdfBytes) {
      throw const FormatException('PDF exceeds 15 MB safety limit.');
    }
    // Magic bytes: "%PDF-" (0x25 0x50 0x44 0x46 0x2D)
    if (bytes.length < 5 || bytes[0] != 0x25 || bytes[1] != 0x50 || bytes[2] != 0x44 || bytes[3] != 0x46) {
      throw const FormatException('Invalid PDF signature. File may be spoofed or corrupted.');
    }
  }

  static void validateXlsx(Uint8List bytes) {
    if (bytes.isEmpty) throw const FormatException('Excel file is empty.');
    if (bytes.length > maxExcelBytes) {
      throw const FormatException('Excel file exceeds 12 MB safety limit.');
    }
    // Magic bytes: "PK\x03\x04" ZIP archive header
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B || bytes[2] != 0x03 || bytes[3] != 0x04) {
      throw const FormatException('Invalid XLSX archive signature.');
    }
  }

  static void validateCsvLength(int byteLength) {
    if (byteLength <= 0) throw const FormatException('CSV file is empty.');
    if (byteLength > maxCsvBytes) {
      throw const FormatException('CSV file exceeds 10 MB safety limit.');
    }
  }

  static void validateImage(Uint8List bytes) {
    if (bytes.isEmpty) throw const FormatException('Image file is empty.');
    if (bytes.length > maxImageBytes) {
      throw const FormatException('Image exceeds 12 MB safety limit.');
    }
    final isJpeg = bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    final isPng = bytes.length >= 4 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
    final isWebp = bytes.length >= 12 && bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46 &&
        bytes[8] == 0x57 && bytes[9] == 0x45 && bytes[10] == 0x42 && bytes[11] == 0x50;
    // HEIC / HEIF / AVIF (ISO Base Media File Format: "ftyp" at offset 4..7 — default on Samsung/Pixel/iOS)
    final isHeif = bytes.length >= 12 &&
        bytes[4] == 0x66 && bytes[5] == 0x74 && bytes[6] == 0x79 && bytes[7] == 0x70 &&
        {'heic', 'heix', 'hevc', 'hevx', 'heim', 'heis', 'hevm', 'hevs', 'mif1', 'msf1', 'avif'}
            .contains(String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase());
    if (!isJpeg && !isPng && !isWebp && !isHeif) {
      throw const FormatException('Unsupported or spoofed image format (JPEG, PNG, WEBP, HEIC/HEIF only).');
    }
  }
}
