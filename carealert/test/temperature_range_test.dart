import 'package:carealert/models/models.dart';
import 'package:carealert/services/session_service.dart';
import 'package:carealert/services/settings_service.dart';
import 'package:carealert/widgets/temperature_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normal temperature range is stored outside SQLite', () async {
    final settings = SettingsService(MemorySessionStore());
    expect(await settings.tempMin(), 38.0);
    expect(await settings.tempMax(), 39.5);

    await settings.saveTempRange(min: 37.8, max: 39.2);
    expect(await settings.tempMin(), 37.8);
    expect(await settings.tempMax(), 39.2);
    expect(settings.isOutsideNormal(40.1, 37.8, 39.2), isTrue);
    expect(settings.isOutsideNormal(38.5, 37.8, 39.2), isFalse);
  });

  testWidgets('temperature chart warns about readings outside the normal range', (tester) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemperatureChart(
            normalMin: 38.0,
            normalMax: 39.5,
            logs: [
              CareLog(
                id: '1',
                animalId: 'a',
                staffId: 's',
                logType: 'temperature',
                details: 'Morning',
                temperatureC: 38.4,
                recordedAt: now,
                updatedAt: now,
              ),
              CareLog(
                id: '2',
                animalId: 'a',
                staffId: 's',
                logType: 'temperature',
                details: 'Evening',
                temperatureC: 40.6,
                recordedAt: now,
                updatedAt: now,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('temp_range_warning')), findsOneWidget);
    expect(find.textContaining('outside the normal range'), findsOneWidget);
  });
}
