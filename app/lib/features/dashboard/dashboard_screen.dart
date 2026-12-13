import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/time_ago.dart';
import '../../models/scan_result.dart';
import '../../services/alert_store.dart';
import '../../services/scan_store.dart';
import '../../widgets/scan_breakdown_chart.dart';
import '../alerts/alerts_screen.dart';
import '../report/report_scam_screen.dart';
import '../result/result_screen.dart';
import '../settings/settings_screen.dart';

/// Home tab. Tab indexes: 0 Home, 1 Check, 2 Alerts, 3 Learn, 4 History.
/// All numbers come from [ScanStore], so they are real counts of your scans.
class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const DashboardScreen({super.key, required this.onNavigate});

  static const _tips = [
    'Banks never ask for your PIN or OTP by message.',
    'A deadline in a message is a pressure tactic. Pause first.',
    'If you did not enter a draw, you did not win it.',
    'Type a website address yourself instead of tapping a link.',
    'Call the number on your card, not the one in the message.',
  ];

  @override
  Widget build(BuildContext context) {
    final tip = _tips[DateTime.now().day % _tips.length];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.shield, color: UI.primary),
            SizedBox(width: 8),
            Text('ScamShield AI'),
          ],
        ),
        actions: [
          AnimatedBuilder(
            animation: ThemeController.instance,
            builder: (context, _) {
              final isDark = ThemeController.instance.isDarkMode;
              return IconButton(
                tooltip: isDark ? 'Use light theme' : 'Use dark theme',
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                onPressed: () =>
                    ThemeController.instance.toggleLightDark(context),
              );
            },
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: ScanStore.instance,
        builder: (context, _) {
          final store = ScanStore.instance;
          final recent = store.items.take(3).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              // Hero card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: UI.heroGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user,
                          color: Colors.white,
                          size: 40,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store.total == 0
                                    ? 'Welcome to ScamShield'
                                    : "You're protected",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                store.total == 0
                                    ? 'Paste a suspicious message to check it.'
                                    : '${store.threats} threat'
                                          '${store.threats == 1 ? '' : 's'} '
                                          'found in ${store.total} '
                                          'scan${store.total == 1 ? '' : 's'}.',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: UI.primaryDark,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => onNavigate(1),
                      icon: const Icon(Icons.search),
                      label: const Text('Check a message'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Stats (real counts)
              Row(
                children: [
                  Expanded(
                    child: _stat(
                      context,
                      Icons.fact_check_outlined,
                      store.total,
                      'Scanned',
                      UI.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _stat(
                      context,
                      Icons.dangerous_outlined,
                      store.threats,
                      'Threats found',
                      UI.danger,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _stat(
                      context,
                      Icons.check_circle_outline,
                      store.safe,
                      'Safe',
                      UI.safe,
                    ),
                  ),
                ],
              ),

              if (store.total > 0) ...[
                const SectionHeader('Scan breakdown'),
                ScanBreakdownChart(
                  safe: store.safe,
                  suspicious: store.suspicious,
                  scams: store.scams,
                ),
              ],

              const SectionHeader('Quick actions'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.1,
                children: [
                  _action(
                    context,
                    Icons.message_outlined,
                    'Check message',
                    UI.primary,
                    () => onNavigate(1),
                  ),
                  _action(
                    context,
                    Icons.notifications_active_outlined,
                    'Scam alerts',
                    UI.danger,
                    () => onNavigate(2),
                  ),
                  _action(
                    context,
                    Icons.school_outlined,
                    'Spot the Scam',
                    UI.safe,
                    () => onNavigate(3),
                  ),
                  _action(
                    context,
                    Icons.add_alert_outlined,
                    'Report a scam',
                    UI.tipForeground,
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ReportScamScreen(),
                      ),
                    ),
                  ),
                ],
              ),

              SectionHeader(
                'Recent scans',
                action: recent.isEmpty ? null : 'See all',
                onAction: () => onNavigate(4),
              ),
              if (recent.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: UI.card(context: context),
                  child: Row(
                    children: [
                      Icon(Icons.history, color: UI.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No scans yet. Check your first message and it will '
                          'show up here.',
                          style: TextStyle(fontSize: 15, color: UI.muted),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final r in recent) _recentTile(context, r),

              SectionHeader(
                'Trending scam',
                action: 'See all',
                onAction: () => onNavigate(2),
              ),
              ListenableBuilder(
                listenable: AlertStore.instance,
                builder: (context, _) =>
                    AlertCard(alert: AlertStore.instance.alerts.first),
              ),

              const SectionHeader('Tip of the day'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: UI.tipBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline, color: UI.tipForeground),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(tip, style: const TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _recentTile(BuildContext context, ScanResult r) {
    final preview = r.input.length > 50
        ? '${r.input.substring(0, 50)}...'
        : r.input;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => ResultScreen(result: r))),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: UI.card(context: context),
          child: Row(
            children: [
              Icon(r.verdict.icon, color: r.verdict.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.verdict.label} · ${r.score}/100 · '
                      '${timeAgo(r.scannedAt)}',
                      style: TextStyle(fontSize: 12, color: UI.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: UI.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(
    BuildContext context,
    IconData icon,
    int value,
    String label,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: UI.card(context: context),
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOut,
            builder: (_, v, _) => Text(
              '${v.round()}',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: UI.muted),
          ),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: UI.card(context: context),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
