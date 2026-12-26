import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

class NewReplacementComponent {
  const NewReplacementComponent({
    required this.name,
    required this.category,
    required this.description,
    this.initialDistanceMeters = 0.0,
    this.serviceIntervalMeters,
    this.notes = '',
  });

  final String name;
  final String category;
  final String description;
  final double initialDistanceMeters;
  final double? serviceIntervalMeters;
  final String notes;
}

class StravaRideInsert {
  const StravaRideInsert({
    required this.bikeId,
    required this.stravaActivityId,
    required this.name,
    required this.activityType,
    required this.rideDate,
    required this.distanceMeters,
    this.movingTimeSeconds,
    this.elevationGainMeters,
    this.source = 'strava',
    this.notes = '',
  });

  final int bikeId;
  final String stravaActivityId;
  final String name;
  final String activityType;
  final DateTime rideDate;
  final double distanceMeters;
  final int? movingTimeSeconds;
  final double? elevationGainMeters;
  final String source;
  final String notes;
}

class ImportCommitResult {
  const ImportCommitResult({
    required this.bikesCreated,
    required this.ridesInserted,
    required this.ridesSkippedDuplicate,
  });

  final int bikesCreated;
  final int ridesInserted;
  final int ridesSkippedDuplicate;
}

class TrackerRepository {
  TrackerRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  AppDatabase get database => _db;

  DateTime _nowUtc() => DateTime.now().toUtc();

  Future<void> _recordTombstone(String syncId, String entityType) async {
    if (syncId.trim().isEmpty) return;
    await _db.into(_db.syncTombstones).insertOnConflictUpdate(
          SyncTombstonesCompanion.insert(
            syncId: syncId,
            entityType: entityType,
            deletedAt: _nowUtc(),
          ),
        );
  }

  // --- Watches ---

  Stream<List<Bike>> watchAllBikes() {
    return (_db.select(_db.bikes)
          ..orderBy([
            (t) => OrderingTerm.asc(t.isArchived),
            (t) => OrderingTerm.asc(t.name),
          ]))
        .watch();
  }

  Stream<List<BikeComponent>> watchAllComponents() {
    return (_db.select(_db.components)
          ..orderBy([
            (t) => OrderingTerm.desc(t.installedAt),
            (t) => OrderingTerm.asc(t.name),
          ]))
        .watch();
  }

  Stream<List<ServiceEvent>> watchAllServiceEvents() {
    return (_db.select(_db.serviceEvents)
          ..orderBy([(t) => OrderingTerm.desc(t.servicedAt)]))
        .watch();
  }

  Stream<List<Ride>> watchAllRides() {
    return (_db.select(_db.rides)
          ..orderBy([
            (t) => OrderingTerm.desc(t.rideDate),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  // --- One-shot Reads ---

  Future<List<Bike>> getAllBikes() => _db.select(_db.bikes).get();
  Future<List<BikeComponent>> getAllComponents() =>
      _db.select(_db.components).get();
  Future<List<ServiceEvent>> getAllServiceEvents() =>
      _db.select(_db.serviceEvents).get();
  Future<List<Ride>> getAllRides() => _db.select(_db.rides).get();
  Future<List<SyncTombstone>> getAllTombstones() =>
      _db.select(_db.syncTombstones).get();

  Future<Set<String>> getExistingStravaActivityIds() async {
    final query = _db.selectOnly(_db.rides)
      ..addColumns([_db.rides.stravaActivityId])
      ..where(_db.rides.stravaActivityId.isNotNull());
    final rows = await query.get();
    return rows
        .map((row) => row.read(_db.rides.stravaActivityId))
        .whereType<String>()
        .toSet();
  }

  // --- Bikes CRUD ---

  Future<int> addBike({
    required String name,
    int? modelYear,
    String brand = '',
    String model = '',
    String brandModel = '',
    String serialNumber = '',
    String bikeType = 'Road',
    String? stravaGearName,
    double initialDistanceMeters = 0.0,
    String notes = '',
    String? photoFileName,
    String? iconStyle,
    String? iconCompanion,
    String? accentColorHex,
  }) {
    final normalizedGear =
        (stravaGearName != null && stravaGearName.trim().isNotEmpty)
            ? stravaGearName.trim()
            : null;
    final cleanBrand = brand.trim();
    final cleanModel = model.trim();
    final combinedBrandModel = brandModel.trim().isNotEmpty
        ? brandModel.trim()
        : [
            if (modelYear != null) '$modelYear',
            if (cleanBrand.isNotEmpty) cleanBrand,
            if (cleanModel.isNotEmpty) cleanModel,
          ].join(' ');
    final now = _nowUtc();
    return _db.into(_db.bikes).insert(
          BikesCompanion.insert(
            syncId: Value(_uuid.v4()),
            name: name.trim(),
            modelYear: Value(modelYear),
            brand: Value(cleanBrand),
            model: Value(cleanModel),
            brandModel: Value(combinedBrandModel),
            serialNumber: Value(serialNumber.trim()),
            bikeType: Value(bikeType.trim().isEmpty ? 'Road' : bikeType.trim()),
            stravaGearName: Value(normalizedGear),
            initialDistanceMeters: Value(initialDistanceMeters),
            notes: Value(notes.trim()),
            photoFileName: Value(photoFileName),
            iconStyle: Value(iconStyle),
            iconCompanion: Value(iconCompanion),
            accentColorHex: Value(accentColorHex),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> updateBike(Bike bike) {
    final withSync = bike.copyWith(
      syncId: bike.syncId.isEmpty ? _uuid.v4() : bike.syncId,
      updatedAt: _nowUtc(),
    );
    return _db.update(_db.bikes).replace(withSync);
  }

  Future<void> setBikePhoto(int bikeId, String? photoFileName) {
    return (_db.update(_db.bikes)..where((t) => t.id.equals(bikeId))).write(
      BikesCompanion(
        photoFileName: Value(photoFileName),
        updatedAt: Value(_nowUtc()),
      ),
    );
  }

  Future<void> setBikeArchived(int bikeId, {required bool archived}) {
    return (_db.update(_db.bikes)..where((t) => t.id.equals(bikeId))).write(
      BikesCompanion(
        isArchived: Value(archived),
        updatedAt: Value(_nowUtc()),
      ),
    );
  }

  Future<void> setBikeStravaGearName(int bikeId, String? gearName) {
    final cleaned =
        (gearName != null && gearName.trim().isNotEmpty) ? gearName.trim() : null;
    return (_db.update(_db.bikes)..where((t) => t.id.equals(bikeId))).write(
      BikesCompanion(
        stravaGearName: Value(cleaned),
        updatedAt: Value(_nowUtc()),
      ),
    );
  }

  Future<void> deleteBike(int bikeId) {
    return _db.transaction(() async {
      final bike = await (_db.select(_db.bikes)
            ..where((t) => t.id.equals(bikeId)))
          .getSingleOrNull();
      if (bike == null) return;

      final comps = await (_db.select(_db.components)
            ..where((t) => t.bikeId.equals(bikeId)))
          .get();
      final compIds = comps.map((c) => c.id).toList();

      if (compIds.isNotEmpty) {
        final services = await (_db.select(_db.serviceEvents)
              ..where((t) => t.componentId.isIn(compIds)))
            .get();
        for (final s in services) {
          await _recordTombstone(s.syncId, 'service_event');
        }
      }
      for (final c in comps) {
        await _recordTombstone(c.syncId, 'component');
      }

      final bikeRides = await (_db.select(_db.rides)
            ..where((t) => t.bikeId.equals(bikeId)))
          .get();
      for (final r in bikeRides) {
        await _recordTombstone(r.syncId, 'ride');
      }

      await _recordTombstone(bike.syncId, 'bike');
      await (_db.delete(_db.bikes)..where((t) => t.id.equals(bikeId))).go();
    });
  }

  // --- Components CRUD ---

  Future<int> addComponent({
    required int bikeId,
    required String name,
    required String category,
    required String description,
    required DateTime installedAt,
    DateTime? retiredAt,
    double initialDistanceMeters = 0.0,
    double? serviceIntervalMeters,
    String notes = '',
  }) {
    return _db.into(_db.components).insert(
          ComponentsCompanion.insert(
            syncId: Value(_uuid.v4()),
            bikeId: bikeId,
            name: name.trim(),
            category: Value(category.trim().isEmpty ? 'Other' : category.trim()),
            description: Value(description.trim()),
            installedAt: installedAt,
            retiredAt: Value(retiredAt),
            initialDistanceMeters: Value(initialDistanceMeters),
            serviceIntervalMeters: Value(serviceIntervalMeters),
            notes: Value(notes.trim()),
            updatedAt: Value(_nowUtc()),
          ),
        );
  }

  Future<void> updateComponent(BikeComponent component) {
    final withSync = component.copyWith(
      syncId: component.syncId.isEmpty ? _uuid.v4() : component.syncId,
      updatedAt: _nowUtc(),
    );
    return _db.update(_db.components).replace(withSync);
  }

  Future<void> deleteComponent(int componentId) {
    return _db.transaction(() async {
      final comp = await (_db.select(_db.components)
            ..where((t) => t.id.equals(componentId)))
          .getSingleOrNull();
      if (comp == null) return;

      final services = await (_db.select(_db.serviceEvents)
            ..where((t) => t.componentId.equals(componentId)))
          .get();
      for (final s in services) {
        await _recordTombstone(s.syncId, 'service_event');
      }
      await _recordTombstone(comp.syncId, 'component');
      await (_db.delete(_db.components)..where((t) => t.id.equals(componentId)))
          .go();
    });
  }

  /// Retires [componentId] at [retiredAt] and optionally installs a replacement
  /// component on the same bike at the exact same timestamp so rides are never
  /// double-counted across the swap boundary.
  Future<int?> retireAndOptionallyReplaceComponent({
    required int componentId,
    required DateTime retiredAt,
    String? retirementNote,
    NewReplacementComponent? replacement,
  }) {
    return _db.transaction(() async {
      final existing = await (_db.select(_db.components)
            ..where((t) => t.id.equals(componentId)))
          .getSingle();

      final updatedNotes = (retirementNote != null &&
              retirementNote.trim().isNotEmpty)
          ? (existing.notes.trim().isEmpty
              ? 'Retired: ${retirementNote.trim()}'
              : '${existing.notes.trim()}\nRetired: ${retirementNote.trim()}')
          : existing.notes;

      final now = _nowUtc();
      await (_db.update(_db.components)..where((t) => t.id.equals(componentId)))
          .write(
        ComponentsCompanion(
          retiredAt: Value(retiredAt),
          notes: Value(updatedNotes),
          updatedAt: Value(now),
        ),
      );

      if (replacement == null) {
        return null;
      }

      return _db.into(_db.components).insert(
            ComponentsCompanion.insert(
              syncId: Value(_uuid.v4()),
              bikeId: existing.bikeId,
              name: replacement.name.trim(),
              category: Value(replacement.category.trim().isEmpty
                  ? existing.category
                  : replacement.category.trim()),
              description: Value(replacement.description.trim()),
              installedAt: retiredAt,
              initialDistanceMeters: Value(replacement.initialDistanceMeters),
              serviceIntervalMeters: Value(replacement.serviceIntervalMeters),
              notes: Value(replacement.notes.trim()),
              updatedAt: Value(now),
            ),
          );
    });
  }

  Future<void> unretireComponent(int componentId) {
    return (_db.update(_db.components)..where((t) => t.id.equals(componentId)))
        .write(
      ComponentsCompanion(
        retiredAt: const Value(null),
        updatedAt: Value(_nowUtc()),
      ),
    );
  }

  /// Inserts multiple components for a single bicycle in one atomic
  /// transaction (used by the Starter Component Kit flow).
  Future<List<int>> addComponentsBatch({
    required int bikeId,
    required DateTime installedAt,
    required List<NewReplacementComponent> items,
  }) {
    return _db.transaction(() async {
      final ids = <int>[];
      final now = _nowUtc();
      for (final item in items) {
        final id = await _db.into(_db.components).insert(
              ComponentsCompanion.insert(
                syncId: Value(_uuid.v4()),
                bikeId: bikeId,
                name: item.name.trim(),
                category: Value(
                  item.category.trim().isEmpty ? 'Other' : item.category.trim(),
                ),
                description: Value(item.description.trim()),
                installedAt: installedAt,
                initialDistanceMeters: Value(item.initialDistanceMeters),
                serviceIntervalMeters: Value(item.serviceIntervalMeters),
                notes: Value(item.notes.trim()),
                updatedAt: Value(now),
              ),
            );
        ids.add(id);
      }
      return ids;
    });
  }

  /// Mileage-preserving component transfer between bicycles: retires the part
  /// on its current bike at [transferDate] (locking its historical mileage
  /// [carriedMileageMeters] on the source bike) and installs the active part
  /// on [targetBikeId] at the same timestamp with [carriedMileageMeters] as
  /// its starting mileage so rides are never double-counted or lost.
  Future<int> transferComponentToBike({
    required int componentId,
    required int targetBikeId,
    required String sourceBikeName,
    required String targetBikeName,
    required DateTime transferDate,
    required double carriedMileageMeters,
  }) {
    return _db.transaction(() async {
      final existing = await (_db.select(_db.components)
            ..where((t) => t.id.equals(componentId)))
          .getSingle();

      final now = _nowUtc();
      final sourceNote = existing.notes.trim().isEmpty
          ? 'Transferred to $targetBikeName'
          : '${existing.notes.trim()}\nTransferred to $targetBikeName';

      await (_db.update(_db.components)..where((t) => t.id.equals(componentId)))
          .write(
        ComponentsCompanion(
          retiredAt: Value(transferDate),
          notes: Value(sourceNote),
          updatedAt: Value(now),
        ),
      );

      final targetNote = existing.notes.trim().isEmpty
          ? 'Transferred from $sourceBikeName'
          : '${existing.notes.trim()}\nTransferred from $sourceBikeName';

      return _db.into(_db.components).insert(
            ComponentsCompanion.insert(
              syncId: Value(_uuid.v4()),
              bikeId: targetBikeId,
              name: existing.name,
              category: Value(existing.category),
              description: Value(existing.description),
              installedAt: transferDate,
              initialDistanceMeters: Value(carriedMileageMeters),
              serviceIntervalMeters: Value(existing.serviceIntervalMeters),
              notes: Value(targetNote),
              updatedAt: Value(now),
            ),
          );
    });
  }

  // --- Service Events CRUD ---

  Future<int> addServiceEvent({
    required int componentId,
    required DateTime servicedAt,
    required String description,
    bool resetsServiceCounter = true,
  }) {
    return _db.into(_db.serviceEvents).insert(
          ServiceEventsCompanion.insert(
            syncId: Value(_uuid.v4()),
            componentId: componentId,
            servicedAt: servicedAt,
            description: Value(description.trim()),
            resetsServiceCounter: Value(resetsServiceCounter),
            updatedAt: Value(_nowUtc()),
          ),
        );
  }

  Future<void> updateServiceEvent(ServiceEvent event) {
    final withSync = event.copyWith(
      syncId: event.syncId.isEmpty ? _uuid.v4() : event.syncId,
      updatedAt: _nowUtc(),
    );
    return _db.update(_db.serviceEvents).replace(withSync);
  }

  Future<void> deleteServiceEvent(int eventId) {
    return _db.transaction(() async {
      final event = await (_db.select(_db.serviceEvents)
            ..where((t) => t.id.equals(eventId)))
          .getSingleOrNull();
      if (event == null) return;
      await _recordTombstone(event.syncId, 'service_event');
      await (_db.delete(_db.serviceEvents)..where((t) => t.id.equals(eventId)))
          .go();
    });
  }

  // --- Rides CRUD & Batch Strava Import ---

  Future<int> addManualRide({
    required int bikeId,
    required String name,
    required DateTime rideDate,
    required double distanceMeters,
    String activityType = 'Ride',
    int? movingTimeSeconds,
    double? elevationGainMeters,
    String notes = '',
  }) {
    return _db.into(_db.rides).insert(
          RidesCompanion.insert(
            syncId: Value(_uuid.v4()),
            bikeId: bikeId,
            name: Value(name.trim().isEmpty ? 'Manual Ride' : name.trim()),
            activityType: Value(activityType),
            rideDate: rideDate,
            distanceMeters: distanceMeters,
            movingTimeSeconds: Value(movingTimeSeconds),
            elevationGainMeters: Value(elevationGainMeters),
            source: const Value('manual'),
            notes: Value(notes.trim()),
            updatedAt: Value(_nowUtc()),
          ),
        );
  }

  Future<void> updateRide(Ride ride) {
    final withSync = ride.copyWith(
      syncId: ride.syncId.isEmpty ? _uuid.v4() : ride.syncId,
      updatedAt: _nowUtc(),
    );
    return _db.update(_db.rides).replace(withSync);
  }

  Future<void> deleteRide(int rideId) {
    return _db.transaction(() async {
      final ride = await (_db.select(_db.rides)
            ..where((t) => t.id.equals(rideId)))
          .getSingleOrNull();
      if (ride == null) return;
      await _recordTombstone(ride.syncId, 'ride');
      await (_db.delete(_db.rides)..where((t) => t.id.equals(rideId))).go();
    });
  }

  /// Inserts Strava rides in a single transaction, skipping any rides whose
  /// `stravaActivityId` already exists in the database.
  Future<ImportCommitResult> importStravaRidesTransaction({
    required List<StravaRideInsert> rides,
    int bikesCreated = 0,
  }) {
    return _db.transaction(() async {
      final existingIds = await getExistingStravaActivityIds();
      var inserted = 0;
      var skipped = 0;
      final seenInBatch = <String>{};
      final now = _nowUtc();

      for (final ride in rides) {
        if (existingIds.contains(ride.stravaActivityId) ||
            seenInBatch.contains(ride.stravaActivityId)) {
          skipped++;
          continue;
        }
        seenInBatch.add(ride.stravaActivityId);
        await _db.into(_db.rides).insert(
              RidesCompanion.insert(
                syncId: Value(_uuid.v4()),
                bikeId: ride.bikeId,
                stravaActivityId: Value(ride.stravaActivityId),
                name: Value(
                  ride.name.trim().isEmpty ? 'Strava Ride' : ride.name.trim(),
                ),
                activityType: Value(ride.activityType),
                rideDate: ride.rideDate,
                distanceMeters: ride.distanceMeters,
                movingTimeSeconds: Value(ride.movingTimeSeconds),
                elevationGainMeters: Value(ride.elevationGainMeters),
                source: Value(ride.source),
                notes: Value(ride.notes.trim()),
                updatedAt: Value(now),
              ),
              mode: InsertMode.insertOrIgnore,
            );
        inserted++;
      }

      return ImportCommitResult(
        bikesCreated: bikesCreated,
        ridesInserted: inserted,
        ridesSkippedDuplicate: skipped,
      );
    });
  }

  /// Replaces all database contents from a restored backup or merged sync
  /// snapshot inside one atomic transaction.
  Future<void> replaceAllData({
    required List<BikesCompanion> bikes,
    required List<ComponentsCompanion> components,
    required List<ServiceEventsCompanion> serviceEvents,
    required List<RidesCompanion> rides,
    List<SyncTombstonesCompanion> tombstones = const [],
  }) {
    return _db.transaction(() async {
      await _db.delete(_db.serviceEvents).go();
      await _db.delete(_db.components).go();
      await _db.delete(_db.rides).go();
      await _db.delete(_db.bikes).go();
      await _db.delete(_db.syncTombstones).go();

      for (final bike in bikes) {
        await _db.into(_db.bikes).insert(bike);
      }
      for (final comp in components) {
        await _db.into(_db.components).insert(comp);
      }
      for (final event in serviceEvents) {
        await _db.into(_db.serviceEvents).insert(event);
      }
      for (final ride in rides) {
        await _db.into(_db.rides).insert(ride);
      }
      for (final tombstone in tombstones) {
        await _db.into(_db.syncTombstones).insertOnConflictUpdate(tombstone);
      }
    });
  }

  /// Permanently removes all local bicycles, components, service events, rides,
  /// and sync tombstones in a single atomic transaction.
  Future<void> deleteAllUserData() {
    return _db.transaction(() async {
      await _db.delete(_db.serviceEvents).go();
      await _db.delete(_db.components).go();
      await _db.delete(_db.rides).go();
      await _db.delete(_db.bikes).go();
      await _db.delete(_db.syncTombstones).go();
    });
  }
}
