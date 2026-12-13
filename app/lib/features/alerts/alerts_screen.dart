import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../services/alert_store.dart';
import '../report/report_scam_screen.dart';
import 'alert_data.dart';

/// Shared by the Alerts tab and the dashboard preview card.
void showAlertDetails(BuildContext context, ScamAlert a) {
  final isDark = UI.isDark(context);
  final muted = UI.mutedFor(context);

  Widget bullets(List<String> items, IconData icon, Color color) => Column(
    children: [
      for (final t in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(child: Text(t, style: const TextStyle(fontSize: 16))),
            ],
          ),
        ),
    ],
  );

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: (a.isCommunity ? UI.primary : a.color)
                    .withAlpha(isDark ? 50 : 30),
                child: Icon(
                  a.icon,
                  color: a.isCommunity
                      ? (isDark ? const Color(0xFF60A5FA) : UI.primary)
                      : a.color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  a.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            a.isCommunity
                ? 'Community report  ·  ${a.customType ?? a.category}  ·  ${a.when}'
                      '${a.author != null ? '  ·  by ${a.author}' : ''}'
                : '${a.severity} risk  ·  Scam Guide  ·  ${a.category}',
            style: TextStyle(color: muted, fontSize: 14),
          ),
          if (a.isCommunity) ...[
            const SectionHeader('What was reported'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: UI.bgFor(ctx),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: UI.borderFor(ctx)),
              ),
              child: Text(
                '"${a.summary}"',
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SectionHeader('What to do'),
            bullets(a.whatToDo, Icons.check_circle_rounded, UI.safe),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: UI.danger),
                onPressed: () async {
                  const reasons = [
                    'False or misleading info',
                    'Spam or not a scam',
                    'Contains personal details',
                    'Other',
                  ];
                  final picked = await showDialog<String>(
                    context: ctx,
                    builder: (dCtx) => SimpleDialog(
                      title: const Text('Flag this report'),
                      children: [
                        for (final r in reasons)
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(dCtx, r),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(r),
                            ),
                          ),
                      ],
                    ),
                  );
                  if (picked == null) return;
                  await AlertStore.instance.flagReport(a, reason: picked);
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Report flagged and hidden from your feed.',
                      ),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () => AlertStore.instance.unflagReport(a),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Flag wrong or misleading report'),
              ),
            ),
          ] else ...[
            const SectionHeader('How it works'),
            Text(a.howItWorks, style: const TextStyle(fontSize: 16, height: 1.4)),
            const SectionHeader('Red flags'),
            bullets(a.redFlags, Icons.flag_rounded, UI.danger),
            const SectionHeader('What to do'),
            bullets(a.whatToDo, Icons.check_circle_rounded, UI.safe),
          ],
        ],
      ),
    ),
  );
}

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _view = 'All'; // 'All', 'Community', 'Advisories'
  String _category = 'All';
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    AlertStore.instance.load();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    await AlertStore.instance.load();
    if (mounted) setState(() => _refreshing = false);
  }

  List<ScamAlert> _filterCategory(List<ScamAlert> list) {
    return list
        .where((a) => _category == 'All' || a.category == _category)
        .toList();
  }

  void _openReport() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ReportScamScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scam Alerts'),
        actions: [
          IconButton(
            tooltip: 'Refresh community reports',
            onPressed: _refreshing ? null : _refresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openReport,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Report a scam'),
      ),
      body: ListenableBuilder(
        listenable: AlertStore.instance,
        builder: (context, _) {
          final store = AlertStore.instance;
          final allCommunity = store.communityReports;
          final community = _filterCategory(allCommunity);
          final advisories = _filterCategory(store.advisories);
          final showCommunity = _view == 'All' || _view == 'Community';
          final showAdvisories = _view == 'All' || _view == 'Advisories';

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
              children: [
                Text(
                  'Live community warnings and common scam guides.',
                  style: TextStyle(fontSize: 15, color: UI.mutedFor(context)),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: [
                    const ButtonSegment(value: 'All', label: Text('All')),
                    ButtonSegment(
                      value: 'Community',
                      label: Text('Community (${allCommunity.length})'),
                    ),
                    const ButtonSegment(
                      value: 'Advisories',
                      label: Text('Guides'),
                    ),
                  ],
                  selected: {_view},
                  onSelectionChanged: (s) => setState(() => _view = s.first),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: alertCategories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = alertCategories[i];
                      return ChoiceChip(
                        label: Text(c),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      );
                    },
                  ),
                ),
                if (showCommunity) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 10),
                    child: Row(
                      children: [
                        const Text(
                          'Community Reports',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: UI.safe.withAlpha(35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: UI.safe,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (store.hiddenCount > 0)
                          TextButton(
                            onPressed: store.clearFlaggedReports,
                            child: Text('Restore (${store.hiddenCount})'),
                          ),
                      ],
                    ),
                  ),
                  if (community.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: UI.card(context: context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _category == 'All'
                                ? 'No community reports yet.'
                                : 'No community reports in $_category.',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Spotted a suspicious SMS, call, or link? Share it to warn others.',
                            style: TextStyle(
                              fontSize: 14,
                              color: UI.mutedFor(context),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            onPressed: _openReport,
                            icon: const Icon(Icons.campaign_rounded, size: 18),
                            label: const Text('Submit a report'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final a in community) AlertCard(alert: a),
                ],
                if (showAdvisories) ...[
                  const SectionHeader('Common Scam Advisories'),
                  if (advisories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No advisories in $_category.',
                          style: TextStyle(color: UI.mutedFor(context)),
                        ),
                      ),
                    )
                  else
                    for (final a in advisories) AlertCard(alert: a),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class AlertCard extends StatelessWidget {
  final ScamAlert alert;
  const AlertCard({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    final isDark = UI.isDark(context);
    final muted = UI.mutedFor(context);
    final accent = alert.isCommunity ? UI.primary : alert.color;
    final communityFg = isDark ? const Color(0xFF60A5FA) : UI.primary;
    final riskFg = alert.severity == 'High'
        ? (isDark ? const Color(0xFFFF6B6B) : UI.danger)
        : (isDark ? const Color(0xFFFBBF24) : UI.tipForeground);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: UI.surfaceFor(context),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: alert.isCommunity
                ? accent.withAlpha(isDark ? 120 : 80)
                : UI.borderFor(context),
          ),
        ),
        child: InkWell(
          onTap: () => showAlertDetails(context, alert),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: accent.withAlpha(isDark ? 45 : 26),
                          child: Icon(
                            alert.icon,
                            size: 20,
                            color: alert.isCommunity ? communityFg : accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      alert.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: muted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (alert.isCommunity)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: UI.bgFor(context),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    alert.summary,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.35,
                                    ),
                                  ),
                                )
                              else
                                Text(
                                  alert.summary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 14, color: muted),
                                ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (alert.isCommunity) ...[
                                    _pill('Community', communityFg),
                                    _pill(
                                      alert.customType ?? alert.category,
                                      muted,
                                      subtle: true,
                                    ),
                                    Text(
                                      'by ${alert.author ?? 'Member'} · ${alert.when}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                  ] else ...[
                                    _pill('${alert.severity} risk', riskFg),
                                    _pill('Scam Guide', muted, subtle: true),
                                    _pill(alert.category, muted, subtle: true),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, Color fg, {bool subtle = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: fg.withAlpha(subtle ? 24 : 32),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: subtle ? FontWeight.w600 : FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
