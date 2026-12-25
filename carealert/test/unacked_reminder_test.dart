import 'package:carealert/models/models.dart';
import 'package:carealert/utils/unacked_reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Incident incident({
    required String detectedAt,
    int acknowledged = 0,
  }) {
    return Incident(
      id: 'inc-1',
      animalId: 'a1',
      enclosure: 'A1',
      detectedAt: detectedAt,
      description: 'Fever',
      eventKey: 'e1',
      updatedAt: detectedAt,
      acknowledged: acknowledged,
    );
  }

  test('unacknowledged emergencies become due after 5 minutes', () {
    final detected = DateTime.utc(2026, 12, 25, 12);
    final open = incident(detectedAt: detected.toIso8601String());
    expect(
      UnackedReminder.isDue(open, detected.add(const Duration(minutes: 4, seconds: 59))),
      isFalse,
    );
    expect(
      UnackedReminder.isDue(open, detected.add(const Duration(minutes: 5))),
      isTrue,
    );
    expect(
      UnackedReminder.timeUntilDue(open, detected.add(const Duration(minutes: 2))),
      const Duration(minutes: 3),
    );
  });

  test('acknowledged emergencies do not need another reminder', () {
    final detected = DateTime.utc(2026, 12, 25, 12);
    final acked = incident(
      detectedAt: detected.toIso8601String(),
      acknowledged: 1,
    );
    expect(
      UnackedReminder.isDue(acked, detected.add(const Duration(minutes: 10))),
      isFalse,
    );
  });
}
