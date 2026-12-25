import 'package:carealert/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const uuid = Uuid();

  test('animal and care log CRUD works and delete is soft', () async {
    final db = await openTestDatabase();
    final now = db.nowIso();
    final staffId = uuid.v4();
    final animalId = uuid.v4();
    final logId = uuid.v4();

    await db.insertStaff(
      Staff(
        id: staffId,
        username: 'nurse1',
        passwordHash: 'hash',
        salt: 'salt',
        fullName: 'Nurse One',
        role: 'nurse',
        updatedAt: now,
      ),
    );

    await db.insertAnimal(
      Animal(
        id: animalId,
        name: 'Luna',
        species: 'Cat',
        breed: 'Local',
        enclosure: 'Ward 2',
        status: 'healthy',
        updatedAt: now,
      ),
    );
    expect((await db.getAnimals()).single.name, 'Luna');

    await db.updateAnimal(
      Animal(
        id: animalId,
        name: 'Luna',
        species: 'Cat',
        breed: 'Local',
        enclosure: 'Ward 3',
        status: 'recovering',
        updatedAt: db.nowIso(),
        version: 2,
      ),
    );
    expect((await db.getAnimal(animalId))!.enclosure, 'Ward 3');

    await db.insertCareLog(
      CareLog(
        id: logId,
        animalId: animalId,
        staffId: staffId,
        logType: 'medication',
        details: 'Antibiotic 1 tablet',
        recordedAt: now,
        updatedAt: now,
      ),
    );
    expect(await db.getCareLogs(animalId), hasLength(1));

    await db.updateCareLog(
      CareLog(
        id: logId,
        animalId: animalId,
        staffId: staffId,
        logType: 'recovery',
        details: 'Eating well',
        recordedAt: now,
        updatedAt: db.nowIso(),
        version: 2,
      ),
    );
    expect((await db.getCareLog(logId))!.logType, 'recovery');

    await db.softDeleteCareLog(logId);
    expect(await db.getCareLogs(animalId), isEmpty);

    await db.insertIncident(
      Incident(
        id: uuid.v4(),
        animalId: animalId,
        enclosure: 'Ward 3',
        detectedAt: now,
        description: 'Fever',
        eventKey: 'evt-luna',
        updatedAt: now,
      ),
    );
    final incidentId = (await db.getIncidentsForAnimal(animalId)).single.id;
    await db.acknowledgeIncident(incidentId);
    final acknowledged = await db.getIncident(incidentId);
    expect(acknowledged!.acknowledged, 1);
    expect(acknowledged.status, 'acknowledged');

    await db.softDeleteAnimal(animalId);
    expect(await db.getAnimals(), isEmpty);
    expect(await db.getIncidentsForAnimal(animalId), hasLength(1));

    final queued = await db.pendingSyncItems();
    expect(queued, isNotEmpty);

    await db.close();
  });
}
