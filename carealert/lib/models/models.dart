// Simple data classes used by CareAlert screens and the database.

class Staff {
  final String id;
  final String username;
  final String passwordHash;
  final String salt;
  final String fullName;
  final String role;
  final String? fcmToken;
  final String updatedAt;
  final int version;
  final int isDeleted;

  Staff({
    required this.id,
    required this.username,
    required this.passwordHash,
    required this.salt,
    required this.fullName,
    required this.role,
    this.fcmToken,
    required this.updatedAt,
    this.version = 1,
    this.isDeleted = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'username': username,
        'password_hash': passwordHash,
        'salt': salt,
        'full_name': fullName,
        'role': role,
        'fcm_token': fcmToken,
        'updated_at': updatedAt,
        'version': version,
        'is_deleted': isDeleted,
      };

  factory Staff.fromMap(Map<String, Object?> map) => Staff(
        id: map['id'] as String,
        username: map['username'] as String,
        passwordHash: map['password_hash'] as String,
        salt: map['salt'] as String,
        fullName: map['full_name'] as String,
        role: map['role'] as String,
        fcmToken: map['fcm_token'] as String?,
        updatedAt: map['updated_at'] as String,
        version: map['version'] as int,
        isDeleted: map['is_deleted'] as int,
      );
}

class Animal {
  final String id;
  final String name;
  final String species;
  final String breed;
  final String enclosure;
  final String status;
  final String notes;
  final String updatedAt;
  final int version;
  final int isDeleted;

  Animal({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.enclosure,
    required this.status,
    this.notes = '',
    required this.updatedAt,
    this.version = 1,
    this.isDeleted = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'species': species,
        'breed': breed,
        'enclosure': enclosure,
        'status': status,
        'notes': notes,
        'updated_at': updatedAt,
        'version': version,
        'is_deleted': isDeleted,
      };

  factory Animal.fromMap(Map<String, Object?> map) => Animal(
        id: map['id'] as String,
        name: map['name'] as String,
        species: map['species'] as String,
        breed: (map['breed'] as String?) ?? '',
        enclosure: map['enclosure'] as String,
        status: map['status'] as String,
        notes: (map['notes'] as String?) ?? '',
        updatedAt: map['updated_at'] as String,
        version: map['version'] as int,
        isDeleted: map['is_deleted'] as int,
      );

  Animal copyWith({
    String? name,
    String? species,
    String? breed,
    String? enclosure,
    String? status,
    String? notes,
    String? updatedAt,
    int? version,
    int? isDeleted,
  }) {
    return Animal(
      id: id,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      enclosure: enclosure ?? this.enclosure,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}

class CareLog {
  final String id;
  final String animalId;
  final String staffId;
  final String logType;
  final String details;
  final double? temperatureC;
  final String recordedAt;
  final String updatedAt;
  final int version;
  final int isDeleted;

  CareLog({
    required this.id,
    required this.animalId,
    required this.staffId,
    required this.logType,
    required this.details,
    this.temperatureC,
    required this.recordedAt,
    required this.updatedAt,
    this.version = 1,
    this.isDeleted = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'animal_id': animalId,
        'staff_id': staffId,
        'log_type': logType,
        'details': details,
        'temperature_c': temperatureC,
        'recorded_at': recordedAt,
        'updated_at': updatedAt,
        'version': version,
        'is_deleted': isDeleted,
      };

  factory CareLog.fromMap(Map<String, Object?> map) => CareLog(
        id: map['id'] as String,
        animalId: map['animal_id'] as String,
        staffId: map['staff_id'] as String,
        logType: map['log_type'] as String,
        details: map['details'] as String,
        temperatureC: (map['temperature_c'] as num?)?.toDouble(),
        recordedAt: map['recorded_at'] as String,
        updatedAt: map['updated_at'] as String,
        version: map['version'] as int,
        isDeleted: map['is_deleted'] as int,
      );
}

class Incident {
  final String id;
  final String animalId;
  final String enclosure;
  final String detectedAt;
  final String description;
  final String severity;
  final String status;
  final String eventKey;
  final String updatedAt;
  final int version;
  final int isDeleted;
  final int acknowledged;
  final String? acknowledgedAt;

  Incident({
    required this.id,
    required this.animalId,
    required this.enclosure,
    required this.detectedAt,
    required this.description,
    this.severity = 'high',
    this.status = 'open',
    required this.eventKey,
    required this.updatedAt,
    this.version = 1,
    this.isDeleted = 0,
    this.acknowledged = 0,
    this.acknowledgedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'animal_id': animalId,
        'enclosure': enclosure,
        'detected_at': detectedAt,
        'description': description,
        'severity': severity,
        'status': status,
        'event_key': eventKey,
        'updated_at': updatedAt,
        'version': version,
        'is_deleted': isDeleted,
        'acknowledged': acknowledged,
        'acknowledged_at': acknowledgedAt,
      };

  factory Incident.fromMap(Map<String, Object?> map) => Incident(
        id: map['id'] as String,
        animalId: map['animal_id'] as String,
        enclosure: map['enclosure'] as String,
        detectedAt: map['detected_at'] as String,
        description: map['description'] as String,
        severity: map['severity'] as String,
        status: map['status'] as String,
        eventKey: map['event_key'] as String,
        updatedAt: map['updated_at'] as String,
        version: map['version'] as int,
        isDeleted: map['is_deleted'] as int,
        acknowledged: (map['acknowledged'] as int?) ?? 0,
        acknowledgedAt: map['acknowledged_at'] as String?,
      );
}

class AnimalAssignment {
  final String id;
  final String animalId;
  final String staffId;
  final String assignedAt;
  final String updatedAt;
  final int version;
  final int isDeleted;

  AnimalAssignment({
    required this.id,
    required this.animalId,
    required this.staffId,
    required this.assignedAt,
    required this.updatedAt,
    this.version = 1,
    this.isDeleted = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'animal_id': animalId,
        'staff_id': staffId,
        'assigned_at': assignedAt,
        'updated_at': updatedAt,
        'version': version,
        'is_deleted': isDeleted,
      };

  factory AnimalAssignment.fromMap(Map<String, Object?> map) =>
      AnimalAssignment(
        id: map['id'] as String,
        animalId: map['animal_id'] as String,
        staffId: map['staff_id'] as String,
        assignedAt: map['assigned_at'] as String,
        updatedAt: map['updated_at'] as String,
        version: map['version'] as int,
        isDeleted: map['is_deleted'] as int,
      );
}

class SyncQueueItem {
  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String payload;
  final int baseVersion;
  final String createdAt;
  final int attempts;
  final String? lastError;
  final String status;

  SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.baseVersion,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
    this.status = 'pending',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'entity_type': entityType,
        'entity_id': entityId,
        'operation': operation,
        'payload': payload,
        'base_version': baseVersion,
        'created_at': createdAt,
        'attempts': attempts,
        'last_error': lastError,
        'status': status,
      };

  factory SyncQueueItem.fromMap(Map<String, Object?> map) => SyncQueueItem(
        id: map['id'] as String,
        entityType: map['entity_type'] as String,
        entityId: map['entity_id'] as String,
        operation: map['operation'] as String,
        payload: map['payload'] as String,
        baseVersion: map['base_version'] as int,
        createdAt: map['created_at'] as String,
        attempts: map['attempts'] as int,
        lastError: map['last_error'] as String?,
        status: map['status'] as String,
      );
}

class ConflictRecord {
  final String id;
  final String entityType;
  final String entityId;
  final String localPayload;
  final String serverPayload;
  final String createdAt;

  ConflictRecord({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.localPayload,
    required this.serverPayload,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'entity_type': entityType,
        'entity_id': entityId,
        'local_payload': localPayload,
        'server_payload': serverPayload,
        'created_at': createdAt,
      };

  factory ConflictRecord.fromMap(Map<String, Object?> map) => ConflictRecord(
        id: map['id'] as String,
        entityType: map['entity_type'] as String,
        entityId: map['entity_id'] as String,
        localPayload: map['local_payload'] as String,
        serverPayload: map['server_payload'] as String,
        createdAt: map['created_at'] as String,
      );
}
