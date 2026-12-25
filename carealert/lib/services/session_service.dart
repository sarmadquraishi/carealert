import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Session id is kept in secure storage, not in plain SharedPreferences.
abstract class SessionStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class MemorySessionStore implements SessionStore {
  final Map<String, String> _data = {};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

class SessionService {
  SessionService(this._store);

  static const staffIdKey = 'staff_id';
  static const usernameKey = 'username';
  static const failCountKey = 'login_fail_count';
  static const lockUntilKey = 'login_lock_until';

  final SessionStore _store;

  Future<void> saveSession({
    required String staffId,
    required String username,
  }) async {
    await _store.write(staffIdKey, staffId);
    await _store.write(usernameKey, username);
  }

  Future<String?> currentStaffId() => _store.read(staffIdKey);

  Future<String?> currentUsername() => _store.read(usernameKey);

  Future<bool> isLoggedIn() async => (await currentStaffId()) != null;

  Future<void> clear() async {
    await _store.delete(staffIdKey);
    await _store.delete(usernameKey);
  }

  Future<int> loginFailCount() async {
    final raw = await _store.read(failCountKey);
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<void> setLoginFailCount(int count) async {
    await _store.write(failCountKey, '$count');
  }

  Future<DateTime?> loginLockUntil() async {
    final raw = await _store.read(lockUntilKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setLoginLockUntil(DateTime until) async {
    await _store.write(lockUntilKey, until.toUtc().toIso8601String());
  }

  Future<void> clearLoginLock() async {
    await _store.delete(failCountKey);
    await _store.delete(lockUntilKey);
  }
}
