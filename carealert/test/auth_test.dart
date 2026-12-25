import 'package:carealert/services/auth_service.dart';
import 'package:carealert/services/password_hasher.dart';
import 'package:carealert/services/session_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PBKDF2 hash is salted and never stores the plain password', () async {
    final first = await PasswordHasher.hashPassword('secret1');
    final second = await PasswordHasher.hashPassword('secret1');

    expect(first.hash.contains('secret1'), isFalse);
    expect(first.salt, isNot(equals(second.salt)));
    expect(first.hash, isNot(equals(second.hash)));
    expect(
      await PasswordHasher.verify(
        password: 'secret1',
        salt: first.salt,
        expectedHash: first.hash,
      ),
      isTrue,
    );
    expect(
      await PasswordHasher.verify(
        password: 'wrong',
        salt: first.salt,
        expectedHash: first.hash,
      ),
      isFalse,
    );
  });

  test('register and login work offline against SQLite', () async {
    final db = await openTestDatabase();
    final session = SessionService(MemorySessionStore());
    final auth = AuthService(db: db, session: session);

    final registered = await auth.register(
      username: 'sarmad',
      password: 'clinic12',
      fullName: 'Sarmad Vet',
      role: 'vet',
    );
    expect(registered.ok, isTrue);
    expect(await session.isLoggedIn(), isTrue);

    final stored = await db.findStaffByUsername('sarmad');
    expect(stored, isNotNull);
    expect(stored!.passwordHash, isNot(equals('clinic12')));
    expect(stored.salt, isNotEmpty);

    await auth.logout();
    expect(await session.isLoggedIn(), isFalse);

    final bad = await auth.login(username: 'sarmad', password: 'nope12');
    expect(bad.ok, isFalse);

    final good = await auth.login(username: 'sarmad', password: 'clinic12');
    expect(good.ok, isTrue);
    expect(await session.currentUsername(), 'sarmad');

    await db.close();
  });
}
