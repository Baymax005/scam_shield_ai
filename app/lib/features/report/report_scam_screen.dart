import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../services/alert_store.dart';

class ReportScamScreen extends StatefulWidget {
  const ReportScamScreen({super.key});

  @override
  State<ReportScamScreen> createState() => _ReportScamScreenState();
}

class _ReportScamScreenState extends State<ReportScamScreen> {
  static const _types = [
    'Wallet / bank',
    'Prize / lottery',
    'Delivery',
    'Job offer',
    'Other',
  ];

  final _details = TextEditingController();
  String _type = _types.first;
  bool _error = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_details.text.trim().isEmpty) {
      setState(() => _error = true);
      return;
    }
    await AlertStore.instance.submitReport(
      category: _type,
      details: _details.text.trim(),
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: UI.safe, size: 40),
        title: const Text('Thank you'),
        content: const Text(
          'Your report was added to Scam Alerts to help warn others. '
          'Do not include personal details like PINs or ID numbers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report a scam')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Seen a scam? Tell us what happened so we can warn others.',
            style: TextStyle(fontSize: 16, color: UI.muted),
          ),
          const SizedBox(height: 20),
          const Text(
            'Type of scam',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _type,
            items: [
              for (final t in _types)
                DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 20),
          const Text(
            'What happened?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _details,
            minLines: 5,
            maxLines: 8,
            maxLength: 1000,
            onChanged: (_) {
              if (_error) setState(() => _error = false);
            },
            decoration: InputDecoration(
              hintText: 'Describe the message, link or call...',
              errorText: _error ? 'Please describe what happened' : null,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send),
            label: const Text('Submit report'),
          ),
        ],
      ),
    );
  }
}
