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
  final bg = isDark ? const Color(0xFF0B111B) : const Color(0xFFF7F8FA);
  final surface = isDark ? const Color(0xFF131B26) : const Color(0xFFFFFFFF);
  final border = isDark ? const Color(0xFF334155) : const Color(0xFFDDE2E8);
  final text = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1B1F24);
  final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF5F6B7A);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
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
      bodyLarge: TextStyle(color: text),
      bodyMedium: TextStyle(color: text),
      bodySmall: TextStyle(color: muted),
      titleLarge: TextStyle(color: text, fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: text,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: UI.primary.withAlpha(35),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (_) =>
            TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        foregroundColor: UI.primary,
        side: const BorderSide(color: UI.primary, width: 1.5),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.all(16),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: UI.primary, width: 2),
      ),
    ),
  );
}
