import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../theme/carealert_theme.dart';
import '../widgets/temperature_reminder.dart';
import 'animal_form_screen.dart';
import 'care_log_form_screen.dart';
import 'conflicts_screen.dart';
import 'emergency_details_screen.dart';

class DashboardTask {
  DashboardTask({
    required this.animal,
    required this.type,
    required this.title,
    required this.due,
  });

  final Animal animal;
  final String type;
  final String title;
  final bool due;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.staff,
    required this.onOpenAnimals,
    required this.onOpenAlerts,
  });

  final Staff staff;
  final VoidCallback onOpenAnimals;
  final VoidCallback onOpenAlerts;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String _banner = '';
  bool _online = true;
  int _pendingSync = 0;
  List<Animal> _animals = [];
  List<Incident> _openIncidents = [];
  List<DashboardTask> _tasks = [];

  @override
  void initState() {
    super.initState();
    _load();
    _checkAlerts();
  }

  Future<void> _checkAlerts() async {
    final online = await AppServices.sync.hasInternet();
    if (!online && mounted) {
      setState(() {
        _banner =
            'No internet. Local records still work, but emergency push alerts need a connection.';
      });
    }
    await AppServices.notifications.requestPermissionAndToken();
    if (!mounted) return;
    if (AppServices.notifications.permissionDenied ||
        AppServices.notifications.statusMessage.isNotEmpty) {
      setState(() {
        _banner = [
          if (_banner.isNotEmpty) _banner,
          AppServices.notifications.statusMessage,
        ].where((text) => text.isNotEmpty).join('\n');
      });
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final animals = await AppServices.db.getAnimals();
    final logs = await AppServices.db.getAllCareLogs();
    final incidents = await AppServices.db.getAllIncidents();
    final pending = await AppServices.db.pendingSyncItems();
    final online = await AppServices.sync.hasInternet();
    final open = incidents
        .where(
          (item) =>
              item.status == 'open' &&
              item.acknowledged == 0 &&
              item.isDeleted == 0,
        )
        .toList();

    if (!mounted) return;
    setState(() {
      _animals = animals;
      _openIncidents = open;
      _tasks = _buildTasks(animals, logs);
      _pendingSync = pending.length;
      _online = online;
      _loading = false;
    });
  }

  List<DashboardTask> _buildTasks(List<Animal> animals, List<CareLog> logs) {
    final today = DateTime.now();
    bool isToday(String iso) {
      final value = DateTime.tryParse(iso)?.toLocal();
      if (value == null) return false;
      return value.year == today.year &&
          value.month == today.month &&
          value.day == today.day;
    }

    bool hasLogToday(String animalId, String type) {
      return logs.any(
        (log) =>
            log.animalId == animalId && log.logType == type && isToday(log.recordedAt),
      );
    }

    DateTime? lastLog(String animalId, String type) {
      final matches = logs.where(
        (log) => log.animalId == animalId && log.logType == type,
      );
      if (matches.isEmpty) return null;
      return DateTime.tryParse(matches.first.recordedAt);
    }

    final tasks = <DashboardTask>[];
    for (final animal in animals) {
      final tempDue = !hasLogToday(animal.id, 'temperature');
      tasks.add(
        DashboardTask(
          animal: animal,
          type: 'temperature',
          title: tempDue
              ? 'Temperature due · ${animal.name}'
              : 'Temperature done · ${animal.name}',
          due: tempDue,
        ),
      );

      final needsMedicine =
          animal.status == 'recovering' || animal.status == 'critical';
      if (needsMedicine) {
        final medDue = !hasLogToday(animal.id, 'medication');
        tasks.add(
          DashboardTask(
            animal: animal,
            type: 'medication',
            title: medDue
                ? 'Medication due · ${animal.name}'
                : 'Medication done · ${animal.name}',
            due: medDue,
          ),
        );
      }

      final lastVaccine = lastLog(animal.id, 'vaccination');
      final vaccineDue = lastVaccine == null ||
          today.difference(lastVaccine.toLocal()).inDays >= 365;
      tasks.add(
        DashboardTask(
          animal: animal,
          type: 'vaccination',
          title: vaccineDue
              ? 'Vaccination due · ${animal.name}'
              : 'Vaccination done · ${animal.name}',
          due: vaccineDue,
        ),
      );
    }

    tasks.sort((a, b) {
      if (a.due == b.due) return a.animal.name.compareTo(b.animal.name);
      return a.due ? -1 : 1;
    });
    return tasks;
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  int get _recoveringCount =>
      _animals.where((animal) => animal.status == 'recovering').length;

  int get _dueTodayCount => _tasks.where((task) => task.due).length;

  Future<void> _syncNow() async {
    await AppServices.sync.syncNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppServices.sync.lastMessage)),
    );
    await _load();
  }

  Future<void> _openQuickLog() async {
    if (_animals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add an animal before logging care.')),
      );
      return;
    }
    final animal = await showModalBottomSheet<Animal>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Quick care log',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('Choose an animal to record medication, vaccine, or temperature.'),
              const SizedBox(height: 12),
              ..._animals.map(
                (item) => ListTile(
                  minVerticalPadding: 12,
                  leading: const Icon(Icons.pets),
                  title: Text(item.name),
                  subtitle: Text('${item.species} • ${item.enclosure}'),
                  onTap: () => Navigator.pop(context, item),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (animal == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CareLogFormScreen(
          animalId: animal.id,
          staffId: widget.staff.id,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CareAlert'),
        actions: [
          IconButton(
            key: const Key('sync_button'),
            tooltip: 'Sync now',
            onPressed: _syncNow,
            icon: const Icon(Icons.sync),
          ),
          IconButton(
            key: const Key('conflicts_button'),
            tooltip: 'Conflicts',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ConflictsScreen()),
              );
            },
            icon: const Icon(Icons.rule_folder_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (_banner.isNotEmpty)
              Card(
                key: const Key('status_banner'),
                color: scheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_banner),
                ),
              ),
            if (_banner.isNotEmpty) const SizedBox(height: 16),
            Text(
              '$_greeting, ${widget.staff.fullName}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Clinic overview from local records',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            _SyncChip(
              online: _online,
              pending: _pendingSync,
            ),
            const SizedBox(height: 16),
            if (_loading) const _DashboardPlaceholders() else ...[
              if (_openIncidents.isNotEmpty) ...[
                _EmergencyBanner(
                  incident: _openIncidents.first,
                  animalName: _animalName(_openIncidents.first.animalId),
                  onOpen: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EmergencyDetailsScreen(
                          incidentId: _openIncidents.first.id,
                        ),
                      ),
                    );
                    await _load();
                  },
                ),
                const SizedBox(height: 16),
              ],
              _StatGrid(
                animals: _animals.length,
                recovering: _recoveringCount,
                dueToday: _dueTodayCount,
                openIncidents: _openIncidents.length,
              ),
              const SizedBox(height: 16),
              const TemperatureReminder(interval: Duration(seconds: 60)),
              const SizedBox(height: 16),
              Text(
                "Today's tasks",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              if (_animals.isEmpty)
                const _EmptyState(
                  icon: Icons.pets_outlined,
                  title: 'No animals yet',
                  message: 'Add a patient to start today\'s medication, vaccine, and temperature tasks.',
                )
              else if (_tasks.isEmpty)
                const _EmptyState(
                  icon: Icons.task_alt,
                  title: 'No tasks due',
                  message: 'Care tasks will appear here from real animal records.',
                )
              else
                ..._tasks.take(8).map((task) => _TaskTile(task: task)),
              const SizedBox(height: 16),
              Text(
                'Quick actions',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ActionChipButton(
                    key: const Key('dashboard_add_animal'),
                    icon: Icons.add,
                    label: 'Add animal',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AnimalFormScreen(),
                        ),
                      );
                      await _load();
                    },
                  ),
                  _ActionChipButton(
                    icon: Icons.note_add_outlined,
                    label: 'Log care',
                    onTap: _openQuickLog,
                  ),
                  _ActionChipButton(
                    icon: Icons.pets_outlined,
                    label: 'Animals',
                    onTap: widget.onOpenAnimals,
                  ),
                  _ActionChipButton(
                    icon: Icons.warning_amber_outlined,
                    label: 'Alerts',
                    onTap: widget.onOpenAlerts,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _animalName(String animalId) {
    for (final animal in _animals) {
      if (animal.id == animalId) return animal.name;
    }
    return 'Unknown animal';
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.online, required this.pending});

  final bool online;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final color = online ? CareAlertColors.teal : CareAlertColors.due;
    final label = online
        ? (pending == 0 ? 'Online • records synced' : 'Online • $pending waiting to sync')
        : 'Offline • local records only';
    return Align(
      alignment: Alignment.centerLeft,
      child: Chip(
        avatar: Icon(
          online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
          size: 18,
          color: color,
        ),
        label: Text(label),
        side: BorderSide(color: color.withValues(alpha: 0.3)),
        backgroundColor: color.withValues(alpha: 0.08),
      ),
    );
  }
}

class _EmergencyBanner extends StatelessWidget {
  const _EmergencyBanner({
    required this.incident,
    required this.animalName,
    required this.onOpen,
  });

  final Incident incident;
  final String animalName;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: CareAlertColors.emergency,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.emergency, color: Colors.white, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Active emergency',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$animalName • ${incident.enclosure}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    Text(
                      incident.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({
    required this.animals,
    required this.recovering,
    required this.dueToday,
    required this.openIncidents,
  });

  final int animals;
  final int recovering;
  final int dueToday;
  final int openIncidents;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 520;
        return GridView.count(
          crossAxisCount: wide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: wide ? 1.35 : 1.45,
          children: [
            _StatTile(
              key: const Key('stat_animals'),
              label: 'Animals',
              value: '$animals',
              icon: Icons.pets,
              color: CareAlertColors.teal,
            ),
            _StatTile(
              key: const Key('stat_recovering'),
              label: 'Under recovery',
              value: '$recovering',
              icon: Icons.healing,
              color: CareAlertColors.tealDark,
            ),
            _StatTile(
              key: const Key('stat_due'),
              label: 'Due today',
              value: '$dueToday',
              icon: Icons.schedule,
              color: CareAlertColors.due,
            ),
            _StatTile(
              key: const Key('stat_incidents'),
              label: 'Open incidents',
              value: '$openIncidents',
              icon: Icons.emergency_outlined,
              color: CareAlertColors.emergency,
            ),
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const Spacer(),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task});

  final DashboardTask task;

  @override
  Widget build(BuildContext context) {
    final color = task.due ? CareAlertColors.due : CareAlertColors.stable;
    final icon = switch (task.type) {
      'medication' => Icons.medication_outlined,
      'vaccination' => Icons.vaccines_outlined,
      _ => Icons.thermostat,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          minVerticalPadding: 12,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(icon, color: color),
          ),
          title: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${task.animal.species} • ${task.animal.enclosure}'),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              task.due ? 'Due' : 'Done',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FilledButton.tonalIcon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _DashboardPlaceholders extends StatelessWidget {
  const _DashboardPlaceholders();

  @override
  Widget build(BuildContext context) {
    Widget block(double height) {
      return Container(
        height: height,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
      );
    }

    return Column(
      children: [
        block(88),
        Row(
          children: [
            Expanded(child: block(96)),
            const SizedBox(width: 8),
            Expanded(child: block(96)),
          ],
        ),
        block(72),
        block(72),
      ],
    );
  }
}
