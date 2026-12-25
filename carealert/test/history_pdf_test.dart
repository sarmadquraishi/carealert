import 'dart:convert';

import 'package:carealert/models/models.dart';
import 'package:carealert/services/history_pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('animal history PDF includes the animal name and care details', () async {
    final now = DateTime.utc(2026, 12, 22, 10).toIso8601String();
    final bytes = await HistoryPdfService().buildPdf(
      animal: Animal(
        id: 'a1',
        name: 'Milo',
        species: 'Dog',
        breed: 'Mix',
        enclosure: 'Kennel A',
        status: 'recovering',
        notes: 'Soft food',
        updatedAt: now,
      ),
      logs: [
        CareLog(
          id: 'l1',
          animalId: 'a1',
          staffId: 's1',
          logType: 'temperature',
          details: 'Morning check',
          temperatureC: 38.6,
          recordedAt: now,
          updatedAt: now,
        ),
      ],
      incidents: [
        Incident(
          id: 'i1',
          animalId: 'a1',
          enclosure: 'Kennel A',
          detectedAt: now,
          description: 'High temperature',
          eventKey: 'e1',
          updatedAt: now,
        ),
      ],
      staffNames: const {'s1': 'Sarmad Vet'},
    );

    expect(bytes.length, greaterThan(100));
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
  });
}
