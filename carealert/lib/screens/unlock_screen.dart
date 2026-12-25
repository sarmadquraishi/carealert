import 'package:flutter/material.dart';

import '../services/biometric_service.dart';
import '../theme/carealert_theme.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({
    super.key,
    required this.authenticator,
    required this.onUnlocked,
    required this.onUsePassword,
  });

  final BiometricAuthenticator authenticator;
  final VoidCallback onUnlocked;
  final VoidCallback onUsePassword;

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await widget.authenticator.authenticate();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onUnlocked();
      return;
    }
    setState(() => _error = 'Fingerprint unlock failed. Try again or use your password.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 36,
                backgroundColor: CareAlertColors.teal,
                child: Icon(Icons.fingerprint, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 16),
              Text(
                'Unlock CareAlert',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'A saved session is on this phone. Confirm your fingerprint to continue.',
                textAlign: TextAlign.center,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: CareAlertColors.emergency)),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  key: const Key('fingerprint_unlock'),
                  onPressed: _busy ? null : _unlock,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(_busy ? 'Waiting...' : 'Unlock with fingerprint'),
                ),
              ),
              TextButton(
                key: const Key('unlock_use_password'),
                onPressed: widget.onUsePassword,
                child: const Text('Use password instead'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
