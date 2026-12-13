import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

enum Verdict { safe, suspicious, scam }

/// Thresholds from the design spec:
/// 0-33 Safe, 34-66 Suspicious, 67-100 High-Risk Scam.
Verdict verdictFromScore(int score) {
  if (score <= 33) return Verdict.safe;
  if (score <= 66) return Verdict.suspicious;
  return Verdict.scam;
}

extension VerdictX on Verdict {
  String get label {
    switch (this) {
      case Verdict.safe:
        return 'SAFE';
      case Verdict.suspicious:
        return 'SUSPICIOUS';
      case Verdict.scam:
        return 'HIGH-RISK SCAM';
    }
  }

  Color get color {
    switch (this) {
      case Verdict.safe:
        return AppColors.safe;
      case Verdict.suspicious:
        return AppColors.suspicious;
      case Verdict.scam:
        return AppColors.scam;
    }
  }

  // Colour is never the only signal: each verdict also has an icon + word.
  IconData get icon {
    switch (this) {
      case Verdict.safe:
        return Icons.check_circle;
      case Verdict.suspicious:
        return Icons.warning_amber_rounded;
      case Verdict.scam:
        return Icons.dangerous;
    }
  }
}

class ScanResult {
  final String id;
  final String input;
  final int score; // 0-100
  final List<String> flags;
  final String explanation;
  final String tip;
  final DateTime scannedAt;
  final String source; // 'server' (AI models) or 'on-device' (basic rules)
  final bool mlUsed;
  final int? mlConfidence;

  const ScanResult({
    required this.id,
    required this.input,
    required this.score,
    required this.flags,
    required this.explanation,
    required this.tip,
    required this.scannedAt,
    this.source = 'on-device',
    this.mlUsed = false,
    this.mlConfidence,
  });

  Verdict get verdict => verdictFromScore(score);

  Map<String, dynamic> toJson() => {
    'id': id,
    'input': input,
    'score': score,
    'flags': flags,
    'explanation': explanation,
    'tip': tip,
    'scannedAt': scannedAt.toIso8601String(),
    'source': source,
    'mlUsed': mlUsed,
    if (mlConfidence != null) 'mlConfidence': mlConfidence,
  };

  factory ScanResult.fromJson(Map<String, dynamic> j) => ScanResult(
    id: j['id'] as String,
    input: j['input'] as String,
    score: (j['score'] as num).round(),
    flags: (j['flags'] as List).map((e) => e.toString()).toList(),
    explanation: j['explanation'] as String,
    tip: j['tip'] as String,
    scannedAt: DateTime.parse(j['scannedAt'] as String),
    source: (j['source'] as String?) ?? 'on-device',
    mlUsed: (j['mlUsed'] as bool?) ?? false,
    mlConfidence: (j['mlConfidence'] as num?)?.round(),
  );
}
