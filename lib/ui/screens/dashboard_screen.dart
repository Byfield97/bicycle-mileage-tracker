import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/component_categories.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/models/mileage_stats.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../adaptive/pull_to_refresh_sync.dart';
import '../platform/window_chrome.dart';
import '../theme/app_theme.dart';
import '../widgets/accent_color_picker.dart';
import '../widgets/app_notifications.dart';
import '../widgets/bike_bar_icons.dart';
import '../widgets/bike_dialogs.dart';
import '../widgets/bike_photo_widget.dart';
import '../widgets/component_dialogs.dart';
import '../widgets/cycling_visuals.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/ride_dialogs.dart';
import '../widgets/status_badges.dart';
import 'bicycles_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _syncingRides = false;

  Future<void> _syncConnectedRides() async {
    if (_syncingRides) return;
    setState(() => _syncingRides = true);
    try {
      final results =
          await ref.read(rideAutoImportCoordinatorProvider).syncAllConnected(
                defaultBikeId: ref.read(defaultImportBikeIdProvider),
                unit: ref.read(distanceUnitProvider),
                alertsEnabled: ref.read(alertsEnabledProvider),
                dockBadgeEnabled: ref.read(dockBadgeEnabledProvider),
                dueSoonThreshold:
                    ref.read(dueSoonThresholdPctProvider) / 100.0,
                bellStyle: ref.read(resolvedBellSoundProvider).channelKey,
              );
      if (!mounted) return;
      final totalNew = results.fold<int>(0, (sum, r) => sum + r.ridesInserted);
      final totalAlerts =
          results.fold<int>(0, (sum, r) => sum + r.alertsDispatched);
      final providers = results.map((r) => r.providerName).join(' & ');
      final msg = results.isEmpty
          ? 'No ride provider connected. Configure Strava or RWGPS in Settings.'
          : '$providers synced: $totalNew new ${totalNew == 1 ? 'ride' : 'rides'}'
              '${totalAlerts > 0 ? ', $totalAlerts maintenance ${totalAlerts == 1 ? 'alert' : 'alerts'}' : ''}.';
      showAppToast(
        context,
        msg,
        kind: results.isEmpty
            ? AppNotificationKind.info
            : AppNotificationKind.success,
      );
    } catch (e) {
      if (!mounted) return;
      showAppToast(
        context,
        'Ride sync failed: $e',
        kind: AppNotificationKind.error,
      );
    } finally {
      if (mounted) setState(() => _syncingRides = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final fleetAsync = ref.watch(fleetOverviewProvider);
    final bikesAsync = ref.watch(allBikeStatsProvider);
    final hasRideImporter =
        ref.watch(hasConnectedRideImporterProvider).value ?? false;
    final scheme = Theme.of(context).colorScheme;
    final isCompact = AdaptiveLayout.isCompact(context);

    return fleetAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading garage: $err')),
      data: (fleet) {
        final bikes = (bikesAsync.value ?? const [])
            .where((b) => !b.bike.isArchived)
            .toList();
        final breakdown = fleet.mileageBreakdown;
        final currentYear = DateTime.now().year;
        YearlyMileageStat? thisYearStat;
        for (final y in breakdown.yearlyStats) {
          if (y.year == currentYear) {
            thisYearStat = y;
            break;
          }
        }

        final maintenanceQueueSection = fleet.alerts.isEmpty
            ? null
            : _buildMaintenanceQueue(
                context,
                ref,
                fleet: fleet,
                unit: unit,
                scheme: scheme,
                isCompact: isCompact,
              );

        final quiverSection = _buildQuiverSection(
          context,
          ref,
          bikes: bikes,
          scheme: scheme,
          isCompact: isCompact,
        );

        final annualSection = AnnualMileageBreakdownCard(
          title: 'Fleet Annual & Lifetime Mileage',
          breakdown: breakdown,
          unit: unit,
          onViewYearRides: (year) {
            ref.read(ridesFilterYearProvider.notifier).setYear(year);
            ref.read(navIndexProvider.notifier).setIndex(2);
          },
        );

        return AppPage(
          title: 'Garage Overview',
          grouped: true,
          actions: [
            if (hasRideImporter)
              ToolbarButton(
                icon: Icons.sync_rounded,
                label: 'Sync Rides',
                tooltip: 'Sync connected Strava / Ride with GPS rides',
                busy: _syncingRides,
                onPressed: _syncConnectedRides,
              ),
            ToolbarButton(
              icon: Icons.file_upload_outlined,
              label: 'Import CSV',
              tooltip: 'Import Strava CSV (⌘I)',
              onPressed: () =>
                  ref.read(navIndexProvider.notifier).setIndex(3),
            ),
            ToolbarButton(
              icon: Icons.directions_bike_outlined,
              label: 'Log Ride',
              tooltip: 'Log a manual ride',
              onPressed: bikes.isEmpty
                  ? null
                  : () => showRideEditorDialog(context, ref),
            ),
            ToolbarButton(
              icon: Icons.add_rounded,
              label: 'Add Bicycle',
              tooltip: 'Add a new bicycle (⌘N)',
              color: AppleColors.of(context).accent,
              onPressed: () async {
                final newId = await showBikeEditorDialog(context, ref);
                if (newId != null) {
                  ref.read(selectedBikeIdProvider.notifier).select(newId);
                }
              },
            ),
          ],
          child: RefreshIndicator(
            onRefresh: () => triggerCloudPullToRefresh(context, ref),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: isCompact
                  ? const EdgeInsets.fromLTRB(16, 8, 16, 112)
                  : const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isCompact)
                        LargeTitleHeader(
                          title: 'Garage Overview',
                          trailing: LiquidGlassIconButton(
                            tooltip: 'Sync cloud & rides',
                            size: 36,
                            iconSize: 18,
                            icon: Icons.cloud_sync_outlined,
                            onTap: () =>
                                triggerCloudPullToRefresh(context, ref),
                          ),
                        ),
                      CyclingHeroBanner(
                        compact: isCompact,
                        totalDistanceLabel:
                            unit.format(fleet.totalDistanceMeters),
                        totalElevationLabel:
                            unit.formatElevation(breakdown.totalElevationMeters),
                        activeBikesCount: fleet.activeBikeCount,
                        totalRidesCount: fleet.totalRideCount,
                        alertCount: fleet.totalAlertsCount,
                        actions: const [],
                      ),
                      SizedBox(height: isCompact ? 14 : 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cols = constraints.maxWidth >= 900 ? 4 : 2;
                          final spacing = isCompact ? 10.0 : 12.0;
                          final cardWidth =
                              (constraints.maxWidth - spacing * (cols - 1)) /
                                  cols;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              SizedBox(
                                width: cardWidth,
                                child: KpiStatCard(
                                  label: '$currentYear Season',
                                  value: unit.format(
                                    thisYearStat?.distanceMeters ?? 0.0,
                                  ),
                                  icon: Icons.calendar_today_rounded,
                                  subtitle: thisYearStat == null
                                      ? 'No rides yet in $currentYear'
                                      : '${thisYearStat.rideCount} rides this year',
                                  onTap: () => ref
                                      .read(navIndexProvider.notifier)
                                      .setIndex(2),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: KpiStatCard(
                                  label: 'Lifetime Mileage',
                                  value:
                                      unit.format(fleet.totalDistanceMeters),
                                  icon: Icons.route_rounded,
                                  subtitle:
                                      '${fleet.totalRideCount} rides • ${breakdown.yearlyStats.length} ${breakdown.yearlyStats.length == 1 ? 'yr' : 'yrs'}',
                                  onTap: () => ref
                                      .read(navIndexProvider.notifier)
                                      .setIndex(2),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: KpiStatCard(
                                  label: 'Tracked Parts',
                                  value: '${fleet.activeComponentCount}',
                                  icon: Icons.link_rounded,
                                  subtitle:
                                      'Across ${fleet.activeBikeCount} active ${fleet.activeBikeCount == 1 ? 'bike' : 'bikes'}',
                                  onTap: () => ref
                                      .read(navIndexProvider.notifier)
                                      .setIndex(1),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: KpiStatCard(
                                  label: 'Workshop Alerts',
                                  value: '${fleet.totalAlertsCount}',
                                  icon: Icons.build_circle_outlined,
                                  accentColor: fleet.overdueCount > 0
                                      ? AppTheme.overdueColor
                                      : fleet.dueSoonCount > 0
                                          ? AppTheme.dueSoonColor
                                          : AppTheme.healthyColor,
                                  subtitle: fleet.totalAlertsCount == 0
                                      ? 'All parts dialed in'
                                      : '${fleet.overdueCount} overdue • ${fleet.dueSoonCount} due soon',
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      SizedBox(height: isCompact ? 18 : 20),
                      if (isCompact) ...[
                        quiverSection,
                        const SizedBox(height: 20),
                        if (maintenanceQueueSection != null) ...[
                          maintenanceQueueSection,
                          const SizedBox(height: 20),
                        ],
                        annualSection,
                      ] else ...[
                        annualSection,
                        const SizedBox(height: 20),
                        if (maintenanceQueueSection != null) ...[
                          maintenanceQueueSection,
                          const SizedBox(height: 20),
                        ],
                        quiverSection,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMaintenanceQueue(
    BuildContext context,
    WidgetRef ref, {
    required FleetOverviewStats fleet,
    required DistanceUnit unit,
    required ColorScheme scheme,
    required bool isCompact,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.handyman_outlined,
              size: 20,
              color: fleet.overdueCount > 0
                  ? AppTheme.overdueColor
                  : AppTheme.dueSoonColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Workshop Maintenance Queue',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: fleet.alerts.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final alert = fleet.alerts[index];
              final stats = alert.componentStats;

              if (isCompact) {
                return Dismissible(
                  key: ValueKey('dash_alert_${stats.component.id}'),
                  direction: DismissDirection.startToEnd,
                  background: Container(
                    color: AppTheme.healthyColor.withValues(alpha: 0.20),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.build_outlined,
                          color: AppTheme.healthyColor,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Log Service',
                          style: TextStyle(
                            color: AppTheme.healthyColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  confirmDismiss: (_) async {
                    AppHaptics.medium();
                    await showLogServiceDialog(
                      context,
                      ref,
                      component: stats.component,
                    );
                    return false;
                  },
                  child: InkWell(
                    onTap: () => showComponentDetailDialog(
                      context,
                      ref,
                      componentId: stats.component.id,
                      bikeName: alert.bike.name,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ChainringWearGauge(stats: stats, size: 46),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          stats.component.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        MaintenanceStatusPill(
                                          status: stats.status,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${alert.bike.name} • ${stats.component.category}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          WearProgressBar(stats: stats, unit: unit),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () => showLogServiceDialog(
                                    context,
                                    ref,
                                    component: stats.component,
                                  ),
                                  icon: const Icon(
                                    Icons.build_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Log Service'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => showComponentDetailDialog(
                                  context,
                                  ref,
                                  componentId: stats.component.id,
                                  bikeName: alert.bike.name,
                                ),
                                child: const Text('Inspect'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ChainringWearGauge(stats: stats, size: 54),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          stats.component.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        MaintenanceStatusPill(
                                          status: stats.status,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${alert.bike.name} • ${stats.component.category} • ${stats.component.description}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              FilledButton.tonalIcon(
                                onPressed: () => showLogServiceDialog(
                                  context,
                                  ref,
                                  component: stats.component,
                                ),
                                icon: const Icon(
                                  Icons.build_outlined,
                                  size: 16,
                                ),
                                label: const Text('Log Service'),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: 'Inspect component',
                                onPressed: () => showComponentDetailDialog(
                                  context,
                                  ref,
                                  componentId: stats.component.id,
                                  bikeName: alert.bike.name,
                                ),
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          WearProgressBar(stats: stats, unit: unit),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuiverSection(
    BuildContext context,
    WidgetRef ref, {
    required List<BikeMileageStats> bikes,
    required ColorScheme scheme,
    required bool isCompact,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.pedal_bike_rounded,
                    size: 20,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Your Quiver',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (bikes.isNotEmpty)
              TextButton(
                onPressed: () =>
                    ref.read(navIndexProvider.notifier).setIndex(1),
                child: Text(isCompact ? 'All Bikes →' : 'Manage Garage →'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (bikes.isEmpty)
          EmptyStateCard(
            icon: Icons.pedal_bike_rounded,
            title: 'Your garage is empty',
            subtitle:
                'Add your first bicycle manually or import your Strava activities.csv to automatically set up your bikes and ride mileage.',
            primaryAction: FilledButton.icon(
              onPressed: () async {
                final newId = await showBikeEditorDialog(context, ref);
                if (newId != null) {
                  ref.read(selectedBikeIdProvider.notifier).select(newId);
                  ref.read(navIndexProvider.notifier).setIndex(1);
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Bicycle'),
            ),
            secondaryAction: OutlinedButton.icon(
              onPressed: () => ref.read(navIndexProvider.notifier).setIndex(3),
              icon: const Icon(
                Icons.file_upload_outlined,
                color: AppTheme.stravaOrange,
              ),
              label: const Text('Import Strava CSV'),
            ),
          )
        else if (isCompact)
          _SwipeableQuiverCarousel(
            bikes: bikes,
            onOpenBike: (bikeId) {
              AppHaptics.selection();
              pushBikeDetailScreen(context, ref, bikeId);
            },
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 920
                  ? 3
                  : constraints.maxWidth >= 560
                      ? 2
                      : 1;
              const spacing = 14.0;
              final width =
                  (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: bikes
                    .map(
                      (bs) => SizedBox(
                        width: width,
                        child: _BikeSummaryCard(
                          stats: bs,
                          onTap: () {
                            ref
                                .read(selectedBikeIdProvider.notifier)
                                .select(bs.bike.id);
                            ref.read(navIndexProvider.notifier).setIndex(1);
                          },
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

/// Horizontal swipeable bike carousel for the iPhone Dashboard with animated
/// page dots and native tap-to-inspect drill-down.
class _SwipeableQuiverCarousel extends StatefulWidget {
  const _SwipeableQuiverCarousel({
    required this.bikes,
    required this.onOpenBike,
  });

  final List<BikeMileageStats> bikes;
  final ValueChanged<int> onOpenBike;

  @override
  State<_SwipeableQuiverCarousel> createState() =>
      _SwipeableQuiverCarouselState();
}

class _SwipeableQuiverCarouselState extends State<_SwipeableQuiverCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.90);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bikes = widget.bikes;
    final scheme = Theme.of(context).colorScheme;
    final activeIndex = _currentPage.clamp(0, bikes.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 306,
          child: PageView.builder(
            controller: _pageController,
            padEnds: false,
            itemCount: bikes.length,
            onPageChanged: (idx) {
              AppHaptics.selection();
              setState(() => _currentPage = idx);
            },
            itemBuilder: (context, index) {
              final bs = bikes[index];
              return Padding(
                padding: EdgeInsets.only(
                  right: index == bikes.length - 1 ? 0 : 12,
                ),
                child: _BikeSummaryCard(
                  stats: bs,
                  compact: true,
                  onTap: () => widget.onOpenBike(bs.bike.id),
                ),
              );
            },
          ),
        ),
        if (bikes.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < bikes.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == activeIndex ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == activeIndex
                        ? AppleColors.of(context).accent
                        : scheme.onSurfaceVariant.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              const SizedBox(width: 10),
              Text(
                '${activeIndex + 1} / ${bikes.length}',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: scheme.onSurfaceVariant)
                    .merge(kTabularFigures),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BikeSummaryCard extends ConsumerWidget {
  const _BikeSummaryCard({
    required this.stats,
    required this.onTap,
    this.compact = false,
  });

  final BikeMileageStats stats;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final isFavorite = ref.watch(favoriteBikeIdProvider) == stats.bike.id;
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat.yMMMd();
    final hasPhoto = stats.bike.photoFileName != null &&
        stats.bike.photoFileName!.isNotEmpty;
    final makeModel = formatBikeMakeModel(stats.bike);
    final currentYear = DateTime.now().year;
    double? thisYearMeters;
    for (final y in stats.mileageBreakdown.yearlyStats) {
      if (y.year == currentYear) {
        thisYearMeters = y.distanceMeters;
        break;
      }
    }
    final mediaHeight = compact ? 120.0 : 136.0;
    final bikeAccent = colorFromHex(stats.bike.accentColorHex);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasPhoto)
              SizedBox(
                height: mediaHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BikePhotoView(
                      photoFileName: stats.bike.photoFileName,
                      accentColor: bikeAccent,
                      width: double.infinity,
                      height: mediaHeight,
                      borderRadius: BorderRadius.zero,
                    ),
                    if (bikeAccent != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        child: Container(height: 3, color: bikeAccent),
                      ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: LiquidGlassPill(
                        tintColor: const Color(0xFF1C1C1E),
                        tintOpacity: 0.62,
                        blurSigma: 14,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              iconForBikeType(stats.bike.bikeType),
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              stats.bike.bikeType,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              // BikeBar vector blueprint diagram tailored to this bicycle!
              BikeBarBlueprintCard(
                style: resolveBikeBarStyle(stats.bike),
                companion: resolveBikeBarCompanion(stats.bike),
                bikeTypeLabel: stats.bike.bikeType,
                accentColor: bikeAccent,
                height: mediaHeight,
              ),
            Padding(
              padding: EdgeInsets.all(compact ? 14 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (bikeAccent != null) ...[
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: bikeAccent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    stats.bike.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isFavorite)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 5),
                                    child: Tooltip(
                                      message: 'Favorite bike (App Icon)',
                                      child: Icon(
                                        Icons.star_rounded,
                                        size: 16,
                                        color: Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (makeModel.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                makeModel,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (stats.alertsCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (stats.overdueComponentCount > 0
                                    ? AppTheme.overdueColor
                                    : AppTheme.dueSoonColor)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '${stats.alertsCount} alert${stats.alertsCount == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: stats.overdueComponentCount > 0
                                  ? AppTheme.overdueColor
                                  : AppTheme.dueSoonColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: compact ? 10 : 14),
                  if (compact)
                    Row(
                      children: [
                        Flexible(
                          child: OdometerBadge(
                            label: 'Lifetime',
                            value: unit.format(stats.totalDistanceMeters),
                            accentColor: bikeAccent,
                            compact: true,
                          ),
                        ),
                        if (thisYearMeters != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$currentYear',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    unit.format(thisYearMeters),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w700)
                                        .merge(kTabularFigures),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  else
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OdometerBadge(
                          label: 'Lifetime',
                          value: unit.format(stats.totalDistanceMeters),
                          accentColor: bikeAccent,
                          compact: true,
                        ),
                        if (thisYearMeters != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$currentYear',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                                Text(
                                  unit.format(thisYearMeters),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(fontWeight: FontWeight.w700)
                                      .merge(kTabularFigures),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  SizedBox(height: compact ? 8 : 12),
                  if (compact)
                    Text(
                      '${stats.activeComponentCount} active parts  •  ${stats.lastRideDate == null ? 'No rides yet' : 'Last ${dateFmt.format(stats.lastRideDate!)}'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          '${stats.activeComponentCount} active parts',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                        Text(
                          stats.lastRideDate == null
                              ? 'No rides yet'
                              : 'Last ride ${dateFmt.format(stats.lastRideDate!)}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
