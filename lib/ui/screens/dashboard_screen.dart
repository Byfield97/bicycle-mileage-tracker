import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/component_categories.dart';
import '../../domain/models/mileage_stats.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/bike_bar_icons.dart';
import '../widgets/bike_dialogs.dart';
import '../widgets/bike_photo_widget.dart';
import '../widgets/component_dialogs.dart';
import '../widgets/cycling_visuals.dart';
import '../widgets/ride_dialogs.dart';
import '../widgets/status_badges.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final fleetAsync = ref.watch(fleetOverviewProvider);
    final bikesAsync = ref.watch(allBikeStatsProvider);
    final scheme = Theme.of(context).colorScheme;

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

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Garage Overview',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CyclingHeroBanner(
                    totalDistanceLabel: unit.format(fleet.totalDistanceMeters),
                    totalElevationLabel:
                        unit.formatElevation(breakdown.totalElevationMeters),
                    activeBikesCount: fleet.activeBikeCount,
                    totalRidesCount: fleet.totalRideCount,
                    alertCount: fleet.totalAlertsCount,
                    actions: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: () =>
                            ref.read(navIndexProvider.notifier).setIndex(3),
                        icon: const Icon(
                          Icons.file_upload_outlined,
                          size: 18,
                          color: AppTheme.stravaOrange,
                        ),
                        label: const Text('Import Strava CSV'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: bikes.isEmpty
                            ? null
                            : () => showRideEditorDialog(context, ref),
                        icon: const Icon(Icons.directions_bike, size: 18),
                        label: const Text('Log Ride'),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.stravaOrange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          final newId =
                              await showBikeEditorDialog(context, ref);
                          if (newId != null) {
                            ref
                                .read(selectedBikeIdProvider.notifier)
                                .select(newId);
                          }
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add Bicycle'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 900
                          ? 4
                          : constraints.maxWidth >= 560
                              ? 2
                              : 1;
                      const spacing = 14.0;
                      final cardWidth =
                          (constraints.maxWidth - spacing * (cols - 1)) / cols;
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
                              accentColor: AppTheme.stravaOrange,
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
                              value: unit.format(fleet.totalDistanceMeters),
                              icon: Icons.route_rounded,
                              subtitle:
                                  '${fleet.totalRideCount} rides across ${breakdown.yearlyStats.length} ${breakdown.yearlyStats.length == 1 ? 'year' : 'years'}',
                              onTap: () => ref
                                  .read(navIndexProvider.notifier)
                                  .setIndex(2),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: KpiStatCard(
                              label: 'Tracked Components',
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
                  const SizedBox(height: 24),

                  // Annual & Lifetime Mileage Breakdown + Chart
                  AnnualMileageBreakdownCard(
                    title: 'Fleet Annual & Lifetime Mileage',
                    breakdown: breakdown,
                    unit: unit,
                  ),
                  const SizedBox(height: 28),

                  if (fleet.alerts.isNotEmpty) ...[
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
                        Text(
                          'Workshop Maintenance Queue',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: fleet.alerts.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final alert = fleet.alerts[index];
                          final stats = alert.componentStats;
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ChainringWearGauge(stats: stats, size: 54),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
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
                                                            fontWeight:
                                                                FontWeight.w700,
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
                                                        color: scheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          FilledButton.tonalIcon(
                                            onPressed: () =>
                                                showLogServiceDialog(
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
                                            onPressed: () =>
                                                showComponentDetailDialog(
                                              context,
                                              ref,
                                              componentId: stats.component.id,
                                              bikeName: alert.bike.name,
                                            ),
                                            icon: const Icon(
                                              Icons.chevron_right,
                                            ),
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
                    const SizedBox(height: 28),
                  ],

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.pedal_bike_rounded,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Your Quiver',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      if (bikes.isNotEmpty)
                        TextButton(
                          onPressed: () =>
                              ref.read(navIndexProvider.notifier).setIndex(1),
                          child: const Text('Manage Garage →'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (bikes.isEmpty)
                    EmptyStateCard(
                      icon: Icons.pedal_bike_rounded,
                      title: 'Your garage is empty',
                      subtitle:
                          'Add your first bicycle manually or import your Strava activities.csv to automatically set up your bikes and ride mileage.',
                      primaryAction: FilledButton.icon(
                        onPressed: () async {
                          final newId =
                              await showBikeEditorDialog(context, ref);
                          if (newId != null) {
                            ref
                                .read(selectedBikeIdProvider.notifier)
                                .select(newId);
                            ref.read(navIndexProvider.notifier).setIndex(1);
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Bicycle'),
                      ),
                      secondaryAction: OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(navIndexProvider.notifier).setIndex(3),
                        icon: const Icon(
                          Icons.file_upload_outlined,
                          color: AppTheme.stravaOrange,
                        ),
                        label: const Text('Import Strava CSV'),
                      ),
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
                                      ref
                                          .read(navIndexProvider.notifier)
                                          .setIndex(1);
                                    },
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BikeSummaryCard extends ConsumerWidget {
  const _BikeSummaryCard({
    required this.stats,
    required this.onTap,
  });

  final BikeMileageStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasPhoto)
              SizedBox(
                height: 140,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BikePhotoView(
                      photoFileName: stats.bike.photoFileName,
                      width: double.infinity,
                      height: 140,
                      borderRadius: BorderRadius.zero,
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(16),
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
                height: 132,
              ),
            Padding(
              padding: const EdgeInsets.all(18),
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
                            Text(
                              stats.bike.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OdometerBadge(
                        label: 'Lifetime',
                        value: unit.format(stats.totalDistanceMeters),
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
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        '${stats.activeComponentCount} active parts',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      Text(
                        stats.lastRideDate == null
                            ? 'No rides yet'
                            : 'Last ride ${dateFmt.format(stats.lastRideDate!)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
