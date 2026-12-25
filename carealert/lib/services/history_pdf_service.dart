import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../utils/animal_status.dart';
import '../utils/local_time.dart';

class HistoryPdfService {
  Future<Uint8List> buildPdf({
    required Animal animal,
    required List<CareLog> logs,
    required List<Incident> incidents,
    Map<String, String> staffNames = const {},
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'CareAlert history: ${animal.name}',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Species: ${animal.species}'),
          pw.Text('Breed: ${animal.breed}'),
          pw.Text('Enclosure: ${animal.enclosure}'),
          pw.Text('Status: ${displayAnimalStatus(animal.status)}'),
          if (animal.notes.isNotEmpty) pw.Text('Notes: ${animal.notes}'),
          pw.SizedBox(height: 16),
          pw.Text(
            'Care logs',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (logs.isEmpty)
            pw.Text('No care logs recorded.')
          else
            ...logs.map((log) {
              final staff = staffNames[log.staffId] ?? 'Staff';
              final temp = log.temperatureC == null ? '' : ' | ${log.temperatureC} C';
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                  '${formatLocalDateTime(log.recordedAt)} | ${log.logType}$temp | $staff\n${log.details}',
                ),
              );
            }),
          pw.SizedBox(height: 16),
          pw.Text(
            'Incidents',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (incidents.isEmpty)
            pw.Text('No incidents recorded.')
          else
            ...incidents.map(
              (incident) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                  '${formatLocalDateTime(incident.detectedAt)} | ${incident.enclosure} | ${incident.status}\n${incident.description}',
                ),
              ),
            ),
        ],
      ),
    );
    return doc.save();
  }

  Future<File> writeTempPdf(String animalName, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final safe = animalName.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final file = File(p.join(dir.path, 'carealert_$safe.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> shareAnimalHistory({
    required Animal animal,
    required List<CareLog> logs,
    required List<Incident> incidents,
    Map<String, String> staffNames = const {},
  }) async {
    final bytes = await buildPdf(
      animal: animal,
      logs: logs,
      incidents: incidents,
      staffNames: staffNames,
    );
    final file = await writeTempPdf(animal.name, bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'CareAlert history for ${animal.name}',
        text: 'Care history for ${animal.name}',
      ),
    );
  }
}
