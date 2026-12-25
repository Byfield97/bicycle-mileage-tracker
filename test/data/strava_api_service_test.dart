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

class _NoopNotificationTransport implements NotificationTransport {
  final List<MaintenanceNotificationMessage> sent = [];
  int lastBadge = 0;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> showNotification(MaintenanceNotificationMessage message) async {
    sent.add(message);
  }

  @override
  Future<void> setDockBadge(int count) async {
    lastBadge = count;
  }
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
    tempDir = await Directory.systemTemp.createTemp('strava_api_test_');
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
      'refreshes expired token with rotated refresh_token, filters cycling activities, caches gear lookups, and deduplicates CSV imports',
      () async {
    var refreshCalls = 0;
    var gearCalls = 0;

    // Seed an expired token bundle to exercise token refresh + rotation
    final tokensFile = File(p.join(tempDir.path, 'strava_oauth_tokens.json'));
    await tokensFile.writeAsString(
      jsonEncode({
        'access_token': 'old_access',
        'refresh_token': 'old_refresh',
        'expires_at': 1000, // far in the past
        'athlete_name': 'Alex Rider',
      }),
    );

    final mockClient = MockClient((req) async {
      if (req.url.path == '/oauth/token') {
        refreshCalls++;
        expect(req.bodyFields['grant_type'], 'refresh_token');
        expect(req.bodyFields['refresh_token'], 'old_refresh');
        return http.Response(
          jsonEncode({
            'access_token': 'fresh_access',
            'refresh_token': 'rotated_refresh_2',
            'expires_at':
                DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 + 3600,
          }),
          200,
        );
      }

      if (req.url.path == '/api/v3/athlete/activities') {
        expect(req.headers['Authorization'], 'Bearer fresh_access');
        return http.Response(
          jsonEncode([
            {
              'id': 9001,
              'name': 'Morning Commute',
              'sport_type': 'Ride',
              'start_date_local': '2026-10-01T08:00:00Z',
              'distance': 16093.4,
              'moving_time': 2400,
              'total_elevation_gain': 120.5,
              'gear_id': 'b123',
            },
            {
              'id': 9002,
              'name': 'Trail Run',
              'sport_type': 'Run',
              'start_date_local': '2026-10-02T07:00:00Z',
              'distance': 8000,
              'moving_time': 2100,
            },
            {
              'id': 9003,
              'name': 'Gravel Loop',
              'sport_type': 'GravelRide',
              'start_date_local': '2026-10-03T09:30:00Z',
              'distance': 32186.8,
              'moving_time': 4800,
              'total_elevation_gain': 410.0,
              'gear_id': 'b123',
            },
          ]),
          200,
        );
      }

      if (req.url.path == '/api/v3/gear/b123') {
        gearCalls++;
        return http.Response(
          jsonEncode({
            'id': 'b123',
            'name': 'Canyon Grail CF',
          }),
          200,
        );
      }

      return http.Response('Not Found', 404);
    });

    final strava = StravaApiService(
      httpClient: mockClient,
      baseDirProvider: () async => tempDir,
    );
    await strava.saveCredentials(clientId: '12345', clientSecret: 'secret_abc');

    final rwgps = RwgpsApiService(
      httpClient: mockClient,
      baseDirProvider: () async => tempDir,
    );
    final transport = _NoopNotificationTransport();
    final coordinator = RideAutoImportCoordinator(
      repository: repo,
      stravaService: strava,
      rwgpsService: rwgps,
      alertService: AlertService(transport: transport),
    );

    // Pre-insert ride 9001 as if it had already been imported from Strava CSV
    final existingBikeId = await repo.addBike(
      name: 'Canyon Grail CF',
      bikeType: 'Gravel',
      stravaGearName: 'Canyon Grail CF',
    );
    await repo.importStravaRidesTransaction(
      rides: [
        StravaRideInsert(
          bikeId: existingBikeId,
          stravaActivityId: '9001',
          name: 'Morning Commute (CSV)',
          activityType: 'Ride',
          rideDate: DateTime(2026, 10, 1),
          distanceMeters: 16093.4,
        ),
      ],
      bikesCreated: 0,
    );

    final summary = await coordinator.syncStrava(
      unit: DistanceUnit.miles,
      alertsEnabled: true,
      dockBadgeEnabled: true,
      dueSoonThreshold: 0.80,
    );

    expect(refreshCalls, 1);
    expect(gearCalls, 1, reason: 'gear_id b123 should be fetched once & cached');
    expect(summary.ridesInserted, 1, reason: '9001 deduped, 9002 Run ignored, 9003 inserted');
    expect(summary.ridesSkippedDuplicate, 1);
    expect(summary.bikesCreated, 0);

    // Confirm rotated refresh token was persisted
    final savedTokens =
        jsonDecode(await tokensFile.readAsString()) as Map<String, dynamic>;
    expect(savedTokens['refresh_token'], 'rotated_refresh_2');
    expect(savedTokens['access_token'], 'fresh_access');

    final allRides = await repo.getAllRides();
    expect(allRides.length, 2);
    final imported = allRides.firstWhere((r) => r.stravaActivityId == '9003');
    expect(imported.source, 'strava');
    expect(imported.activityType, 'Gravel Ride');
    expect(imported.bikeId, existingBikeId);
  });
}
