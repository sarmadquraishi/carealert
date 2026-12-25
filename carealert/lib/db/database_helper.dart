import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';

/// Local SQLite helper. All clinic records are stored here so the app
/// still works when the phone is offline.
class DatabaseHelper {
  DatabaseHelper({this.dbPath, DatabaseFactory? factory}) : _factory = factory;

  static const dbName = 'carealert.db';
  static const dbVersion = 2;

  final String? dbPath;
  final DatabaseFactory? _factory;
  Database? _db;
  final _uuid = const Uuid();

  DatabaseFactory get factory => _factory ?? databaseFactory;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = dbPath ?? join(await factory.getDatabasesPath(), dbName);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: dbVersion,
        onConfigure: (db) async {
          // SQLite keeps foreign keys off unless we turn them on.
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Safe additive migration: old incident rows stay valid and start unacknowledged.
      await db.execute(
        'ALTER TABLE incidents ADD COLUMN acknowledged INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE incidents ADD COLUMN acknowledged_at TEXT',
      );
    }
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE staff (
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL,
        fcm_token TEXT,
        updated_at TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE animals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        species TEXT NOT NULL,
        breed TEXT,
        enclosure TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT,
        updated_at TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE care_logs (
        id TEXT PRIMARY KEY,
        animal_id TEXT NOT NULL,
        staff_id TEXT NOT NULL,
        log_type TEXT NOT NULL,
        details TEXT NOT NULL,
        temperature_c REAL,
        recorded_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (animal_id) REFERENCES animals (id),
        FOREIGN KEY (staff_id) REFERENCES staff (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE incidents (
        id TEXT PRIMARY KEY,
        animal_id TEXT NOT NULL,
        enclosure TEXT NOT NULL,
        detected_at TEXT NOT NULL,
        description TEXT NOT NULL,
        severity TEXT NOT NULL,
        status TEXT NOT NULL,
        event_key TEXT NOT NULL UNIQUE,
        updated_at TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        acknowledged INTEGER NOT NULL DEFAULT 0,
        acknowledged_at TEXT,
        FOREIGN KEY (animal_id) REFERENCES animals (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE animal_assignments (
        id TEXT PRIMARY KEY,
        animal_id TEXT NOT NULL,
        staff_id TEXT NOT NULL,
        assigned_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        UNIQUE (animal_id, staff_id),
        FOREIGN KEY (animal_id) REFERENCES animals (id),
        FOREIGN KEY (staff_id) REFERENCES staff (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT NOT NULL,
        base_version INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE conflicts (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        local_payload TEXT NOT NULL,
        server_payload TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  String nowIso() => DateTime.now().toUtc().toIso8601String();

  Future<void> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
    required int baseVersion,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await database;
    await db.insert('sync_queue', {
      'id': _uuid.v4(),
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload': jsonEncode(payload),
      'base_version': baseVersion,
      'created_at': nowIso(),
      'attempts': 0,
      'status': 'pending',
    });
  }

  // ----- staff -----

  Future<void> insertStaff(Staff staff) async {
    final db = await database;
    await db.insert('staff', staff.toMap());
    await enqueue(
      entityType: 'staff',
      entityId: staff.id,
      operation: 'insert',
      payload: staff.toMap(),
      baseVersion: 0,
    );
  }

  Future<Staff?> findStaffByUsername(String username) async {
    final db = await database;
    final rows = await db.query(
      'staff',
      where: 'username = ? AND is_deleted = 0',
      whereArgs: [username],
    );
    if (rows.isEmpty) return null;
    return Staff.fromMap(rows.first);
  }

  Future<Staff?> findStaffById(String id) async {
    final db = await database;
    final rows = await db.query('staff', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Staff.fromMap(rows.first);
  }

  Future<void> updateStaffToken(String staffId, String? token) async {
    final db = await database;
    await db.update(
      'staff',
      {'fcm_token': token, 'updated_at': nowIso()},
      where: 'id = ?',
      whereArgs: [staffId],
    );
  }

  // ----- animals -----

  Future<void> insertAnimal(Animal animal) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('animals', animal.toMap());
      await enqueue(
        entityType: 'animals',
        entityId: animal.id,
        operation: 'insert',
        payload: animal.toMap(),
        baseVersion: 0,
        executor: txn,
      );
    });
  }

  Future<List<Animal>> getAnimals() async {
    final db = await database;
    final rows = await db.query(
      'animals',
      where: 'is_deleted = 0',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Animal.fromMap).toList();
  }

  Future<Animal?> getAnimal(String id, {bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'animals',
      where: includeDeleted ? 'id = ?' : 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    return Animal.fromMap(rows.first);
  }

  Future<void> updateAnimal(Animal animal) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'animals',
        animal.toMap(),
        where: 'id = ?',
        whereArgs: [animal.id],
      );
      await enqueue(
        entityType: 'animals',
        entityId: animal.id,
        operation: 'update',
        payload: animal.toMap(),
        baseVersion: animal.version - 1,
        executor: txn,
      );
    });
  }

  /// Soft-deletes the animal and its care logs in one transaction.
  /// Incidents stay in the table so the clinic still has history.
  Future<void> softDeleteAnimal(String animalId) async {
    final db = await database;
    await db.transaction((txn) async {
      final now = nowIso();
      final animalRows = await txn.query(
        'animals',
        where: 'id = ?',
        whereArgs: [animalId],
      );
      if (animalRows.isEmpty) {
        throw Exception('Animal not found');
      }
      final currentVersion = animalRows.first['version'] as int;
      await txn.update(
        'animals',
        {
          'is_deleted': 1,
          'updated_at': now,
          'version': currentVersion + 1,
        },
        where: 'id = ?',
        whereArgs: [animalId],
      );

      final logs = await txn.query(
        'care_logs',
        where: 'animal_id = ? AND is_deleted = 0',
        whereArgs: [animalId],
      );
      for (final log in logs) {
        final logVersion = log['version'] as int;
        await txn.update(
          'care_logs',
          {
            'is_deleted': 1,
            'updated_at': now,
            'version': logVersion + 1,
          },
          where: 'id = ?',
          whereArgs: [log['id']],
        );
        await enqueue(
          entityType: 'care_logs',
          entityId: log['id'] as String,
          operation: 'delete',
          payload: {
            ...log,
            'is_deleted': 1,
            'updated_at': now,
            'version': logVersion + 1,
          },
          baseVersion: logVersion,
          executor: txn,
        );
      }

      await enqueue(
        entityType: 'animals',
        entityId: animalId,
        operation: 'delete',
        payload: {
          ...animalRows.first,
          'is_deleted': 1,
          'updated_at': now,
          'version': currentVersion + 1,
        },
        baseVersion: currentVersion,
        executor: txn,
      );
    });
  }

  // ----- care logs -----

  Future<void> insertCareLog(CareLog log) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('care_logs', log.toMap());
      await enqueue(
        entityType: 'care_logs',
        entityId: log.id,
        operation: 'insert',
        payload: log.toMap(),
        baseVersion: 0,
        executor: txn,
      );
    });
  }

  Future<List<CareLog>> getAllCareLogs() async {
    final db = await database;
    final rows = await db.query(
      'care_logs',
      where: 'is_deleted = 0',
      orderBy: 'recorded_at DESC',
    );
    return rows.map(CareLog.fromMap).toList();
  }

  Future<List<CareLog>> getCareLogs(String animalId) async {
    final db = await database;
    final rows = await db.query(
      'care_logs',
      where: 'animal_id = ? AND is_deleted = 0',
      whereArgs: [animalId],
      orderBy: 'recorded_at DESC',
    );
    return rows.map(CareLog.fromMap).toList();
  }

  Future<CareLog?> getCareLog(String id) async {
    final db = await database;
    final rows = await db.query(
      'care_logs',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    return CareLog.fromMap(rows.first);
  }

  Future<void> updateCareLog(CareLog log) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'care_logs',
        log.toMap(),
        where: 'id = ?',
        whereArgs: [log.id],
      );
      await enqueue(
        entityType: 'care_logs',
        entityId: log.id,
        operation: 'update',
        payload: log.toMap(),
        baseVersion: log.version - 1,
        executor: txn,
      );
    });
  }

  Future<void> softDeleteCareLog(String logId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'care_logs',
        where: 'id = ?',
        whereArgs: [logId],
      );
      if (rows.isEmpty) return;
      final version = rows.first['version'] as int;
      final now = nowIso();
      await txn.update(
        'care_logs',
        {'is_deleted': 1, 'updated_at': now, 'version': version + 1},
        where: 'id = ?',
        whereArgs: [logId],
      );
      await enqueue(
        entityType: 'care_logs',
        entityId: logId,
        operation: 'delete',
        payload: {
          ...rows.first,
          'is_deleted': 1,
          'updated_at': now,
          'version': version + 1,
        },
        baseVersion: version,
        executor: txn,
      );
    });
  }

  // ----- incidents -----

  Future<void> insertIncident(Incident incident) async {
    final db = await database;
    await db.insert(
      'incidents',
      incident.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<Incident?> getIncident(String id) async {
    final db = await database;
    final rows = await db.query('incidents', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Incident.fromMap(rows.first);
  }

  Future<Incident?> getIncidentByEventKey(String eventKey) async {
    final db = await database;
    final rows = await db.query(
      'incidents',
      where: 'event_key = ?',
      whereArgs: [eventKey],
    );
    if (rows.isEmpty) return null;
    return Incident.fromMap(rows.first);
  }

  Future<List<Incident>> getIncidentsForAnimal(String animalId) async {
    final db = await database;
    final rows = await db.query(
      'incidents',
      where: 'animal_id = ?',
      whereArgs: [animalId],
      orderBy: 'detected_at DESC',
    );
    return rows.map(Incident.fromMap).toList();
  }

  Future<List<Incident>> getAllIncidents() async {
    final db = await database;
    final rows = await db.query('incidents', orderBy: 'detected_at DESC');
    return rows.map(Incident.fromMap).toList();
  }

  Future<void> acknowledgeIncident(String incidentId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'incidents',
        where: 'id = ?',
        whereArgs: [incidentId],
      );
      if (rows.isEmpty) return;
      final current = rows.first;
      if ((current['acknowledged'] as int? ?? 0) == 1) return;
      final now = nowIso();
      final nextVersion = (current['version'] as int) + 1;
      final updated = {
        ...current,
        'status': 'acknowledged',
        'acknowledged': 1,
        'acknowledged_at': now,
        'updated_at': now,
        'version': nextVersion,
      };
      await txn.update(
        'incidents',
        updated,
        where: 'id = ?',
        whereArgs: [incidentId],
      );
      await enqueue(
        entityType: 'incidents',
        entityId: incidentId,
        operation: 'update',
        payload: updated,
        baseVersion: current['version'] as int,
        executor: txn,
      );
    });
  }

  // ----- assignments -----

  Future<void> assignStaffToAnimal(AnimalAssignment assignment) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'animal_assignments',
        assignment.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await enqueue(
        entityType: 'animal_assignments',
        entityId: assignment.id,
        operation: 'insert',
        payload: assignment.toMap(),
        baseVersion: 0,
        executor: txn,
      );
    });
  }

  Future<List<AnimalAssignment>> getAssignmentsForAnimal(String animalId) async {
    final db = await database;
    final rows = await db.query(
      'animal_assignments',
      where: 'animal_id = ? AND is_deleted = 0',
      whereArgs: [animalId],
    );
    return rows.map(AnimalAssignment.fromMap).toList();
  }

  // ----- sync queue and conflicts -----

  Future<List<SyncQueueItem>> pendingSyncItems() async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: "status = 'pending' OR status = 'failed'",
      orderBy: 'created_at ASC',
    );
    return rows.map(SyncQueueItem.fromMap).toList();
  }

  Future<void> markSyncDone(String id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markSyncFailed(String id, String error) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE sync_queue SET attempts = attempts + 1, last_error = ?, status = ? WHERE id = ?',
      [error, 'failed', id],
    );
  }

  Future<void> markSyncConflict(String id) async {
    final db = await database;
    await db.update(
      'sync_queue',
      {'status': 'conflict'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveConflict(ConflictRecord conflict) async {
    final db = await database;
    await db.insert('conflicts', conflict.toMap());
  }

  Future<List<ConflictRecord>> getConflicts() async {
    final db = await database;
    final rows = await db.query('conflicts', orderBy: 'created_at DESC');
    return rows.map(ConflictRecord.fromMap).toList();
  }

  Future<void> deleteConflict(String id) async {
    final db = await database;
    await db.delete('conflicts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceAnimalFromServer(Animal animal) async {
    final db = await database;
    await db.insert(
      'animals',
      animal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceCareLogFromServer(CareLog log) async {
    final db = await database;
    await db.insert(
      'care_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> countRows(String table) async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Map<String, Object?>>> rawQuery(String sql) async {
    final db = await database;
    return db.rawQuery(sql);
  }
}
