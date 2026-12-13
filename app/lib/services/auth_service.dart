import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'alert_store.dart';
import 'scan_store.dart';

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
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  AuthUser? _currentUser;

  AuthUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;

  Future<void> load() async {
    _setFromFirebaseUser(FirebaseAuth.instance.currentUser);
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

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: normEmail,
        password: password,
      );
      _setFromFirebaseUser(cred.user);
      notifyListeners();
      unawaited(AlertStore.instance.load());
      unawaited(ScanStore.instance.load());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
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

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: normEmail,
        password: password,
      );
      await cred.user?.updateDisplayName(cleanName);
      _setFromFirebaseUser(cred.user, displayNameOverride: cleanName);
      notifyListeners();
      unawaited(AlertStore.instance.load());
      unawaited(ScanStore.instance.load());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  Future<void> continueAsGuest() async {
    final cred = await FirebaseAuth.instance.signInAnonymously();
    _setFromFirebaseUser(cred.user);
    notifyListeners();
    unawaited(AlertStore.instance.load());
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    _currentUser = null;
    notifyListeners();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  void _setFromFirebaseUser(User? user, {String? displayNameOverride}) {
    if (user == null) {
      _currentUser = null;
      return;
    }
    final email = user.email ?? '';
    _currentUser = AuthUser(
      uid: user.uid,
      email: email,
      displayName:
          displayNameOverride ??
          user.displayName ??
          (email.isNotEmpty ? email.split('@').first : 'Guest'),
      isGuest: user.isAnonymous,
    );
  }
}
