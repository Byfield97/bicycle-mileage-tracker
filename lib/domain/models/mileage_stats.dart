import '../../data/database/app_database.dart';

enum MaintenanceStatus {
  untracked,
  healthy,
  dueSoon,
  overdue,
}

class YearlyMileageStat {
  const YearlyMileageStat({
    required this.year,
    required this.distanceMeters,
    required this.rideCount,
    required this.elevationGainMeters,
  });

  final int year;
  final double distanceMeters;
  final int rideCount;
  final double elevationGainMeters;

  double get averageRideMeters =>
      rideCount == 0 ? 0.0 : distanceMeters / rideCount;
}

class LifetimeMileageBreakdown {
  const LifetimeMileageBreakdown({
    required this.lifetimeTotalMeters,
    required this.baselineMeters,
    required this.trackedRidesMeters,
    required this.totalRideCount,
    required this.totalElevationMeters,
    required this.yearlyStats,
  });

  final double lifetimeTotalMeters;
  final double baselineMeters;
  final double trackedRidesMeters;
  final int totalRideCount;
  final double totalElevationMeters;

  /// Sorted descending by year (most recent year first).
  final List<YearlyMileageStat> yearlyStats;

  int? get peakYear {
    if (yearlyStats.isEmpty) return null;
    var best = yearlyStats.first;
    for (final stat in yearlyStats) {
      if (stat.distanceMeters > best.distanceMeters) {
        best = stat;
      }
    }
    return best.year;
  }

  double get maxYearDistanceMeters {
    if (yearlyStats.isEmpty) return 0.0;
    return yearlyStats
        .map((y) => y.distanceMeters)
        .reduce((a, b) => a > b ? a : b);
  }
}

class ComponentMileageStats {
  const ComponentMileageStats({
    required this.component,
    required this.totalDistanceMeters,
    required this.distanceSinceServiceMeters,
    required this.rideCount,
    required this.serviceCount,
    required this.lastServicedAt,
    required this.lastResettingServiceAt,
    this.dueSoonThreshold = 0.80,
  });

  final BikeComponent component;
  final double totalDistanceMeters;
  final double distanceSinceServiceMeters;
  final int rideCount;
  final int serviceCount;
  final DateTime? lastServicedAt;
  final DateTime? lastResettingServiceAt;
  final double dueSoonThreshold;

  bool get isRetired => component.retiredAt != null;

  double? get serviceIntervalMeters => component.serviceIntervalMeters;

  double? get wearFraction {
    final interval = component.serviceIntervalMeters;
    if (interval == null || interval <= 0) {
      return null;
    }
    return distanceSinceServiceMeters / interval;
  }

  double? get remainingMetersBeforeService {
    final interval = component.serviceIntervalMeters;
    if (interval == null || interval <= 0) {
      return null;
    }
    return interval - distanceSinceServiceMeters;
  }

  MaintenanceStatus get status {
    final fraction = wearFraction;
    if (fraction == null) return MaintenanceStatus.untracked;
    if (fraction >= 1.0) return MaintenanceStatus.overdue;
    if (fraction >= dueSoonThreshold) return MaintenanceStatus.dueSoon;
    return MaintenanceStatus.healthy;
  }
}

class BikeMileageStats {
  const BikeMileageStats({
    required this.bike,
    required this.totalDistanceMeters,
    required this.riddenDistanceMeters,
    required this.rideCount,
    required this.lastRideDate,
    required this.activeComponents,
    required this.retiredComponents,
    required this.mileageBreakdown,
  });

  final Bike bike;
  final double totalDistanceMeters;
  final double riddenDistanceMeters;
  final int rideCount;
  final DateTime? lastRideDate;
  final List<ComponentMileageStats> activeComponents;
  final List<ComponentMileageStats> retiredComponents;
  final LifetimeMileageBreakdown mileageBreakdown;

  int get activeComponentCount => activeComponents.length;
  int get retiredComponentCount => retiredComponents.length;

  int get overdueComponentCount => activeComponents
      .where((c) => c.status == MaintenanceStatus.overdue)
      .length;

  int get dueSoonComponentCount => activeComponents
      .where((c) => c.status == MaintenanceStatus.dueSoon)
      .length;

  int get alertsCount => overdueComponentCount + dueSoonComponentCount;
}

class MaintenanceAlertItem {
  const MaintenanceAlertItem({
    required this.bike,
    required this.componentStats,
  });

  final Bike bike;
  final ComponentMileageStats componentStats;
}

class FleetOverviewStats {
  const FleetOverviewStats({
    required this.totalDistanceMeters,
    required this.activeBikeCount,
    required this.archivedBikeCount,
    required this.totalRideCount,
    required this.activeComponentCount,
    required this.overdueCount,
    required this.dueSoonCount,
    required this.alerts,
    required this.mileageBreakdown,
  });

  final double totalDistanceMeters;
  final int activeBikeCount;
  final int archivedBikeCount;
  final int totalRideCount;
  final int activeComponentCount;
  final int overdueCount;
  final int dueSoonCount;
  final List<MaintenanceAlertItem> alerts;
  final LifetimeMileageBreakdown mileageBreakdown;

  int get totalAlertsCount => overdueCount + dueSoonCount;
}
