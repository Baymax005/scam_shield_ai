import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scam_shield_ai/core/theme/theme_controller.dart';
import 'package:scam_shield_ai/features/history/history_screen.dart';
import 'package:scam_shield_ai/features/learn/learn_screen.dart';
import 'package:scam_shield_ai/features/settings/settings_screen.dart';
import 'package:scam_shield_ai/main.dart';

void main() {
  testWidgets('ScamShield app launches to onboarding', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ScamShieldApp());

    expect(find.text('Check any message'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('Settings renders AI server section and theme selector updates', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await ThemeController.instance.setThemeMode(ThemeMode.system);

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('AI server'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(ThemeController.instance.themeMode, ThemeMode.dark);
    await ThemeController.instance.setThemeMode(ThemeMode.system);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Data and help'), findsOneWidget);
  });

  testWidgets('Learn screen shows Daily 5 challenge and starts a 5-question round', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MaterialApp(home: LearnScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Daily 5 Challenge'), findsOneWidget);
    expect(find.text('Start Daily 5'), findsOneWidget);

    await tester.tap(find.text('Start Daily 5'));
    await tester.pumpAndSettle();

    expect(find.text('Daily 5 · 1 of 5'), findsOneWidget);
    expect(find.text('Is this a scam?'), findsOneWidget);
  });

  testWidgets('History screen no longer renders duplicate Safety Guide', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Scan History'), findsOneWidget);
    expect(find.text('Safety Guide'), findsNothing);
  });
}
