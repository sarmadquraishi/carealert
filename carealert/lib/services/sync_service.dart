import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../config/api_config.dart';
import '../db/database_helper.dart';
import '../models/models.dart';

/// Sends queued offline changes when the phone is back online.
/// Each queue item has its own UUID, so a retry does not create a duplicate.
class SyncService {
  SyncService({
    required this.db,
    required this.backendUrl,
    http.Client? client,
    Connectivity? connectivity,
  })  : _client = client ?? http.Client(),
        _connectivity = connectivity ?? Connectivity();

  final DatabaseHelper db;
  final String backendUrl;
  final http.Client _client;
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool syncing = false;
  String lastMessage = 'Waiting for network';

  Future<void> start() async {
    _sub = _connectivity.onConnectivityChanged.listen((results) {
      if (_isOnline(results)) {
        syncNow();
      } else {
        lastMessage = 'Offline. Changes are saved on this phone.';
      }
    });
    final current = await _connectivity.checkConnectivity();
    if (_isOnline(current)) {
      await syncNow();
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any((item) => item != ConnectivityResult.none);
  }

  Future<bool> hasInternet() async {
    final results = await _connectivity.checkConnectivity();
    return _isOnline(results);
  }

  Future<void> syncNow() async {
    if (syncing) return;
    syncing = true;
    lastMessage = 'Syncing...';
    try {
      final items = await db.pendingSyncItems();
      for (final item in items) {
        await _sendItem(item);
      }
      lastMessage = 'Sync finished';
    } catch (error) {
      lastMessage = 'Sync failed: $error';
    } finally {
      syncing = false;
    }
  }

  Future<void> _sendItem(SyncQueueItem item) async {
    try {
      final response = await _client.post(
        Uri.parse('$backendUrl/api/sync'),
        headers: ApiConfig.headers(extra: {
          // Same request id on retry so the server can ignore duplicates.
          'Idempotency-Key': item.id,
        }),
        body: jsonEncode({
          'request_id': item.id,
          'entity_type': item.entityType,
          'entity_id': item.entityId,
          'operation': item.operation,
          'base_version': item.baseVersion,
          'payload': jsonDecode(item.payload),
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        await db.markSyncDone(item.id);
        return;
      }

      if (response.statusCode == 409) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        await db.saveConflict(
          ConflictRecord(
            id: const Uuid().v4(),
            entityType: item.entityType,
            entityId: item.entityId,
            localPayload: item.payload,
            serverPayload: jsonEncode(body['server_record'] ?? body),
            createdAt: db.nowIso(),
          ),
        );
        await db.markSyncConflict(item.id);
        lastMessage = 'A conflict was found. Please review it.';
        return;
      }

      await db.markSyncFailed(item.id, 'HTTP ${response.statusCode}');
    } catch (error) {
      await db.markSyncFailed(item.id, error.toString());
    }
  }

  Future<void> keepLocal(ConflictRecord conflict) async {
    // User chose the local copy. Bump version and queue it again.
    final local = jsonDecode(conflict.localPayload) as Map<String, dynamic>;
    final version = (local['version'] as int? ?? 1) + 1;
    local['version'] = version;
    local['updated_at'] = db.nowIso();
    await db.enqueue(
      entityType: conflict.entityType,
      entityId: conflict.entityId,
      operation: 'update',
      payload: local.cast<String, Object?>(),
      baseVersion: version - 1,
    );
    await db.deleteConflict(conflict.id);
  }

  Future<void> keepServer(ConflictRecord conflict) async {
    final server = jsonDecode(conflict.serverPayload) as Map<String, dynamic>;
    if (conflict.entityType == 'animals') {
      await db.replaceAnimalFromServer(
        Animal.fromMap(server.cast<String, Object?>()),
      );
    } else if (conflict.entityType == 'care_logs') {
      await db.replaceCareLogFromServer(
        CareLog.fromMap(server.cast<String, Object?>()),
      );
    }
    await db.deleteConflict(conflict.id);
  }
}
