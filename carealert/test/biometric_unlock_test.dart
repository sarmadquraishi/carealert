import 'package:carealert/services/biometric_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved session locks only when fingerprint unlock is available', () async {
    final ready = FakeBiometricAuthenticator(available: true);
    final missing = FakeBiometricAuthenticator(available: false);

    expect(
      await BiometricGate.shouldLock(
        hasSession: true,
        enabled: true,
        authenticator: ready,
      ),
      isTrue,
    );
    expect(
      await BiometricGate.shouldLock(
        hasSession: true,
        enabled: true,
        authenticator: missing,
      ),
      isFalse,
    );
    expect(
      await BiometricGate.shouldLock(
        hasSession: false,
        enabled: true,
        authenticator: ready,
      ),
      isFalse,
    );
  });

  test('fingerprint authenticator reports success or failure', () async {
    final ok = FakeBiometricAuthenticator(success: true);
    final bad = FakeBiometricAuthenticator(success: false);
    expect(await ok.authenticate(), isTrue);
    expect(await bad.authenticate(), isFalse);
    expect(ok.attempts, 1);
  });
}
