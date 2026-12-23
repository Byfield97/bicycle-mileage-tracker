import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/repositories/tracker_repository.dart';
import '../data/storage/bike_photo_storage.dart';
import '../data/sync/cloud_sync_provider.dart';
import '../data/sync/google_drive_sync_service.dart';
import '../data/sync/icloud_sync_service.dart';
import '../domain/models/distance_unit.dart';
import '../domain/models/mileage_stats.dart';
import '../domain/services/mileage_calculator.dart';

const String kDistanceUnitPrefKey = 'distance_unit';
const String kAutoSyncPrefKey = 'auto_sync_on_launch';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<TrackerRepository>((ref) {
  return TrackerRepository(ref.watch(databaseProvider));
});

final bikePhotoStorageProvider = Provider<BikePhotoStorage>((ref) {
  return BikePhotoStorage();
});

final iCloudSyncServiceProvider = Provider<ICloudSyncService>((ref) {
  return ICloudSyncService();
});

final googleDriveSyncServiceProvider = Provider<GoogleDriveSyncService>((ref) {
  return GoogleDriveSyncService();
});

final syncCoordinatorProvider = Provider<SyncCoordinator>((ref) {
  return SyncCoordinator(
    repository: ref.watch(repositoryProvider),
    photoStorage: ref.watch(bikePhotoStorageProvider),
  );
});

class DistanceUnitNotifier extends Notifier<DistanceUnit> {
  @override
  DistanceUnit build() {
    _loadSaved();
    return DistanceUnit.miles;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(kDistanceUnitPrefKey);
      if (saved != null) {
        final unit = DistanceUnit.fromStorageKey(saved);
        if (state != unit) {
          state = unit;
        }
      }
    } catch (_) {
      // Fall back to default miles if SharedPreferences is unavailable (e.g. tests).
    }
  }

  Future<void> setUnit(DistanceUnit unit) async {
    state = unit;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kDistanceUnitPrefKey, unit.storageKey);
    } catch (_) {
      // Ignore persistence failures in headless tests.
    }
  }
}

final distanceUnitProvider =
    NotifierProvider<DistanceUnitNotifier, DistanceUnit>(
  DistanceUnitNotifier.new,
);

class AutoSyncNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(kAutoSyncPrefKey);
      if (saved != null && saved != state) {
        state = saved;
      }
    } catch (_) {
      // Ignore in headless tests.
    }
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kAutoSyncPrefKey, enabled);
    } catch (_) {
      // Ignore in headless tests.
    }
  }
}

final autoSyncEnabledProvider = NotifierProvider<AutoSyncNotifier, bool>(
  AutoSyncNotifier.new,
);

class NavIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) => state = index;
}

final navIndexProvider = NotifierProvider<NavIndexNotifier, int>(
  NavIndexNotifier.new,
);

class SelectedBikeIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? id) => state = id;
}

final selectedBikeIdProvider = NotifierProvider<SelectedBikeIdNotifier, int?>(
  SelectedBikeIdNotifier.new,
);

// --- Reactive Database Streams ---

final bikesStreamProvider = StreamProvider<List<Bike>>((ref) {
  return ref.watch(repositoryProvider).watchAllBikes();
});

final componentsStreamProvider = StreamProvider<List<BikeComponent>>((ref) {
  return ref.watch(repositoryProvider).watchAllComponents();
});

final serviceEventsStreamProvider = StreamProvider<List<ServiceEvent>>((ref) {
  return ref.watch(repositoryProvider).watchAllServiceEvents();
});

final ridesStreamProvider = StreamProvider<List<Ride>>((ref) {
  return ref.watch(repositoryProvider).watchAllRides();
});

// --- Computed Mileage & Fleet Providers ---

final allBikeStatsProvider = Provider<AsyncValue<List<BikeMileageStats>>>((ref) {
  final bikesAsync = ref.watch(bikesStreamProvider);
  final componentsAsync = ref.watch(componentsStreamProvider);
  final servicesAsync = ref.watch(serviceEventsStreamProvider);
  final ridesAsync = ref.watch(ridesStreamProvider);

  if (bikesAsync.isLoading ||
      componentsAsync.isLoading ||
      servicesAsync.isLoading ||
      ridesAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (bikesAsync.hasError) {
    return AsyncValue.error(bikesAsync.error!, bikesAsync.stackTrace!);
  }
  if (componentsAsync.hasError) {
    return AsyncValue.error(componentsAsync.error!, componentsAsync.stackTrace!);
  }
  if (servicesAsync.hasError) {
    return AsyncValue.error(servicesAsync.error!, servicesAsync.stackTrace!);
  }
  if (ridesAsync.hasError) {
    return AsyncValue.error(ridesAsync.error!, ridesAsync.stackTrace!);
  }

  final bikes = bikesAsync.value ?? const [];
  final components = componentsAsync.value ?? const [];
  final services = servicesAsync.value ?? const [];
  final rides = ridesAsync.value ?? const [];

  final stats = bikes
      .map(
        (bike) => MileageCalculator.computeBikeStats(
          bike: bike,
          allRides: rides,
          allComponents: components,
          allServiceEvents: services,
        ),
      )
      .toList()
    ..sort((a, b) {
      if (a.bike.isArchived != b.bike.isArchived) {
        return a.bike.isArchived ? 1 : -1;
      }
      final distCmp = b.totalDistanceMeters.compareTo(a.totalDistanceMeters);
      if (distCmp != 0) return distCmp;
      final riddenCmp =
          b.riddenDistanceMeters.compareTo(a.riddenDistanceMeters);
      if (riddenCmp != 0) return riddenCmp;
      return a.bike.name.toLowerCase().compareTo(b.bike.name.toLowerCase());
    });

  return AsyncValue.data(stats);
});

final fleetOverviewProvider = Provider<AsyncValue<FleetOverviewStats>>((ref) {
  return ref.watch(allBikeStatsProvider).whenData(
        (list) => MileageCalculator.computeFleetOverview(bikeStatsList: list),
      );
});
