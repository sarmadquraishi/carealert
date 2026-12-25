import 'package:carealert/services/auth_service.dart';
import 'package:carealert/services/session_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('login locks for 5 minutes after 5 wrong passwords and keeps the count in secure storage', () async {
    final db = await openTestDatabase();
    final store = MemorySessionStore();
    final session = SessionService(store);
    var now = DateTime.utc(2026, 12, 25, 12);
    final auth = AuthService(db: db, session: session, clock: () => now);

    final registered = await auth.register(
      username: 'lockvet',
      password: 'clinic12',
      fullName: 'Lock Vet',
      role: 'vet',
    );
    expect(registered.ok, isTrue);
    await auth.logout();

    for (var i = 1; i <= 4; i++) {
      final failed = await auth.login(username: 'lockvet', password: 'wrong$i');
      expect(failed.ok, isFalse);
      expect(await session.loginFailCount(), i);
    }

    final fifth = await auth.login(username: 'lockvet', password: 'wrong5');
    expect(fifth.ok, isFalse);
    expect(fifth.message, contains('locked for 5 minutes'));
    expect(await session.loginFailCount(), 5);
    expect(await session.loginLockUntil(), isNotNull);

    final blocked = await auth.login(username: 'lockvet', password: 'clinic12');
    expect(blocked.ok, isFalse);
    expect(blocked.message, contains('Too many failed attempts'));

    now = now.add(const Duration(minutes: 4, seconds: 59));
    final stillLocked = await auth.login(username: 'lockvet', password: 'clinic12');
    expect(stillLocked.ok, isFalse);

    now = now.add(const Duration(seconds: 2));
    final unlocked = await auth.login(username: 'lockvet', password: 'clinic12');
    expect(unlocked.ok, isTrue);
    expect(await session.loginFailCount(), 0);

    await db.close();
  });
}
