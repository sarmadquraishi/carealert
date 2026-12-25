import 'dart:async';

import 'package:flutter/material.dart';

/// Logs the user out after a period with no taps, typing, or scrolling.
class IdleLogout extends StatefulWidget {
  const IdleLogout({
    super.key,
    required this.child,
    required this.onIdle,
    this.timeout = const Duration(minutes: 10),
  });

  final Widget child;
  final VoidCallback onIdle;
  final Duration timeout;

  @override
  State<IdleLogout> createState() => IdleLogoutState();
}

class IdleLogoutState extends State<IdleLogout> with WidgetsBindingObserver {
  Timer? _timer;
  DateTime _lastActivity = DateTime.now();
  bool _fired = false;

  bool get isTimerActive => _timer?.isActive ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restart();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final idleFor = DateTime.now().difference(_lastActivity);
      if (idleFor >= widget.timeout) {
        _fire();
      } else {
        _restart(widget.timeout - idleFor);
      }
    }
  }

  void bump() {
    if (_fired) return;
    _lastActivity = DateTime.now();
    _restart();
  }

  void _restart([Duration? delay]) {
    _timer?.cancel();
    _timer = Timer(delay ?? widget.timeout, _fire);
  }

  void _fire() {
    if (_fired || !mounted) return;
    _fired = true;
    _timer?.cancel();
    widget.onIdle();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => bump(),
      onPointerSignal: (_) => bump(),
      child: widget.child,
    );
  }
}
