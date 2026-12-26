import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/mileage_stats.dart';
import '../../state/providers.dart';
import '../adaptive/pull_to_refresh_sync.dart';
import '../platform/window_chrome.dart';
import '../screens/bicycles_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/rides_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/strava_import_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_notifications.dart';
import '../widgets/bicycle_app_icon.dart';
import '../widgets/bike_dialogs.dart';
import '../widgets/component_dialogs.dart';
import '../widgets/ride_dialogs.dart';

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
  AppIconConfig? _lastAppliedDockIcon;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_runStartupAutoSyncIfConfigured);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncMacDockIcon(ref.read(resolvedAppIconConfigProvider));
      }
    });
  }

  void _syncMacDockIcon(AppIconConfig config) {
    if (!AppTheme.hasNativeVibrancy) return;
    if (_lastAppliedDockIcon == config) return;
    _lastAppliedDockIcon = config;
    unawaited(
      renderAppIconPngBytes(
        style: config.style,
        companion: config.companion,
        backgroundColor: config.backgroundColor,
        pixelSize: 512,
        fullBleed: false,
      )
          .then((bytes) => MacWindowChannel.setAppIcon(bytes))
          .then<void>((_) {}, onError: (_) {}),
    );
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
        bellStyle: ref.read(resolvedBellSoundProvider).channelKey,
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
    final bellStyle = ref.read(resolvedBellSoundProvider).channelKey;
    unawaited(
      alertService
          .evaluateAndNotify(
            fleet: fleet,
            unit: unit,
            alertsEnabled: alertsEnabled,
            dockBadgeEnabled: dockBadgeEnabled,
            bellStyle: bellStyle,
          )
          .then<void>((_) {}, onError: (_) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppIconConfig>(resolvedAppIconConfigProvider, (_, next) {
      _syncMacDockIcon(next);
    });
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
    final hasBikes = (fleet?.activeBikeCount ?? 0) > 0;
    final hasActiveComponents = (fleet?.activeComponentCount ?? 0) > 0;

    void goTo(int i) => ref.read(navIndexProvider.notifier).setIndex(i);

    Future<void> newBikeAction() async {
      final id = await showBikeEditorDialog(context, ref);
      if (id != null) {
        ref.read(selectedBikeIdProvider.notifier).select(id);
        goTo(1);
      }
    }

    Future<void> logRideAction() async {
      if (!hasBikes) return;
      await showRideEditorDialog(context, ref);
    }

    Future<void> logServiceAction() async {
      if (!hasActiveComponents) return;
      await showQuickLogServicePickerSheet(context, ref);
    }

    Future<void> syncAllNowAction() async {
      await triggerCloudPullToRefresh(context, ref);
    }

    final shellBody = Focus(
      autofocus: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;
          final apple = AppleColors.of(context);

          if (isWide) {
            return Scaffold(
              // Transparent on macOS so the native sidebar vibrancy shows
              // through behind the sidebar column.
              backgroundColor: AppTheme.hasNativeVibrancy
                  ? Colors.transparent
                  : apple.sidebarFallback,
              body: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SourceListSidebar(
                        selectedIndex: navIndex,
                        alertCount: alertCount,
                        overdueCount: fleet?.overdueCount ?? 0,
                        lifetimeDistanceLabel: fleet == null
                            ? '—'
                            : unit.format(fleet.totalDistanceMeters),
                        activeBikeCount: fleet?.activeBikeCount ?? 0,
                        onSelect: goTo,
                      ),
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: apple.contentBackground,
                            border: Border(
                              left: BorderSide(
                                color: apple.separator,
                                width: 0.6,
                              ),
                            ),
                          ),
                          child: IndexedStack(
                            index: navIndex,
                            children: _screens,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const AppToastOverlay(bottomInset: 18),
                ],
              ),
            );
          }

          // Narrow window fallback navigation bar
          return Scaffold(
            backgroundColor: apple.groupedBackground,
            body: Stack(
              children: [
                IndexedStack(
                  index: navIndex,
                  children: _screens,
                ),
                const AppToastOverlay(bottomInset: 18),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: navIndex.clamp(0, 4),
              onDestinationSelected: goTo,
              destinations: [
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.speed_outlined),
                  ),
                  selectedIcon: const Icon(Icons.speed_rounded),
                  label: 'Dashboard',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.pedal_bike_outlined),
                  selectedIcon: Icon(Icons.pedal_bike_rounded),
                  label: 'Bicycles',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.route_outlined),
                  selectedIcon: Icon(Icons.route_rounded),
                  label: 'Rides',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.file_upload_outlined),
                  selectedIcon: Icon(Icons.file_upload_rounded),
                  label: 'Import',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune_rounded),
                  label: 'Settings',
                ),
              ],
            ),
          );
        },
      ),
    );

    if (AppTheme.hasNativeVibrancy) {
      return PlatformMenuBar(
        menus: [
          PlatformMenu(
            label: 'VeloTracker',
            menus: [
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.about,
              ),
              PlatformMenuItemGroup(
                members: [
                  PlatformMenuItem(
                    label: 'Settings…',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.comma,
                      meta: true,
                    ),
                    onSelected: () => goTo(4),
                  ),
                ],
              ),
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.servicesSubmenu,
              ),
              const PlatformMenuItemGroup(
                members: [
                  PlatformProvidedMenuItem(
                    type: PlatformProvidedMenuItemType.hide,
                  ),
                  PlatformProvidedMenuItem(
                    type: PlatformProvidedMenuItemType.hideOtherApplications,
                  ),
                  PlatformProvidedMenuItem(
                    type: PlatformProvidedMenuItemType.showAllApplications,
                  ),
                ],
              ),
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.quit,
              ),
            ],
          ),
          PlatformMenu(
            label: 'File',
            menus: [
              PlatformMenuItemGroup(
                members: [
                  PlatformMenuItem(
                    label: 'New Bicycle…',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.keyN,
                      meta: true,
                    ),
                    onSelected: newBikeAction,
                  ),
                  PlatformMenuItem(
                    label: 'Log Manual Ride…',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.keyL,
                      meta: true,
                    ),
                    onSelected: hasBikes ? logRideAction : null,
                  ),
                  PlatformMenuItem(
                    label: 'Log Service…',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.keyS,
                      meta: true,
                      shift: true,
                    ),
                    onSelected: hasActiveComponents ? logServiceAction : null,
                  ),
                ],
              ),
              PlatformMenuItemGroup(
                members: [
                  PlatformMenuItem(
                    label: 'Import Strava CSV…',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.keyI,
                      meta: true,
                    ),
                    onSelected: () => goTo(3),
                  ),
                  PlatformMenuItem(
                    label: 'Sync Rides & Cloud Now',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.keyR,
                      meta: true,
                    ),
                    onSelected: syncAllNowAction,
                  ),
                ],
              ),
            ],
          ),
          PlatformMenu(
            label: 'View',
            menus: [
              PlatformMenuItemGroup(
                members: [
                  PlatformMenuItem(
                    label: 'Dashboard',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.digit1,
                      meta: true,
                    ),
                    onSelected: () => goTo(0),
                  ),
                  PlatformMenuItem(
                    label: 'Bicycles',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.digit2,
                      meta: true,
                    ),
                    onSelected: () => goTo(1),
                  ),
                  PlatformMenuItem(
                    label: 'Rides',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.digit3,
                      meta: true,
                    ),
                    onSelected: () => goTo(2),
                  ),
                  PlatformMenuItem(
                    label: 'Import CSV',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.digit4,
                      meta: true,
                    ),
                    onSelected: () => goTo(3),
                  ),
                  PlatformMenuItem(
                    label: 'Settings',
                    shortcut: const SingleActivator(
                      LogicalKeyboardKey.digit5,
                      meta: true,
                    ),
                    onSelected: () => goTo(4),
                  ),
                ],
              ),
              const PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.toggleFullScreen,
              ),
            ],
          ),
          const PlatformMenu(
            label: 'Window',
            menus: [
              PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.minimizeWindow,
              ),
              PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.zoomWindow,
              ),
              PlatformProvidedMenuItem(
                type: PlatformProvidedMenuItemType.arrangeWindowsInFront,
              ),
            ],
          ),
        ],
        child: shellBody,
      );
    }

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true):
            newBikeAction,
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true):
            logRideAction,
        const SingleActivator(LogicalKeyboardKey.keyI, meta: true): () =>
            goTo(3),
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () =>
            goTo(4),
        const SingleActivator(LogicalKeyboardKey.digit1, meta: true): () =>
            goTo(0),
        const SingleActivator(LogicalKeyboardKey.digit2, meta: true): () =>
            goTo(1),
        const SingleActivator(LogicalKeyboardKey.digit3, meta: true): () =>
            goTo(2),
        const SingleActivator(LogicalKeyboardKey.digit4, meta: true): () =>
            goTo(3),
        const SingleActivator(LogicalKeyboardKey.digit5, meta: true): () =>
            goTo(4),
      },
      child: shellBody,
    );
  }
}

class _SidebarItem {
  const _SidebarItem(this.index, this.label, this.icon, this.selectedIcon);

  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// macOS source-list sidebar (Finder / Mail / Music style): translucent
/// vibrancy background, small section headers, 28pt rows with accent-tinted
/// icons and a rounded selection highlight.
class _SourceListSidebar extends StatelessWidget {
  const _SourceListSidebar({
    required this.selectedIndex,
    required this.alertCount,
    required this.overdueCount,
    required this.lifetimeDistanceLabel,
    required this.activeBikeCount,
    required this.onSelect,
  });

  final int selectedIndex;
  final int alertCount;
  final int overdueCount;
  final String lifetimeDistanceLabel;
  final int activeBikeCount;
  final ValueChanged<int> onSelect;

  static const _garage = [
    _SidebarItem(
      0,
      'Dashboard',
      Icons.speed_outlined,
      Icons.speed_rounded,
    ),
    _SidebarItem(
      1,
      'Bicycles',
      Icons.pedal_bike_outlined,
      Icons.pedal_bike_rounded,
    ),
    _SidebarItem(
      2,
      'Rides',
      Icons.route_outlined,
      Icons.route_rounded,
    ),
  ];

  static const _data = [
    _SidebarItem(
      3,
      'Import CSV',
      Icons.file_download_outlined,
      Icons.file_download_rounded,
    ),
    _SidebarItem(
      4,
      'Settings',
      Icons.settings_outlined,
      Icons.settings_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final mac = AppTheme.hasNativeVibrancy;

    Widget buildItem(_SidebarItem item) {
      final badge = item.index == 0 && alertCount > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: overdueCount > 0
                    ? AppTheme.overdueColor
                    : AppTheme.dueSoonColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$alertCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : null;
      return _SidebarRow(
        label: item.label,
        icon: item.index == selectedIndex ? item.selectedIcon : item.icon,
        selected: item.index == selectedIndex,
        trailing: badge,
        onTap: () => onSelect(item.index),
      );
    }

    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title-bar band under the traffic lights (draggable on macOS) with
          // sidebar notification bell on the trailing edge.
          SizedBox(
            height: mac ? kMacToolbarHeight : 64,
            child: mac
                ? const Stack(
                    children: [
                      Positioned.fill(child: WindowDragArea()),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(right: 10),
                          child: SidebarNotificationBell(),
                        ),
                      ),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'VeloTracker',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SidebarNotificationBell(),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                const _SidebarSectionHeader('Garage'),
                ..._garage.map(buildItem),
                const SizedBox(height: 14),
                const _SidebarSectionHeader('Library'),
                ..._data.map(buildItem),
              ],
            ),
          ),
          // Lifetime odometer footer
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 16, 16),
            child: Row(
              children: [
                Icon(
                  Icons.pedal_bike_rounded,
                  size: 18,
                  color: apple.secondaryLabel,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        lifetimeDistanceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: apple.label,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        'Lifetime • $activeBikeCount ${activeBikeCount == 1 ? 'bike' : 'bikes'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: apple.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarSectionHeader extends StatelessWidget {
  const _SidebarSectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: apple.tertiaryLabel.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _SidebarRow extends StatefulWidget {
  const _SidebarRow({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  State<_SidebarRow> createState() => _SidebarRowState();
}

class _SidebarRowState extends State<_SidebarRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final bg = widget.selected
        ? apple.sidebarSelection
        : _hovered
            ? apple.hoverFill
            : Colors.transparent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Icon(widget.icon, size: 17, color: apple.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: apple.label,
                      fontWeight:
                          widget.selected ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ),
                ?widget.trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
