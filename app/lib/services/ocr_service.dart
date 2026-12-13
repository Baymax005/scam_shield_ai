import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'mlkit_ocr_stub.dart' if (dart.library.io) 'mlkit_ocr_io.dart';

class OcrException implements Exception {
  final String message;
  OcrException(this.message);
  @override
  String toString() => message;
}

/// Reads text from a screenshot or camera photo.
/// On Android/iOS, tries Google ML Kit on-device OCR first (works offline).
/// On Chrome/desktop (or if ML Kit fails), sends to the backend (/ocr).
class OcrService {
  OcrService._();

  static bool get supportsOnDeviceOcr =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<String> extractTextFromFile(
    String path,
    Uint8List bytes,
    String filename,
  ) async {
    if (supportsOnDeviceOcr && path.isNotEmpty) {
      final onDevice = await extractTextWithMlKit(path);
      if (onDevice != null && onDevice.trim().isNotEmpty) {
        return onDevice.trim();
      }
    }
    return extractText(bytes, filename);
  }

  static Future<String> extractText(Uint8List bytes, String filename) async {
    try {
      final req =
          http.MultipartRequest('POST', Uri.parse('${ApiService.baseUrl}/ocr'))
            ..files.add(
              http.MultipartFile.fromBytes(
                'file',
                bytes,
                filename: filename.isEmpty ? 'screenshot.png' : filename,
              ),
            );
      final streamed = await req.send().timeout(const Duration(seconds: 40));
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode == 200) {
        final j =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return (j['text'] as String?) ?? '';
      }
      var detail = 'Could not read the image. Try another screenshot.';
      try {
        detail =
            (jsonDecode(utf8.decode(res.bodyBytes)) as Map)['detail']
                as String? ??
            detail;
      } catch (_) {}
      throw OcrException(detail);
    } on OcrException {
      rethrow;
    } on TimeoutException {
      throw OcrException(
        'Reading the image took too long. Try a smaller screenshot.',
      );
    } catch (_) {
      throw OcrException(
        supportsOnDeviceOcr
            ? 'Could not read text on-device and server is unreachable.'
            : 'Cannot reach the server. Start the backend to read screenshots.',
      );
    }
  }
}
