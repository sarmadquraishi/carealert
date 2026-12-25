import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../theme/carealert_theme.dart';
import '../utils/alert_filter.dart';
import '../utils/local_time.dart';
import '../widgets/clinic_widgets.dart';
import 'emergency_details_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, this.active = true});

  final bool active;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<Incident> _incidents = [];
  Map<String, Animal> _animals = {};
  bool _loading = true;
  String _query = '';
  String _statusFilter = 'all';
  String _severityFilter = 'all';

  List<Incident> get _visible => filterAlerts(
        incidents: _incidents,
        animals: _animals,
        query: _query,
        statusFilter: _statusFilter,
        severityFilter: _severityFilter,
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AlertsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _load();
    }
  }

  Future<void> _load() async {
    final incidents = await AppServices.db.getAllIncidents();
    final animals = await AppServices.db.getAnimals();
    if (!mounted) return;
    setState(() {
      _incidents = incidents;
      _animals = {for (final animal in animals) animal.id: animal};
      _loading = false;
    });
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'low':
        return CareAlertColors.teal;
      case 'medium':
        return CareAlertColors.due;
      default:
        return CareAlertColors.emergency;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              key: const Key('alert_search'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search animal, enclosure, or description',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  key: const Key('alert_filter_all'),
                  label: const Text('All'),
                  selected: _statusFilter == 'all',
                  onSelected: (_) => setState(() => _statusFilter = 'all'),
                ),
                FilterChip(
                  key: const Key('alert_filter_open'),
                  label: const Text('Open'),
                  selected: _statusFilter == 'open',
                  onSelected: (_) => setState(() => _statusFilter = 'open'),
                ),
                FilterChip(
                  key: const Key('alert_filter_ack'),
                  label: const Text('Acknowledged'),
                  selected: _statusFilter == 'acknowledged',
                  onSelected: (_) => setState(() => _statusFilter = 'acknowledged'),
                ),
                FilterChip(
                  label: const Text('High'),
                  selected: _severityFilter == 'high',
                  onSelected: (_) => setState(() {
                    _severityFilter = _severityFilter == 'high' ? 'all' : 'high';
                  }),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const LoadingCards()
            else if (_incidents.isEmpty)
              const EmptyState(
                icon: Icons.notifications_none,
                title: 'No incidents yet',
                message: 'Emergency alerts from monitoring devices will appear here, newest first.',
              )
            else if (_visible.isEmpty)
              const EmptyState(
                icon: Icons.search_off,
                title: 'No matching alerts',
                message: 'Try another search or filter.',
              )
            else
              ..._visible.map((incident) {
                final color = _severityColor(incident.severity);
                final animalName = _animals[incident.animalId]?.name ?? 'Unknown animal';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      minVerticalPadding: 12,
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(Icons.emergency, color: color),
                      ),
                      title: Text(incident.description),
                      subtitle: Text(
                        incident.acknowledged == 1
                            ? '$animalName • ${incident.enclosure} • Acknowledged\n${formatLocalDateTime(incident.detectedAt)}'
                            : '$animalName • ${incident.enclosure} • ${formatLocalDateTime(incident.detectedAt)}',
                      ),
                      trailing: Text(
                        incident.severity,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EmergencyDetailsScreen(incidentId: incident.id),
                          ),
                        );
                        await _load();
                      },
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
