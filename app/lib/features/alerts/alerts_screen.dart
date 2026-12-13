import 'package:flutter/material.dart';

import '../../core/theme/ui.dart';
import '../../services/alert_store.dart';
import '../report/report_scam_screen.dart';
import 'alert_data.dart';

/// Shared by the Alerts tab and the dashboard preview card.
void showAlertDetails(BuildContext context, ScamAlert a) {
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
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: a.color.withAlpha(30),
                child: Icon(a.icon, color: a.color),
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
            '${a.severity} risk  ·  ${a.reports} ${a.reports == 1 ? 'report' : 'reports'}  ·  ${a.when}',
            style: TextStyle(color: UI.mutedFor(context), fontSize: 14),
          ),
          const SectionHeader('How it works'),
          Text(a.howItWorks, style: const TextStyle(fontSize: 16, height: 1.4)),
          const SectionHeader('Red flags'),
          bullets(a.redFlags, Icons.flag, UI.danger),
          const SectionHeader('What to do'),
          bullets(a.whatToDo, Icons.check_circle, UI.safe),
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
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scam Alerts')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const ReportScamScreen())),
        icon: const Icon(Icons.add_alert),
        label: const Text('Report a scam'),
      ),
      body: ListenableBuilder(
        listenable: AlertStore.instance,
        builder: (context, _) {
          final items = AlertStore.instance.alerts
              .where((a) => _category == 'All' || a.category == _category)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              Text(
                'Scams spreading right now. Tap one to learn how to spot it.',
                style: TextStyle(fontSize: 16, color: UI.mutedFor(context)),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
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
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('No alerts in this category.')),
                ),
              for (final a in items) AlertCard(alert: a),
            ],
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showAlertDetails(context, alert),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: UI.card(context: context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: alert.color.withAlpha(30),
                child: Icon(alert.icon, color: alert.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alert.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: UI.muted),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: alert.color.withAlpha(30),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${alert.severity} risk',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: alert.severity == 'High'
                                  ? UI.danger
                                  : UI.tipForeground,
                            ),
                          ),
                        ),
                        Text(
                          '${alert.reports} reports · ${alert.when}',
                          style: TextStyle(fontSize: 12, color: UI.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
