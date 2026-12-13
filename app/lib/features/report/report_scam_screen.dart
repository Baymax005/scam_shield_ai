import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../services/alert_store.dart';

class ReportScamScreen extends StatefulWidget {
  final String? initialDetails;
  const ReportScamScreen({super.key, this.initialDetails});

  @override
  State<ReportScamScreen> createState() => _ReportScamScreenState();
}

class _ReportScamScreenState extends State<ReportScamScreen> {
  static const _types = <(String, IconData)>[
    ('Wallet / bank', Icons.account_balance_wallet_rounded),
    ('Prize / lottery', Icons.redeem_rounded),
    ('Delivery', Icons.local_shipping_rounded),
    ('Job offer', Icons.work_rounded),
    ('Other', Icons.gpp_maybe_rounded),
  ];

  final _otherType = TextEditingController();
  final _details = TextEditingController();
  String _type = _types.first.$1;
  bool _otherError = false;
  bool _error = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDetails?.trim();
    if (initial != null && initial.isNotEmpty) {
      _details.text = initial.length > 1000
          ? initial.substring(0, 1000)
          : initial;
    }
  }

  @override
  void dispose() {
    _otherType.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final needOther = _type == 'Other' && _otherType.text.trim().isEmpty;
    final needDetails = _details.text.trim().isEmpty;
    if (needOther || needDetails) {
      setState(() {
        _otherError = needOther;
        _error = needDetails;
      });
      return;
    }
    setState(() => _submitting = true);
    await AlertStore.instance.submitReport(
      category: _type,
      customType: _type == 'Other' ? _otherType.text.trim() : null,
      details: _details.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: UI.safe, size: 42),
        title: const Text('Report submitted'),
        content: const Text(
          'Your report was added to Community Reports to help warn others. '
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
            'Seen a scam? Share it so it appears live in Community Reports.',
            style: TextStyle(fontSize: 15, color: UI.mutedFor(context)),
          ),
          const SizedBox(height: 20),
          const Text(
            'Type of scam',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _type,
            items: [
              for (final t in _types)
                DropdownMenuItem(
                  value: t.$1,
                  child: Row(
                    children: [
                      Icon(t.$2, size: 18, color: UI.primary),
                      const SizedBox(width: 10),
                      Text(t.$1),
                    ],
                  ),
                ),
            ],
            onChanged: _submitting
                ? null
                : (v) => setState(() {
                      _type = v ?? _type;
                      if (_type != 'Other') _otherError = false;
                    }),
          ),
          if (_type == 'Other') ...[
            const SizedBox(height: 16),
            const Text(
              'What is this scam about?',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _otherType,
              enabled: !_submitting,
              maxLength: 60,
              onChanged: (_) {
                if (_otherError) setState(() => _otherError = false);
              },
              decoration: InputDecoration(
                hintText: 'e.g., Crypto giveaway, Fake call, Impersonation...',
                errorText: _otherError
                    ? 'Please specify what kind of scam this is'
                    : null,
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Description',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _details,
            enabled: !_submitting,
            minLines: 5,
            maxLines: 8,
            maxLength: 1000,
            onChanged: (_) {
              if (_error) setState(() => _error = false);
            },
            decoration: InputDecoration(
              hintText:
                  'Paste the suspicious message or describe what happened...',
              errorText: _error ? 'Please describe what happened' : null,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(_submitting ? 'Submitting...' : 'Submit report'),
          ),
        ],
      ),
    );
  }
}
