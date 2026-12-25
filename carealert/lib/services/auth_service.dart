import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import 'password_hasher.dart';
import 'session_service.dart';

class AuthResult {
  final bool ok;
  final String message;
  final Staff? staff;

  AuthResult.success(this.staff)
      : ok = true,
        message = 'OK';

  AuthResult.fail(this.message)
      : ok = false,
        staff = null;
}

/// Local register and login. Works fully offline.
class AuthService {
  AuthService({
    required this.db,
    required this.session,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  static const maxFailedLogins = 5;
  static const lockDuration = Duration(minutes: 5);

  final DatabaseHelper db;
  final SessionService session;
  final DateTime Function() clock;
  final _uuid = const Uuid();

  Future<AuthResult> register({
    required String username,
    required String password,
    required String fullName,
    required String role,
  }) async {
    final cleanUser = username.trim().toLowerCase();
    if (cleanUser.length < 3) {
      return AuthResult.fail('Username must be at least 3 characters');
    }
    if (password.length < 8) {
      return AuthResult.fail('Password must be at least 8 characters');
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    if (!hasLetter || !hasNumber) {
      return AuthResult.fail('Password must include a letter and a number');
    }
    if (fullName.trim().isEmpty) {
      return AuthResult.fail('Full name is required');
    }
    if (cleanUser.length > 40) {
      return AuthResult.fail('Username must be 40 characters or fewer');
    }
    if (fullName.trim().length > 80) {
      return AuthResult.fail('Full name must be 80 characters or fewer');
    }
    if (password.length > 72) {
      return AuthResult.fail('Password must be 72 characters or fewer');
    }

    final existing = await db.findStaffByUsername(cleanUser);
    if (existing != null) {
      return AuthResult.fail('That username is already registered');
    }

    final hashed = await PasswordHasher.hashPassword(password);
    final staff = Staff(
      id: _uuid.v4(),
      username: cleanUser,
      passwordHash: hashed.hash,
      salt: hashed.salt,
      fullName: fullName.trim(),
      role: role,
      updatedAt: db.nowIso(),
    );
    await db.insertStaff(staff);
    await session.saveSession(staffId: staff.id, username: staff.username);
    return AuthResult.success(staff);
  }

  Future<String?> lockMessage() async {
    final until = await session.loginLockUntil();
    if (until == null) return null;
    final now = clock().toUtc();
    if (!now.isBefore(until.toUtc())) {
      await session.clearLoginLock();
      return null;
    }
    final remaining = until.toUtc().difference(now);
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    if (minutes > 0) {
      return 'Too many failed attempts. Try again in $minutes min $seconds sec.';
    }
    return 'Too many failed attempts. Try again in $seconds sec.';
  }

  Future<AuthResult> login({
    required String username,
    required String password,
  }) async {
    final locked = await lockMessage();
    if (locked != null) {
      return AuthResult.fail(locked);
    }

    final staff = await db.findStaffByUsername(username.trim().toLowerCase());
    final matches = staff != null &&
        await PasswordHasher.verify(
          password: password,
          salt: staff.salt,
          expectedHash: staff.passwordHash,
        );
    if (!matches) {
      return _recordFailedLogin();
    }
    await session.clearLoginLock();
    await session.saveSession(staffId: staff.id, username: staff.username);
    return AuthResult.success(staff);
  }

  Future<AuthResult> _recordFailedLogin() async {
    final next = (await session.loginFailCount()) + 1;
    await session.setLoginFailCount(next);
    if (next >= maxFailedLogins) {
      await session.setLoginLockUntil(clock().toUtc().add(lockDuration));
      return AuthResult.fail(
        'Too many failed attempts. Login is locked for 5 minutes.',
      );
    }
    final left = maxFailedLogins - next;
    return AuthResult.fail(
      'Invalid username or password. $left attempt(s) left.',
    );
  }

  Future<Staff?> currentStaff() async {
    final id = await session.currentStaffId();
    if (id == null) return null;
    return db.findStaffById(id);
  }

  Future<void> logout() async {
    await session.clear();
  }
}
