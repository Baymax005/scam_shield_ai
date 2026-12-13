import 'package:flutter/material.dart';

import 'theme_controller.dart';

/// Unified modern design tokens for ScamShield AI.
class UI {
  UI._();

  static const primary = Color(0xFF2563EB);
  static const primaryDark = Color(0xFF1E3A8A);
  static const safe = Color(0xFF10B981);
  static const warn = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  static bool get _dark => ThemeController.instance.isDarkMode;
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF090E1A) : const Color(0xFFF4F7FC);
  static Color borderFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color textFor(BuildContext context) =>
      isDark(context) ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color mutedFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color surfaceFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF111827) : const Color(0xFFFFFFFF);

  static Color get bg =>
      _dark ? const Color(0xFF090E1A) : const Color(0xFFF4F7FC);
  static Color get border =>
      _dark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get text =>
      _dark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color get muted =>
      _dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get surface =>
      _dark ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  static Color get tipBackground =>
      _dark ? const Color(0xFF292112) : const Color(0xFFFFFBEB);
  static Color get tipForeground =>
      _dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF3B82F6)],
  );

  static BoxDecoration card({BuildContext? context, Color? color}) {
    final dark = context != null ? isDark(context) : _dark;
    return BoxDecoration(
      color: color ?? (context == null ? surface : surfaceFor(context)),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: context == null ? border : borderFor(context),
      ),
      boxShadow: dark
          ? null
          : const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}
