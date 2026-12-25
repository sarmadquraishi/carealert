import 'package:carealert/services/auth_service.dart';
import 'package:carealert/services/session_service.dart';
import 'package:carealert/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('new passwords need 8 characters with a letter and a number', () {
    expect(Validators.newPassword('clinic1'), 'Password must be at least 8 characters');
    expect(
      Validators.newPassword('clinicabc'),
      'Password must include a letter and a number',
    );
    expect(
      Validators.newPassword('12345678'),
      'Password must include a letter and a number',
    );
    expect(Validators.newPassword('clinic12'), isNull);
  });

  test('register rejects weak passwords and accepts a letter-and-number password', () async {
    final db = await openTestDatabase();
    final auth = AuthService(db: db, session: SessionService(MemorySessionStore()));

    final short = await auth.register(
      username: 'shortvet',
      password: 'clinic1',
      fullName: 'Short Vet',
      role: 'vet',
    );
    expect(short.ok, isFalse);

    final letters = await auth.register(
      username: 'lettervet',
      password: 'cliniconly',
      fullName: 'Letter Vet',
      role: 'vet',
    );
    expect(letters.ok, isFalse);

    final good = await auth.register(
      username: 'goodvet',
      password: 'clinic12',
      fullName: 'Good Vet',
      role: 'vet',
    );
    expect(good.ok, isTrue);

    await db.close();
  });
}
