import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/import/ride_auto_import_coordinator.dart';
import '../data/import/rwgps_api_service.dart';
import '../data/import/strava_api_service.dart';
import '../data/notifications/alert_service.dart';
import '../data/repositories/tracker_repository.dart';
import '../data/storage/bike_photo_storage.dart';
import '../data/sync/cloud_sync_provider.dart';
import '../data/sync/google_drive_sync_service.dart';
import '../data/sync/icloud_sync_service.dart';
import '../domain/models/bike_bar_style.dart';
import '../domain/models/distance_unit.dart';
import '../domain/models/mileage_stats.dart';
import '../domain/services/mileage_calculator.dart';
import '../ui/platform/window_chrome.dart';
import '../ui/theme/app_theme.dart';
import '../ui/widgets/accent_color_picker.dart';
import '../ui/widgets/bicycle_app_icon.dart';

const String kDistanceUnitPrefKey = 'distance_unit';
const String kAutoSyncPrefKey = 'auto_sync_on_launch';
const String kAutoImportIntervalMinKey = 'auto_import_interval_minutes';
const String kDefaultImportBikeIdKey = 'default_import_bike_id';
const String kFavoriteBikeIdKey = 'favorite_bike_id';
const String kAppIconBikeModeKey = 'app_icon_bike_mode';
const String kAppIconColorModeKey = 'app_icon_color_mode';
const String kNotificationBellSoundKey = 'notification_bell_sound';
const String kBellSoundSilentKey = 'silent';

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

final alertServiceProvider = Provider<AlertService>((ref) {
  return AlertService();
});

final stravaApiServiceProvider = Provider<StravaApiService>((ref) {
  return StravaApiService();
});

final rwgpsApiServiceProvider = Provider<RwgpsApiService>((ref) {
  return RwgpsApiService();
});

final rideAutoImportCoordinatorProvider =
    Provider<RideAutoImportCoordinator>((ref) {
  return RideAutoImportCoordinator(
    repository: ref.watch(repositoryProvider),
    stravaService: ref.watch(stravaApiServiceProvider),
    rwgpsService: ref.watch(rwgpsApiServiceProvider),
    alertService: ref.watch(alertServiceProvider),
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
      // Fall back to default miles in headless tests.
    }
  }

  Future<void> setUnit(DistanceUnit unit) async {
    state = unit;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kDistanceUnitPrefKey, unit.storageKey);
    } catch (_) {}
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
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kAutoSyncPrefKey, enabled);
    } catch (_) {}
  }
}

final autoSyncEnabledProvider = NotifierProvider<AutoSyncNotifier, bool>(
  AutoSyncNotifier.new,
);

class AlertsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(AlertService.prefAlertsEnabledKey);
      if (saved != null && saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AlertService.prefAlertsEnabledKey, enabled);
    } catch (_) {}
  }
}

final alertsEnabledProvider = NotifierProvider<AlertsEnabledNotifier, bool>(
  AlertsEnabledNotifier.new,
);

class DockBadgeEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(AlertService.prefDockBadgeEnabledKey);
      if (saved != null && saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AlertService.prefDockBadgeEnabledKey, enabled);
    } catch (_) {}
  }
}

final dockBadgeEnabledProvider =
    NotifierProvider<DockBadgeEnabledNotifier, bool>(
  DockBadgeEnabledNotifier.new,
);

/// Percentage (75, 80, 85, or 90) at which a component is flagged "Due Soon".
class DueSoonThresholdPctNotifier extends Notifier<int> {
  @override
  int build() {
    _load();
    return 80;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(AlertService.prefDueSoonThresholdPctKey);
      if (saved != null && saved >= 50 && saved < 100 && saved != state) {
        state = saved;
      }
    } catch (_) {}
  }

  Future<void> setPercent(int pct) async {
    state = pct;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(AlertService.prefDueSoonThresholdPctKey, pct);
    } catch (_) {}
  }
}

final dueSoonThresholdPctProvider =
    NotifierProvider<DueSoonThresholdPctNotifier, int>(
  DueSoonThresholdPctNotifier.new,
);

/// Auto-import polling interval in minutes:
/// `-1` = Off, `0` = On Launch Only, `15` / `30` / `60` = On Launch + Periodic.
class AutoImportIntervalNotifier extends Notifier<int> {
  @override
  int build() {
    _load();
    return 30;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(kAutoImportIntervalMinKey);
      if (saved != null && saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setMinutes(int minutes) async {
    state = minutes;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(kAutoImportIntervalMinKey, minutes);
    } catch (_) {}
  }
}

final autoImportIntervalMinutesProvider =
    NotifierProvider<AutoImportIntervalNotifier, int>(
  AutoImportIntervalNotifier.new,
);

class DefaultImportBikeIdNotifier extends Notifier<int?> {
  @override
  int? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(kDefaultImportBikeIdKey);
      if (saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setBikeId(int? bikeId) async {
    state = bikeId;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (bikeId == null) {
        await prefs.remove(kDefaultImportBikeIdKey);
      } else {
        await prefs.setInt(kDefaultImportBikeIdKey, bikeId);
      }
    } catch (_) {}
  }
}

final defaultImportBikeIdProvider =
    NotifierProvider<DefaultImportBikeIdNotifier, int?>(
  DefaultImportBikeIdNotifier.new,
);

/// Incremented whenever Strava or Ride with GPS connection state changes so
/// listeners (Dashboard Sync button, AppShell periodic timer) refresh cleanly.
class RideImporterRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final rideImporterRevisionProvider =
    NotifierProvider<RideImporterRevisionNotifier, int>(
  RideImporterRevisionNotifier.new,
);

final hasConnectedRideImporterProvider = FutureProvider<bool>((ref) async {
  ref.watch(rideImporterRevisionProvider);
  try {
    final strava = await ref.watch(stravaApiServiceProvider).getStatus();
    if (strava.isConnected) return true;
    final rwgps = await ref.watch(rwgpsApiServiceProvider).getStatus();
    return rwgps.isConnected;
  } catch (_) {
    return false;
  }
});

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

/// Shared year filter for [RidesScreen] so clicking a year from the Dashboard
/// Annual Breakdown card jumps directly into that year's rides.
class RidesFilterYearNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void setYear(int? year) => state = year;
}

final ridesFilterYearProvider =
    NotifierProvider<RidesFilterYearNotifier, int?>(
  RidesFilterYearNotifier.new,
);

/// Optional user-starred "Favorite Bike" used to customize the live macOS Dock
/// icon silhouette and accent color.
class FavoriteBikeIdNotifier extends Notifier<int?> {
  bool _mutated = false;

  @override
  int? build() {
    _mutated = false;
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_mutated || !ref.mounted) return;
      final saved = prefs.getInt(kFavoriteBikeIdKey);
      if (saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setBikeId(int? bikeId) async {
    _mutated = true;
    state = bikeId;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (bikeId == null) {
        await prefs.remove(kFavoriteBikeIdKey);
      } else {
        await prefs.setInt(kFavoriteBikeIdKey, bikeId);
      }
    } catch (_) {}
  }

  Future<void> toggleBike(int bikeId) =>
      setBikeId(state == bikeId ? null : bikeId);
}

final favoriteBikeIdProvider =
    NotifierProvider<FavoriteBikeIdNotifier, int?>(
  FavoriteBikeIdNotifier.new,
);

class AppIconBikeModeNotifier extends Notifier<AppIconBikeMode> {
  bool _mutated = false;

  @override
  AppIconBikeMode build() {
    _mutated = false;
    _load();
    return AppIconBikeMode.favoriteBike;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_mutated || !ref.mounted) return;
      final mode =
          AppIconBikeMode.fromStorageKey(prefs.getString(kAppIconBikeModeKey));
      if (mode != state) state = mode;
    } catch (_) {}
  }

  Future<void> setMode(AppIconBikeMode mode) async {
    _mutated = true;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kAppIconBikeModeKey, mode.storageKey);
    } catch (_) {}
  }
}

final appIconBikeModeProvider =
    NotifierProvider<AppIconBikeModeNotifier, AppIconBikeMode>(
  AppIconBikeModeNotifier.new,
);

class AppIconColorModeNotifier extends Notifier<AppIconColorMode> {
  bool _mutated = false;

  @override
  AppIconColorMode build() {
    _mutated = false;
    _load();
    return AppIconColorMode.appAccent;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_mutated || !ref.mounted) return;
      final mode = AppIconColorMode.fromStorageKey(
        prefs.getString(kAppIconColorModeKey),
      );
      if (mode != state) state = mode;
    } catch (_) {}
  }

  Future<void> setMode(AppIconColorMode mode) async {
    _mutated = true;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kAppIconColorModeKey, mode.storageKey);
    } catch (_) {}
  }
}

final appIconColorModeProvider =
    NotifierProvider<AppIconColorModeNotifier, AppIconColorMode>(
  AppIconColorModeNotifier.new,
);

/// Resolved bicycle style, cargo companion, and background color for the live
/// macOS Dock icon and Settings preview.
final resolvedAppIconConfigProvider = Provider<AppIconConfig>((ref) {
  final bikeMode = ref.watch(appIconBikeModeProvider);
  final colorMode = ref.watch(appIconColorModeProvider);
  final favId = ref.watch(favoriteBikeIdProvider);
  final appAccent = ref.watch(effectiveAppAccentColorProvider);
  final bikes = ref.watch(bikesStreamProvider).value ?? const <Bike>[];

  Bike? favoriteBike;
  if (favId != null) {
    for (final b in bikes) {
      if (b.id == favId) {
        favoriteBike = b;
        break;
      }
    }
  }

  final style = (bikeMode == AppIconBikeMode.favoriteBike && favoriteBike != null)
      ? resolveBikeBarStyle(favoriteBike)
      : BikeBarStyle.road;
  final companion =
      (bikeMode == AppIconBikeMode.favoriteBike && favoriteBike != null)
          ? resolveBikeBarCompanion(favoriteBike)
          : BikeBarCompanion.none;

  final bgColor = switch (colorMode) {
    AppIconColorMode.defaultBlue => AppTheme.systemBlue,
    AppIconColorMode.appAccent => appAccent,
    AppIconColorMode.favoriteBikeColor =>
      colorFromHex(favoriteBike?.accentColorHex) ?? appAccent,
  };

  return AppIconConfig(
    style: style,
    companion: companion,
    backgroundColor: bgColor,
    favoriteBikeName: favoriteBike?.name,
  );
});

/// Optional custom BikeBar bell sound override for notifications.
/// - `null`: Follow the starred Favorite Bike's BikeBar style (defaults to
///   [BikeBarStyle.classic] when no favorite bike is set).
/// - `kBellSoundSilentKey` (`'silent'`): Mute notification bell sounds.
/// - Any [BikeBarStyle.storageKey]: Override with that specific bell sound.
class NotificationBellOverrideNotifier extends Notifier<String?> {
  bool _mutated = false;

  @override
  String? build() {
    _mutated = false;
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_mutated || !ref.mounted) return;
      final saved = prefs.getString(kNotificationBellSoundKey);
      if (saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setOverride(String? styleKey) async {
    _mutated = true;
    state = styleKey;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (styleKey == null || styleKey.isEmpty) {
        await prefs.remove(kNotificationBellSoundKey);
      } else {
        await prefs.setString(kNotificationBellSoundKey, styleKey);
      }
    } catch (_) {}
  }
}

final notificationBellOverrideProvider =
    NotifierProvider<NotificationBellOverrideNotifier, String?>(
  NotificationBellOverrideNotifier.new,
);

class ResolvedBellSound {
  const ResolvedBellSound({
    required this.style,
    required this.isCustomOverride,
    required this.isSilent,
    this.favoriteBikeName,
  });

  /// Active bell sound style to synthesize, or `null` when muted.
  final BikeBarStyle? style;
  final bool isCustomOverride;
  final bool isSilent;
  final String? favoriteBikeName;

  /// Wire key passed to native notification & audio bridges.
  String get channelKey => isSilent || style == null
      ? kBellSoundSilentKey
      : style!.storageKey;

  String get summarySubtitle {
    if (isSilent || style == null) {
      return 'Bell sounds are muted for in-app and maintenance notifications.';
    }
    if (isCustomOverride) {
      return 'Custom override: ${style!.bellDisplayName} (${style!.bellDescription}).';
    }
    if (favoriteBikeName != null) {
      return 'Matching $favoriteBikeName → ${style!.bellDisplayName} (${style!.displayName}).';
    }
    return 'No favorite bike set — using ${style!.bellDisplayName} (${style!.displayName}).';
  }
}

/// Resolves which BikeBar bicycle bell sound should ring for notifications.
final resolvedBellSoundProvider = Provider<ResolvedBellSound>((ref) {
  final overrideKey = ref.watch(notificationBellOverrideProvider);
  final favId = ref.watch(favoriteBikeIdProvider);
  final bikes = ref.watch(bikesStreamProvider).value ?? const <Bike>[];

  Bike? favoriteBike;
  if (favId != null) {
    for (final b in bikes) {
      if (b.id == favId) {
        favoriteBike = b;
        break;
      }
    }
  }

  if (overrideKey == kBellSoundSilentKey) {
    return ResolvedBellSound(
      style: null,
      isCustomOverride: true,
      isSilent: true,
      favoriteBikeName: favoriteBike?.name,
    );
  }

  final explicit = BikeBarStyle.tryFromStorageKey(overrideKey);
  if (explicit != null) {
    return ResolvedBellSound(
      style: explicit,
      isCustomOverride: true,
      isSilent: false,
      favoriteBikeName: favoriteBike?.name,
    );
  }

  final resolvedStyle = favoriteBike != null
      ? resolveBikeBarStyle(favoriteBike)
      : BikeBarStyle.classic;

  return ResolvedBellSound(
    style: resolvedStyle,
    isCustomOverride: false,
    isSilent: false,
    favoriteBikeName: favoriteBike?.name,
  );
});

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
  final dueSoonThreshold = ref.watch(dueSoonThresholdPctProvider) / 100.0;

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
          dueSoonThreshold: dueSoonThreshold,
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
