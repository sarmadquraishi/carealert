import 'package:carealert/utils/local_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UTC timestamps are shown as local clinic dates', () {
    const utc = '2026-12-22T10:00:00.000Z';
    final formatted = formatLocalDateTime(utc);
    final local = DateTime.parse(utc).toLocal();
    final expected =
        '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    expect(formatted, expected);
    expect(formatted.contains('T'), isFalse);
    expect(formatted.contains('Z'), isFalse);
  });
}
