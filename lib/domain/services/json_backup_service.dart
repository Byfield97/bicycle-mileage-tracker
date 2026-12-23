import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/tracker_repository.dart';
import 'sync_payload.dart';

class JsonBackupSummary {
  const JsonBackupSummary({
    required this.bikesCount,
    required this.componentsCount,
    required this.serviceEventsCount,
    required this.ridesCount,
  });

  final int bikesCount;
  final int componentsCount;
  final int serviceEventsCount;
  final int ridesCount;
}

class JsonBackupService {
  const JsonBackupService._();
  static const _uuid = Uuid();

  static const int currentFormatVersion = SyncSnapshot.currentFormatVersion;

  static Future<String> exportToJson(TrackerRepository repo) async {
    final snapshot = await SyncMergeService.captureLocal(repo);
    return snapshot.toJsonString();
  }

  /// Restores either a v2 (UUID sync snapshot) or legacy v1 JSON backup.
  static Future<JsonBackupSummary> importFromJson(
    TrackerRepository repo,
    String jsonContent,
  ) async {
    final decoded = jsonDecode(jsonContent);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup file format.');
    }

    final version = decoded['formatVersion'];
    if (version is! int || version > currentFormatVersion || version < 1) {
      throw FormatException('Unsupported backup version: $version');
    }

    if (version >= 2) {
      final snapshot = SyncSnapshot.fromJsonString(jsonContent);
      await SyncMergeService.applySnapshotToLocal(repo, snapshot);
      return JsonBackupSummary(
        bikesCount: snapshot.bikes.length,
        componentsCount: snapshot.components.length,
        serviceEventsCount: snapshot.serviceEvents.length,
        ridesCount: snapshot.rides.length,
      );
    }

    // Legacy v1 restore
    final now = DateTime.now().toUtc();
    final rawBikes = (decoded['bikes'] as List<dynamic>? ?? const []);
    final rawComponents = (decoded['components'] as List<dynamic>? ?? const []);
    final rawServices =
        (decoded['serviceEvents'] as List<dynamic>? ?? const []);
    final rawRides = (decoded['rides'] as List<dynamic>? ?? const []);

    final bikes = rawBikes.map((item) {
      final m = item as Map<String, dynamic>;
      return BikesCompanion(
        id: Value(m['id'] as int),
        syncId: Value((m['syncId'] as String?) ?? _uuid.v4()),
        name: Value(m['name'] as String),
        brandModel: Value((m['brandModel'] as String?) ?? ''),
        bikeType: Value((m['bikeType'] as String?) ?? 'Road'),
        stravaGearName: Value(m['stravaGearName'] as String?),
        initialDistanceMeters:
            Value(((m['initialDistanceMeters'] as num?) ?? 0).toDouble()),
        notes: Value((m['notes'] as String?) ?? ''),
        photoFileName: Value(m['photoFileName'] as String?),
        isArchived: Value((m['isArchived'] as bool?) ?? false),
        createdAt: Value(DateTime.parse(m['createdAt'] as String).toLocal()),
        updatedAt: Value(now),
      );
    }).toList();

    final components = rawComponents.map((item) {
      final m = item as Map<String, dynamic>;
      return ComponentsCompanion(
        id: Value(m['id'] as int),
        syncId: Value((m['syncId'] as String?) ?? _uuid.v4()),
        bikeId: Value(m['bikeId'] as int),
        name: Value(m['name'] as String),
        category: Value((m['category'] as String?) ?? 'Other'),
        description: Value((m['description'] as String?) ?? ''),
        installedAt: Value(DateTime.parse(m['installedAt'] as String).toLocal()),
        retiredAt: Value(
          m['retiredAt'] == null
              ? null
              : DateTime.parse(m['retiredAt'] as String).toLocal(),
        ),
        initialDistanceMeters:
            Value(((m['initialDistanceMeters'] as num?) ?? 0).toDouble()),
        serviceIntervalMeters: Value(
          (m['serviceIntervalMeters'] as num?)?.toDouble(),
        ),
        notes: Value((m['notes'] as String?) ?? ''),
        updatedAt: Value(now),
      );
    }).toList();

    final serviceEvents = rawServices.map((item) {
      final m = item as Map<String, dynamic>;
      return ServiceEventsCompanion(
        id: Value(m['id'] as int),
        syncId: Value((m['syncId'] as String?) ?? _uuid.v4()),
        componentId: Value(m['componentId'] as int),
        servicedAt: Value(DateTime.parse(m['servicedAt'] as String).toLocal()),
        description: Value((m['description'] as String?) ?? ''),
        resetsServiceCounter:
            Value((m['resetsServiceCounter'] as bool?) ?? true),
        updatedAt: Value(now),
      );
    }).toList();

    final rides = rawRides.map((item) {
      final m = item as Map<String, dynamic>;
      return RidesCompanion(
        id: Value(m['id'] as int),
        syncId: Value((m['syncId'] as String?) ?? _uuid.v4()),
        bikeId: Value(m['bikeId'] as int),
        stravaActivityId: Value(m['stravaActivityId'] as String?),
        name: Value((m['name'] as String?) ?? 'Ride'),
        activityType: Value((m['activityType'] as String?) ?? 'Ride'),
        rideDate: Value(DateTime.parse(m['rideDate'] as String).toLocal()),
        distanceMeters: Value((m['distanceMeters'] as num).toDouble()),
        movingTimeSeconds: Value(m['movingTimeSeconds'] as int?),
        elevationGainMeters: Value((m['elevationGainMeters'] as num?)?.toDouble()),
        source: Value((m['source'] as String?) ?? 'manual'),
        notes: Value((m['notes'] as String?) ?? ''),
        updatedAt: Value(now),
      );
    }).toList();

    await repo.replaceAllData(
      bikes: bikes,
      components: components,
      serviceEvents: serviceEvents,
      rides: rides,
    );

    return JsonBackupSummary(
      bikesCount: bikes.length,
      componentsCount: components.length,
      serviceEventsCount: serviceEvents.length,
      ridesCount: rides.length,
    );
  }
}
