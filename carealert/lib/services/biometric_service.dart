import 'package:local_auth/local_auth.dart';

abstract class BiometricAuthenticator {
  Future<bool> canCheck();
  Future<bool> authenticate();
}

class DeviceBiometricAuthenticator implements BiometricAuthenticator {
  DeviceBiometricAuthenticator({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> canCheck() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      final enrolled = await _auth.getAvailableBiometrics();
      return supported && canCheck && enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Unlock CareAlert with your fingerprint',
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }
}

class FakeBiometricAuthenticator implements BiometricAuthenticator {
  FakeBiometricAuthenticator({
    this.available = true,
    this.success = true,
  });

  bool available;
  bool success;
  int attempts = 0;

  @override
  Future<bool> canCheck() async => available;

  @override
  Future<bool> authenticate() async {
    attempts += 1;
    return success;
  }
}

/// Saved sessions stay locked until fingerprint unlock succeeds.
class BiometricGate {
  static Future<bool> shouldLock({
    required bool hasSession,
    required bool enabled,
    required BiometricAuthenticator authenticator,
  }) async {
    if (!hasSession || !enabled) return false;
    return authenticator.canCheck();
  }
}
