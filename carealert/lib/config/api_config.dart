/// Backend address and API key. Pass the key at build time:
/// flutter run --dart-define-from-file=.env
class ApiConfig {
  static const backendUrl = String.fromEnvironment(
    'CARE_ALERT_BACKEND_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const apiKey = String.fromEnvironment('CARE_ALERT_API_KEY');

  static Map<String, String> headers({Map<String, String>? extra}) {
    return {
      'Content-Type': 'application/json',
      if (apiKey.isNotEmpty) 'X-API-Key': apiKey,
      ...?extra,
    };
  }
}
