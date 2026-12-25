import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../config/api_config.dart';
import '../db/database_helper.dart';
import '../firebase_options.dart';
import '../models/models.dart';
import '../utils/unacked_reminder.dart';

/// Background FCM handler must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Firebase is optional until google-services.json is added.
  }
}

typedef NotificationTapHandler = void Function(String incidentId);

class NotificationService {
  NotificationService({
    required this.db,
    required this.backendUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final DatabaseHelper db;
  final String backendUrl;
  final http.Client _client;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool firebaseReady = false;
  bool localReady = false;
  bool permissionDenied = false;
  bool _permissionRequestInFlight = false;
  String statusMessage = '';
  NotificationTapHandler? onTap;
  String? pendingIncidentId;
  Future<String?> Function()? staffIdLookup;

  static const channelId = 'carealert_emergency';

  Future<void> init() async {
    tzdata.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(
      settings: const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _handleTap(payload);
        }
      },
    );
    localReady = true;
    await remindOverdueIncidents();

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseReady = true;
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _setupFirebaseListeners();
    } catch (error) {
      firebaseReady = false;
      statusMessage =
          'Firebase is not configured yet. Local records still work. Add google-services.json to enable push alerts.';
      debugPrint('Firebase init skipped: $error');
    }
  }

  Future<void> _setupFirebaseListeners() async {
    final messaging = FirebaseMessaging.instance;

    // Foreground: FCM does not show a tray notification, so we show a local one.
    FirebaseMessaging.onMessage.listen((message) async {
      await _saveIncidentFromMessage(message);
      await _showLocal(message);
    });

    // App was in the background and the user tapped the notification.
    FirebaseMessaging.onMessageOpenedApp.listen((message) async {
      await _saveIncidentFromMessage(message);
      final id = message.data['incident_id'] ?? message.data['animal_id'];
      if (id != null) _handleTap(id);
    });

    // App was terminated and opened from a notification tap.
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      await _saveIncidentFromMessage(initial);
      final id = initial.data['incident_id'] ?? initial.data['animal_id'];
      if (id != null) pendingIncidentId = id;
    }

    messaging.onTokenRefresh.listen((token) async {
      await registerToken(token);
    });
  }

  Future<String?> requestPermissionAndToken() async {
    if (!localReady || _permissionRequestInFlight) return null;
    const skipPermission = bool.fromEnvironment('SKIP_PERMISSION');
    if (skipPermission) return null;
    _permissionRequestInFlight = true;
    try {
      // Ask Android for notification permission even before Firebase is added.
      final androidPlugin = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidPlugin?.requestNotificationsPermission();
      if (granted == false) {
        permissionDenied = true;
        statusMessage =
            'Notification permission was denied. Emergency alerts cannot be shown until you enable notifications in system settings.';
        return null;
      }

      if (!firebaseReady) {
        statusMessage =
            'Cannot register for push alerts until Firebase is configured.';
        return null;
      }

      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        permissionDenied = true;
        statusMessage =
            'Notification permission was denied. Emergency alerts cannot be shown until you enable notifications in system settings.';
        return null;
      }

      permissionDenied = false;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await registerToken(token);
      }
      return token;
    } catch (error) {
      statusMessage = 'Could not request notification permission: $error';
      return null;
    } finally {
      _permissionRequestInFlight = false;
    }
  }

  Future<void> registerToken(String token) async {
    final staffId = await staffIdLookup?.call();
    if (staffId == null) return;
    await db.updateStaffToken(staffId, token);
    try {
      await _client.post(
        Uri.parse('$backendUrl/api/tokens'),
        headers: ApiConfig.headers(),
        body: jsonEncode({'staff_id': staffId, 'token': token}),
      );
    } catch (_) {
      statusMessage =
          'No internet. The device token will be sent when the phone reconnects.';
    }
  }

  Future<void> removeTokenOnLogout(String staffId) async {
    String? token;
    try {
      if (firebaseReady) {
        token = await FirebaseMessaging.instance.getToken();
        await FirebaseMessaging.instance.deleteToken();
      }
    } catch (_) {}
    await db.updateStaffToken(staffId, null);
    try {
      await _client.delete(
        Uri.parse('$backendUrl/api/tokens'),
        headers: ApiConfig.headers(),
        body: jsonEncode({'staff_id': staffId, 'token': token}),
      );
    } catch (_) {}
  }

  Future<void> _showLocal(RemoteMessage message) async {
    final title = message.notification?.title ?? 'CareAlert emergency';
    final body = message.notification?.body ??
        'An animal needs attention. Tap to open details.';
    final payload = message.data['incident_id'] ?? message.data['animal_id'];
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Emergency alerts',
          channelDescription: 'Alerts when a monitoring device finds a problem',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> _saveIncidentFromMessage(RemoteMessage message) async {
    final data = message.data;
    final animalId = data['animal_id'];
    if (animalId == null) return;
    final detectedAt =
        data['detected_at'] ?? DateTime.now().toUtc().toIso8601String();
    final eventKey = data['event_key'] ?? '$animalId|$detectedAt';
    final existing = await db.getIncidentByEventKey(eventKey);
    if (existing != null) return;
    final incident = Incident(
      id: data['incident_id'] ?? const Uuid().v4(),
      animalId: animalId,
      enclosure: data['enclosure'] ?? 'Unknown',
      detectedAt: detectedAt,
      description: data['description'] ?? 'Abnormal condition detected',
      eventKey: eventKey,
      updatedAt: db.nowIso(),
    );
    await db.insertIncident(incident);
    await scheduleUnackedReminder(incident);
  }

  Future<void> scheduleUnackedReminder(Incident incident) async {
    if (!localReady || incident.acknowledged == 1) return;
    final wait = UnackedReminder.timeUntilDue(incident, DateTime.now());
    if (wait == Duration.zero) {
      await _showReminder(incident);
      return;
    }
    try {
      await _local.zonedSchedule(
        id: UnackedReminder.notificationId(incident.id),
        title: 'CareAlert reminder',
        body: 'An emergency is still unacknowledged. Tap to open details.',
        scheduledDate: tz.TZDateTime.now(tz.UTC).add(wait),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            'Emergency alerts',
            channelDescription: 'Alerts when a monitoring device finds a problem',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: incident.id,
      );
    } catch (error) {
      debugPrint('Could not schedule unacknowledged reminder: $error');
    }
  }

  Future<void> cancelUnackedReminder(String incidentId) async {
    if (!localReady) return;
    await _local.cancel(id: UnackedReminder.notificationId(incidentId));
  }

  Future<void> remindOverdueIncidents() async {
    if (!localReady) return;
    final incidents = await db.getAllIncidents();
    for (final incident in incidents) {
      if (UnackedReminder.isDue(incident, DateTime.now())) {
        await _showReminder(incident);
      } else if (incident.acknowledged == 0) {
        await scheduleUnackedReminder(incident);
      }
    }
  }

  Future<void> _showReminder(Incident incident) async {
    await _local.show(
      id: UnackedReminder.notificationId(incident.id),
      title: 'CareAlert reminder',
      body: 'An emergency is still unacknowledged. Tap to open details.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Emergency alerts',
          channelDescription: 'Alerts when a monitoring device finds a problem',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      payload: incident.id,
    );
  }

  void _handleTap(String incidentId) {
    pendingIncidentId = incidentId;
    onTap?.call(incidentId);
  }

  /// Opens the same emergency page a notification tap would open.
  /// Used after login if a tap arrived while the user was logged out.
  void openPendingIfAny() {
    final id = pendingIncidentId;
    if (id != null) {
      onTap?.call(id);
    }
  }

  /// Creates a local incident so the emergency page can be opened
  /// even before a real FCM message arrives.
  Future<Incident> createLocalEmergency({
    required String animalId,
    required String enclosure,
    String description = 'Abnormal condition detected by the monitor',
  }) async {
    final detectedAt = DateTime.now().toUtc().toIso8601String();
    final incident = Incident(
      id: const Uuid().v4(),
      animalId: animalId,
      enclosure: enclosure,
      detectedAt: detectedAt,
      description: description,
      eventKey: '$animalId|$detectedAt',
      updatedAt: db.nowIso(),
    );
    await db.insertIncident(incident);
    await scheduleUnackedReminder(incident);
    pendingIncidentId = incident.id;
    return incident;
  }
}
