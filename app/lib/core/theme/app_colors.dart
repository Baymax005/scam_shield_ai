import 'package:flutter/material.dart';

import 'theme_controller.dart';

/// Theme-aware colour tokens aligned with [UI].
class AppColors {
  AppColors._();

  static bool get _dark => ThemeController.instance.isDarkMode;

  static const primary = Color(0xFF2563EB);
  static const safe = Color(0xFF10B981);
  static const suspicious = Color(0xFFF59E0B);
  static const scam = Color(0xFFEF4444);

  static Color get background =>
      _dark ? const Color(0xFF090E1A) : const Color(0xFFF4F7FC);
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color surfaceFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  static Color textPrimaryFor(BuildContext context) =>
      isDark(context) ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color textSecondaryFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color borderFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

  static Color get surface =>
      _dark ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  static Color get border =>
      _dark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get textPrimary =>
      _dark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color get textSecondary =>
      _dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get tipBackground =>
      _dark ? const Color(0xFF292112) : const Color(0xFFFFFBEB);
  static Color get tipForeground =>
      _dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
}
