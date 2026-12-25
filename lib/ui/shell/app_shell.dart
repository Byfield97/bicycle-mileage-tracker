import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/mileage_stats.dart';
import '../../state/providers.dart';
import '../screens/bicycles_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/rides_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/strava_import_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/bike_dialogs.dart';
import 'ios_bottom_bar.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const _screens = <Widget>[
    DashboardScreen(),
    BicyclesScreen(),
    RidesScreen(),
    StravaImportScreen(),
    SettingsScreen(),
  ];

  bool _didAttemptStartupSync = false;
  bool _rideImportInFlight = false;
  Timer? _autoImportTimer;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_runStartupAutoSyncIfConfigured);
  }

  @override
  void dispose() {
    _autoImportTimer?.cancel();
    _autoImportTimer = null;
    super.dispose();
  }

  Future<void> _runStartupAutoSyncIfConfigured() async {
    if (_didAttemptStartupSync) return;
    _didAttemptStartupSync = true;

    try {
      final autoSync = ref.read(autoSyncEnabledProvider);
      if (autoSync) {
        final coordinator = ref.read(syncCoordinatorProvider);
        final icloud = ref.read(iCloudSyncServiceProvider);
        final icloudStatus = await icloud.getStatus();
        if (icloudStatus.isConnected) {
          await coordinator.syncWith(icloud);
        }

        final gdrive = ref.read(googleDriveSyncServiceProvider);
        final gdriveStatus = await gdrive.getStatus();
        if (gdriveStatus.isSignedIn) {
          await coordinator.syncWith(gdrive);
        }
      }
    } catch (_) {
      // Background auto-sync failures should never interrupt app launch.
    }

    if (!mounted) return;
    await _configureAutoImportSchedule(runImmediately: true);
  }

  Future<void> _configureAutoImportSchedule({
    bool runImmediately = false,
  }) async {
    _autoImportTimer?.cancel();
    _autoImportTimer = null;

    if (!mounted) return;
    final intervalMinutes = ref.read(autoImportIntervalMinutesProvider);
    if (intervalMinutes < 0) return;

    bool hasConnected = false;
    try {
      final stravaStatus = await ref.read(stravaApiServiceProvider).getStatus();
      final rwgpsStatus = await ref.read(rwgpsApiServiceProvider).getStatus();
      hasConnected = stravaStatus.isConnected || rwgpsStatus.isConnected;
    } catch (_) {
      return;
    }

    if (!mounted || !hasConnected) return;

    if (runImmediately) {
      unawaited(_runBackgroundRideImport());
    }

    if (intervalMinutes > 0) {
      _autoImportTimer = Timer.periodic(
        Duration(minutes: intervalMinutes),
        (_) => unawaited(_runBackgroundRideImport()),
      );
    }
  }

  Future<void> _runBackgroundRideImport() async {
    if (_rideImportInFlight || !mounted) return;
    _rideImportInFlight = true;
    try {
      final coordinator = ref.read(rideAutoImportCoordinatorProvider);
      await coordinator.syncAllConnected(
        defaultBikeId: ref.read(defaultImportBikeIdProvider),
        unit: ref.read(distanceUnitProvider),
        alertsEnabled: ref.read(alertsEnabledProvider),
        dockBadgeEnabled: ref.read(dockBadgeEnabledProvider),
        dueSoonThreshold: ref.read(dueSoonThresholdPctProvider) / 100.0,
      );
    } catch (_) {
      // Background auto-import errors should never interrupt active use.
    } finally {
      _rideImportInFlight = false;
    }
  }

  void _evaluateFleetAlerts(FleetOverviewStats fleet) {
    if (!mounted) return;
    final alertService = ref.read(alertServiceProvider);
    final unit = ref.read(distanceUnitProvider);
    final alertsEnabled = ref.read(alertsEnabledProvider);
    final dockBadgeEnabled = ref.read(dockBadgeEnabledProvider);
    unawaited(
      alertService
          .evaluateAndNotify(
            fleet: fleet,
            unit: unit,
            alertsEnabled: alertsEnabled,
            dockBadgeEnabled: dockBadgeEnabled,
          )
          .then<void>((_) {}, onError: (_) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(autoImportIntervalMinutesProvider, (_, _) {
      unawaited(_configureAutoImportSchedule());
    });
    ref.listen<int>(rideImporterRevisionProvider, (_, _) {
      unawaited(_configureAutoImportSchedule());
    });
    ref.listen<AsyncValue<FleetOverviewStats>>(
      fleetOverviewProvider,
      (_, next) {
        final fleet = next.value;
        if (fleet != null) {
          _evaluateFleetAlerts(fleet);
        }
      },
    );
    ref.listen<bool>(dockBadgeEnabledProvider, (_, enabled) {
      final fleet = ref.read(fleetOverviewProvider).value;
      if (fleet != null) {
        unawaited(
          ref
              .read(alertServiceProvider)
              .syncDockBadge(
                alertCount: fleet.totalAlertsCount,
                dockBadgeEnabled: enabled,
              )
              .catchError((_) {}),
        );
      }
    });

    final navIndex = ref.watch(navIndexProvider);
    final fleet = ref.watch(fleetOverviewProvider).value;
    final unit = ref.watch(distanceUnitProvider);
    final alertCount = fleet?.totalAlertsCount ?? 0;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () async {
          final id = await showBikeEditorDialog(context, ref);
          if (id != null) {
            ref.read(selectedBikeIdProvider.notifier).select(id);
            ref.read(navIndexProvider.notifier).setIndex(1);
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyI, meta: true): () {
          ref.read(navIndexProvider.notifier).setIndex(3);
        },
      },
      child: Focus(
        autofocus: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 840;
            final isExtended = constraints.maxWidth >= 1080;

            if (isWide) {
              return Scaffold(
                body: Row(
                  children: [
                    _WorkshopSidebar(
                      extended: isExtended,
                      selectedIndex: navIndex,
                      alertCount: alertCount,
                      overdueCount: fleet?.overdueCount ?? 0,
                      lifetimeDistanceLabel: fleet == null
                          ? '—'
                          : unit.format(fleet.totalDistanceMeters),
                      activeBikeCount: fleet?.activeBikeCount ?? 0,
                      onSelect: (i) =>
                          ref.read(navIndexProvider.notifier).setIndex(i),
                    ),
                    Expanded(
                      child: IndexedStack(
                        index: navIndex,
                        children: _screens,
                      ),
                    ),
                  ],
                ),
              );
            }

            // Compact / Mobile layout (iOS Liquid Glass floating dock + detached `+` orb)
            return Scaffold(
              extendBody: true,
              body: SafeArea(
                bottom: false,
                child: IndexedStack(
                  index: navIndex,
                  children: _screens,
                ),
              ),
              bottomNavigationBar: IOSWorkshopBottomBar(
                selectedNavIndex: navIndex,
                alertCount: alertCount,
                overdueCount: fleet?.overdueCount ?? 0,
                onSelectNavIndex: (i) =>
                    ref.read(navIndexProvider.notifier).setIndex(i),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WorkshopSidebar extends StatelessWidget {
  const _WorkshopSidebar({
    required this.extended,
    required this.selectedIndex,
    required this.alertCount,
    required this.overdueCount,
    required this.lifetimeDistanceLabel,
    required this.activeBikeCount,
    required this.onSelect,
  });

  final bool extended;
  final int selectedIndex;
  final int alertCount;
  final int overdueCount;
  final String lifetimeDistanceLabel;
  final int activeBikeCount;
  final ValueChanged<int> onSelect;

  static const _items = [
    (
      label: 'Dashboard',
      icon: Icons.speed_outlined,
      activeIcon: Icons.speed_rounded,
    ),
    (
      label: 'Bicycles',
      icon: Icons.pedal_bike_outlined,
      activeIcon: Icons.pedal_bike_rounded,
    ),
    (
      label: 'Rides',
      icon: Icons.route_outlined,
      activeIcon: Icons.route_rounded,
    ),
    (
      label: 'Import CSV',
      icon: Icons.file_upload_outlined,
      activeIcon: Icons.file_upload_rounded,
    ),
    (
      label: 'Settings',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 232 : 78,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0B191E),
            Color(0xFF0A1217),
          ],
        ),
        border: Border(
          right: BorderSide(
            color: const Color(0xFF2DD4BF).withValues(alpha: 0.14),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top racing stripe
          Container(
            height: 3,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.stravaOrange,
                  Color(0xFF14B8A6),
                ],
              ),
            ),
          ),
          // Brand Lockup
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 16 : 12,
              18,
              extended ? 16 : 12,
              18,
            ),
            child: Row(
              mainAxisAlignment: extended
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.stravaOrange.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.pedal_bike_rounded,
                        size: 30,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (extended) ...[
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Bike Mileage',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 1),
                        Text(
                          'WORKSHOP & TELEMETRY',
                          style: TextStyle(
                            color: Color(0xFF5EEAD4),
                            fontSize: 9.0,
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          const SizedBox(height: 12),

          // Navigation Items
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final item = _items[index];
                final isSelected = index == selectedIndex;
                final showBadge = index == 0 && alertCount > 0;

                return Tooltip(
                  message: extended ? '' : item.label,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelect(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: EdgeInsets.symmetric(
                          horizontal: extended ? 12 : 0,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF14B8A6).withValues(alpha: 0.16)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF2DD4BF)
                                    .withValues(alpha: 0.35)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: extended
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: [
                            if (extended)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 3.5,
                                height: isSelected ? 18 : 0,
                                margin: const EdgeInsets.only(right: 10),
                                decoration: BoxDecoration(
                                  color: AppTheme.stravaOrange,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            Badge(
                              isLabelVisible: showBadge,
                              backgroundColor: overdueCount > 0
                                  ? AppTheme.overdueColor
                                  : AppTheme.dueSoonColor,
                              label: Text('$alertCount'),
                              child: Icon(
                                isSelected ? item.activeIcon : item.icon,
                                size: 20,
                                color: isSelected
                                    ? const Color(0xFF5EEAD4)
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                            if (extended) ...[
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFFCBD5E1),
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 13.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Live Fleet Odometer Cockpit Footer
          if (extended)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF2DD4BF).withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppTheme.stravaOrange,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'LIFETIME ODOMETER',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 9.5,
                              letterSpacing: 0.9,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lifetimeDistanceLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeBikeCount active ${activeBikeCount == 1 ? 'bicycle' : 'bicycles'} in garage',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
