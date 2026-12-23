import 'dart:io';
import 'dart:typed_data';

import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/data/storage/bike_photo_storage.dart';
import 'package:bicycle_mileage_tracker/data/sync/cloud_sync_provider.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryCloudBackend implements CloudSyncBackend {
  String? snapshotJson;
  final Map<String, Uint8List> photos = {};

  @override
  String get displayName => 'MockCloud';

  @override
  Future<String?> readRemoteSnapshotJson() async => snapshotJson;

  @override
  Future<void> writeRemoteSnapshotJson(String jsonContent) async {
    snapshotJson = jsonContent;
  }

  @override
  Future<Set<String>> listRemotePhotoNames() async => photos.keys.toSet();

  @override
  Future<Uint8List?> readRemotePhotoBytes(String fileName) async =>
      photos[fileName];

  @override
  Future<void> writeRemotePhotoBytes(String fileName, Uint8List bytes) async {
    photos[fileName] = bytes;
  }
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('SyncCoordinator merges bikes, rides, deletions, and bike photos bidirectionally across two devices', () async {
    final cloud = _InMemoryCloudBackend();

    final tempDirA = await Directory.systemTemp.createTemp('bike_sync_a_');
    final tempDirB = await Directory.systemTemp.createTemp('bike_sync_b_');
    addTearDown(() async {
      await tempDirA.delete(recursive: true);
      await tempDirB.delete(recursive: true);
    });

    final dbA = AppDatabase(NativeDatabase.memory());
    final repoA = TrackerRepository(dbA);
    final photosA = BikePhotoStorage(baseDirProvider: () async => tempDirA);
    final syncA = SyncCoordinator(repository: repoA, photoStorage: photosA);
    addTearDown(dbA.close);

    final dbB = AppDatabase(NativeDatabase.memory());
    final repoB = TrackerRepository(dbB);
    final photosB = BikePhotoStorage(baseDirProvider: () async => tempDirB);
    final syncB = SyncCoordinator(repository: repoB, photoStorage: photosB);
    addTearDown(dbB.close);

    // Device A (Mac): adds a bike with photo, component, and a Strava ride
    final fakePhotoBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
    await photosA.savePhotoBytes('tarmac.png', fakePhotoBytes);

    final bikeAId = await repoA.addBike(
      name: 'Tarmac SL7',
      brandModel: 'Specialized',
      photoFileName: 'tarmac.png',
    );
    await repoA.addComponent(
      bikeId: bikeAId,
      name: 'Ultegra Chain',
      category: 'Chain',
      description: 'Waxed 12sp',
      installedAt: DateTime(2026, 1, 1),
    );
    await repoA.importStravaRidesTransaction(
      rides: [
        StravaRideInsert(
          bikeId: bikeAId,
          stravaActivityId: 'strava_shared_1',
          name: 'Morning Loop',
          activityType: 'Ride',
          rideDate: DateTime(2026, 2, 1, 8, 0),
          distanceMeters: DistanceUnit.miles.toMeters(30),
        ),
      ],
    );

    // Device A syncs to cloud -> uploads snapshot + bike photo
    final resA1 = await syncA.syncWith(cloud);
    expect(resA1.bikesCount, 1);
    expect(resA1.photosUploaded, 1);
    expect(cloud.photos.containsKey('tarmac.png'), isTrue);

    // Device B (iPhone) syncs from cloud -> receives bike, component, ride, and downloads photo!
    final resB1 = await syncB.syncWith(cloud);
    expect(resB1.bikesCount, 1);
    expect(resB1.componentsCount, 1);
    expect(resB1.ridesCount, 1);
    expect(resB1.photosDownloaded, 1);
    expect(await photosB.readPhotoBytes('tarmac.png'), equals(fakePhotoBytes));

    // Device B logs a manual ride + adds a second bike, while Device A logs a different ride
    final bikesOnB = await repoB.getAllBikes();
    await repoB.addManualRide(
      bikeId: bikesOnB.first.id,
      name: 'iPhone Quick Spin',
      rideDate: DateTime(2026, 2, 5, 17, 0),
      distanceMeters: DistanceUnit.miles.toMeters(12),
    );
    await repoB.addBike(name: 'Gravel Bike', bikeType: 'Gravel');

    await repoA.addManualRide(
      bikeId: bikeAId,
      name: 'Mac Weekend Ride',
      rideDate: DateTime(2026, 2, 6, 9, 0),
      distanceMeters: DistanceUnit.miles.toMeters(45),
    );

    // Sync B -> cloud, then A -> cloud, then B -> cloud
    await syncB.syncWith(cloud);
    final resA2 = await syncA.syncWith(cloud);
    final resB2 = await syncB.syncWith(cloud);

    // Both devices converge to 2 bikes and all 3 rides without losing either device's offline work!
    expect(resA2.bikesCount, 2);
    expect(resA2.ridesCount, 3);
    expect(resB2.bikesCount, 2);
    expect(resB2.ridesCount, 3);

    // Device A deletes Gravel Bike -> tombstone propagates to Device B on next sync
    final bikesOnA = await repoA.getAllBikes();
    final gravelOnA = bikesOnA.firstWhere((b) => b.name == 'Gravel Bike');
    await repoA.deleteBike(gravelOnA.id);

    await syncA.syncWith(cloud);
    final resB3 = await syncB.syncWith(cloud);
    expect(resB3.bikesCount, 1);
    expect((await repoB.getAllBikes()).single.name, 'Tarmac SL7');
  });
}
