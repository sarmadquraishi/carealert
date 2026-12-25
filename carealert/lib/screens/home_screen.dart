import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../widgets/clinic_widgets.dart';
import 'animal_detail_screen.dart';
import 'animal_form_screen.dart';
import 'emergency_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.staff,
    required this.onLogout,
    this.active = true,
  });

  final Staff staff;
  final VoidCallback onLogout;
  final bool active;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Animal> _animals = [];
  bool _loading = true;
  String _query = '';
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final animals = await AppServices.db.getAnimals();
    if (!mounted) return;
    setState(() {
      _animals = animals;
      _loading = false;
    });
  }

  List<Animal> get _visible {
    return _animals.where((animal) {
      final matchesFilter = _filter == 'all' || animal.status == _filter;
      final haystack =
          '${animal.name} ${animal.species} ${animal.enclosure}'.toLowerCase();
      return matchesFilter && haystack.contains(_query.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      appBar: AppBar(title: const Text('Animals')),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_animal'),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AnimalFormScreen()),
          );
          await _refresh();
        },
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          children: [
            TextField(
              key: const Key('animal_search'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search name, species, or enclosure',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                _FilterChip(
                  label: 'Stable',
                  selected: _filter == 'healthy',
                  onTap: () => setState(() => _filter = 'healthy'),
                ),
                _FilterChip(
                  label: 'Recovering',
                  selected: _filter == 'recovering',
                  onTap: () => setState(() => _filter = 'recovering'),
                ),
                _FilterChip(
                  label: 'Critical',
                  selected: _filter == 'critical',
                  onTap: () => setState(() => _filter = 'critical'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const LoadingCards()
            else if (_animals.isEmpty)
              const EmptyState(
                icon: Icons.pets_outlined,
                title: 'No animals yet',
                message: 'Tap + to add the first patient to this clinic.',
              )
            else if (visible.isEmpty)
              const EmptyState(
                icon: Icons.search_off,
                title: 'No matching animals',
                message: 'Try another search or status filter.',
              )
            else
              ...visible.map((animal) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      key: Key('animal_${animal.id}'),
                      minVerticalPadding: 12,
                      leading: SpeciesAvatar(species: animal.species),
                      title: Text(animal.name),
                      subtitle: Text('${animal.species} • ${animal.enclosure}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusBadge(status: animal.status),
                          IconButton(
                            tooltip: 'Open sample emergency page',
                            icon: const Icon(Icons.emergency),
                            onPressed: () async {
                              final incident = await AppServices.notifications
                                  .createLocalEmergency(
                                animalId: animal.id,
                                enclosure: animal.enclosure,
                              );
                              if (!context.mounted) return;
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EmergencyDetailsScreen(
                                    incidentId: incident.id,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AnimalDetailScreen(
                              animalId: animal.id,
                              staffId: widget.staff.id,
                            ),
                          ),
                        );
                        await _refresh();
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
