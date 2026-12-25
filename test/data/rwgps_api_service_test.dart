import 'dart:convert';
import 'dart:io';

import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/import/ride_auto_import_coordinator.dart';
import 'package:bicycle_mileage_tracker/data/import/rwgps_api_service.dart';
import 'package:bicycle_mileage_tracker/data/import/strava_api_service.dart';
import 'package:bicycle_mileage_tracker/data/notifications/alert_service.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class _SilentTransport implements NotificationTransport {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> showNotification(MaintenanceNotificationMessage message) async {}

  @override
  Future<void> setDockBadge(int count) async {}
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late TrackerRepository repo;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('rwgps_api_test_');
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackerRepository(db);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
      'exchanges credentials for auth_token without storing password, imports RWGPS trips with rwgps:<id> prefix, and routes unassigned rides to default bike',
      () async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final mockClient = MockClient((req) async {
      if (req.url.path == '/api/v1/auth_tokens.json' && req.method == 'POST') {
        expect(req.headers['x-rwgps-api-key'], 'my_rwgps_key');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['user']['email'], 'cyclist@example.com');
        expect(body['user']['password'], 'topsecret');
        return http.Response(
          jsonEncode({
            'auth_token': {
              'auth_token': 'rwgps_tok_xyz',
              'user': {'name': 'Sam Cyclist'},
            },
          }),
          201,
        );
      }

      if (req.url.path == '/api/v1/trips.json' && req.method == 'GET') {
        expect(req.headers['x-rwgps-api-key'], 'my_rwgps_key');
        expect(req.headers['x-rwgps-auth-token'], 'rwgps_tok_xyz');
        return http.Response(
          jsonEncode({
            'trips': [
              {
                'id': 55501,
                'name': 'Sunday Coffee Spin',
                'activity_type': 'cycling:road',
                'departed_at': nowIso,
                'distance': 42000.0,
                'moving_time': 5400,
                'elevation_gain': 380.0,
                'gear': {'id': 77, 'name': 'Surly Midnight Special'},
              },
              {
                'id': 55502,
                'name': 'Quick Errand',
                'activity_type': 'cycling',
                'departed_at': nowIso,
                'distance': 5200.0,
                'duration': 1100,
              },
              {
                'id': 55503,
                'name': 'Evening Hike',
                'activity_type': 'hiking',
                'departed_at': nowIso,
                'distance': 6000.0,
              },
            ],
          }),
          200,
        );
      }

      return http.Response('Not Found', 404);
    });

    final rwgps = RwgpsApiService(
      httpClient: mockClient,
      baseDirProvider: () async => tempDir,
    );
    final strava = StravaApiService(
      httpClient: mockClient,
      baseDirProvider: () async => tempDir,
    );

    await rwgps.connectWithCredentials(
      apiKey: 'my_rwgps_key',
      email: 'cyclist@example.com',
      password: 'topsecret',
    );

    // Ensure password is never stored on disk
    final authContent =
        await File(p.join(tempDir.path, 'rwgps_auth.json')).readAsString();
    expect(authContent.contains('topsecret'), isFalse);
    expect(authContent.contains('rwgps_tok_xyz'), isTrue);

    final status = await rwgps.getStatus();
    expect(status.isConnected, isTrue);
    expect(status.userLabel, 'Sam Cyclist');

    // Create a default fallback bike for unassigned trips
    final fallbackBikeId = await repo.addBike(
      name: 'Town Commuter',
      bikeType: 'Commuter',
    );

    final coordinator = RideAutoImportCoordinator(
      repository: repo,
      stravaService: strava,
      rwgpsService: rwgps,
      alertService: AlertService(transport: _SilentTransport()),
    );

    final firstSync = await coordinator.syncRwgps(
      defaultBikeId: fallbackBikeId,
      unit: DistanceUnit.miles,
      alertsEnabled: false,
      dockBadgeEnabled: false,
      dueSoonThreshold: 0.80,
    );

    expect(firstSync.ridesInserted, 2);
    expect(firstSync.bikesCreated, 1, reason: 'Auto-created Surly Midnight Special');
    expect(firstSync.ridesSkippedUnassigned, 0);

    final rides = await repo.getAllRides();
    expect(rides.length, 2);
    expect(rides.every((r) => r.source == 'rwgps'), isTrue);
    expect(rides.any((r) => r.stravaActivityId == 'rwgps:55501'), isTrue);
    expect(
      rides
          .firstWhere((r) => r.stravaActivityId == 'rwgps:55502')
          .bikeId,
      fallbackBikeId,
    );

    // Second sync should deduplicate both rides cleanly
    final secondSync = await coordinator.syncRwgps(
      defaultBikeId: fallbackBikeId,
      unit: DistanceUnit.miles,
      alertsEnabled: false,
      dockBadgeEnabled: false,
      dueSoonThreshold: 0.80,
    );
    expect(secondSync.ridesInserted, 0);
    expect(secondSync.ridesSkippedDuplicate, 2);
  });
}
