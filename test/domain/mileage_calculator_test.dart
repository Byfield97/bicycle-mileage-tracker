import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/domain/models/bike_bar_style.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:bicycle_mileage_tracker/domain/models/mileage_stats.dart';
import 'package:bicycle_mileage_tracker/domain/services/mileage_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final bike = Bike(
    id: 1,
    syncId: 'bike-1',
    name: 'Tarmac SL7',
    modelYear: 2024,
    brand: 'Specialized',
    model: 'Tarmac SL7',
    brandModel: '2024 Specialized Tarmac SL7',
    serialNumber: 'WSBC00123456',
    bikeType: 'Road',
    stravaGearName: 'Specialized Tarmac SL7',
    initialDistanceMeters: DistanceUnit.miles.toMeters(500),
    notes: '',
    photoFileName: null,
    iconStyle: 'road',
    iconCompanion: 'none',
    isArchived: false,
    createdAt: DateTime(2025, 1, 1),
    updatedAt: DateTime(2025, 1, 1),
  );

  Ride makeRide(int id, DateTime date, double miles, {int bikeId = 1}) {
    return Ride(
      id: id,
      syncId: 'ride-$id',
      bikeId: bikeId,
      stravaActivityId: 'strava_$id',
      name: 'Ride $id',
      activityType: 'Ride',
      rideDate: date,
      distanceMeters: DistanceUnit.miles.toMeters(miles),
      movingTimeSeconds: 3600,
      elevationGainMeters: 300,
      source: 'strava',
      notes: '',
      updatedAt: date,
    );
  }

  group('MileageCalculator', () {
    test('computes bike total mileage including baseline + rides', () {
      final rides = [
        makeRide(1, DateTime(2026, 1, 10, 8, 0), 30),
        makeRide(2, DateTime(2026, 1, 12, 8, 0), 45.5),
        makeRide(3, DateTime(2026, 1, 15, 8, 0), 20, bikeId: 2), // other bike
      ];

      final stats = MileageCalculator.computeBikeStats(
        bike: bike,
        allRides: rides,
        allComponents: const [],
        allServiceEvents: const [],
      );

      expect(stats.rideCount, 2);
      expect(
        DistanceUnit.miles.fromMeters(stats.totalDistanceMeters),
        closeTo(575.5, 0.001),
      );
      expect(
        DistanceUnit.miles.fromMeters(stats.riddenDistanceMeters),
        closeTo(75.5, 0.001),
      );
      expect(stats.lastRideDate, DateTime(2026, 1, 12, 8, 0));
    });

    test('computes component lifetime and service reset mileage accurately', () {
      final chain = BikeComponent(
        id: 10,
        syncId: 'comp-10',
        bikeId: 1,
        name: 'Ultegra 12sp Chain',
        category: 'Chain',
        description: 'Hot-waxed CN-M8100',
        installedAt: DateTime(2026, 1, 5, 0, 0, 0),
        retiredAt: null,
        initialDistanceMeters: DistanceUnit.miles.toMeters(100),
        serviceIntervalMeters: DistanceUnit.miles.toMeters(250),
        notes: '',
        updatedAt: DateTime(2026, 1, 5),
      );

      final rides = [
        makeRide(1, DateTime(2026, 1, 1, 9, 0), 50), // before install -> excluded
        makeRide(2, DateTime(2026, 1, 5, 9, 0), 40), // on install date -> included
        makeRide(3, DateTime(2026, 1, 10, 9, 0), 60), // before service
        makeRide(4, DateTime(2026, 1, 15, 9, 0), 30), // after service
        makeRide(5, DateTime(2026, 1, 20, 9, 0), 25), // after inspection
      ];

      final services = [
        ServiceEvent(
          id: 1,
          syncId: 'srv-1',
          componentId: 10,
          servicedAt: DateTime(2026, 1, 10, 23, 59, 59), // resets counter
          description: 'Re-waxed chain',
          resetsServiceCounter: true,
          updatedAt: DateTime(2026, 1, 10, 23, 59, 59),
        ),
        ServiceEvent(
          id: 2,
          syncId: 'srv-2',
          componentId: 10,
          servicedAt: DateTime(2026, 1, 18, 23, 59, 59), // inspection only
          description: 'Checked chain stretch: 0.25%',
          resetsServiceCounter: false,
          updatedAt: DateTime(2026, 1, 18, 23, 59, 59),
        ),
      ];

      final stats = MileageCalculator.computeComponentStats(
        component: chain,
        bikeRides: rides,
        componentServices: services,
      );

      // Total = 100 initial + 40 + 60 + 30 + 25 = 255 mi
      expect(
        DistanceUnit.miles.fromMeters(stats.totalDistanceMeters),
        closeTo(255.0, 0.001),
      );
      // Since last resetting service (Jan 10 EOD) = 30 + 25 = 55 mi (inspection on Jan 18 did NOT reset!)
      expect(
        DistanceUnit.miles.fromMeters(stats.distanceSinceServiceMeters),
        closeTo(55.0, 0.001),
      );
      expect(stats.lastServicedAt, DateTime(2026, 1, 18, 23, 59, 59));
      expect(stats.lastResettingServiceAt, DateTime(2026, 1, 10, 23, 59, 59));
      expect(stats.status, MaintenanceStatus.healthy);
    });

    test('same-day retire & replace avoids double counting rides', () {
      final swapTime = DateTime(2026, 2, 1, 14, 0, 0);

      final oldTire = BikeComponent(
        id: 20,
        syncId: 'comp-20',
        bikeId: 1,
        name: 'GP5000 Rear (Old)',
        category: 'Rear Tire',
        description: '28mm clincher',
        installedAt: DateTime(2026, 1, 1),
        retiredAt: swapTime,
        initialDistanceMeters: 0,
        serviceIntervalMeters: DistanceUnit.miles.toMeters(2500),
        notes: '',
        updatedAt: swapTime,
      );

      final newTire = BikeComponent(
        id: 21,
        syncId: 'comp-21',
        bikeId: 1,
        name: 'GP5000 Rear (New)',
        category: 'Rear Tire',
        description: '30mm tubeless',
        installedAt: swapTime,
        retiredAt: null,
        initialDistanceMeters: 0,
        serviceIntervalMeters: DistanceUnit.miles.toMeters(2500),
        notes: '',
        updatedAt: swapTime,
      );

      final rides = [
        makeRide(1, DateTime(2026, 2, 1, 9, 0), 40), // morning ride before swap
        makeRide(2, DateTime(2026, 2, 1, 16, 0), 15), // afternoon test ride after swap
      ];

      final oldStats = MileageCalculator.computeComponentStats(
        component: oldTire,
        bikeRides: rides,
        componentServices: const [],
      );
      final newStats = MileageCalculator.computeComponentStats(
        component: newTire,
        bikeRides: rides,
        componentServices: const [],
      );

      expect(
        DistanceUnit.miles.fromMeters(oldStats.totalDistanceMeters),
        closeTo(40.0, 0.001),
      );
      expect(
        DistanceUnit.miles.fromMeters(newStats.totalDistanceMeters),
        closeTo(15.0, 0.001),
      );
      expect(oldStats.isRetired, isTrue);
      expect(newStats.isRetired, isFalse);
    });

    test('flags dueSoon at >=80% and overdue at >=100%', () {
      final dueSoonComp = BikeComponent(
        id: 30,
        syncId: 'comp-30',
        bikeId: 1,
        name: 'Sealant',
        category: 'Tubeless Sealant',
        description: 'Orange Seal',
        installedAt: DateTime(2026, 1, 1),
        retiredAt: null,
        initialDistanceMeters: DistanceUnit.miles.toMeters(850),
        serviceIntervalMeters: DistanceUnit.miles.toMeters(1000),
        notes: '',
        updatedAt: DateTime(2026, 1, 1),
      );

      final overdueComp = BikeComponent(
        id: 31,
        syncId: 'comp-31',
        bikeId: 1,
        name: 'Brake Pads',
        category: 'Brake Pads',
        description: 'Shimano L05A resin',
        installedAt: DateTime(2026, 1, 1),
        retiredAt: null,
        initialDistanceMeters: DistanceUnit.miles.toMeters(1550),
        serviceIntervalMeters: DistanceUnit.miles.toMeters(1500),
        notes: '',
        updatedAt: DateTime(2026, 1, 1),
      );

      final bikeStats = MileageCalculator.computeBikeStats(
        bike: bike,
        allRides: const [],
        allComponents: [dueSoonComp, overdueComp],
        allServiceEvents: const [],
      );

      final fleet = MileageCalculator.computeFleetOverview(
        bikeStatsList: [bikeStats],
      );

      expect(bikeStats.dueSoonComponentCount, 1);
      expect(bikeStats.overdueComponentCount, 1);
      expect(fleet.alerts.length, 2);
      // Highest wear % appears first (Brake Pads 103% before Sealant 85%)
      expect(fleet.alerts.first.componentStats.component.id, 31);
      expect(
        fleet.alerts.first.componentStats.status,
        MaintenanceStatus.overdue,
      );
      expect(
        fleet.alerts.last.componentStats.status,
        MaintenanceStatus.dueSoon,
      );
    });

    test('computes yearly breakdown and overall lifetime mileage accurately', () {
      final rides = [
        makeRide(1, DateTime(2024, 5, 10, 9, 0), 120),
        makeRide(2, DateTime(2025, 4, 12, 9, 0), 80),
        makeRide(3, DateTime(2025, 9, 20, 9, 0), 170),
        makeRide(4, DateTime(2026, 2, 15, 9, 0), 60),
      ];

      final bikeStats = MileageCalculator.computeBikeStats(
        bike: bike, // 500 mi baseline
        allRides: rides,
        allComponents: const [],
        allServiceEvents: const [],
      );

      final bd = bikeStats.mileageBreakdown;
      // Lifetime = 500 baseline + (120 + 80 + 170 + 60) = 930 mi
      expect(
        DistanceUnit.miles.fromMeters(bd.lifetimeTotalMeters),
        closeTo(930.0, 0.001),
      );
      expect(
        DistanceUnit.miles.fromMeters(bd.baselineMeters),
        closeTo(500.0, 0.001),
      );
      expect(
        DistanceUnit.miles.fromMeters(bd.trackedRidesMeters),
        closeTo(430.0, 0.001),
      );
      expect(bd.yearlyStats.map((y) => y.year).toList(), [2026, 2025, 2024]);
      expect(bd.peakYear, 2025);
      expect(
        DistanceUnit.miles.fromMeters(bd.yearlyStats[1].distanceMeters),
        closeTo(250.0, 0.001),
      );
      expect(bd.yearlyStats[1].rideCount, 2);

      // Fleet overview aggregates across bikes cleanly
      final fleet = MileageCalculator.computeFleetOverview(
        bikeStatsList: [bikeStats],
      );
      expect(fleet.mileageBreakdown.peakYear, 2025);
      expect(
        DistanceUnit.miles.fromMeters(fleet.mileageBreakdown.lifetimeTotalMeters),
        closeTo(930.0, 0.001),
      );
    });

    test('infers BikeBar styles accurately from bike names and types', () {
      expect(
        inferBikeBarStyle(name: "'79 Univega Gran Turismo", bikeType: 'Road'),
        BikeBarStyle.univegaGranTurismo,
      );
      expect(
        inferBikeBarStyle(name: 'Tarran T1 Pro e-Cargo Bike', bikeType: 'E-Cargo Bike'),
        BikeBarStyle.tarranT1Pro,
      );
      expect(
        inferBikeBarStyle(name: 'Xtracycle Swoop', bikeType: 'Cargo Bike'),
        BikeBarStyle.longTailCargo,
      );
      expect(
        inferBikeBarStyle(name: 'Santa Cruz Tallboy', bikeType: 'Mountain'),
        BikeBarStyle.mtb,
      );
    });
  });
}
