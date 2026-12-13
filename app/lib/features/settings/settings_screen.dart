import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../core/theme/theme_controller.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/scan_store.dart';
import '../auth/auth_screen.dart';
import '../report/report_scam_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  ServerStatus? _serverStatus;
  bool _checkingServer = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ApiService.baseUrl);
    _checkServer();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _checkServer() async {
    if (!mounted) return;
    setState(() => _checkingServer = true);
    final status = await ApiService.checkHealth();
    if (!mounted) return;
    setState(() {
      _serverStatus = status;
      _checkingServer = false;
    });
  }

  Future<void> _saveAndTestUrl() async {
    await ApiService.setBaseUrl(_urlController.text);
    _urlController.text = ApiService.baseUrl;
    await _checkServer();
  }

  Future<void> _applyPreset(String url) async {
    _urlController.text = url;
    await _saveAndTestUrl();
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all scan history?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ScanStore.instance.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('History cleared')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _serverStatus;
    final Color statusColor;
    final String statusLabel;
    if (_checkingServer && status == null) {
      statusColor = UI.warn;
      statusLabel = 'Checking server...';
    } else if (status == null || !status.online) {
      statusColor = UI.danger;
      statusLabel = 'Server unreachable — using offline rules';
    } else if (status.hasAiModels) {
      statusColor = UI.safe;
      statusLabel = 'Connected (AI models active)';
    } else {
      statusColor = UI.warn;
      statusLabel = 'Connected (rules only)';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: UI.card(context: context),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: UI.primary,
                  child: Icon(Icons.shield, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ScamShield AI',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Version 2.0.3',
                        style: TextStyle(color: UI.mutedFor(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('Account'),
          ListenableBuilder(
            listenable: AuthService.instance,
            builder: (context, _) {
              final user = AuthService.instance.currentUser;
              final isGuest = user == null || user.isGuest;
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: UI.card(context: context),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: UI.primary.withAlpha(28),
                      child: Icon(
                        isGuest ? Icons.person_outline : Icons.person,
                        color: UI.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isGuest ? 'Guest mode' : user.displayName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            isGuest
                                ? 'Sign in to sync scans with Firebase'
                                : user.email,
                            style: TextStyle(
                              fontSize: 13,
                              color: UI.mutedFor(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isGuest)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AuthScreen(popOnSuccess: true),
                          ),
                        ),
                        child: const Text('Sign In'),
                      )
                    else
                      TextButton(
                        onPressed: () async {
                          await AuthService.instance.signOut();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const AuthScreen(),
                            ),
                            (_) => false,
                          );
                        },
                        child: const Text('Sign out'),
                      ),
                  ],
                ),
              );
            },
          ),
          const SectionHeader('Appearance'),
          Container(
            decoration: UI.card(context: context),
            padding: const EdgeInsets.all(12),
            child: AnimatedBuilder(
              animation: ThemeController.instance,
              builder: (context, _) {
                final mode = ThemeController.instance.themeMode;
                return SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      ThemeController.instance.setThemeMode(selection.first);
                    }
                  },
                );
              },
            ),
          ),
          const SectionHeader('AI server'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: UI.card(context: context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        statusLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_checkingServer)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                if (status != null &&
                    status.online &&
                    (status.textF1 != null || status.urlF1 != null)) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (status.textF1 != null)
                        Chip(
                          label: Text(
                            'Text AI F1 ${(status.textF1! * 100).toStringAsFixed(1)}%',
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (status.urlF1 != null)
                        Chip(
                          label: Text(
                            'URL AI F1 ${(status.urlF1! * 100).toStringAsFixed(1)}%',
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Backend URL',
                    hintText: 'http://10.0.2.2:8000',
                    prefixIcon: Icon(Icons.dns_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('Emulator 10.0.2.2'),
                      onPressed: () => _applyPreset('http://10.0.2.2:8000'),
                    ),
                    ActionChip(
                      label: const Text('Localhost 127.0.0.1'),
                      onPressed: () => _applyPreset('http://127.0.0.1:8000'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _checkingServer ? null : _saveAndTestUrl,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Save & Test'),
                ),
              ],
            ),
          ),
          const SectionHeader('Privacy'),
          Container(
            decoration: UI.card(context: context),
            child: Material(
              color: Colors.transparent,
              child: SwitchListTile(
                title: const Text('Save scan history'),
                subtitle: const Text(
                  'Stored on this device only. Turn off to stop saving new scans.',
                ),
                value: ScanStore.instance.saveHistory,
                onChanged: (v) async {
                  await ScanStore.instance.setSaveHistory(v);
                  if (mounted) setState(() {});
                },
              ),
            ),
          ),
          const SectionHeader('Data and help'),
          Container(
            decoration: UI.card(context: context),
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: UI.danger),
                    title: const Text('Clear scan history'),
                    onTap: _clearHistory,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.add_alert_outlined),
                    title: const Text('Report a scam'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ReportScamScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('How ScamShield works'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('How it works'),
                        content: const Text(
                          'ScamShield checks one message at a time using '
                          'rules, machine learning and link checks, then '
                          'explains the red flags it found. Results are '
                          'assessments, not guarantees.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'If you lost money, contact your bank or wallet provider '
              'immediately.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: UI.mutedFor(context)),
            ),
          ),
        ],
      ),
    );
  }
}
