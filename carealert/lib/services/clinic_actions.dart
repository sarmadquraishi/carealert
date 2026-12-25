import '../db/database_helper.dart';
import '../models/models.dart';
import '../utils/access_control.dart';

class AccessDeniedException implements Exception {
  AccessDeniedException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Clinic writes that must follow role rules.
class ClinicActions {
  ClinicActions(this.db);

  final DatabaseHelper db;

  Future<void> deleteAnimal(Staff staff, String animalId) async {
    if (!AccessControl.canDeleteAnimals(staff)) {
      throw AccessDeniedException(
        'Only veterinarians can delete animals.',
      );
    }
    await db.softDeleteAnimal(animalId);
  }

  Future<void> deleteCareLog(Staff staff, String logId) async {
    if (!AccessControl.canDeleteCareLogs(staff)) {
      throw AccessDeniedException(
        'Only veterinarians can delete care logs.',
      );
    }
    await db.softDeleteCareLog(logId);
  }

  Future<void> acknowledgeAlert(Staff staff, String incidentId) async {
    if (!AccessControl.canAcknowledgeAlerts(staff)) {
      throw AccessDeniedException(
        'Only veterinarians can acknowledge alerts.',
      );
    }
    await db.acknowledgeIncident(incidentId);
  }
}
