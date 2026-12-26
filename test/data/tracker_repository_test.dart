import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:bicycle_mileage_tracker/domain/services/json_backup_service.dart';
import 'package:bicycle_mileage_tracker/domain/services/mileage_calculator.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late TrackerRepository repo;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackerRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('supports bike/component CRUD, retire & replace, Strava dedup, and JSON backup round-trip', () async {
    final bikeId = await repo.addBike(
      name: 'Tarran T1 Pro',
      modelYear: 2026,
      brand: 'Tarran',
      model: 'T1 Pro',
      serialNumber: 'TRN-2026-88412',
      bikeType: 'E-Cargo Bike',
      stravaGearName: 'Tarran T1 Pro e-Cargo Bike',
      initialDistanceMeters: DistanceUnit.miles.toMeters(250),
      accentColorHex: '#15803D',
    );
    final savedBike = (await repo.getAllBikes()).single;
    expect(savedBike.modelYear, 2026);
    expect(savedBike.brand, 'Tarran');
    expect(savedBike.model, 'T1 Pro');
    expect(savedBike.serialNumber, 'TRN-2026-88412');
    expect(savedBike.bikeType, 'E-Cargo Bike');
    expect(savedBike.accentColorHex, '#15803D');

    final oldChainId = await repo.addComponent(
      bikeId: bikeId,
      name: 'Shimano GRX Chain #1',
      category: 'Chain',
      description: 'CN-M8100 factory lube',
      installedAt: DateTime(2026, 1, 1),
      serviceIntervalMeters: DistanceUnit.miles.toMeters(1500),
    );

    await repo.addServiceEvent(
      componentId: oldChainId,
      servicedAt: DateTime(2026, 2, 1, 23, 59, 59),
      description: 'Ultrasonic clean & wax',
    );

    // Import Strava rides twice — second import must skip duplicates cleanly
    final batch = [
      StravaRideInsert(
        bikeId: bikeId,
        stravaActivityId: 'strava_9001',
        name: 'Gravel Loop 1',
        activityType: 'Gravel Ride',
        rideDate: DateTime(2026, 1, 15, 10, 0),
        distanceMeters: DistanceUnit.miles.toMeters(40),
      ),
      StravaRideInsert(
        bikeId: bikeId,
        stravaActivityId: 'strava_9002',
        name: 'Gravel Loop 2',
        activityType: 'Gravel Ride',
        rideDate: DateTime(2026, 2, 15, 10, 0),
        distanceMeters: DistanceUnit.miles.toMeters(55),
      ),
    ];

    final firstCommit = await repo.importStravaRidesTransaction(rides: batch);
    expect(firstCommit.ridesInserted, 2);
    expect(firstCommit.ridesSkippedDuplicate, 0);

    final secondCommit = await repo.importStravaRidesTransaction(rides: batch);
    expect(secondCommit.ridesInserted, 0);
    expect(secondCommit.ridesSkippedDuplicate, 2);

    // Retire & Replace in one transaction
    final swapTime = DateTime(2026, 3, 1, 18, 0);
    final newChainId = await repo.retireAndOptionallyReplaceComponent(
      componentId: oldChainId,
      retiredAt: swapTime,
      retirementNote: '0.5% wear',
      replacement: NewReplacementComponent(
        name: 'Shimano GRX Chain #2',
        category: 'Chain',
        description: 'Fresh hot-waxed chain',
        serviceIntervalMeters: DistanceUnit.miles.toMeters(1500),
      ),
    );
    expect(newChainId, isNotNull);

    final components = await repo.getAllComponents();
    expect(components.length, 2);
    final retired = components.firstWhere((c) => c.id == oldChainId);
    final replacement = components.firstWhere((c) => c.id == newChainId);
    expect(retired.retiredAt, swapTime);
    expect(replacement.installedAt, swapTime);
    expect(replacement.retiredAt, isNull);

    // Export JSON backup and restore into a brand new in-memory DB
    final jsonBackup = await JsonBackupService.exportToJson(repo);

    final db2 = AppDatabase(NativeDatabase.memory());
    final repo2 = TrackerRepository(db2);
    addTearDown(db2.close);

    final restored = await JsonBackupService.importFromJson(repo2, jsonBackup);
    expect(restored.bikesCount, 1);
    expect((await repo2.getAllBikes()).single.accentColorHex, '#15803D');
    expect(restored.componentsCount, 2);
    expect(restored.serviceEventsCount, 1);
    expect(restored.ridesCount, 2);

    // Deleting bike cascades to components, service events, and rides
    await repo2.deleteBike(bikeId);
    expect(await repo2.getAllBikes(), isEmpty);
    expect(await repo2.getAllComponents(), isEmpty);
    expect(await repo2.getAllServiceEvents(), isEmpty);
    expect(await repo2.getAllRides(), isEmpty);
  });

  test('upgrades an existing v1 SQLite database to v2 without SQL errors', () async {
    final v1Db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('PRAGMA user_version = 1;');
          rawDb.execute('''
            CREATE TABLE "bikes" (
              "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              "name" TEXT NOT NULL,
              "brand_model" TEXT NOT NULL DEFAULT '',
              "bike_type" TEXT NOT NULL DEFAULT 'Road',
              "strava_gear_name" TEXT NULL,
              "initial_distance_meters" REAL NOT NULL DEFAULT 0.0,
              "notes" TEXT NOT NULL DEFAULT '',
              "is_archived" INTEGER NOT NULL DEFAULT 0,
              "created_at" INTEGER NOT NULL DEFAULT 1700000000
            );
          ''');
          rawDb.execute('''
            CREATE TABLE "components" (
              "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              "bike_id" INTEGER NOT NULL REFERENCES "bikes" ("id") ON DELETE CASCADE,
              "name" TEXT NOT NULL,
              "category" TEXT NOT NULL DEFAULT 'Other',
              "description" TEXT NOT NULL DEFAULT '',
              "installed_at" INTEGER NOT NULL,
              "retired_at" INTEGER NULL,
              "initial_distance_meters" REAL NOT NULL DEFAULT 0.0,
              "service_interval_meters" REAL NULL,
              "notes" TEXT NOT NULL DEFAULT ''
            );
          ''');
          rawDb.execute('''
            CREATE TABLE "service_events" (
              "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              "component_id" INTEGER NOT NULL REFERENCES "components" ("id") ON DELETE CASCADE,
              "serviced_at" INTEGER NOT NULL,
              "description" TEXT NOT NULL DEFAULT '',
              "resets_service_counter" INTEGER NOT NULL DEFAULT 1
            );
          ''');
          rawDb.execute('''
            CREATE TABLE "rides" (
              "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              "bike_id" INTEGER NOT NULL REFERENCES "bikes" ("id") ON DELETE CASCADE,
              "strava_activity_id" TEXT NULL UNIQUE,
              "name" TEXT NOT NULL DEFAULT 'Ride',
              "activity_type" TEXT NOT NULL DEFAULT 'Ride',
              "ride_date" INTEGER NOT NULL,
              "distance_meters" REAL NOT NULL,
              "moving_time_seconds" INTEGER NULL,
              "elevation_gain_meters" REAL NULL,
              "source" TEXT NOT NULL DEFAULT 'manual',
              "notes" TEXT NOT NULL DEFAULT ''
            );
          ''');
          rawDb.execute(
            "INSERT INTO bikes (id, name, bike_type) VALUES (1, 'Legacy Road Bike', 'Road');",
          );
          rawDb.execute(
            "INSERT INTO components (id, bike_id, name, installed_at) VALUES (1, 1, 'Legacy Chain', 1700000000);",
          );
          rawDb.execute(
            "INSERT INTO rides (id, bike_id, name, ride_date, distance_meters) VALUES (1, 1, 'Legacy Ride', 1700100000, 32186.9);",
          );
        },
      ),
    );
    addTearDown(v1Db.close);

    final v1Repo = TrackerRepository(v1Db);
    final migratedBikes = await v1Repo.getAllBikes();
    final migratedComps = await v1Repo.getAllComponents();
    final migratedRides = await v1Repo.getAllRides();

    expect(migratedBikes.length, 1);
    expect(migratedBikes.single.name, 'Legacy Road Bike');
    expect(migratedBikes.single.syncId, isNotEmpty);
    expect(migratedBikes.single.photoFileName, isNull);
    expect(migratedComps.single.syncId, isNotEmpty);
    expect(migratedRides.single.syncId, isNotEmpty);

    // Wipe all user data cleanly removes every table row
    await v1Repo.deleteAllUserData();
    expect(await v1Repo.getAllBikes(), isEmpty);
    expect(await v1Repo.getAllComponents(), isEmpty);
    expect(await v1Repo.getAllServiceEvents(), isEmpty);
    expect(await v1Repo.getAllRides(), isEmpty);
    expect(await v1Repo.getAllTombstones(), isEmpty);
  });

  test(
      'supports starter kit batch add, service event editing, and mileage-preserving transfer between bikes',
      () async {
    final bikeAId = await repo.addBike(name: 'Road Bike A', bikeType: 'Road');
    final bikeBId = await repo.addBike(name: 'Gravel Bike B', bikeType: 'Gravel');

    // Batch insert starter kit components
    final kitIds = await repo.addComponentsBatch(
      bikeId: bikeAId,
      installedAt: DateTime(2026, 1, 1),
      items: [
        NewReplacementComponent(
          name: 'Favero Assioma Pedals',
          category: 'Pedals',
          description: 'Dual-sided power meter pedals',
          serviceIntervalMeters: DistanceUnit.miles.toMeters(5000),
        ),
        const NewReplacementComponent(
          name: 'Drive Chain',
          category: 'Chain',
          description: '12-speed chain',
        ),
      ],
    );
    expect(kitIds.length, 2);

    // Log and then edit a service event
    final pedalCompId = kitIds.first;
    final svcId = await repo.addServiceEvent(
      componentId: pedalCompId,
      servicedAt: DateTime(2026, 1, 15),
      description: 'Initial check',
      resetsServiceCounter: false,
    );
    final savedSvc = (await repo.getAllServiceEvents())
        .firstWhere((e) => e.id == svcId);
    await repo.updateServiceEvent(
      savedSvc.copyWith(
        description: 'Bearing grease & calibration',
        resetsServiceCounter: true,
      ),
    );
    final editedSvc = (await repo.getAllServiceEvents())
        .firstWhere((e) => e.id == svcId);
    expect(editedSvc.description, 'Bearing grease & calibration');
    expect(editedSvc.resetsServiceCounter, isTrue);

    // Rides on Bike A (100 mi) and Bike B before transfer (200 mi, must NOT count on transferred pedals!)
    await repo.addManualRide(
      bikeId: bikeAId,
      name: 'Bike A Century',
      rideDate: DateTime(2026, 2, 1),
      distanceMeters: DistanceUnit.miles.toMeters(100),
    );
    await repo.addManualRide(
      bikeId: bikeBId,
      name: 'Bike B Prior Ride',
      rideDate: DateTime(2026, 2, 10),
      distanceMeters: DistanceUnit.miles.toMeters(200),
    );

    final transferDate = DateTime(2026, 3, 1, 12, 0);
    final carriedMeters = DistanceUnit.miles.toMeters(100);
    final transferredCompId = await repo.transferComponentToBike(
      componentId: pedalCompId,
      targetBikeId: bikeBId,
      sourceBikeName: 'Road Bike A',
      targetBikeName: 'Gravel Bike B',
      transferDate: transferDate,
      carriedMileageMeters: carriedMeters,
    );

    // Ride on Bike B AFTER transfer (50 mi) and on Bike A AFTER transfer (75 mi)
    await repo.addManualRide(
      bikeId: bikeBId,
      name: 'Bike B Post-Transfer Ride',
      rideDate: DateTime(2026, 3, 10),
      distanceMeters: DistanceUnit.miles.toMeters(50),
    );
    await repo.addManualRide(
      bikeId: bikeAId,
      name: 'Bike A Post-Transfer Ride',
      rideDate: DateTime(2026, 3, 12),
      distanceMeters: DistanceUnit.miles.toMeters(75),
    );

    final allComps = await repo.getAllComponents();
    final allRides = await repo.getAllRides();
    final oldPedals = allComps.firstWhere((c) => c.id == pedalCompId);
    final newPedals = allComps.firstWhere((c) => c.id == transferredCompId);

    // Old pedals on Bike A are retired at transferDate and locked to 100 mi
    expect(oldPedals.retiredAt, transferDate);
    final oldStats = MileageCalculator.computeComponentStats(
      component: oldPedals,
      bikeRides: allRides,
      componentServices: const [],
    );
    expect(
      DistanceUnit.miles.fromMeters(oldStats.totalDistanceMeters),
      closeTo(100.0, 0.01),
    );

    // New pedals on Bike B carry 100 mi + 50 mi post-transfer = 150 mi (ignoring Bike B's 200 mi pre-transfer ride!)
    expect(newPedals.bikeId, bikeBId);
    expect(newPedals.retiredAt, isNull);
    final newStats = MileageCalculator.computeComponentStats(
      component: newPedals,
      bikeRides: allRides,
      componentServices: const [],
    );
    expect(
      DistanceUnit.miles.fromMeters(newStats.totalDistanceMeters),
      closeTo(150.0, 0.01),
    );
  });
}
