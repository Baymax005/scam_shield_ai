import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  final String uid;
  final String email;
  final String displayName;
  final bool isGuest;

  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.isGuest = false,
  });

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'email': email,
    'displayName': displayName,
    'isGuest': isGuest,
  };

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    uid: j['uid'] as String,
    email: (j['email'] as String?) ?? '',
    displayName: (j['displayName'] as String?) ?? 'User',
    isGuest: (j['isGuest'] as bool?) ?? false,
  );
}

/// Manages user authentication (Email/Password + Guest mode).
/// Currently backed by SharedPreferences so the app runs offline with zero
/// Firebase dependencies. Follow FIREBASE_SETUP.md to swap the FIREBASE_HOOK
/// sections to FirebaseAuth.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _kCurrentUser = 'auth_current_user_v1';
  static const _kAccounts = 'auth_accounts_v1';

  AuthUser? _currentUser;

  AuthUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;

  Future<void> load() async {
    // FIREBASE_HOOK: Replace with FirebaseAuth.instance.currentUser check
    // and authStateChanges() listener.
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kCurrentUser);
      if (raw != null && raw.isNotEmpty) {
        _currentUser = AuthUser.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } else {
        _currentUser = null;
      }
    } catch (_) {
      _currentUser = null;
    }
    notifyListeners();
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final normEmail = email.trim().toLowerCase();
    if (!_isValidEmail(normEmail)) {
      return 'Please enter a valid email address.';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    // FIREBASE_HOOK: Replace with:
    // await FirebaseAuth.instance.signInWithEmailAndPassword(
    //   email: normEmail,
    //   password: password,
    // );
    final accounts = await _loadAccounts();
    final record = accounts[normEmail];
    if (record == null) {
      return 'No account found for this email. Please create an account first.';
    }
    if (record['password'] != password) {
      return 'Incorrect password. Please try again.';
    }

    final user = AuthUser(
      uid: record['uid'] as String,
      email: normEmail,
      displayName: (record['displayName'] as String?) ?? normEmail.split('@').first,
      isGuest: false,
    );
    await _setCurrentUser(user);
    return null;
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final normEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) {
      return 'Please enter your name.';
    }
    if (!_isValidEmail(normEmail)) {
      return 'Please enter a valid email address.';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    // FIREBASE_HOOK: Replace with:
    // final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
    //   email: normEmail,
    //   password: password,
    // );
    // await cred.user?.updateDisplayName(cleanName);
    final accounts = await _loadAccounts();
    if (accounts.containsKey(normEmail)) {
      return 'An account with this email already exists.';
    }

    final uid = 'local_${DateTime.now().microsecondsSinceEpoch}';
    accounts[normEmail] = {
      'uid': uid,
      'displayName': cleanName,
      'password': password,
    };
    await _saveAccounts(accounts);

    final user = AuthUser(
      uid: uid,
      email: normEmail,
      displayName: cleanName,
      isGuest: false,
    );
    await _setCurrentUser(user);
    return null;
  }

  Future<void> continueAsGuest() async {
    // FIREBASE_HOOK: Replace with:
    // await FirebaseAuth.instance.signInAnonymously();
    const guest = AuthUser(
      uid: 'guest',
      email: '',
      displayName: 'Guest',
      isGuest: true,
    );
    await _setCurrentUser(guest);
  }

  Future<void> signOut() async {
    // FIREBASE_HOOK: Replace with await FirebaseAuth.instance.signOut();
    _currentUser = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kCurrentUser);
    } catch (_) {}
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  Future<void> _setCurrentUser(AuthUser user) async {
    _currentUser = user;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCurrentUser, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<Map<String, Map<String, dynamic>>> _loadAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kAccounts);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, (v as Map).cast<String, dynamic>()),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAccounts(
    Map<String, Map<String, dynamic>> accounts,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAccounts, jsonEncode(accounts));
    } catch (_) {}
  }
}
