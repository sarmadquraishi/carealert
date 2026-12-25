import '../models/models.dart';

/// Role checks used by clinic screens and tests.
/// Veterinarians can delete records and acknowledge alerts.
/// Other roles can view, add, and edit.
class AccessControl {
  static bool isVeterinarian(Staff? staff) =>
      staff != null && staff.role.trim().toLowerCase() == 'vet';

  static bool canDeleteAnimals(Staff? staff) => isVeterinarian(staff);

  static bool canDeleteCareLogs(Staff? staff) => isVeterinarian(staff);

  static bool canAcknowledgeAlerts(Staff? staff) => isVeterinarian(staff);
}
