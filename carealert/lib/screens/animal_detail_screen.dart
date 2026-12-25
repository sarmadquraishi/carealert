import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../services/clinic_actions.dart';
import '../services/history_pdf_service.dart';
import '../utils/access_control.dart';
import '../utils/animal_status.dart';
import '../utils/local_time.dart';
import '../widgets/clinic_widgets.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/temperature_chart.dart';
import 'animal_form_screen.dart';
import 'care_log_form_screen.dart';
import 'emergency_details_screen.dart';

class AnimalDetailScreen extends StatefulWidget {
  const AnimalDetailScreen({
    super.key,
    required this.animalId,
    required this.staffId,
  });

  final String animalId;
  final String staffId;

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen>
    with SingleTickerProviderStateMixin {
  Animal? _animal;
  Staff? _staff;
  List<CareLog> _logs = [];
  List<Incident> _incidents = [];
  bool _assigned = false;
  bool _loading = true;
  double _tempMin = 38.0;
  double _tempMax = 39.5;
  late final TabController _tabs;

  bool get _canDelete => AccessControl.canDeleteAnimals(_staff);

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final animal = await AppServices.db.getAnimal(widget.animalId);
    final staff = await AppServices.db.findStaffById(widget.staffId);
    final logs = await AppServices.db.getCareLogs(widget.animalId);
    final incidents = await AppServices.db.getIncidentsForAnimal(widget.animalId);
    final assignments =
        await AppServices.db.getAssignmentsForAnimal(widget.animalId);
    final tempMin = await AppServices.settings.tempMin();
    final tempMax = await AppServices.settings.tempMax();
    if (!mounted) return;
    setState(() {
      _animal = animal;
      _staff = staff;
      _logs = logs;
      _incidents = incidents;
      _assigned = assignments.any((item) => item.staffId == widget.staffId);
      _tempMin = tempMin;
      _tempMax = tempMax;
      _loading = false;
    });
  }

  Future<void> _deleteAnimal() async {
    final staff = _staff;
    if (staff == null || !AccessControl.canDeleteAnimals(staff)) {
      _showDenied('Only veterinarians can delete animals.');
      return;
    }
    final ok = await confirmDelete(
      context,
      title: 'Delete animal?',
      message:
          'This hides the animal and its care logs. Incident history is kept.',
    );
    if (!ok) return;
    try {
      await AppServices.clinic.deleteAnimal(staff, widget.animalId);
    } on AccessDeniedException catch (error) {
      _showDenied(error.message);
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _deleteLog(CareLog log) async {
    final staff = _staff;
    if (staff == null || !AccessControl.canDeleteCareLogs(staff)) {
      _showDenied('Only veterinarians can delete care logs.');
      return;
    }
    final ok = await confirmDelete(
      context,
      title: 'Delete care log?',
      message: 'This care log will be removed from the list.',
    );
    if (!ok) return;
    try {
      await AppServices.clinic.deleteCareLog(staff, log.id);
    } on AccessDeniedException catch (error) {
      _showDenied(error.message);
      return;
    }
    await _load();
  }

  void _showDenied(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _assignMe() async {
    final now = AppServices.db.nowIso();
    await AppServices.db.assignStaffToAnimal(
      AnimalAssignment(
        id: const Uuid().v4(),
        animalId: widget.animalId,
        staffId: widget.staffId,
        assignedAt: now,
        updatedAt: now,
      ),
    );
    await _load();
  }

  Future<void> _shareHistory() async {
    final animal = _animal;
    if (animal == null) return;
    final staffNames = <String, String>{};
    for (final log in _logs) {
      if (staffNames.containsKey(log.staffId)) continue;
      final staff = await AppServices.db.findStaffById(log.staffId);
      if (staff != null) staffNames[log.staffId] = staff.fullName;
    }
    try {
      await HistoryPdfService().shareAnimalHistory(
        animal: animal,
        logs: _logs,
        incidents: _incidents,
        staffNames: staffNames,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share PDF: $error')),
      );
    }
  }

  Future<void> _openLog([CareLog? log]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CareLogFormScreen(
          animalId: widget.animalId,
          staffId: widget.staffId,
          log: log,
        ),
      ),
    );
    await _load();
  }

  List<CareLog> _logsOf(String type) =>
      _logs.where((log) => log.logType == type).toList();

  @override
  Widget build(BuildContext context) {
    final animal = _animal;
    if (_loading || animal == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(animal.name),
        actions: [
          IconButton(
            key: const Key('share_history'),
            tooltip: 'Share history PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _shareHistory,
          ),
          IconButton(
            key: const Key('edit_animal'),
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AnimalFormScreen(animal: animal),
                ),
              );
              await _load();
            },
          ),
          if (_canDelete)
            IconButton(
              key: const Key('delete_animal'),
              icon: const Icon(Icons.delete),
              onPressed: _deleteAnimal,
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Medication'),
            Tab(text: 'Vaccines'),
            Tab(text: 'Temperature'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_care_log'),
        onPressed: () => _openLog(),
        child: const Icon(Icons.note_add),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _OverviewTab(
            animal: animal,
            logs: _logs,
            incidents: _incidents,
            assigned: _assigned,
            onAssign: _assignMe,
            onOpenLog: _openLog,
            onDeleteLog: _deleteLog,
            canDelete: _canDelete,
          ),
          _LogTab(
            emptyTitle: 'No medication yet',
            emptyMessage: 'Add a medication log to start this timeline.',
            logs: _logsOf('medication'),
            onOpenLog: _openLog,
            onDeleteLog: _deleteLog,
            canDelete: _canDelete,
          ),
          _LogTab(
            emptyTitle: 'No vaccines yet',
            emptyMessage: 'Vaccination records will appear here.',
            logs: _logsOf('vaccination'),
            onOpenLog: _openLog,
            onDeleteLog: _deleteLog,
            canDelete: _canDelete,
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Temperature trend',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TemperatureChart(
                        logs: _logs,
                        normalMin: _tempMin,
                        normalMax: _tempMax,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ..._logsOf('temperature').map(
                (log) => _CareLogCard(
                  log: log,
                  onOpen: () => _openLog(log),
                  onDelete: () => _deleteLog(log),
                  canDelete: _canDelete,
                ),
              ),
              if (_logsOf('temperature').isEmpty)
                const EmptyState(
                  icon: Icons.thermostat,
                  title: 'No temperature checks',
                  message: 'Record a temperature to build the trend chart.',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.animal,
    required this.logs,
    required this.incidents,
    required this.assigned,
    required this.onAssign,
    required this.onOpenLog,
    required this.onDeleteLog,
    required this.canDelete,
  });

  final Animal animal;
  final List<CareLog> logs;
  final List<Incident> incidents;
  final bool assigned;
  final VoidCallback onAssign;
  final Future<void> Function([CareLog? log]) onOpenLog;
  final Future<void> Function(CareLog log) onDeleteLog;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SpeciesAvatar(species: animal.species, radius: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        animal.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text('${animal.species} • ${animal.breed}'),
                      Text('Enclosure: ${animal.enclosure}'),
                      Text('Status: ${displayAnimalStatus(animal.status)}'),
                    ],
                  ),
                ),
                StatusBadge(status: animal.status),
              ],
            ),
          ),
        ),
        if (animal.notes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Notes'),
              subtitle: Text(animal.notes),
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (!assigned)
          SizedBox(
            height: 48,
            child: OutlinedButton(
              key: const Key('assign_me'),
              onPressed: onAssign,
              child: const Text('Assign me to this animal'),
            ),
          )
        else
          const Text('You are assigned to this animal.'),
        const SizedBox(height: 16),
        Text('Care timeline', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          const EmptyState(
            icon: Icons.timeline,
            title: 'No care logs yet',
            message: 'Medication, vaccines, and temperature checks will show here.',
          )
        else
          ...logs.map(
            (log) => _CareLogCard(
              log: log,
              onOpen: () => onOpenLog(log),
              onDelete: () => onDeleteLog(log),
              canDelete: canDelete,
            ),
          ),
        const SizedBox(height: 16),
        Text('Incident history', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (incidents.isEmpty)
          const EmptyState(
            icon: Icons.verified_outlined,
            title: 'No incidents recorded',
            message: 'Emergency history for this animal will appear here.',
          )
        else
          ...incidents.map(
            (incident) => Card(
              child: ListTile(
                title: Text(incident.description),
                subtitle: Text('${incident.enclosure} • ${formatLocalDateTime(incident.detectedAt)}'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          EmergencyDetailsScreen(incidentId: incident.id),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _LogTab extends StatelessWidget {
  const _LogTab({
    required this.emptyTitle,
    required this.emptyMessage,
    required this.logs,
    required this.onOpenLog,
    required this.onDeleteLog,
    required this.canDelete,
  });

  final String emptyTitle;
  final String emptyMessage;
  final List<CareLog> logs;
  final Future<void> Function([CareLog? log]) onOpenLog;
  final Future<void> Function(CareLog log) onDeleteLog;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: EmptyState(
          icon: Icons.note_alt_outlined,
          title: emptyTitle,
          message: emptyMessage,
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: logs
          .map(
            (log) => _CareLogCard(
              log: log,
              onOpen: () => onOpenLog(log),
              onDelete: () => onDeleteLog(log),
              canDelete: canDelete,
            ),
          )
          .toList(),
    );
  }
}

class _CareLogCard extends StatelessWidget {
  const _CareLogCard({
    required this.log,
    required this.onOpen,
    required this.onDelete,
    required this.canDelete,
  });

  final CareLog log;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          key: Key('care_log_${log.id}'),
          title: Text('${log.logType}: ${log.details}'),
          subtitle: Text(
            log.temperatureC == null
                ? formatLocalDateTime(log.recordedAt)
                : '${log.temperatureC} C • ${formatLocalDateTime(log.recordedAt)}',
          ),
          onTap: onOpen,
          trailing: canDelete
              ? IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                )
              : null,
        ),
      ),
    );
  }
}
