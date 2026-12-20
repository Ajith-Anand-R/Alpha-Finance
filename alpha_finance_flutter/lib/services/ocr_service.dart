import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// 100% On-Device Google ML Kit Text Recognition.
/// Screenshots and bill photos are never uploaded to external servers for OCR.
class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> recognizeImageFile(String filePath) async {
    final inputImage = InputImage.fromFilePath(filePath);
    final result = await _recognizer.processImage(inputImage);
    return result.text;
  }

  Future<void> dispose() => _recognizer.close();
}
