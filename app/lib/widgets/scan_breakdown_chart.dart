import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/ui.dart';

/// Animated donut chart breaking down Safe vs Suspicious vs High-Risk Scams.
class ScanBreakdownChart extends StatelessWidget {
  final int safe;
  final int suspicious;
  final int scams;

  const ScanBreakdownChart({
    super.key,
    required this.safe,
    required this.suspicious,
    required this.scams,
  });

  @override
  Widget build(BuildContext context) {
    final total = safe + suspicious + scams;
    if (total == 0) return const SizedBox.shrink();

    final trackColor = AppColors.borderFor(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: UI.card(context: context),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (_, anim, _) => SizedBox(
              width: 112,
              height: 112,
              child: CustomPaint(
                painter: _DonutPainter(
                  safe: safe,
                  suspicious: suspicious,
                  scams: scams,
                  progress: anim,
                  trackColor: trackColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$total',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        total == 1 ? 'scan' : 'scans',
                        style: TextStyle(
                          fontSize: 12,
                          color: UI.mutedFor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _legendRow(context, AppColors.safe, 'Safe', safe, total),
                const SizedBox(height: 10),
                _legendRow(
                  context,
                  AppColors.suspicious,
                  'Suspicious',
                  suspicious,
                  total,
                ),
                const SizedBox(height: 10),
                _legendRow(
                  context,
                  AppColors.scam,
                  'High-Risk Scam',
                  scams,
                  total,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendRow(
    BuildContext context,
    Color color,
    String label,
    int count,
    int total,
  ) {
    final pct = ((count / total) * 100).round();
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          '$count ($pct%)',
          style: TextStyle(fontSize: 13, color: UI.mutedFor(context)),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final int safe;
  final int suspicious;
  final int scams;
  final double progress;
  final Color trackColor;

  _DonutPainter({
    required this.safe,
    required this.suspicious,
    required this.scams,
    required this.progress,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width / 2 - stroke / 2,
    );
    final total = safe + suspicious + scams;
    if (total == 0) return;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    final segments = <(int, Color)>[
      (safe, AppColors.safe),
      (suspicious, AppColors.suspicious),
      (scams, AppColors.scam),
    ];

    var start = -math.pi / 2;
    for (final seg in segments) {
      if (seg.$1 <= 0) continue;
      final sweep = (seg.$1 / total) * math.pi * 2 * progress;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = seg.$2;
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.safe != safe ||
      old.suspicious != suspicious ||
      old.scams != scams ||
      old.progress != progress ||
      old.trackColor != trackColor;
}
