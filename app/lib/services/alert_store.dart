import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/time_ago.dart';
import '../features/alerts/alert_data.dart';
import 'auth_service.dart';

/// Stores community scam alerts (live Firestore + local cache) alongside
/// built-in common scam advisories.
class AlertStore extends ChangeNotifier {
  AlertStore._();
  static final AlertStore instance = AlertStore._();

  static const _kUserReports = 'community_reports_v1';
  static const _kFlaggedReports = 'flagged_reports_v1';

  final List<ScamAlert> _userAlerts = [];
  final Set<String> _flaggedKeys = {};

  List<ScamAlert> get alerts =>
      List.unmodifiable([..._userAlerts, ...scamAlerts]);

  List<ScamAlert> get communityReports => List.unmodifiable(_userAlerts);

  List<ScamAlert> get advisories => List.unmodifiable(scamAlerts);

  int get hiddenCount => _flaggedKeys.length;

  static String _alertKey(ScamAlert a) => '${a.category}|${a.summary}';

  static String _mapCategory(String reportType) {
    switch (reportType) {
      case 'Wallet / bank':
        return 'Wallet';
      case 'Prize / lottery':
        return 'Prize';
      case 'Delivery':
        return 'Delivery';
      case 'Job offer':
        return 'Jobs';
      default:
        return 'Other';
    }
  }

  static (String category, String? customType) _parseStoredCategory(
    String raw,
  ) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('Other:')) {
      final custom = trimmed.substring(6).trim();
      return ('Other', custom.isEmpty ? null : custom);
    }
    if (trimmed.isEmpty) return ('Other', null);
    return (trimmed, null);
  }

  static IconData _iconForCategory(String category) {
    switch (category) {
      case 'Wallet':
        return Icons.account_balance_wallet_rounded;
      case 'Prize':
        return Icons.redeem_rounded;
      case 'Delivery':
        return Icons.local_shipping_rounded;
      case 'Jobs':
        return Icons.work_rounded;
      case 'Banking':
        return Icons.account_balance_rounded;
      default:
        return Icons.gpp_maybe_rounded;
    }
  }

  Future<void> load() async {
    final cached = <_CachedReport>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final flagged = prefs.getStringList(_kFlaggedReports) ?? const [];
      _flaggedKeys
        ..clear()
        ..addAll(flagged);

      final raw = prefs.getString(_kUserReports);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List;
        for (final item in list) {
          final m = item as Map<String, dynamic>;
          final parsed = _parseStoredCategory(
            (m['category'] as String?) ?? 'Other',
          );
          final details = (m['details'] as String?) ?? '';
          if (details.trim().isEmpty) continue;
          final iso = m['createdAtIso'] as String?;
          final dt = iso != null ? DateTime.tryParse(iso) : null;
          final when = dt != null
              ? timeAgo(dt)
              : ((m['when'] as String?) ?? 'Recently');
          final alert = _buildAlert(
            parsed.$1,
            details,
            when,
            id: m['id'] as String?,
            author: m['author'] as String?,
            customType: (m['customType'] as String?) ?? parsed.$2,
          );
          if (!_flaggedKeys.contains(_alertKey(alert))) {
            cached.add(
              _CachedReport(alert: alert, createdAt: dt ?? DateTime.now()),
            );
          }
        }
      }
    } catch (_) {
      cached.clear();
    }

    _userAlerts
      ..clear()
      ..addAll(cached.map((c) => c.alert));

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('scam_alerts')
          .orderBy('createdAt', descending: true)
          .limit(30)
          .get();
      final remote = <_CachedReport>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final parsed = _parseStoredCategory(
          (data['category'] as String?) ?? 'Other',
        );
        final details = (data['details'] as String?) ?? '';
        if (details.trim().isEmpty) continue;
        final ts = data['createdAt'];
        final dt = ts is Timestamp ? ts.toDate() : DateTime.now();
        final alert = _buildAlert(
          parsed.$1,
          details,
          ts is Timestamp ? timeAgo(dt) : 'Recently',
          id: doc.id,
          author: data['author'] as String?,
          customType: (data['customType'] as String?) ?? parsed.$2,
        );
        if (!_flaggedKeys.contains(_alertKey(alert))) {
          remote.add(_CachedReport(alert: alert, createdAt: dt));
        }
      }

      final merged = <String, _CachedReport>{};
      for (final item in remote) {
        merged[_alertKey(item.alert)] = item;
      }
      for (final item in cached) {
        merged.putIfAbsent(_alertKey(item.alert), () => item);
      }
      _userAlerts
        ..clear()
        ..addAll(merged.values.map((e) => e.alert));
      await _persist(merged.values.toList());
    } on FirebaseException {
      // Keep the locally cached reports when Firestore is unavailable.
    }
    notifyListeners();
  }

  Future<void> submitReport({
    required String category,
    required String details,
    String? customType,
  }) async {
    final mapped = _mapCategory(category);
    final cleanDetails = details.trim();
    if (cleanDetails.isEmpty) return;

    final cleanCustom = customType?.trim();
    final hasCustom =
        mapped == 'Other' && cleanCustom != null && cleanCustom.isNotEmpty;
    final storedCategory = hasCustom ? 'Other: $cleanCustom' : mapped;

    final user = AuthService.instance.currentUser;
    final author = (user != null && user.displayName.trim().isNotEmpty)
        ? user.displayName.trim()
        : 'Community member';

    final alert = _buildAlert(
      mapped,
      cleanDetails,
      'Just now',
      author: author,
      customType: hasCustom ? cleanCustom : null,
    );
    _flaggedKeys.remove(_alertKey(alert));
    _userAlerts.insert(0, alert);
    notifyListeners();
    await _persist([
      for (final a in _userAlerts)
        _CachedReport(alert: a, createdAt: DateTime.now()),
    ]);

    try {
      // Keep exact 3-field Firestore schema matching security rules.
      await FirebaseFirestore.instance.collection('scam_alerts').add({
        'category': storedCategory,
        'details': cleanDetails,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // Keep the local report when Firestore is unavailable.
    }
  }

  Future<void> flagReport(
    ScamAlert alert, {
    required String reason,
  }) async {
    final key = _alertKey(alert);
    _flaggedKeys.add(key);
    _userAlerts.removeWhere((a) => _alertKey(a) == key);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kFlaggedReports, _flaggedKeys.toList());
    } catch (_) {}

    await _persist([
      for (final a in _userAlerts)
        _CachedReport(alert: a, createdAt: DateTime.now()),
    ]);

    try {
      await FirebaseFirestore.instance.collection('report_flags').add({
        if (alert.id != null) 'alertId': alert.id,
        'category': alert.category,
        'title': alert.title,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // Best-effort remote log; local hide always succeeds.
    }
  }

  Future<void> unflagReport(ScamAlert alert) async {
    final key = _alertKey(alert);
    _flaggedKeys.remove(key);
    if (!_userAlerts.any((a) => _alertKey(a) == key)) {
      _userAlerts.insert(0, alert);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kFlaggedReports, _flaggedKeys.toList());
    } catch (_) {}
    await _persist([
      for (final a in _userAlerts)
        _CachedReport(alert: a, createdAt: DateTime.now()),
    ]);
  }

  Future<void> clearFlaggedReports() async {
    _flaggedKeys.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kFlaggedReports);
    } catch (_) {}
    await load();
  }

  ScamAlert _buildAlert(
    String category,
    String details,
    String when, {
    String? id,
    String? author,
    String? customType,
  }) {
    final resolvedCustom = (customType != null && customType.trim().isNotEmpty)
        ? customType.trim()
        : null;
    final resolvedAuthor = (author != null && author.trim().isNotEmpty)
        ? author.trim()
        : 'Community member';
    return ScamAlert(
      id: id,
      title: resolvedCustom ?? _deriveHeadline(details),
      category: category,
      severity: 'High',
      summary: details,
      howItWorks: details,
      redFlags: const [
        'Reported by a ScamShield user',
        'Verify through official channels before replying',
      ],
      whatToDo: const [
        'Do not share OTP, PIN, or CNIC details',
        'Block the sender and verify via the official app or helpline',
      ],
      reports: 1,
      when: when,
      icon: _iconForCategory(category),
      isCommunity: true,
      author: resolvedAuthor,
      customType: resolvedCustom,
    );
  }

  static String _deriveHeadline(String details) {
    final firstLine = details.split(RegExp(r'[\r\n]+')).first.trim();
    if (firstLine.length <= 54) return firstLine;
    return '${firstLine.substring(0, 54).trimRight()}...';
  }

  Future<void> _persist(List<_CachedReport> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(
        items
            .map(
              (c) => {
                if (c.alert.id != null) 'id': c.alert.id,
                'category': c.alert.category,
                'author': c.alert.author,
                if (c.alert.customType != null)
                  'customType': c.alert.customType,
                'details': c.alert.summary,
                'when': c.alert.when,
                'createdAtIso': c.createdAt.toIso8601String(),
              },
            )
            .toList(),
      );
      await prefs.setString(_kUserReports, raw);
    } catch (_) {}
  }
}

class _CachedReport {
  final ScamAlert alert;
  final DateTime createdAt;
  const _CachedReport({required this.alert, required this.createdAt});
}
