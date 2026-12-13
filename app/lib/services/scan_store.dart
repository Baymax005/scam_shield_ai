import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !user.isAnonymous) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('scans')
            .orderBy('scannedAt', descending: true)
            .get();
        final remoteItems = snapshot.docs
            .map((doc) => ScanResult.fromJson(doc.data()))
            .toList();
        final merged = <String, ScanResult>{};
        for (final item in remoteItems) {
          merged[item.id] = item;
        }
        for (final item in _items) {
          merged.putIfAbsent(item.id, () => item);
        }
        _items
          ..clear()
          ..addAll(merged.values)
          ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
        if (_items.length > _maxItems) {
          _items.removeRange(_maxItems, _items.length);
        }
        await _persist();
      } on FirebaseException {
        // Keep the locally cached history when Firestore is unavailable.
      }
    }
    notifyListeners();
  }

  Future<void> add(ScanResult result) async {
    if (!_saveHistory) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !user.isAnonymous) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('scans')
            .doc(result.id)
            .set(result.toJson());
      } on FirebaseException {
        // Keep the local history when Firestore is unavailable.
      }
    }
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
