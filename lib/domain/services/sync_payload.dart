import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/tracker_repository.dart';

class SyncBikeRecord {
  const SyncBikeRecord({
    required this.syncId,
    required this.name,
    this.modelYear,
    this.brand = '',
    this.model = '',
    required this.brandModel,
    this.serialNumber = '',
    required this.bikeType,
    required this.stravaGearName,
    required this.initialDistanceMeters,
    required this.notes,
    required this.photoFileName,
    this.iconStyle,
    this.iconCompanion,
    this.accentColorHex,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
  });

  final String syncId;
  final String name;
  final int? modelYear;
  final String brand;
  final String model;
  final String brandModel;
  final String serialNumber;
  final String bikeType;
  final String? stravaGearName;
  final double initialDistanceMeters;
  final String notes;
  final String? photoFileName;
  final String? iconStyle;
  final String? iconCompanion;
  final String? accentColorHex;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'syncId': syncId,
        'name': name,
        'modelYear': modelYear,
        'brand': brand,
        'model': model,
        'brandModel': brandModel,
        'serialNumber': serialNumber,
        'bikeType': bikeType,
        'stravaGearName': stravaGearName,
        'initialDistanceMeters': initialDistanceMeters,
        'notes': notes,
        'photoFileName': photoFileName,
        'iconStyle': iconStyle,
        'iconCompanion': iconCompanion,
        'accentColorHex': accentColorHex,
        'isArchived': isArchived,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static SyncBikeRecord fromJson(Map<String, dynamic> m) => SyncBikeRecord(
        syncId: m['syncId'] as String,
        name: m['name'] as String,
        modelYear: m['modelYear'] as int?,
        brand: (m['brand'] as String?) ?? '',
        model: (m['model'] as String?) ?? '',
        brandModel: (m['brandModel'] as String?) ?? '',
        serialNumber: (m['serialNumber'] as String?) ?? '',
        bikeType: (m['bikeType'] as String?) ?? 'Road',
        stravaGearName: m['stravaGearName'] as String?,
        initialDistanceMeters:
            ((m['initialDistanceMeters'] as num?) ?? 0).toDouble(),
        notes: (m['notes'] as String?) ?? '',
        photoFileName: m['photoFileName'] as String?,
        iconStyle: m['iconStyle'] as String?,
        iconCompanion: m['iconCompanion'] as String?,
        accentColorHex: m['accentColorHex'] as String?,
        isArchived: (m['isArchived'] as bool?) ?? false,
        createdAt: DateTime.parse(m['createdAt'] as String).toUtc(),
        updatedAt: DateTime.parse(m['updatedAt'] as String).toUtc(),
      );
}

class SyncComponentRecord {
  const SyncComponentRecord({
    required this.syncId,
    required this.bikeSyncId,
    required this.name,
    required this.category,
    required this.description,
    required this.installedAt,
    required this.retiredAt,
    required this.initialDistanceMeters,
    required this.serviceIntervalMeters,
    required this.notes,
    required this.updatedAt,
  });

  final String syncId;
  final String bikeSyncId;
  final String name;
  final String category;
  final String description;
  final DateTime installedAt;
  final DateTime? retiredAt;
  final double initialDistanceMeters;
  final double? serviceIntervalMeters;
  final String notes;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'syncId': syncId,
        'bikeSyncId': bikeSyncId,
        'name': name,
        'category': category,
        'description': description,
        'installedAt': installedAt.toUtc().toIso8601String(),
        'retiredAt': retiredAt?.toUtc().toIso8601String(),
        'initialDistanceMeters': initialDistanceMeters,
        'serviceIntervalMeters': serviceIntervalMeters,
        'notes': notes,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static SyncComponentRecord fromJson(Map<String, dynamic> m) =>
      SyncComponentRecord(
        syncId: m['syncId'] as String,
        bikeSyncId: m['bikeSyncId'] as String,
        name: m['name'] as String,
        category: (m['category'] as String?) ?? 'Other',
        description: (m['description'] as String?) ?? '',
        installedAt: DateTime.parse(m['installedAt'] as String).toUtc(),
        retiredAt: m['retiredAt'] == null
            ? null
            : DateTime.parse(m['retiredAt'] as String).toUtc(),
        initialDistanceMeters:
            ((m['initialDistanceMeters'] as num?) ?? 0).toDouble(),
        serviceIntervalMeters: (m['serviceIntervalMeters'] as num?)?.toDouble(),
        notes: (m['notes'] as String?) ?? '',
        updatedAt: DateTime.parse(m['updatedAt'] as String).toUtc(),
      );
}

class SyncServiceEventRecord {
  const SyncServiceEventRecord({
    required this.syncId,
    required this.componentSyncId,
    required this.servicedAt,
    required this.description,
    required this.resetsServiceCounter,
    required this.updatedAt,
  });

  final String syncId;
  final String componentSyncId;
  final DateTime servicedAt;
  final String description;
  final bool resetsServiceCounter;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'syncId': syncId,
        'componentSyncId': componentSyncId,
        'servicedAt': servicedAt.toUtc().toIso8601String(),
        'description': description,
        'resetsServiceCounter': resetsServiceCounter,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static SyncServiceEventRecord fromJson(Map<String, dynamic> m) =>
      SyncServiceEventRecord(
        syncId: m['syncId'] as String,
        componentSyncId: m['componentSyncId'] as String,
        servicedAt: DateTime.parse(m['servicedAt'] as String).toUtc(),
        description: (m['description'] as String?) ?? '',
        resetsServiceCounter: (m['resetsServiceCounter'] as bool?) ?? true,
        updatedAt: DateTime.parse(m['updatedAt'] as String).toUtc(),
      );
}

class SyncRideRecord {
  const SyncRideRecord({
    required this.syncId,
    required this.bikeSyncId,
    required this.stravaActivityId,
    required this.name,
    required this.activityType,
    required this.rideDate,
    required this.distanceMeters,
    required this.movingTimeSeconds,
    required this.elevationGainMeters,
    required this.source,
    required this.notes,
    required this.updatedAt,
  });

  final String syncId;
  final String bikeSyncId;
  final String? stravaActivityId;
  final String name;
  final String activityType;
  final DateTime rideDate;
  final double distanceMeters;
  final int? movingTimeSeconds;
  final double? elevationGainMeters;
  final String source;
  final String notes;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'syncId': syncId,
        'bikeSyncId': bikeSyncId,
        'stravaActivityId': stravaActivityId,
        'name': name,
        'activityType': activityType,
        'rideDate': rideDate.toUtc().toIso8601String(),
        'distanceMeters': distanceMeters,
        'movingTimeSeconds': movingTimeSeconds,
        'elevationGainMeters': elevationGainMeters,
        'source': source,
        'notes': notes,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static SyncRideRecord fromJson(Map<String, dynamic> m) => SyncRideRecord(
        syncId: m['syncId'] as String,
        bikeSyncId: m['bikeSyncId'] as String,
        stravaActivityId: m['stravaActivityId'] as String?,
        name: (m['name'] as String?) ?? 'Ride',
        activityType: (m['activityType'] as String?) ?? 'Ride',
        rideDate: DateTime.parse(m['rideDate'] as String).toUtc(),
        distanceMeters: (m['distanceMeters'] as num).toDouble(),
        movingTimeSeconds: m['movingTimeSeconds'] as int?,
        elevationGainMeters: (m['elevationGainMeters'] as num?)?.toDouble(),
        source: (m['source'] as String?) ?? 'manual',
        notes: (m['notes'] as String?) ?? '',
        updatedAt: DateTime.parse(m['updatedAt'] as String).toUtc(),
      );
}

class SyncTombstoneRecord {
  const SyncTombstoneRecord({
    required this.syncId,
    required this.entityType,
    required this.deletedAt,
  });

  final String syncId;
  final String entityType;
  final DateTime deletedAt;

  Map<String, dynamic> toJson() => {
        'syncId': syncId,
        'entityType': entityType,
        'deletedAt': deletedAt.toUtc().toIso8601String(),
      };

  static SyncTombstoneRecord fromJson(Map<String, dynamic> m) =>
      SyncTombstoneRecord(
        syncId: m['syncId'] as String,
        entityType: (m['entityType'] as String?) ?? 'unknown',
        deletedAt: DateTime.parse(m['deletedAt'] as String).toUtc(),
      );
}

class SyncSnapshot {
  const SyncSnapshot({
    required this.formatVersion,
    required this.exportedAt,
    required this.bikes,
    required this.components,
    required this.serviceEvents,
    required this.rides,
    required this.tombstones,
  });

  static const int currentFormatVersion = 2;

  final int formatVersion;
  final DateTime exportedAt;
  final List<SyncBikeRecord> bikes;
  final List<SyncComponentRecord> components;
  final List<SyncServiceEventRecord> serviceEvents;
  final List<SyncRideRecord> rides;
  final List<SyncTombstoneRecord> tombstones;

  Set<String> get referencedPhotoFileNames => bikes
      .map((b) => b.photoFileName)
      .whereType<String>()
      .where((s) => s.trim().isNotEmpty)
      .toSet();

  String toJsonString() {
    final map = {
      'formatVersion': formatVersion,
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'bikes': bikes.map((b) => b.toJson()).toList(),
      'components': components.map((c) => c.toJson()).toList(),
      'serviceEvents': serviceEvents.map((e) => e.toJson()).toList(),
      'rides': rides.map((r) => r.toJson()).toList(),
      'tombstones': tombstones.map((t) => t.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  static SyncSnapshot fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid sync payload format.');
    }
    final version = decoded['formatVersion'];
    if (version is! int || version < 2 || version > currentFormatVersion) {
      throw FormatException('Unsupported sync snapshot version: $version');
    }

    return SyncSnapshot(
      formatVersion: version,
      exportedAt: DateTime.parse(decoded['exportedAt'] as String).toUtc(),
      bikes: (decoded['bikes'] as List<dynamic>? ?? const [])
          .map((e) => SyncBikeRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      components: (decoded['components'] as List<dynamic>? ?? const [])
          .map((e) => SyncComponentRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      serviceEvents: (decoded['serviceEvents'] as List<dynamic>? ?? const [])
          .map((e) => SyncServiceEventRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      rides: (decoded['rides'] as List<dynamic>? ?? const [])
          .map((e) => SyncRideRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      tombstones: (decoded['tombstones'] as List<dynamic>? ?? const [])
          .map((e) => SyncTombstoneRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SyncMergeService {
  const SyncMergeService._();
  static const _uuid = Uuid();

  /// Captures the local SQLite database as a portable, UUID-linked [SyncSnapshot].
  static Future<SyncSnapshot> captureLocal(TrackerRepository repo) async {
    final bikes = await repo.getAllBikes();
    final components = await repo.getAllComponents();
    final services = await repo.getAllServiceEvents();
    final rides = await repo.getAllRides();
    final tombstones = await repo.getAllTombstones();

    final bikeSyncById = <int, String>{};
    final syncBikes = <SyncBikeRecord>[];
    for (final b in bikes) {
      final sid = b.syncId.isEmpty ? _uuid.v4() : b.syncId;
      bikeSyncById[b.id] = sid;
      syncBikes.add(
        SyncBikeRecord(
          syncId: sid,
          name: b.name,
          modelYear: b.modelYear,
          brand: b.brand,
          model: b.model,
          brandModel: b.brandModel,
          serialNumber: b.serialNumber,
          bikeType: b.bikeType,
          stravaGearName: b.stravaGearName,
          initialDistanceMeters: b.initialDistanceMeters,
          notes: b.notes,
          photoFileName: b.photoFileName,
          iconStyle: b.iconStyle,
          iconCompanion: b.iconCompanion,
          accentColorHex: b.accentColorHex,
          isArchived: b.isArchived,
          createdAt: b.createdAt.toUtc(),
          updatedAt: b.updatedAt.toUtc(),
        ),
      );
    }

    final compSyncById = <int, String>{};
    final syncComponents = <SyncComponentRecord>[];
    for (final c in components) {
      final bikeSid = bikeSyncById[c.bikeId];
      if (bikeSid == null) continue;
      final sid = c.syncId.isEmpty ? _uuid.v4() : c.syncId;
      compSyncById[c.id] = sid;
      syncComponents.add(
        SyncComponentRecord(
          syncId: sid,
          bikeSyncId: bikeSid,
          name: c.name,
          category: c.category,
          description: c.description,
          installedAt: c.installedAt.toUtc(),
          retiredAt: c.retiredAt?.toUtc(),
          initialDistanceMeters: c.initialDistanceMeters,
          serviceIntervalMeters: c.serviceIntervalMeters,
          notes: c.notes,
          updatedAt: c.updatedAt.toUtc(),
        ),
      );
    }

    final syncServices = <SyncServiceEventRecord>[];
    for (final s in services) {
      final compSid = compSyncById[s.componentId];
      if (compSid == null) continue;
      syncServices.add(
        SyncServiceEventRecord(
          syncId: s.syncId.isEmpty ? _uuid.v4() : s.syncId,
          componentSyncId: compSid,
          servicedAt: s.servicedAt.toUtc(),
          description: s.description,
          resetsServiceCounter: s.resetsServiceCounter,
          updatedAt: s.updatedAt.toUtc(),
        ),
      );
    }

    final syncRides = <SyncRideRecord>[];
    for (final r in rides) {
      final bikeSid = bikeSyncById[r.bikeId];
      if (bikeSid == null) continue;
      syncRides.add(
        SyncRideRecord(
          syncId: r.syncId.isEmpty ? _uuid.v4() : r.syncId,
          bikeSyncId: bikeSid,
          stravaActivityId: r.stravaActivityId,
          name: r.name,
          activityType: r.activityType,
          rideDate: r.rideDate.toUtc(),
          distanceMeters: r.distanceMeters,
          movingTimeSeconds: r.movingTimeSeconds,
          elevationGainMeters: r.elevationGainMeters,
          source: r.source,
          notes: r.notes,
          updatedAt: r.updatedAt.toUtc(),
        ),
      );
    }

    final syncTombstones = tombstones
        .map(
          (t) => SyncTombstoneRecord(
            syncId: t.syncId,
            entityType: t.entityType,
            deletedAt: t.deletedAt.toUtc(),
          ),
        )
        .toList();

    return SyncSnapshot(
      formatVersion: SyncSnapshot.currentFormatVersion,
      exportedAt: DateTime.now().toUtc(),
      bikes: syncBikes,
      components: syncComponents,
      serviceEvents: syncServices,
      rides: syncRides,
      tombstones: syncTombstones,
    );
  }

  /// Deterministically merges [local] and [remote] snapshots using:
  /// - Last-Write-Wins per entity `syncId` (`updatedAt`)
  /// - Deletion tombstones (`deletedAt >= updatedAt` wins)
  /// - Strava `stravaActivityId` deduplication across devices
  /// - Referential integrity filtering (drops orphans whose parent was deleted)
  static SyncSnapshot merge(SyncSnapshot local, SyncSnapshot remote) {
    final tombstones = <String, SyncTombstoneRecord>{};
    for (final t in [...local.tombstones, ...remote.tombstones]) {
      final existing = tombstones[t.syncId];
      if (existing == null || t.deletedAt.isAfter(existing.deletedAt)) {
        tombstones[t.syncId] = t;
      }
    }

    bool isDeleted(String syncId, DateTime updatedAt) {
      final tomb = tombstones[syncId];
      if (tomb == null) return false;
      return !tomb.deletedAt.isBefore(updatedAt);
    }

    final mergedBikes = _mergeByKey<SyncBikeRecord>(
      local.bikes,
      remote.bikes,
      keyOf: (b) => b.syncId,
      updatedAtOf: (b) => b.updatedAt,
      isDeleted: isDeleted,
    );
    final validBikeIds = mergedBikes.map((b) => b.syncId).toSet();

    final mergedComponents = _mergeByKey<SyncComponentRecord>(
      local.components,
      remote.components,
      keyOf: (c) => c.syncId,
      updatedAtOf: (c) => c.updatedAt,
      isDeleted: isDeleted,
    ).where((c) => validBikeIds.contains(c.bikeSyncId)).toList();
    final validCompIds = mergedComponents.map((c) => c.syncId).toSet();

    final mergedServices = _mergeByKey<SyncServiceEventRecord>(
      local.serviceEvents,
      remote.serviceEvents,
      keyOf: (s) => s.syncId,
      updatedAtOf: (s) => s.updatedAt,
      isDeleted: isDeleted,
    ).where((s) => validCompIds.contains(s.componentSyncId)).toList();

    final rawMergedRides = _mergeByKey<SyncRideRecord>(
      local.rides,
      remote.rides,
      keyOf: (r) => r.syncId,
      updatedAtOf: (r) => r.updatedAt,
      isDeleted: isDeleted,
    ).where((r) => validBikeIds.contains(r.bikeSyncId)).toList();

    // Deduplicate rides that share the same Strava Activity ID across two devices
    final ridesByStravaId = <String, SyncRideRecord>{};
    final finalRides = <SyncRideRecord>[];
    for (final ride in rawMergedRides) {
      final stravaId = ride.stravaActivityId;
      if (stravaId == null || stravaId.isEmpty) {
        finalRides.add(ride);
        continue;
      }
      final existing = ridesByStravaId[stravaId];
      if (existing == null || ride.updatedAt.isAfter(existing.updatedAt)) {
        ridesByStravaId[stravaId] = ride;
      }
    }
    finalRides.addAll(ridesByStravaId.values);

    return SyncSnapshot(
      formatVersion: SyncSnapshot.currentFormatVersion,
      exportedAt: DateTime.now().toUtc(),
      bikes: mergedBikes,
      components: mergedComponents,
      serviceEvents: mergedServices,
      rides: finalRides,
      tombstones: tombstones.values.toList(),
    );
  }

  /// Writes a merged [SyncSnapshot] cleanly into local SQLite inside one
  /// atomic transaction, preserving local integer IDs where possible so UI
  /// selections remain stable.
  static Future<void> applySnapshotToLocal(
    TrackerRepository repo,
    SyncSnapshot snapshot,
  ) async {
    final existingBikes = await repo.getAllBikes();
    final existingBikeIdBySync = {
      for (final b in existingBikes)
        if (b.syncId.isNotEmpty) b.syncId: b.id,
    };

    var nextBikeId = existingBikes.isEmpty
        ? 1
        : existingBikes.map((b) => b.id).reduce((a, b) => a > b ? a : b) + 1;

    final bikeIntIdBySync = <String, int>{};
    final bikeCompanions = <BikesCompanion>[];
    for (final b in snapshot.bikes) {
      final assignedId = existingBikeIdBySync[b.syncId] ?? nextBikeId++;
      bikeIntIdBySync[b.syncId] = assignedId;
      bikeCompanions.add(
        BikesCompanion(
          id: Value(assignedId),
          syncId: Value(b.syncId),
          name: Value(b.name),
          modelYear: Value(b.modelYear),
          brand: Value(b.brand),
          model: Value(b.model),
          brandModel: Value(b.brandModel),
          serialNumber: Value(b.serialNumber),
          bikeType: Value(b.bikeType),
          stravaGearName: Value(b.stravaGearName),
          initialDistanceMeters: Value(b.initialDistanceMeters),
          notes: Value(b.notes),
          photoFileName: Value(b.photoFileName),
          iconStyle: Value(b.iconStyle),
          iconCompanion: Value(b.iconCompanion),
          accentColorHex: Value(b.accentColorHex),
          isArchived: Value(b.isArchived),
          createdAt: Value(b.createdAt.toLocal()),
          updatedAt: Value(b.updatedAt.toUtc()),
        ),
      );
    }

    var nextCompId = 1;
    final compIntIdBySync = <String, int>{};
    final compCompanions = <ComponentsCompanion>[];
    for (final c in snapshot.components) {
      final bikeId = bikeIntIdBySync[c.bikeSyncId];
      if (bikeId == null) continue;
      final assignedId = nextCompId++;
      compIntIdBySync[c.syncId] = assignedId;
      compCompanions.add(
        ComponentsCompanion(
          id: Value(assignedId),
          syncId: Value(c.syncId),
          bikeId: Value(bikeId),
          name: Value(c.name),
          category: Value(c.category),
          description: Value(c.description),
          installedAt: Value(c.installedAt.toLocal()),
          retiredAt: Value(c.retiredAt?.toLocal()),
          initialDistanceMeters: Value(c.initialDistanceMeters),
          serviceIntervalMeters: Value(c.serviceIntervalMeters),
          notes: Value(c.notes),
          updatedAt: Value(c.updatedAt.toUtc()),
        ),
      );
    }

    var nextServiceId = 1;
    final serviceCompanions = <ServiceEventsCompanion>[];
    for (final s in snapshot.serviceEvents) {
      final compId = compIntIdBySync[s.componentSyncId];
      if (compId == null) continue;
      serviceCompanions.add(
        ServiceEventsCompanion(
          id: Value(nextServiceId++),
          syncId: Value(s.syncId),
          componentId: Value(compId),
          servicedAt: Value(s.servicedAt.toLocal()),
          description: Value(s.description),
          resetsServiceCounter: Value(s.resetsServiceCounter),
          updatedAt: Value(s.updatedAt.toUtc()),
        ),
      );
    }

    var nextRideId = 1;
    final rideCompanions = <RidesCompanion>[];
    for (final r in snapshot.rides) {
      final bikeId = bikeIntIdBySync[r.bikeSyncId];
      if (bikeId == null) continue;
      rideCompanions.add(
        RidesCompanion(
          id: Value(nextRideId++),
          syncId: Value(r.syncId),
          bikeId: Value(bikeId),
          stravaActivityId: Value(r.stravaActivityId),
          name: Value(r.name),
          activityType: Value(r.activityType),
          rideDate: Value(r.rideDate.toLocal()),
          distanceMeters: Value(r.distanceMeters),
          movingTimeSeconds: Value(r.movingTimeSeconds),
          elevationGainMeters: Value(r.elevationGainMeters),
          source: Value(r.source),
          notes: Value(r.notes),
          updatedAt: Value(r.updatedAt.toUtc()),
        ),
      );
    }

    final tombstoneCompanions = snapshot.tombstones
        .map(
          (t) => SyncTombstonesCompanion(
            syncId: Value(t.syncId),
            entityType: Value(t.entityType),
            deletedAt: Value(t.deletedAt.toUtc()),
          ),
        )
        .toList();

    await repo.replaceAllData(
      bikes: bikeCompanions,
      components: compCompanions,
      serviceEvents: serviceCompanions,
      rides: rideCompanions,
      tombstones: tombstoneCompanions,
    );
  }

  static List<T> _mergeByKey<T>(
    List<T> local,
    List<T> remote, {
    required String Function(T) keyOf,
    required DateTime Function(T) updatedAtOf,
    required bool Function(String syncId, DateTime updatedAt) isDeleted,
  }) {
    final map = <String, T>{};
    for (final item in [...local, ...remote]) {
      final key = keyOf(item);
      final existing = map[key];
      if (existing == null ||
          updatedAtOf(item).isAfter(updatedAtOf(existing))) {
        map[key] = item;
      }
    }
    return map.values
        .where((item) => !isDeleted(keyOf(item), updatedAtOf(item)))
        .toList();
  }
}
