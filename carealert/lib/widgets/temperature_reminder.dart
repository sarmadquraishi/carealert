import 'dart:async';

import 'package:flutter/material.dart';

/// Shows a repeating temperature-check reminder.
/// The timer is cancelled in dispose() so it does not keep running
/// after the user leaves the screen.
class TemperatureReminder extends StatefulWidget {
  const TemperatureReminder({
    super.key,
    this.interval = const Duration(minutes: 2),
    this.onReminder,
  });

  final Duration interval;
  final VoidCallback? onReminder;

  @override
  State<TemperatureReminder> createState() => TemperatureReminderState();
}

class TemperatureReminderState extends State<TemperatureReminder> {
  Timer? _timer;
  int _ticks = 0;
  bool get isTimerActive => _timer?.isActive ?? false;
  int get ticks => _ticks;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted) return;
      setState(() => _ticks++);
      widget.onReminder?.call();
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Time for a temperature check')),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(Icons.thermostat, color: scheme.primary),
        title: const Text('Temperature reminder is on'),
        subtitle: Text(
          _ticks == 0
              ? 'You will be reminded every ${widget.interval.inSeconds} seconds'
              : 'Reminders shown: $_ticks',
        ),
      ),
    );
  }
}
