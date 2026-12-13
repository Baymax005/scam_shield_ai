import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_result.dart';

class ServerStatus {
  final bool online;
  final bool textModelLoaded;
  final bool urlModelLoaded;
  final bool ocrAvailable;
  final double? textF1;
  final double? urlF1;
  final String? error;

  const ServerStatus({
    required this.online,
    this.textModelLoaded = false,
    this.urlModelLoaded = false,
    this.ocrAvailable = false,
    this.textF1,
    this.urlF1,
    this.error,
  });

  bool get hasAiModels => textModelLoaded && urlModelLoaded;
}

/// Talks to the FastAPI backend (the one with the trained models).
/// Web-safe: no dart:io.
class ApiService {
  ApiService._();

  static const _kBaseUrl = 'api_base_url';

  /// Chrome / desktop:        `http://127.0.0.1:8000`   (default)
  /// Android emulator:        `http://10.0.2.2:8000`
  /// Real phone (same Wi-Fi): `http://<PC-IP>:8000`
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static String _baseUrl = _normalizeUrl(defaultBaseUrl);
  static String get baseUrl => _baseUrl;

  static const Duration _timeout = Duration(seconds: 8);

  static String _normalizeUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kBaseUrl);
      if (saved != null && saved.trim().isNotEmpty) {
        _baseUrl = _normalizeUrl(saved);
      }
    } catch (_) {}
  }

  static Future<void> setBaseUrl(String url) async {
    final normalized = _normalizeUrl(url);
    _baseUrl = normalized.isEmpty ? _normalizeUrl(defaultBaseUrl) : normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (normalized.isEmpty) {
        await prefs.remove(_kBaseUrl);
      } else {
        await prefs.setString(_kBaseUrl, _baseUrl);
      }
    } catch (_) {}
  }

  /// 'email' if it looks like pasted email headers, 'link' if the whole input
  /// is one URL, otherwise 'text'.
  static String detectType(String content) {
    final t = content.trim();
    if (RegExp(
      r'^(from|subject|reply-to):',
      caseSensitive: false,
      multiLine: true,
    ).hasMatch(t)) {
      return 'email';
    }
    if (RegExp(r'^(https?://|www\.)\S+$', caseSensitive: false).hasMatch(t)) {
      return 'link';
    }
    return 'text';
  }

  /// Throws on any failure so the caller can fall back to the on-device rules.
  static Future<ScanResult> analyze(String content) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/analyze'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'type': detectType(content), 'content': content}),
        )
        .timeout(_timeout);

    if (res.statusCode != 200) {
      throw Exception('Server error ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return ScanResult(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      input: content,
      score: (json['score'] as num).round(),
      flags: (json['flags'] as List).map((e) => e.toString()).toList(),
      explanation: json['explanation'] as String,
      tip: json['tip'] as String,
      scannedAt: DateTime.now(),
      source: 'server',
      mlUsed: (json['ml_used'] as bool?) ?? false,
      mlConfidence: (json['ml_confidence'] as num?)?.round(),
    );
  }

  /// Checks server health and optionally fetches model F1 metrics.
  static Future<ServerStatus> checkHealth() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) {
        return ServerStatus(
          online: false,
          error: 'HTTP ${res.statusCode}',
        );
      }
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final models = (j['models'] as Map?)?.cast<String, dynamic>() ?? {};
      final textLoaded = (models['text_model'] as bool?) ?? false;
      final urlLoaded = (models['url_model'] as bool?) ?? false;
      final ocrAvail = (j['ocr'] as bool?) ?? false;

      double? textF1;
      double? urlF1;
      try {
        final mr = await http
            .get(Uri.parse('$baseUrl/models/metrics'))
            .timeout(const Duration(seconds: 4));
        if (mr.statusCode == 200) {
          final mj =
              jsonDecode(utf8.decode(mr.bodyBytes)) as Map<String, dynamic>;
          final metrics = (mj['metrics'] as Map?)?.cast<String, dynamic>() ?? {};
          textF1 = _extractScamF1(metrics['text_model']);
          urlF1 = _extractScamF1(metrics['url_model']);
        }
      } catch (_) {}

      return ServerStatus(
        online: true,
        textModelLoaded: textLoaded,
        urlModelLoaded: urlLoaded,
        ocrAvailable: ocrAvail,
        textF1: textF1,
        urlF1: urlF1,
      );
    } catch (e) {
      return ServerStatus(online: false, error: e.toString());
    }
  }

  static double? _extractScamF1(dynamic modelMetrics) {
    if (modelMetrics is! Map) return null;
    final report = modelMetrics['classification_report'];
    if (report is! Map) return null;
    final cls1 = report['1'];
    if (cls1 is! Map) return null;
    final f1 = cls1['f1-score'];
    return f1 is num ? f1.toDouble() : null;
  }

  /// Sends a user correction so the model can be retrained.
  /// Only call this after the user agreed to share the message.
  static Future<bool> sendFeedback(
    String content, {
    required bool isScam,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/feedback'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'content': content,
              'correct_label': isScam ? 'scam' : 'safe',
            }),
          )
          .timeout(_timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
