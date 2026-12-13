import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/ui.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/auth_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/main_shell.dart';
import 'services/alert_store.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/scan_store.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await ApiService.load();
  await AuthService.instance.load();
  await AlertStore.instance.load();
  await ScanStore.instance.load();
  await ThemeController.instance.load();
  var seenOnboarding = false;
  try {
    final prefs = await SharedPreferences.getInstance();
    seenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
  } catch (_) {}
  runApp(ScamShieldApp(showOnboarding: !seenOnboarding));
}

class ScamShieldApp extends StatelessWidget {
  final bool showOnboarding;
  const ScamShieldApp({super.key, this.showOnboarding = true});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        final brightness = MediaQuery.platformBrightnessOf(context);
        ThemeController.instance.updatePlatformBrightness(brightness);
        final Widget startScreen;
        if (showOnboarding) {
          startScreen = const OnboardingScreen();
        } else if (!AuthService.instance.isSignedIn) {
          startScreen = const AuthScreen();
        } else {
          startScreen = const MainShell();
        }
        return MaterialApp(
          title: 'ScamShield AI',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeController.instance.themeMode,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          home: startScreen,
        );
      },
    );
  }
}

ThemeData _theme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final bg = isDark ? const Color(0xFF090E1A) : const Color(0xFFF4F7FC);
  final surface = isDark ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  final border = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  final text = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  final activeNav = isDark ? const Color(0xFF60A5FA) : UI.primary;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Plus Jakarta Sans',
    fontFamilyFallback: const ['Inter', 'Segoe UI', 'Roboto', 'sans-serif'],
    colorScheme: ColorScheme.fromSeed(
      seedColor: UI.primary,
      brightness: brightness,
      surface: surface,
    ),
    scaffoldBackgroundColor: bg,
    canvasColor: surface,
    cardColor: surface,
    dividerColor: border,
    textTheme: TextTheme(
      headlineSmall: TextStyle(
        color: text,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleLarge: TextStyle(
        color: text,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: TextStyle(
        color: text,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      bodyLarge: TextStyle(color: text, height: 1.45),
      bodyMedium: TextStyle(color: text, height: 1.4),
      bodySmall: TextStyle(color: muted, height: 1.35),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontFamilyFallback: const ['Inter', 'Segoe UI', 'Roboto', 'sans-serif'],
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: text,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: UI.primary.withAlpha(isDark ? 45 : 28),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? activeNav : muted,
          size: 24,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected) ? activeNav : muted,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: shape,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: shape,
        foregroundColor: UI.primary,
        side: const BorderSide(color: UI.primary, width: 1.5),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.all(16),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: UI.primary, width: 2),
      ),
    ),
  );
}
