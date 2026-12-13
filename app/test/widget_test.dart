import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scam_shield_ai/core/theme/theme_controller.dart';
import 'package:scam_shield_ai/features/auth/auth_screen.dart';
import 'package:scam_shield_ai/features/history/history_screen.dart';
import 'package:scam_shield_ai/features/learn/learn_screen.dart';
import 'package:scam_shield_ai/features/report/report_scam_screen.dart';
import 'package:scam_shield_ai/features/settings/settings_screen.dart';
import 'package:scam_shield_ai/features/shell/main_shell.dart';
import 'package:scam_shield_ai/main.dart';
import 'package:scam_shield_ai/services/alert_store.dart';
import 'package:scam_shield_ai/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(() async {
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = FakeFirebaseAuthPlatform();
  });

  testWidgets('ScamShield app launches to onboarding', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ScamShieldApp());

    expect(find.text('Check any message'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets(
    'Settings renders Account, AI server, and theme selector updates',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await AuthService.instance.signOut();
      await ThemeController.instance.setThemeMode(ThemeMode.system);

      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(ThemeController.instance.themeMode, ThemeMode.dark);
      await ThemeController.instance.setThemeMode(ThemeMode.system);

      await tester.drag(find.byType(ListView), const Offset(0, -220));
      await tester.pumpAndSettle();
      expect(find.text('AI server'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Data and help'), findsOneWidget);
    },
  );

  testWidgets('Auth screen supports Sign Up toggle and Continue as Guest', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.instance.signOut();

    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Continue as Guest'), findsOneWidget);
    expect(find.text('Full name'), findsNothing);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    expect(AuthService.instance.isSignedIn, isTrue);
    expect(AuthService.instance.isGuest, isTrue);
    expect(find.byType(MainShell), findsOneWidget);
  });

  test('AlertStore.submitReport adds report at top of alerts list', () async {
    SharedPreferences.setMockInitialValues({});
    await AlertStore.instance.load();
    final initialCount = AlertStore.instance.alerts.length;

    await AlertStore.instance.submitReport(
      category: 'Wallet / bank',
      details: 'Fake JazzCash SMS asking for MPIN',
    );

    expect(AlertStore.instance.alerts.length, initialCount + 1);
    expect(AlertStore.instance.alerts.first.category, 'Wallet');
    expect(
      AlertStore.instance.alerts.first.summary,
      'Fake JazzCash SMS asking for MPIN',
    );
  });

  testWidgets(
    'Learn screen shows Daily 5 challenge and starts a 5-question round',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const MaterialApp(home: LearnScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Daily 5 Challenge'), findsOneWidget);
      expect(find.text('Start Daily 5'), findsOneWidget);

      await tester.tap(find.text('Start Daily 5'));
      await tester.pumpAndSettle();

      expect(find.text('Daily 5 · 1 of 5'), findsOneWidget);
      expect(find.text('Is this a scam?'), findsOneWidget);
    },
  );

  testWidgets('History screen no longer renders duplicate Safety Guide', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Scan History'), findsOneWidget);
    expect(find.text('Safety Guide'), findsNothing);
  });

  testWidgets('ReportScamScreen shows custom field when Other is selected', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: ReportScamScreen()));
    await tester.pumpAndSettle();

    expect(find.text('What is this scam about?'), findsNothing);

    await tester.tap(find.text('Wallet / bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();

    expect(find.text('What is this scam about?'), findsOneWidget);
  });

  test('AlertStore.flagReport hides the flagged report from communityReports', () async {
    SharedPreferences.setMockInitialValues({});
    await AlertStore.instance.load();
    await AlertStore.instance.submitReport(
      category: 'Other',
      customType: 'Crypto scam',
      details: 'Fake giveaway asking for wallet seed phrase',
    );
    final added = AlertStore.instance.communityReports.first;
    expect(added.customType, 'Crypto scam');

    await AlertStore.instance.flagReport(
      added,
      reason: 'False or misleading info',
    );

    expect(
      AlertStore.instance.communityReports.any((a) => a.summary == added.summary),
      isFalse,
    );
  });
}

class FakeFirebaseAuthPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements FirebaseAuthPlatform {
  UserPlatform? _currentUser;

  @override
  UserPlatform? get currentUser => _currentUser;

  @override
  set currentUser(UserPlatform? user) => _currentUser = user;

  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  FirebaseAuthPlatform setInitialValues({
    InternalUserDetails? currentUser,
    String? languageCode,
  }) => this;

  @override
  Future<UserCredentialPlatform> signInAnonymously() async {
    final user = FakeUserPlatform(this);
    _currentUser = user;
    return FakeUserCredentialPlatform(auth: this, user: user);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}

class FakeUserCredentialPlatform extends UserCredentialPlatform {
  FakeUserCredentialPlatform({required super.auth, required super.user});
}

class FakeUserPlatform extends UserPlatform {
  FakeUserPlatform(FirebaseAuthPlatform auth)
    : super(
        auth,
        FakeMultiFactorPlatform(auth),
        InternalUserDetails(
          userInfo: InternalUserInfo(
            uid: 'guest',
            isAnonymous: true,
            isEmailVerified: false,
          ),
          providerData: [],
        ),
      );
}

class FakeMultiFactorPlatform extends MultiFactorPlatform {
  FakeMultiFactorPlatform(super.auth);
}
