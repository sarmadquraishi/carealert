import 'package:carealert/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('creates tables with UUID keys, foreign keys, and sync columns', () async {
    final db = await openTestDatabase();
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    );
    final names = tables.map((row) => row['name']).toSet();
    expect(
      names.containsAll([
        'staff',
        'animals',
        'care_logs',
        'incidents',
        'animal_assignments',
        'sync_queue',
      ]),
      isTrue,
    );

    final fk = await db.rawQuery('PRAGMA foreign_keys');
    expect(fk.first['foreign_keys'], 1);

    final animalCols = await db.rawQuery('PRAGMA table_info(animals)');
    final colNames = animalCols.map((row) => row['name']).toSet();
    expect(colNames.containsAll(['id', 'updated_at', 'version', 'is_deleted']), isTrue);

    final incidentCols = await db.rawQuery('PRAGMA table_info(incidents)');
    final incidentNames = incidentCols.map((row) => row['name']).toSet();
    expect(incidentNames.containsAll(['acknowledged', 'acknowledged_at']), isTrue);

    await db.close();
  });

  test('soft-deletes an animal and its care logs, but keeps incidents', () async {
    final db = await openTestDatabase();
    const uuid = Uuid();
    final now = DateTime.now().toUtc().toIso8601String();
    final staffId = uuid.v4();
    final animalId = uuid.v4();

    await db.insertStaff(
      Staff(
        id: staffId,
        username: 'vet1',
        passwordHash: 'hash',
        salt: 'salt',
        fullName: 'Dr Vet',
        role: 'vet',
        updatedAt: now,
      ),
    );
    await db.insertAnimal(
      Animal(
        id: animalId,
        name: 'Milo',
        species: 'Dog',
        breed: 'Mix',
        enclosure: 'Kennel A',
        status: 'recovering',
        updatedAt: now,
      ),
    );
    await db.insertCareLog(
      CareLog(
        id: uuid.v4(),
        animalId: animalId,
        staffId: staffId,
        logType: 'temperature',
        details: 'Morning check',
        temperatureC: 38.5,
        recordedAt: now,
        updatedAt: now,
      ),
    );
    await db.insertIncident(
      Incident(
        id: uuid.v4(),
        animalId: animalId,
        enclosure: 'Kennel A',
        detectedAt: now,
        description: 'High temperature',
        eventKey: 'evt-1',
        updatedAt: now,
      ),
    );

    await db.softDeleteAnimal(animalId);

    expect(await db.getAnimals(), isEmpty);
    expect(await db.getCareLogs(animalId), isEmpty);
    expect(await db.getIncidentsForAnimal(animalId), hasLength(1));

    final deletedAnimal = await db.getAnimal(animalId, includeDeleted: true);
    expect(deletedAnimal!.isDeleted, 1);

    await db.close();
  });

  test('rejects a care log for a missing animal because of the foreign key', () async {
    final db = await openTestDatabase();
    final now = DateTime.now().toUtc().toIso8601String();
    expect(
      () => db.insertCareLog(
        CareLog(
          id: const Uuid().v4(),
          animalId: 'missing-animal',
          staffId: 'missing-staff',
          logType: 'medication',
          details: 'Dose',
          recordedAt: now,
          updatedAt: now,
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );
    await db.close();
  });
}
