import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/carealert_theme.dart';

/// Draws a simple temperature trend from real care-log readings.
class TemperatureChart extends StatelessWidget {
  const TemperatureChart({
    super.key,
    required this.logs,
    this.normalMin = 38.0,
    this.normalMax = 39.5,
  });

  final List<CareLog> logs;
  final double normalMin;
  final double normalMax;

  List<CareLog> get _points {
    return logs
        .where((log) => log.logType == 'temperature' && log.temperatureC != null)
        .toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  }

  List<CareLog> get outOfRange {
    return _points
        .where(
          (log) =>
              log.temperatureC! < normalMin || log.temperatureC! > normalMax,
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final points = _points;

    if (points.isEmpty) {
      return const SizedBox(
        height: 140,
        child: Center(child: Text('No temperature readings yet.')),
      );
    }

    final warnings = outOfRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (warnings.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              key: const Key('temp_range_warning'),
              '${warnings.length} reading(s) outside the normal range of $normalMin–$normalMax C.',
              style: const TextStyle(
                color: CareAlertColors.emergency,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        SizedBox(
          height: 160,
          child: CustomPaint(
            painter: _TemperaturePainter(
              values: points.map((log) => log.temperatureC!).toList(),
              normalMin: normalMin,
              normalMax: normalMax,
              lineColor: CareAlertColors.teal,
              fillColor: CareAlertColors.teal.withValues(alpha: 0.12),
              alertColor: CareAlertColors.emergency,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}

class _TemperaturePainter extends CustomPainter {
  _TemperaturePainter({
    required this.values,
    required this.normalMin,
    required this.normalMax,
    required this.lineColor,
    required this.fillColor,
    required this.alertColor,
  });

  final List<double> values;
  final double normalMin;
  final double normalMax;
  final Color lineColor;
  final Color fillColor;
  final Color alertColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final minV = values.reduce((a, b) => a < b ? a : b) - 0.4;
    final maxV = values.reduce((a, b) => a > b ? a : b) + 0.4;
    final span = (maxV - minV).clamp(0.8, 20);
    final dx = values.length == 1 ? 0.0 : size.width / (values.length - 1);

    Offset pointFor(int index) {
      final x = values.length == 1 ? size.width / 2 : dx * index;
      final y = size.height - ((values[index] - minV) / span) * size.height;
      return Offset(x, y);
    }

    final path = Path()..moveTo(pointFor(0).dx, pointFor(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pointFor(i).dx, pointFor(i).dy);
    }

    final fill = Path.from(path)
      ..lineTo(pointFor(values.length - 1).dx, size.height)
      ..lineTo(pointFor(0).dx, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < values.length; i++) {
      final outside = values[i] < normalMin || values[i] > normalMax;
      canvas.drawCircle(
        pointFor(i),
        4,
        Paint()..color = outside ? alertColor : lineColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TemperaturePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.normalMin != normalMin ||
        oldDelegate.normalMax != normalMax;
  }
}
