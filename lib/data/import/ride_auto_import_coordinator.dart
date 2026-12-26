import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/services/mileage_calculator.dart';
import '../database/app_database.dart';
import '../notifications/alert_service.dart';
import '../repositories/tracker_repository.dart';
import 'rwgps_api_service.dart';
import 'strava_api_service.dart';

class RideSyncSummary {
  const RideSyncSummary({
    required this.providerName,
    required this.ridesInserted,
    required this.ridesSkippedDuplicate,
    required this.ridesSkippedUnassigned,
    required this.bikesCreated,
    required this.alertsDispatched,
  });

  final String providerName;
  final int ridesInserted;
  final int ridesSkippedDuplicate;
  final int ridesSkippedUnassigned;
  final int bikesCreated;
  final int alertsDispatched;
}

/// Orchestrates incremental ride imports from Strava API v3 and Ride with GPS
/// API v1, maps gear names to local bicycles (auto-creating named bikes when
/// needed), deduplicates against existing rides (including CSV imports), and
/// triggers native maintenance alerts when wear thresholds are crossed.
class RideAutoImportCoordinator {
  const RideAutoImportCoordinator({
    required this.repository,
    required this.stravaService,
    required this.rwgpsService,
    required this.alertService,
  });

  final TrackerRepository repository;
  final StravaApiService stravaService;
  final RwgpsApiService rwgpsService;
  final AlertService alertService;

  Future<RideSyncSummary> syncStrava({
    int? defaultBikeId,
    required DistanceUnit unit,
    required bool alertsEnabled,
    required bool dockBadgeEnabled,
    required double dueSoonThreshold,
    bool forceFullLookback = false,
    String? bellStyle,
  }) async {
    final records = await stravaService.fetchNewCyclingRides(
      forceFullLookback: forceFullLookback,
    );
    return _ingestExternalRecords(
      providerName: 'Strava',
      records: records,
      defaultBikeId: defaultBikeId,
      unit: unit,
      alertsEnabled: alertsEnabled,
      dockBadgeEnabled: dockBadgeEnabled,
      dueSoonThreshold: dueSoonThreshold,
      bellStyle: bellStyle,
    );
  }

  Future<RideSyncSummary> syncRwgps({
    int? defaultBikeId,
    required DistanceUnit unit,
    required bool alertsEnabled,
    required bool dockBadgeEnabled,
    required double dueSoonThreshold,
    bool forceFullLookback = false,
    String? bellStyle,
  }) async {
    final records = await rwgpsService.fetchNewCyclingRides(
      forceFullLookback: forceFullLookback,
    );
    return _ingestExternalRecords(
      providerName: 'Ride with GPS',
      records: records,
      defaultBikeId: defaultBikeId,
      unit: unit,
      alertsEnabled: alertsEnabled,
      dockBadgeEnabled: dockBadgeEnabled,
      dueSoonThreshold: dueSoonThreshold,
      bellStyle: bellStyle,
    );
  }

  /// Syncs every connected external ride provider (Strava and/or RWGPS) and
  /// returns summaries for each provider that ran.
  Future<List<RideSyncSummary>> syncAllConnected({
    int? defaultBikeId,
    required DistanceUnit unit,
    required bool alertsEnabled,
    required bool dockBadgeEnabled,
    required double dueSoonThreshold,
    String? bellStyle,
  }) async {
    final results = <RideSyncSummary>[];

    final stravaStatus = await stravaService.getStatus();
    if (stravaStatus.isConnected) {
      results.add(
        await syncStrava(
          defaultBikeId: defaultBikeId,
          unit: unit,
          alertsEnabled: alertsEnabled,
          dockBadgeEnabled: dockBadgeEnabled,
          dueSoonThreshold: dueSoonThreshold,
          bellStyle: bellStyle,
        ),
      );
    }

    final rwgpsStatus = await rwgpsService.getStatus();
    if (rwgpsStatus.isConnected) {
      results.add(
        await syncRwgps(
          defaultBikeId: defaultBikeId,
          unit: unit,
          alertsEnabled: alertsEnabled,
          dockBadgeEnabled: dockBadgeEnabled,
          dueSoonThreshold: dueSoonThreshold,
          bellStyle: bellStyle,
        ),
      );
    }

    return results;
  }

  Future<RideSyncSummary> _ingestExternalRecords({
    required String providerName,
    required List<ExternalRideRecord> records,
    required int? defaultBikeId,
    required DistanceUnit unit,
    required bool alertsEnabled,
    required bool dockBadgeEnabled,
    required double dueSoonThreshold,
    String? bellStyle,
  }) async {
    final existingIds = await repository.getExistingStravaActivityIds();
    final bikes = List<Bike>.from(await repository.getAllBikes());

    final validDefaultBikeId = (defaultBikeId != null &&
            bikes.any((b) => b.id == defaultBikeId))
        ? defaultBikeId
        : null;

    final inserts = <StravaRideInsert>[];
    var bikesCreated = 0;
    var skippedDuplicate = 0;
    var skippedUnassigned = 0;
    final seenInBatch = <String>{};

    for (final rec in records) {
      if (existingIds.contains(rec.externalId) ||
          seenInBatch.contains(rec.externalId)) {
        skippedDuplicate++;
        continue;
      }
      seenInBatch.add(rec.externalId);

      int? targetBikeId;
      final gearName = rec.gearName?.trim() ?? '';

      if (gearName.isNotEmpty) {
        final matched = _findMatchingBike(gearName, bikes);
        if (matched != null) {
          targetBikeId = matched.id;
        } else {
          // Auto-create a bike for newly encountered named gear!
          final inferredStyle = inferBikeBarStyle(name: gearName);
          final inferredType = _inferBikeTypeFromActivity(rec.activityType);
          final newId = await repository.addBike(
            name: gearName,
            bikeType: inferredType,
            stravaGearName: gearName,
            iconStyle: inferredStyle.storageKey,
          );
          targetBikeId = newId;
          bikesCreated++;
          final refreshed = await repository.getAllBikes();
          bikes
            ..clear()
            ..addAll(refreshed);
        }
      } else if (validDefaultBikeId != null) {
        targetBikeId = validDefaultBikeId;
      } else {
        skippedUnassigned++;
        continue;
      }

      inserts.add(
        StravaRideInsert(
          bikeId: targetBikeId,
          stravaActivityId: rec.externalId,
          name: rec.name,
          activityType: rec.activityType,
          rideDate: rec.rideDate,
          distanceMeters: rec.distanceMeters,
          movingTimeSeconds: rec.movingTimeSeconds,
          elevationGainMeters: rec.elevationGainMeters,
          source: rec.source,
          notes: rec.notes,
        ),
      );
    }

    final commit = await repository.importStravaRidesTransaction(
      rides: inserts,
      bikesCreated: bikesCreated,
    );

    // Recompute fleet stats and dispatch threshold-crossing OS alerts
    final alertsSent = await evaluateFleetAlerts(
      unit: unit,
      alertsEnabled: alertsEnabled,
      dockBadgeEnabled: dockBadgeEnabled,
      dueSoonThreshold: dueSoonThreshold,
      bellStyle: bellStyle,
    );

    return RideSyncSummary(
      providerName: providerName,
      ridesInserted: commit.ridesInserted,
      ridesSkippedDuplicate: skippedDuplicate + commit.ridesSkippedDuplicate,
      ridesSkippedUnassigned: skippedUnassigned,
      bikesCreated: bikesCreated,
      alertsDispatched: alertsSent,
    );
  }

  /// Recomputes fleet component wear from local SQLite and notifies on newly
  /// crossed thresholds.
  Future<int> evaluateFleetAlerts({
    required DistanceUnit unit,
    required bool alertsEnabled,
    required bool dockBadgeEnabled,
    required double dueSoonThreshold,
    String? bellStyle,
  }) async {
    final bikes = await repository.getAllBikes();
    final components = await repository.getAllComponents();
    final services = await repository.getAllServiceEvents();
    final rides = await repository.getAllRides();

    final bikeStats = bikes
        .map(
          (bike) => MileageCalculator.computeBikeStats(
            bike: bike,
            allRides: rides,
            allComponents: components,
            allServiceEvents: services,
            dueSoonThreshold: dueSoonThreshold,
          ),
        )
        .toList();

    final fleet = MileageCalculator.computeFleetOverview(
      bikeStatsList: bikeStats,
    );

    final sent = await alertService.evaluateAndNotify(
      fleet: fleet,
      unit: unit,
      alertsEnabled: alertsEnabled,
      dockBadgeEnabled: dockBadgeEnabled,
      bellStyle: bellStyle,
    );
    return sent.length;
  }

  static Bike? _findMatchingBike(String gearName, List<Bike> bikes) {
    final lower = gearName.trim().toLowerCase();
    for (final b in bikes) {
      if ((b.stravaGearName ?? '').trim().toLowerCase() == lower) {
        return b;
      }
    }
    for (final b in bikes) {
      if (b.name.trim().toLowerCase() == lower) {
        return b;
      }
    }
    return null;
  }

  static String _inferBikeTypeFromActivity(String activityType) {
    final lower = activityType.toLowerCase();
    if (lower.contains('gravel')) return 'Gravel';
    if (lower.contains('mountain')) return 'Mountain';
    if (lower.contains('e-bike')) return 'E-Bike';
    if (lower.contains('virtual')) return 'Indoor Trainer';
    return 'Road';
  }
}
