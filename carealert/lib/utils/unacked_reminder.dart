import '../models/models.dart';

class UnackedReminder {
  static const delay = Duration(minutes: 5);

  static bool isDue(Incident incident, DateTime now) {
    if (incident.acknowledged == 1 || incident.isDeleted == 1) return false;
    final detected = DateTime.tryParse(incident.detectedAt);
    if (detected == null) return false;
    return now.toUtc().difference(detected.toUtc()) >= delay;
  }

  static Duration timeUntilDue(Incident incident, DateTime now) {
    final detected = DateTime.tryParse(incident.detectedAt)?.toUtc() ?? now.toUtc();
    final dueAt = detected.add(delay);
    final remaining = dueAt.difference(now.toUtc());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  static int notificationId(String incidentId) =>
      incidentId.hashCode & 0x7fffffff;
}
