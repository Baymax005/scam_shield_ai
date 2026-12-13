import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Runs Google ML Kit on-device OCR on Android & iOS.
/// Returns null on desktop or if recognition fails so the caller can fall back
/// to the backend /ocr endpoint.
Future<String?> extractTextWithMlKit(String path) async {
  if (!(Platform.isAndroid || Platform.isIOS) || path.trim().isEmpty) {
    return null;
  }
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final inputImage = InputImage.fromFilePath(path);
    final recognized = await recognizer.processImage(inputImage);
    final text = recognized.text.trim();
    return text.isEmpty ? null : text;
  } catch (_) {
    return null;
  } finally {
    await recognizer.close();
  }
}
