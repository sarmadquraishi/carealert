import 'package:carealert/models/models.dart';
import 'package:carealert/services/clinic_actions.dart';
import 'package:carealert/utils/access_control.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const uuid = Uuid();

  Staff staff({required String id, required String role, required String now}) {
    return Staff(
      id: id,
      username: role,
      passwordHash: 'hash',
      salt: 'salt',
      fullName: role == 'vet' ? 'Dr Vet' : 'Nurse One',
      role: role,
      updatedAt: now,
    );
  }

  test('only veterinarians may delete animals, delete care logs, and acknowledge alerts', () {
    final now = DateTime.now().toUtc().toIso8601String();
    final vet = staff(id: 'vet-1', role: 'vet', now: now);
    final nurse = staff(id: 'nurse-1', role: 'nurse', now: now);

    expect(AccessControl.canDeleteAnimals(vet), isTrue);
    expect(AccessControl.canDeleteCareLogs(vet), isTrue);
    expect(AccessControl.canAcknowledgeAlerts(vet), isTrue);

    expect(AccessControl.canDeleteAnimals(nurse), isFalse);
    expect(AccessControl.canDeleteCareLogs(nurse), isFalse);
    expect(AccessControl.canAcknowledgeAlerts(nurse), isFalse);
  });

  test('nurses can add and edit, but clinic actions reject nurse deletes and acknowledgements', () async {
    final db = await openTestDatabase();
    final clinic = ClinicActions(db);
    final now = db.nowIso();
    final vet = staff(id: uuid.v4(), role: 'vet', now: now);
    final nurse = staff(id: uuid.v4(), role: 'nurse', now: now);
    await db.insertStaff(vet);
    await db.insertStaff(nurse);

    final animalId = uuid.v4();
    await db.insertAnimal(
      Animal(
        id: animalId,
        name: 'Milo',
        species: 'Dog',
        breed: 'Mix',
        enclosure: 'A1',
        status: 'healthy',
        updatedAt: now,
      ),
    );

    final logId = uuid.v4();
    await db.insertCareLog(
      CareLog(
        id: logId,
        animalId: animalId,
        staffId: nurse.id,
        logType: 'medication',
        details: 'Nurse added this log',
        recordedAt: now,
        updatedAt: now,
      ),
    );
    await db.updateCareLog(
      CareLog(
        id: logId,
        animalId: animalId,
        staffId: nurse.id,
        logType: 'medication',
        details: 'Nurse edited this log',
        recordedAt: now,
        updatedAt: db.nowIso(),
        version: 2,
      ),
    );
    expect((await db.getCareLog(logId))!.details, 'Nurse edited this log');

    await db.updateAnimal(
      Animal(
        id: animalId,
        name: 'Milo',
        species: 'Dog',
        breed: 'Mix',
        enclosure: 'A2',
        status: 'recovering',
        updatedAt: db.nowIso(),
        version: 2,
      ),
    );
    expect((await db.getAnimal(animalId))!.enclosure, 'A2');

    final incidentId = uuid.v4();
    await db.insertIncident(
      Incident(
        id: incidentId,
        animalId: animalId,
        enclosure: 'A2',
        detectedAt: now,
        description: 'Fever',
        eventKey: 'evt-role',
        updatedAt: now,
      ),
    );

    expect(
      () => clinic.deleteCareLog(nurse, logId),
      throwsA(isA<AccessDeniedException>()),
    );
    expect(
      () => clinic.deleteAnimal(nurse, animalId),
      throwsA(isA<AccessDeniedException>()),
    );
    expect(
      () => clinic.acknowledgeAlert(nurse, incidentId),
      throwsA(isA<AccessDeniedException>()),
    );

    expect(await db.getCareLog(logId), isNotNull);
    expect(await db.getAnimal(animalId), isNotNull);
    expect((await db.getIncident(incidentId))!.acknowledged, 0);

    await clinic.acknowledgeAlert(vet, incidentId);
    await clinic.deleteCareLog(vet, logId);
    await clinic.deleteAnimal(vet, animalId);

    expect((await db.getIncident(incidentId))!.acknowledged, 1);
    expect(await db.getCareLog(logId), isNull);
    expect(await db.getAnimal(animalId), isNull);

    await db.close();
  });
}
