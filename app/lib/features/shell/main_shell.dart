import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../services/share_intake.dart';
import '../alerts/alerts_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../learn/learn_screen.dart';

/// 5-tab shell. On wide screens (Chrome) the app is centred in a framed
/// mobile-width column so it looks like a sleek native mobile app.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  void initState() {
    super.initState();
    // Messages/screenshots shared from WhatsApp open the Check tab (Android).
    ShareIntake.start(() {
      if (mounted) _go(1);
    });
  }

  @override
  void dispose() {
    ShareIntake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = UI.isDark(context);

    return Scaffold(
      backgroundColor: UI.bgFor(context),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          decoration: BoxDecoration(
            border: Border.symmetric(
              vertical: BorderSide(color: UI.borderFor(context)),
            ),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0D0F172A),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
          ),
          child: Scaffold(
            body: IndexedStack(
              index: _index,
              children: [
                DashboardScreen(onNavigate: _go),
                const HomeScreen(),
                const AlertsScreen(),
                const LearnScreen(),
                const HistoryScreen(),
              ],
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: UI.borderFor(context)),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _go,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.space_dashboard_outlined),
                    selectedIcon: Icon(Icons.space_dashboard_rounded),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.shield_outlined),
                    selectedIcon: Icon(Icons.shield_rounded),
                    label: 'Check',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.notifications_none_rounded),
                    selectedIcon: Icon(Icons.notifications_rounded),
                    label: 'Alerts',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.psychology_outlined),
                    selectedIcon: Icon(Icons.psychology_rounded),
                    label: 'Learn',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history_rounded),
                    selectedIcon: Icon(Icons.history_rounded),
                    label: 'History',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
