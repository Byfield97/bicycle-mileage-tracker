import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/notifications/alert_service.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:bicycle_mileage_tracker/domain/models/mileage_stats.dart';
import 'package:bicycle_mileage_tracker/domain/services/mileage_calculator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingTransport implements NotificationTransport {
  final List<MaintenanceNotificationMessage> notifications = [];
  final List<int> badgeUpdates = [];

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> showNotification(MaintenanceNotificationMessage message) async {
    notifications.add(message);
  }

  @override
  Future<void> setDockBadge(int count) async {
    badgeUpdates.add(count);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Bike makeBike() => Bike(
        id: 1,
        syncId: 'bike-1',
        name: 'Road Rocket',
        brandModel: 'Road Rocket',
        brand: 'Canyon',
        model: 'Aeroad',
        serialNumber: '',
        bikeType: 'Road',
        initialDistanceMeters: 0,
        notes: '',
        isArchived: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

  BikeComponent makeChain() => BikeComponent(
        id: 10,
        syncId: 'comp-10',
        bikeId: 1,
        name: 'Shimano 12-Speed Chain',
        category: 'Chain',
        description: 'Waxed chain',
        installedAt: DateTime(2026, 1, 1),
        initialDistanceMeters: 0,
        serviceIntervalMeters: 100000, // 100 km
        notes: '',
        updatedAt: DateTime(2026, 1, 1),
      );

  Ride makeRide(int id, DateTime date, double meters) => Ride(
        id: id,
        syncId: 'ride-$id',
        bikeId: 1,
        name: 'Ride $id',
        activityType: 'Ride',
        rideDate: date,
        distanceMeters: meters,
        source: 'strava',
        notes: '',
        updatedAt: date,
      );

  FleetOverviewStats computeFleet({
    required Bike bike,
    required BikeComponent chain,
    required List<Ride> rides,
    required List<ServiceEvent> services,
    double dueSoonThreshold = 0.80,
  }) {
    final bikeStats = MileageCalculator.computeBikeStats(
      bike: bike,
      allRides: rides,
      allComponents: [chain],
      allServiceEvents: services,
      dueSoonThreshold: dueSoonThreshold,
    );
    return MileageCalculator.computeFleetOverview(bikeStatsList: [bikeStats]);
  }

  test(
      'notifies once on dueSoon, does not duplicate, notifies on overdue, and resets after service',
      () async {
    final transport = _RecordingTransport();
    final alertService = AlertService(transport: transport);
    final bike = makeBike();
    final chain = makeChain();

    // 1. Healthy (50%) -> no notification, dock badge = 0
    final fleet50 = computeFleet(
      bike: bike,
      chain: chain,
      rides: [makeRide(1, DateTime(2026, 2, 1), 50000)],
      services: const [],
    );
    var sent = await alertService.evaluateAndNotify(
      fleet: fleet50,
      unit: DistanceUnit.kilometers,
      alertsEnabled: true,
      dockBadgeEnabled: true,
    );
    expect(sent, isEmpty);
    expect(transport.badgeUpdates.last, 0);

    // 2. Crosses Due Soon (85%) -> fires once, dock badge = 1
    final fleet85 = computeFleet(
      bike: bike,
      chain: chain,
      rides: [makeRide(1, DateTime(2026, 2, 1), 85000)],
      services: const [],
    );
    sent = await alertService.evaluateAndNotify(
      fleet: fleet85,
      unit: DistanceUnit.kilometers,
      alertsEnabled: true,
      dockBadgeEnabled: true,
    );
    expect(sent.length, 1);
    expect(sent.single.title, contains('Service Due Soon'));
    expect(transport.badgeUpdates.last, 1);

    // 3. Re-evaluating at 90% (still dueSoon) -> no spam!
    final fleet90 = computeFleet(
      bike: bike,
      chain: chain,
      rides: [makeRide(1, DateTime(2026, 2, 1), 90000)],
      services: const [],
    );
    sent = await alertService.evaluateAndNotify(
      fleet: fleet90,
      unit: DistanceUnit.kilometers,
      alertsEnabled: true,
      dockBadgeEnabled: true,
    );
    expect(sent, isEmpty);

    // 4. Crosses Overdue (105%) -> fires Overdue notification
    final fleet105 = computeFleet(
      bike: bike,
      chain: chain,
      rides: [makeRide(1, DateTime(2026, 2, 1), 105000)],
      services: const [],
    );
    sent = await alertService.evaluateAndNotify(
      fleet: fleet105,
      unit: DistanceUnit.kilometers,
      alertsEnabled: true,
      dockBadgeEnabled: true,
    );
    expect(sent.length, 1);
    expect(sent.single.title, contains('Service Overdue'));

    // 5. Service logged -> healthy again, clears badge & resets history
    final service = ServiceEvent(
      id: 99,
      syncId: 'svc-99',
      componentId: 10,
      servicedAt: DateTime(2026, 3, 1),
      description: 'Fresh chain',
      resetsServiceCounter: true,
      updatedAt: DateTime(2026, 3, 1),
    );
    final fleetReset = computeFleet(
      bike: bike,
      chain: chain,
      rides: [makeRide(1, DateTime(2026, 2, 1), 105000)],
      services: [service],
    );
    sent = await alertService.evaluateAndNotify(
      fleet: fleetReset,
      unit: DistanceUnit.kilometers,
      alertsEnabled: true,
      dockBadgeEnabled: true,
    );
    expect(sent, isEmpty);
    expect(transport.badgeUpdates.last, 0);

    // 6. New ride after service crosses Due Soon again -> notifies fresh!
    final fleetNextCycle = computeFleet(
      bike: bike,
      chain: chain,
      rides: [
        makeRide(1, DateTime(2026, 2, 1), 105000),
        makeRide(2, DateTime(2026, 3, 15), 82000),
      ],
      services: [service],
    );
    sent = await alertService.evaluateAndNotify(
      fleet: fleetNextCycle,
      unit: DistanceUnit.kilometers,
      alertsEnabled: true,
      dockBadgeEnabled: true,
    );
    expect(sent.length, 1);
    expect(sent.single.title, contains('Service Due Soon'));

    // 7. Respects alertsEnabled=false and dockBadgeEnabled=false
    final fleetDisabled = computeFleet(
      bike: bike,
      chain: chain,
      rides: [
        makeRide(1, DateTime(2026, 2, 1), 105000),
        makeRide(2, DateTime(2026, 3, 15), 115000),
      ],
      services: [service],
    );
    sent = await alertService.evaluateAndNotify(
      fleet: fleetDisabled,
      unit: DistanceUnit.kilometers,
      alertsEnabled: false,
      dockBadgeEnabled: false,
    );
    expect(sent, isEmpty);
    expect(transport.badgeUpdates.last, 0);
  });
}
