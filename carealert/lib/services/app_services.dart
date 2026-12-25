import '../config/api_config.dart';
import '../db/database_helper.dart';
import 'auth_service.dart';
import 'clinic_actions.dart';
import 'notification_service.dart';
import 'session_service.dart';
import 'settings_service.dart';
import 'sync_service.dart';

/// Holds the services used by the screens. Tests can replace these.
class AppServices {
  static late DatabaseHelper db;
  static late SessionService session;
  static late SettingsService settings;
  static late AuthService auth;
  static late ClinicActions clinic;
  static late SyncService sync;
  static late NotificationService notifications;

  static bool ready = false;

  static Future<void> init({
    DatabaseHelper? database,
    SessionStore? sessionStore,
    String backendUrl = ApiConfig.backendUrl,
    bool enableNotifications = true,
    bool enableSync = true,
  }) async {
    db = database ?? DatabaseHelper();
    await db.database;
    final store = sessionStore ?? SecureSessionStore();
    session = SessionService(store);
    settings = SettingsService(store);
    auth = AuthService(db: db, session: session);
    clinic = ClinicActions(db);
    sync = SyncService(db: db, backendUrl: backendUrl);
    notifications = NotificationService(db: db, backendUrl: backendUrl);
    if (enableSync) {
      await sync.start();
    }
    if (enableNotifications) {
      try {
        await notifications.init();
      } catch (error) {
        notifications.statusMessage =
            'Notifications could not start on this device: $error';
      }
    }
    ready = true;
  }
}
