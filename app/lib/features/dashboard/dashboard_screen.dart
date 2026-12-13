import 'package:flutter/material.dart';

import '../../core/theme/theme_controller.dart';
import '../../core/theme/ui.dart';
import '../../services/alert_store.dart';
import '../../services/scan_store.dart';
import '../alerts/alerts_screen.dart';
import '../qr/qr_scan_screen.dart';
import '../report/report_scam_screen.dart';
import '../settings/settings_screen.dart';

/// Home tab. Tab indexes: 0 Home, 1 Check, 2 Alerts, 3 Learn, 4 History.
/// All numbers come from [ScanStore], so they are real counts of user scans.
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
    final isDark = UI.isDark(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: UI.heroGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text('ScamShield'),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: UI.primary.withAlpha(isDark ? 45 : 24),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'AI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFF60A5FA) : UI.primary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          AnimatedBuilder(
            animation: ThemeController.instance,
            builder: (context, _) {
              final dark = ThemeController.instance.isDarkMode;
              return IconButton(
                tooltip: dark ? 'Use light theme' : 'Use dark theme',
                icon: Icon(
                  dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
                onPressed: () =>
                    ThemeController.instance.toggleLightDark(context),
              );
            },
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListenableBuilder(
        listenable: ScanStore.instance,
        builder: (context, _) {
          final store = ScanStore.instance;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              // Modern layered Hero Card
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  decoration: const BoxDecoration(gradient: UI.heroGradient),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -28,
                        top: -28,
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(20),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 36,
                        bottom: -44,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(14),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(32),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF34D399),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Active Protection',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              store.total == 0
                                  ? 'Verify any message\nbefore you trust it'
                                  : '${store.threats} threat${store.threats == 1 ? '' : 's'} caught across ${store.total} scan${store.total == 1 ? '' : 's'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store.total == 0
                                  ? 'Paste SMS, links, emails, or scan QR codes.'
                                  : 'Hybrid AI + on-device rules keep your inbox safe.',
                              style: TextStyle(
                                color: Colors.white.withAlpha(210),
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(46),
                                      backgroundColor: Colors.white,
                                      foregroundColor: UI.primaryDark,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: () => onNavigate(1),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text('Analyze Message'),
                                        SizedBox(width: 6),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Tooltip(
                                  message: 'Scan QR code',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const QrScanScreen(
                                          analyzeDirectly: true,
                                        ),
                                      ),
                                    ),
                                    child: Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withAlpha(36),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.white.withAlpha(65),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.qr_code_scanner_rounded,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Compact 4-tile Quick Actions row
              Row(
                children: [
                  Expanded(
                    child: _compactAction(
                      context,
                      Icons.manage_search_rounded,
                      'Check',
                      UI.primary,
                      () => onNavigate(1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _compactAction(
                      context,
                      Icons.qr_code_scanner_rounded,
                      'Scan QR',
                      const Color(0xFF7C3AED),
                      () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const QrScanScreen(analyzeDirectly: true),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _compactAction(
                      context,
                      Icons.radar_rounded,
                      'Alerts',
                      UI.danger,
                      () => onNavigate(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _compactAction(
                      context,
                      Icons.flag_rounded,
                      'Report',
                      UI.warn,
                      () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ReportScamScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Unified Security Summary Card (counts + proportion bar)
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onNavigate(4),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: UI.card(context: context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Security Summary',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'History',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFF60A5FA)
                                  : UI.primary,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : UI.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _summaryStat(
                                context,
                                'Scanned',
                                store.total,
                                UI.primary,
                              ),
                            ),
                            VerticalDivider(
                              width: 16,
                              thickness: 1,
                              color: UI.borderFor(context),
                            ),
                            Expanded(
                              child: _summaryStat(
                                context,
                                'Threats',
                                store.threats,
                                UI.danger,
                              ),
                            ),
                            VerticalDivider(
                              width: 16,
                              thickness: 1,
                              color: UI.borderFor(context),
                            ),
                            Expanded(
                              child: _summaryStat(
                                context,
                                'Safe',
                                store.safe,
                                UI.safe,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (store.total > 0) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            height: 8,
                            child: Row(
                              children: [
                                if (store.safe > 0)
                                  Expanded(
                                    flex: store.safe,
                                    child: Container(color: UI.safe),
                                  ),
                                if (store.suspicious > 0)
                                  Expanded(
                                    flex: store.suspicious,
                                    child: Container(color: UI.warn),
                                  ),
                                if (store.scams > 0)
                                  Expanded(
                                    flex: store.scams,
                                    child: Container(color: UI.danger),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              SectionHeader(
                'Latest alert',
                action: 'See all',
                onAction: () => onNavigate(2),
              ),
              ListenableBuilder(
                listenable: AlertStore.instance,
                builder: (context, _) =>
                    AlertCard(alert: AlertStore.instance.alerts.first),
              ),

              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: UI.tipBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: UI.warn.withAlpha(55)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.tips_and_updates_rounded,
                      color: UI.tipForeground,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tip of the day',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: UI.tipForeground,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(tip, style: const TextStyle(fontSize: 14)),
                        ],
                      ),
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

  Widget _summaryStat(
    BuildContext context,
    String label,
    int value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: UI.mutedFor(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.toDouble()),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          builder: (_, v, _) => Text(
            '${v.round()}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _compactAction(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    final isDark = UI.isDark(context);
    return Material(
      color: UI.surfaceFor(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: UI.borderFor(context)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withAlpha(isDark ? 42 : 28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
