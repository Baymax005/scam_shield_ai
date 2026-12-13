import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/alerts/alert_data.dart';

/// Stores community scam alerts (seeded defaults + user-submitted reports).
/// Follow FIREBASE_SETUP.md at FIREBASE_HOOK markers to sync with Cloud Firestore.
class AlertStore extends ChangeNotifier {
  AlertStore._();
  static final AlertStore instance = AlertStore._();

  static const _kUserReports = 'community_reports_v1';

  final List<ScamAlert> _userAlerts = [];

  List<ScamAlert> get alerts => List.unmodifiable([..._userAlerts, ...scamAlerts]);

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
        return 'Banking';
    }
  }

  static IconData _iconForCategory(String category) {
    switch (category) {
      case 'Wallet':
        return Icons.account_balance_wallet;
      case 'Prize':
        return Icons.card_giftcard;
      case 'Delivery':
        return Icons.local_shipping;
      case 'Jobs':
        return Icons.work_outline;
      default:
        return Icons.report_gmailerrorred;
    }
  }

  Future<void> load() async {
    // FIREBASE_HOOK: Replace with Firestore query on collection('scam_alerts')
    // ordered by 'createdAt' descending.
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kUserReports);
      _userAlerts.clear();
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List;
        for (final item in list) {
          final m = item as Map<String, dynamic>;
          final cat = (m['category'] as String?) ?? 'Banking';
          final details = (m['details'] as String?) ?? '';
          _userAlerts.add(_buildAlert(cat, details, (m['when'] as String?) ?? 'Recently'));
        }
      }
    } catch (_) {
      _userAlerts.clear();
    }
    notifyListeners();
  }

  Future<void> submitReport({
    required String category,
    required String details,
  }) async {
    final mapped = _mapCategory(category);
    final cleanDetails = details.trim();
    if (cleanDetails.isEmpty) return;

    // FIREBASE_HOOK: Add document to FirebaseFirestore.instance.collection('scam_alerts').
    _userAlerts.insert(0, _buildAlert(mapped, cleanDetails, 'Just now'));
    notifyListeners();
    await _persist();
  }

  ScamAlert _buildAlert(String category, String details, String when) {
    final titlePreview = details.length > 48
        ? '${details.substring(0, 48)}...'
        : details;
    return ScamAlert(
      title: 'Community report: $titlePreview',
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
    );
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(
        _userAlerts
            .map(
              (a) => {
                'category': a.category,
                'details': a.summary,
                'when': a.when,
              },
            )
            .toList(),
      );
      await prefs.setString(_kUserReports, raw);
    } catch (_) {}
  }
}
