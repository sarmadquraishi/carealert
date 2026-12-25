import '../models/models.dart';

List<Incident> filterAlerts({
  required List<Incident> incidents,
  required Map<String, Animal> animals,
  required String query,
  required String statusFilter,
  required String severityFilter,
}) {
  final needle = query.trim().toLowerCase();
  return incidents.where((incident) {
    final animalName = animals[incident.animalId]?.name ?? '';
    final haystack =
        '${incident.description} $animalName ${incident.enclosure} ${incident.severity} ${incident.status}'
            .toLowerCase();
    final matchesQuery = needle.isEmpty || haystack.contains(needle);
    final matchesStatus = switch (statusFilter) {
      'open' => incident.acknowledged == 0,
      'acknowledged' => incident.acknowledged == 1,
      _ => true,
    };
    final matchesSeverity =
        severityFilter == 'all' || incident.severity == severityFilter;
    return matchesQuery && matchesStatus && matchesSeverity;
  }).toList();
}
