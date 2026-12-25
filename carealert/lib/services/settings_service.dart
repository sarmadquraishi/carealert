import 'session_service.dart';

/// Clinic preferences kept in secure storage, not in SQLite.
class SettingsService {
  SettingsService(this._store);

  static const tempMinKey = 'temp_normal_min';
  static const tempMaxKey = 'temp_normal_max';
  static const darkModeKey = 'dark_mode';
  static const biometricKey = 'biometric_unlock';

  static const defaultTempMin = 38.0;
  static const defaultTempMax = 39.5;

  final SessionStore _store;

  Future<double> tempMin() async {
    return double.tryParse(await _store.read(tempMinKey) ?? '') ?? defaultTempMin;
  }

  Future<double> tempMax() async {
    return double.tryParse(await _store.read(tempMaxKey) ?? '') ?? defaultTempMax;
  }

  Future<void> saveTempRange({required double min, required double max}) async {
    await _store.write(tempMinKey, min.toString());
    await _store.write(tempMaxKey, max.toString());
  }

  bool isOutsideNormal(double value, double min, double max) {
    return value < min || value > max;
  }

  Future<bool> darkModeEnabled() async {
    return (await _store.read(darkModeKey)) == '1';
  }

  Future<void> setDarkMode(bool enabled) async {
    await _store.write(darkModeKey, enabled ? '1' : '0');
  }

  Future<bool> biometricUnlockEnabled() async {
    final raw = await _store.read(biometricKey);
    return raw != '0';
  }

  Future<void> setBiometricUnlock(bool enabled) async {
    await _store.write(biometricKey, enabled ? '1' : '0');
  }
}
