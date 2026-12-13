import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_result.dart';

/// Single source of truth for scan history.
/// The Check, Home and History tabs all read from here, so the numbers on the
/// dashboard are always counted from real scans.
/// Data is saved on the device (works on Chrome, Android and iOS).
class ScanStore extends ChangeNotifier {
  ScanStore._();
  static final ScanStore instance = ScanStore._();

  static const _kItems = 'scan_history_v1';
  static const _kSave = 'save_history';
  static const _maxItems = 200;

  final List<ScanResult> _items = [];
  bool _saveHistory = true;

  List<ScanResult> get items => List.unmodifiable(_items);
  bool get saveHistory => _saveHistory;

  int get total => _items.length;
  int get scams => _items.where((r) => r.verdict == Verdict.scam).length;
  int get suspicious =>
      _items.where((r) => r.verdict == Verdict.suspicious).length;
  int get safe => _items.where((r) => r.verdict == Verdict.safe).length;
  int get threats => scams + suspicious;

  Future<void> load() async {
    // FIREBASE_HOOK: When FirebaseAuth.instance.currentUser is signed in (and not
    // anonymous), also sync from users/{uid}/scans in Cloud Firestore.
    try {
      final prefs = await SharedPreferences.getInstance();
      _saveHistory = prefs.getBool(_kSave) ?? true;
      final raw = prefs.getString(_kItems);
      _items.clear();
      if (raw != null) {
        final list = jsonDecode(raw) as List;
        _items.addAll(
          list.map((e) => ScanResult.fromJson(e as Map<String, dynamic>)),
        );
      }
    } catch (_) {
      _items.clear(); // unreadable saved data: start fresh instead of crashing
    }
    notifyListeners();
  }

  Future<void> add(ScanResult result) async {
    if (!_saveHistory) return;
    // FIREBASE_HOOK: Write result.toJson() to
    // FirebaseFirestore.instance.collection('users').doc(uid).collection('scans').doc(result.id).
    _items.insert(0, result);
    if (_items.length > _maxItems) {
      _items.removeRange(_maxItems, _items.length);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((r) => r.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> setSaveHistory(bool value) async {
    _saveHistory = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSave, value);
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kItems,
        jsonEncode(_items.map((r) => r.toJson()).toList()),
      );
    } catch (_) {}
  }
}
