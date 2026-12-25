import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../services/clinic_actions.dart';
import '../theme/carealert_theme.dart';
import '../utils/access_control.dart';
import '../utils/local_time.dart';

class EmergencyDetailsScreen extends StatefulWidget {
  const EmergencyDetailsScreen({super.key, required this.incidentId});

  final String incidentId;

  @override
  State<EmergencyDetailsScreen> createState() => _EmergencyDetailsScreenState();
}

class _EmergencyDetailsScreenState extends State<EmergencyDetailsScreen> {
  Incident? _incident;
  Animal? _animal;
  Staff? _staff;
  String? _error;
  bool _saving = false;

  bool get _canAcknowledge => AccessControl.canAcknowledgeAlerts(_staff);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var incident = await AppServices.db.getIncident(widget.incidentId);
    incident ??= await _findByAnimal(widget.incidentId);
    if (incident == null) {
      setState(() => _error = 'Emergency record was not found on this phone.');
      return;
    }
    final animal = await AppServices.db.getAnimal(
      incident.animalId,
      includeDeleted: true,
    );
    final staff = await AppServices.auth.currentStaff();
    if (!mounted) return;
    setState(() {
      _incident = incident;
      _animal = animal;
      _staff = staff;
    });
  }

  Future<Incident?> _findByAnimal(String animalId) async {
    final list = await AppServices.db.getIncidentsForAnimal(animalId);
    if (list.isEmpty) return null;
    return list.first;
  }

  Future<void> _acknowledge() async {
    final incident = _incident;
    final staff = _staff;
    if (incident == null || staff == null) return;
    if (!AccessControl.canAcknowledgeAlerts(staff)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only veterinarians can acknowledge alerts.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await AppServices.clinic.acknowledgeAlert(staff, incident.id);
      await AppServices.notifications.cancelUnackedReminder(incident.id);
    } on AccessDeniedException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    }
    await _load();
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final incident = _incident;
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _error != null
            ? Text(_error!, key: const Key('emergency_missing'))
            : incident == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    key: const Key('emergency_details'),
                    children: [
                      Card(
                        color: CareAlertColors.emergency,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              const Icon(Icons.emergency, color: Colors.white, size: 56),
                              const SizedBox(height: 12),
                              Text(
                                _animal?.name ?? 'Unknown animal',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              Text(
                                incident.description,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Animal: ${_animal?.name ?? 'Unknown animal'}'),
                              const SizedBox(height: 8),
                              Text('Enclosure: ${incident.enclosure}'),
                              const SizedBox(height: 8),
                              Text('Detected at: ${formatLocalDateTime(incident.detectedAt)}'),
                              const SizedBox(height: 8),
                              Text('Severity: ${incident.severity}'),
                              const SizedBox(height: 8),
                              Text('Status: ${incident.status}'),
                              if (incident.acknowledgedAt != null) ...[
                                const SizedBox(height: 8),
                                Text('Acknowledged at: ${formatLocalDateTime(incident.acknowledgedAt)}'),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (!_canAcknowledge && incident.acknowledged != 1)
                        const Text(
                          'Only a veterinarian can acknowledge this alert.',
                          key: Key('acknowledge_denied'),
                        )
                      else
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            key: const Key('acknowledge_button'),
                            style: FilledButton.styleFrom(
                              backgroundColor: incident.acknowledged == 1
                                  ? CareAlertColors.stable
                                  : CareAlertColors.emergency,
                            ),
                            onPressed: incident.acknowledged == 1 ||
                                    _saving ||
                                    !_canAcknowledge
                                ? null
                                : _acknowledge,
                            icon: Icon(
                              incident.acknowledged == 1
                                  ? Icons.check_circle
                                  : Icons.done_all,
                            ),
                            label: Text(
                              incident.acknowledged == 1
                                  ? 'Acknowledged'
                                  : 'Acknowledge',
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}
