import '../../data/database/app_database.dart';
import '../models/mileage_stats.dart';

class MileageCalculator {
  const MileageCalculator._();

  /// Computes a lifetime + year-by-year breakdown from [rides] and an optional
  /// [baselineMeters] (pre-Strava/starting mileage).
  static LifetimeMileageBreakdown computeMileageBreakdown({
    required List<Ride> rides,
    double baselineMeters = 0.0,
  }) {
    final distByYear = <int, double>{};
    final countByYear = <int, int>{};
    final elevByYear = <int, double>{};

    var trackedMeters = 0.0;
    var totalElev = 0.0;

    for (final ride in rides) {
      final year = ride.rideDate.year;
      final elev = ride.elevationGainMeters ?? 0.0;
      trackedMeters += ride.distanceMeters;
      totalElev += elev;
      distByYear[year] = (distByYear[year] ?? 0.0) + ride.distanceMeters;
      countByYear[year] = (countByYear[year] ?? 0) + 1;
      elevByYear[year] = (elevByYear[year] ?? 0.0) + elev;
    }

    final years = distByYear.keys.toList()..sort((a, b) => b.compareTo(a));
    final yearly = years
        .map(
          (y) => YearlyMileageStat(
            year: y,
            distanceMeters: distByYear[y] ?? 0.0,
            rideCount: countByYear[y] ?? 0,
            elevationGainMeters: elevByYear[y] ?? 0.0,
          ),
        )
        .toList();

    return LifetimeMileageBreakdown(
      lifetimeTotalMeters: baselineMeters + trackedMeters,
      baselineMeters: baselineMeters,
      trackedRidesMeters: trackedMeters,
      totalRideCount: rides.length,
      totalElevationMeters: totalElev,
      yearlyStats: yearly,
    );
  }

  /// Computes mileage and service status for a single [component].
  static ComponentMileageStats computeComponentStats({
    required BikeComponent component,
    required List<Ride> bikeRides,
    required List<ServiceEvent> componentServices,
    double dueSoonThreshold = 0.80,
  }) {
    final activeRides = bikeRides.where((ride) {
      if (ride.bikeId != component.bikeId) return false;
      final afterInstall = !ride.rideDate.isBefore(component.installedAt);
      final beforeRetire = component.retiredAt == null ||
          ride.rideDate.isBefore(component.retiredAt!);
      return afterInstall && beforeRetire;
    }).toList();

    final riddenMeters = activeRides.fold<double>(
      0.0,
      (sum, ride) => sum + ride.distanceMeters,
    );
    final totalMeters = component.initialDistanceMeters + riddenMeters;

    final sortedServices = List<ServiceEvent>.from(componentServices)
      ..sort((a, b) => b.servicedAt.compareTo(a.servicedAt));

    final latestAnyService =
        sortedServices.isEmpty ? null : sortedServices.first.servicedAt;

    ServiceEvent? latestResetService;
    for (final event in sortedServices) {
      if (event.resetsServiceCounter) {
        latestResetService = event;
        break;
      }
    }

    final double sinceServiceMeters;
    if (latestResetService == null) {
      sinceServiceMeters = totalMeters;
    } else {
      final resetAt = latestResetService.servicedAt;
      sinceServiceMeters = activeRides
          .where((ride) => ride.rideDate.isAfter(resetAt))
          .fold<double>(0.0, (sum, ride) => sum + ride.distanceMeters);
    }

    return ComponentMileageStats(
      component: component,
      totalDistanceMeters: totalMeters,
      distanceSinceServiceMeters: sinceServiceMeters,
      rideCount: activeRides.length,
      serviceCount: componentServices.length,
      lastServicedAt: latestAnyService,
      lastResettingServiceAt: latestResetService?.servicedAt,
      dueSoonThreshold: dueSoonThreshold,
    );
  }

  static BikeMileageStats computeBikeStats({
    required Bike bike,
    required List<Ride> allRides,
    required List<BikeComponent> allComponents,
    required List<ServiceEvent> allServiceEvents,
    double dueSoonThreshold = 0.80,
  }) {
    final bikeRides = allRides.where((r) => r.bikeId == bike.id).toList();
    final breakdown = computeMileageBreakdown(
      rides: bikeRides,
      baselineMeters: bike.initialDistanceMeters,
    );

    DateTime? lastRideDate;
    for (final ride in bikeRides) {
      if (lastRideDate == null || ride.rideDate.isAfter(lastRideDate)) {
        lastRideDate = ride.rideDate;
      }
    }

    final servicesByComponent = <int, List<ServiceEvent>>{};
    for (final event in allServiceEvents) {
      servicesByComponent.putIfAbsent(event.componentId, () => []).add(event);
    }

    final bikeComponents =
        allComponents.where((c) => c.bikeId == bike.id).toList();

    final active = <ComponentMileageStats>[];
    final retired = <ComponentMileageStats>[];

    for (final comp in bikeComponents) {
      final stats = computeComponentStats(
        component: comp,
        bikeRides: bikeRides,
        componentServices: servicesByComponent[comp.id] ?? const [],
        dueSoonThreshold: dueSoonThreshold,
      );
      if (stats.isRetired) {
        retired.add(stats);
      } else {
        active.add(stats);
      }
    }

    active.sort((a, b) {
      final statusCmp =
          _statusPriority(a.status).compareTo(_statusPriority(b.status));
      if (statusCmp != 0) return statusCmp;
      final wearA = a.wearFraction ?? -1;
      final wearB = b.wearFraction ?? -1;
      final wearCmp = wearB.compareTo(wearA);
      if (wearCmp != 0) return wearCmp;
      return a.component.name
          .toLowerCase()
          .compareTo(b.component.name.toLowerCase());
    });

    retired.sort((a, b) {
      final retA = a.component.retiredAt ?? a.component.installedAt;
      final retB = b.component.retiredAt ?? b.component.installedAt;
      return retB.compareTo(retA);
    });

    return BikeMileageStats(
      bike: bike,
      totalDistanceMeters: breakdown.lifetimeTotalMeters,
      riddenDistanceMeters: breakdown.trackedRidesMeters,
      rideCount: bikeRides.length,
      lastRideDate: lastRideDate,
      activeComponents: active,
      retiredComponents: retired,
      mileageBreakdown: breakdown,
    );
  }

  static FleetOverviewStats computeFleetOverview({
    required List<BikeMileageStats> bikeStatsList,
    List<Ride>? allRides,
  }) {
    var totalMeters = 0.0;
    var totalBaseline = 0.0;
    var activeBikes = 0;
    var archivedBikes = 0;
    var totalRides = 0;
    var activeComponents = 0;
    var overdue = 0;
    var dueSoon = 0;
    final alerts = <MaintenanceAlertItem>[];

    // Aggregate yearly stats across all bikes cleanly even if allRides is omitted
    final distByYear = <int, double>{};
    final countByYear = <int, int>{};
    final elevByYear = <int, double>{};
    var totalElev = 0.0;
    var trackedRidesMeters = 0.0;

    for (final bs in bikeStatsList) {
      totalMeters += bs.totalDistanceMeters;
      totalBaseline += bs.bike.initialDistanceMeters;
      totalRides += bs.rideCount;
      trackedRidesMeters += bs.mileageBreakdown.trackedRidesMeters;
      totalElev += bs.mileageBreakdown.totalElevationMeters;

      for (final y in bs.mileageBreakdown.yearlyStats) {
        distByYear[y.year] = (distByYear[y.year] ?? 0.0) + y.distanceMeters;
        countByYear[y.year] = (countByYear[y.year] ?? 0) + y.rideCount;
        elevByYear[y.year] =
            (elevByYear[y.year] ?? 0.0) + y.elevationGainMeters;
      }

      if (bs.bike.isArchived) {
        archivedBikes++;
        continue;
      }
      activeBikes++;
      activeComponents += bs.activeComponentCount;
      overdue += bs.overdueComponentCount;
      dueSoon += bs.dueSoonComponentCount;

      for (final comp in bs.activeComponents) {
        if (comp.status == MaintenanceStatus.overdue ||
            comp.status == MaintenanceStatus.dueSoon) {
          alerts.add(MaintenanceAlertItem(bike: bs.bike, componentStats: comp));
        }
      }
    }

    alerts.sort((a, b) {
      final wearA = a.componentStats.wearFraction ?? 0.0;
      final wearB = b.componentStats.wearFraction ?? 0.0;
      return wearB.compareTo(wearA);
    });

    final years = distByYear.keys.toList()..sort((a, b) => b.compareTo(a));
    final yearlyStats = years
        .map(
          (y) => YearlyMileageStat(
            year: y,
            distanceMeters: distByYear[y] ?? 0.0,
            rideCount: countByYear[y] ?? 0,
            elevationGainMeters: elevByYear[y] ?? 0.0,
          ),
        )
        .toList();

    final fleetBreakdown = LifetimeMileageBreakdown(
      lifetimeTotalMeters: totalBaseline + trackedRidesMeters,
      baselineMeters: totalBaseline,
      trackedRidesMeters: trackedRidesMeters,
      totalRideCount: totalRides,
      totalElevationMeters: totalElev,
      yearlyStats: yearlyStats,
    );

    return FleetOverviewStats(
      totalDistanceMeters: totalMeters,
      activeBikeCount: activeBikes,
      archivedBikeCount: archivedBikes,
      totalRideCount: totalRides,
      activeComponentCount: activeComponents,
      overdueCount: overdue,
      dueSoonCount: dueSoon,
      alerts: alerts,
      mileageBreakdown: fleetBreakdown,
    );
  }

  static int _statusPriority(MaintenanceStatus status) {
    switch (status) {
      case MaintenanceStatus.overdue:
        return 0;
      case MaintenanceStatus.dueSoon:
        return 1;
      case MaintenanceStatus.healthy:
        return 2;
      case MaintenanceStatus.untracked:
        return 3;
    }
  }

  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 0, 0, 0);

  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59);
}
