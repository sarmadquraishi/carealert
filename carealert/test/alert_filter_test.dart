import 'package:carealert/models/models.dart';
import 'package:carealert/utils/alert_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.now().toUtc().toIso8601String();
  final milo = Animal(
    id: 'a1',
    name: 'Milo',
    species: 'Dog',
    breed: 'Mix',
    enclosure: 'A1',
    status: 'healthy',
    updatedAt: now,
  );
  final luna = Animal(
    id: 'a2',
    name: 'Luna',
    species: 'Cat',
    breed: 'Local',
    enclosure: 'B2',
    status: 'recovering',
    updatedAt: now,
  );
  final incidents = [
    Incident(
      id: 'i1',
      animalId: 'a1',
      enclosure: 'A1',
      detectedAt: now,
      description: 'High temperature',
      eventKey: 'e1',
      updatedAt: now,
    ),
    Incident(
      id: 'i2',
      animalId: 'a2',
      enclosure: 'B2',
      detectedAt: now,
      description: 'Missed meal',
      severity: 'medium',
      status: 'acknowledged',
      eventKey: 'e2',
      updatedAt: now,
      acknowledged: 1,
    ),
  ];
  final animals = {'a1': milo, 'a2': luna};

  test('alerts can be searched by animal name and filtered by status', () {
    final search = filterAlerts(
      incidents: incidents,
      animals: animals,
      query: 'milo',
      statusFilter: 'all',
      severityFilter: 'all',
    );
    expect(search, hasLength(1));
    expect(search.single.id, 'i1');

    final open = filterAlerts(
      incidents: incidents,
      animals: animals,
      query: '',
      statusFilter: 'open',
      severityFilter: 'all',
    );
    expect(open.single.id, 'i1');

    final acknowledged = filterAlerts(
      incidents: incidents,
      animals: animals,
      query: '',
      statusFilter: 'acknowledged',
      severityFilter: 'all',
    );
    expect(acknowledged.single.id, 'i2');
  });
}
