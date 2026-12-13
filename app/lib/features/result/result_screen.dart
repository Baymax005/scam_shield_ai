import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../models/scan_result.dart';
import '../../services/api_service.dart';
import '../../widgets/risk_gauge.dart';
import '../report/report_scam_screen.dart';

/// Screen 2: Scan Result and Explanation.
/// Reached from Home (after analysis), the share-sheet, or History (reopen).
class ResultScreen extends StatefulWidget {
  final ScanResult result;
  const ResultScreen({super.key, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _expanded = false;
  bool _sendingFeedback = false;
  bool? _feedbackAccurate;

  Future<void> _shareResult() async {
    final r = widget.result;
    final verdict = r.verdict;
    final preview = r.input.length > 160
        ? '${r.input.substring(0, 160)}...'
        : r.input;
    final buf = StringBuffer()
      ..writeln('ScamShield AI Check: ${verdict.label} (${r.score}/100)')
      ..writeln()
      ..writeln('Message preview: "$preview"');
    if (r.flags.isNotEmpty) {
      buf.writeln('\nRed flags:');
      for (final f in r.flags.take(3)) {
        buf.writeln('• $f');
      }
    }
    buf
      ..writeln('\nWhy: ${r.explanation}')
      ..writeln('Tip: ${r.tip}')
      ..write('\nChecked with ScamShield AI');

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: buf.toString(),
          subject: 'ScamShield AI: ${verdict.label}',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open share sheet.')),
        );
      }
    }
  }

  Future<void> _submitFeedback({required bool accurate}) async {
    if (_sendingFeedback) return;
    setState(() => _sendingFeedback = true);

    final r = widget.result;
    final predictedScam = r.verdict != Verdict.safe;
    final actualScam = accurate ? predictedScam : !predictedScam;

    final ok = await ApiService.sendFeedback(r.input, isScam: actualScam);
    if (!mounted) return;
    setState(() {
      _sendingFeedback = false;
      if (ok) _feedbackAccurate = accurate;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Thanks! Saved to help retrain ScamShield AI.'
              : 'Could not reach the AI server to save feedback.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final verdict = r.verdict;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Result'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Share result',
            onPressed: _shareResult,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: RiskGauge(score: r.score, color: verdict.color),
              ),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: verdict.color.withAlpha(30),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: verdict.color, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(verdict.icon, color: verdict.color),
                      const SizedBox(width: 8),
                      Text(
                        verdict.label,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: verdict.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (r.mlUsed && r.mlConfidence != null) ...[
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(22),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.psychology_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'AI Model Confidence: ${r.mlConfidence}%',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Message preview (collapsible)
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Message checked',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      r.input,
                      maxLines: _expanded ? null : 2,
                      overflow: _expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setState(() => _expanded = !_expanded),
                        child: Text(_expanded ? 'Hide' : 'View'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Red flags
              if (r.flags.isNotEmpty) ...[
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.scam,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Red flags found',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Maximum 6 shown, most severe first (sorting happens in backend).
                ...r.flags
                    .take(6)
                    .map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Icon(
                                Icons.circle,
                                size: 8,
                                color: AppColors.textSecondaryFor(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                f,
                                style: const TextStyle(fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'No red flags found.',
                    style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                  ),
                ),

              // Explanation
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          verdict == Verdict.safe
                              ? 'Why this looks safe'
                              : 'Why this is risky',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(r.explanation, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tip
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.tipBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.tipForeground,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'How to spot this scam',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(r.tip, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Improve ScamShield AI feedback card
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Improve ScamShield AI',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _feedbackAccurate == null
                          ? 'Was this result accurate?'
                          : _feedbackAccurate!
                              ? 'Marked as accurate. Thank you!'
                              : 'Reported as a mistake. Thank you!',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondaryFor(context),
                      ),
                    ),
                    if (_feedbackAccurate == null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                foregroundColor: AppColors.safe,
                                side: const BorderSide(color: AppColors.safe),
                              ),
                              onPressed: _sendingFeedback
                                  ? null
                                  : () => _submitFeedback(accurate: true),
                              icon: const Icon(Icons.thumb_up_outlined, size: 18),
                              label: const Text('Yes, accurate'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                foregroundColor: AppColors.scam,
                                side: const BorderSide(color: AppColors.scam),
                              ),
                              onPressed: _sendingFeedback
                                  ? null
                                  : () => _submitFeedback(accurate: false),
                              icon: const Icon(Icons.flag_outlined, size: 18),
                              label: const Text('Report mistake'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (r.verdict != Verdict.safe) ...[
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReportScamScreen(initialDetails: r.input),
                    ),
                  ),
                  icon: const Icon(Icons.campaign_outlined),
                  label: const Text('Warn community (Report this scam)'),
                ),
                const SizedBox(height: 12),
              ],

              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('Check another message'),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  r.source == 'server'
                      ? 'Checked by the AI server. This is an assessment, not a guarantee.'
                      : 'Checked on this device with basic rules only (AI server not reached). This is an assessment, not a guarantee.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondaryFor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: child,
    );
  }
}
