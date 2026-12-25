import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database/app_database.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import '../widgets/cycling_visuals.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/ride_dialogs.dart';
import '../widgets/status_badges.dart';

class RidesScreen extends ConsumerStatefulWidget {
  const RidesScreen({super.key});

  @override
  ConsumerState<RidesScreen> createState() => _RidesScreenState();
}

class _RidesScreenState extends ConsumerState<RidesScreen> {
  int? _filterBikeId;
  int? _filterYear;
  String _sourceFilter = 'all'; // all, strava, manual
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final ridesAsync = ref.watch(ridesStreamProvider);
    final allRidesList = ridesAsync.value ?? const <Ride>[];
    final availableYears =
        allRidesList.map((r) => r.rideDate.year).toSet().toList()
          ..sort((a, b) => b.compareTo(a));
    final bikes = ref.watch(bikesStreamProvider).value ?? const [];
    final bikeById = {for (final b in bikes) b.id: b};
    final dateFmt = DateFormat.yMMMd();
    final scheme = Theme.of(context).colorScheme;
    final isCompact = AdaptiveLayout.isCompact(context);

    final searchField = TextField(
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search, size: 18),
        hintText: 'Search ride name...',
        isDense: true,
      ),
      onChanged: (v) =>
          setState(() => _searchQuery = v.trim().toLowerCase()),
    );

    final bikeDropdown = DropdownButtonFormField<int?>(
      initialValue:
          bikes.any((b) => b.id == _filterBikeId) ? _filterBikeId : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Bicycle',
        isDense: true,
      ),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text(
            'All Bicycles',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...bikes.map(
          (b) => DropdownMenuItem<int?>(
            value: b.id,
            child: Text(
              b.name,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (v) => setState(() => _filterBikeId = v),
    );

    final yearDropdown = DropdownButtonFormField<int?>(
      initialValue:
          availableYears.contains(_filterYear) ? _filterYear : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Year',
        isDense: true,
      ),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text(
            'All Years',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...availableYears.map(
          (y) => DropdownMenuItem<int?>(
            value: y,
            child: Text(
              '$y',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (v) => setState(() => _filterYear = v),
    );

    final Widget sourceSegment = isCompact
        ? LiquidGlassSegmentedControl<String>(
            segments: const [
              LiquidGlassSegment(value: 'all', label: 'All'),
              LiquidGlassSegment(value: 'strava', label: 'Strava'),
              LiquidGlassSegment(value: 'rwgps', label: 'RWGPS'),
              LiquidGlassSegment(value: 'manual', label: 'Manual'),
            ],
            selected: _sourceFilter,
            onChanged: (v) => setState(() => _sourceFilter = v),
          )
        : SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('All')),
              ButtonSegment(value: 'strava', label: Text('Strava')),
              ButtonSegment(value: 'rwgps', label: Text('RWGPS')),
              ButtonSegment(value: 'manual', label: Text('Manual')),
            ],
            selected: {_sourceFilter},
            onSelectionChanged: (sel) =>
                setState(() => _sourceFilter = sel.first),
          );

    return Padding(
      padding: isCompact
          ? const EdgeInsets.fromLTRB(16, 14, 16, 0)
          : const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isCompact)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Rides Log',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Opacity(
                      opacity: bikes.isEmpty ? 0.45 : 1.0,
                      child: LiquidGlassPill(
                        tintColor: scheme.primary,
                        tintOpacity:
                            Theme.of(context).brightness == Brightness.dark
                                ? 0.45
                                : 0.16,
                        onTap: bikes.isEmpty
                            ? null
                            : () => showRideEditorDialog(context, ref),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 17,
                              color:
                                  Theme.of(context).brightness == Brightness.dark
                                      ? const Color(0xFFCCFBF1)
                                      : scheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Log',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFFCCFBF1)
                                    : scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rides Log',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'All imported Strava, Ride with GPS, and manually logged sessions.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              ref.read(navIndexProvider.notifier).setIndex(3),
                          icon: const Icon(
                            Icons.file_upload_outlined,
                            size: 18,
                            color: AppTheme.stravaOrange,
                          ),
                          label: const Text('Import Strava CSV'),
                        ),
                        FilledButton.icon(
                          onPressed: bikes.isEmpty
                              ? null
                              : () => showRideEditorDialog(context, ref),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Log Manual Ride'),
                        ),
                      ],
                    ),
                  ],
                ),
              SizedBox(height: isCompact ? 12 : 18),
              if (isCompact) ...[
                searchField,
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(flex: 3, child: bikeDropdown),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: yearDropdown),
                  ],
                ),
                const SizedBox(height: 8),
                sourceSegment,
              ] else
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(width: 260, child: searchField),
                    SizedBox(width: 240, child: bikeDropdown),
                    SizedBox(width: 145, child: yearDropdown),
                    sourceSegment,
                  ],
                ),
              SizedBox(height: isCompact ? 12 : 18),
              Expanded(
                child: ridesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(child: Text('Error: $err')),
                  data: (allRides) {
                    final filtered = allRides.where((ride) {
                      if (_filterBikeId != null &&
                          ride.bikeId != _filterBikeId) {
                        return false;
                      }
                      if (_filterYear != null &&
                          ride.rideDate.year != _filterYear) {
                        return false;
                      }
                      if (_sourceFilter != 'all' &&
                          ride.source != _sourceFilter) {
                        return false;
                      }
                      if (_searchQuery.isNotEmpty &&
                          !ride.name.toLowerCase().contains(_searchQuery)) {
                        return false;
                      }
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return EmptyStateCard(
                        icon: Icons.directions_bike,
                        title: allRides.isEmpty
                            ? 'No rides recorded yet'
                            : 'No matching rides',
                        subtitle: allRides.isEmpty
                            ? 'Import your Strava activities.csv or log a ride manually to start accumulating mileage on your bikes and components.'
                            : 'Try adjusting your search or filter criteria.',
                        primaryAction: allRides.isEmpty
                            ? FilledButton.icon(
                                onPressed: () => ref
                                    .read(navIndexProvider.notifier)
                                    .setIndex(3),
                                icon: const Icon(Icons.file_upload_outlined),
                                label: const Text('Import Strava CSV'),
                              )
                            : null,
                      );
                    }

                    final filteredMeters = filtered.fold<double>(
                      0.0,
                      (sum, r) => sum + r.distanceMeters,
                    );
                    final filteredElevation = filtered.fold<double>(
                      0.0,
                      (sum, r) => sum + (r.elevationGainMeters ?? 0.0),
                    );
                    final avgMeters =
                        filtered.isEmpty ? 0.0 : filteredMeters / filtered.length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RideTelemetryStrip(
                          rideCount: filtered.length,
                          totalDistanceLabel: unit.format(filteredMeters),
                          avgDistanceLabel: unit.format(avgMeters),
                          totalElevationLabel:
                              unit.formatElevation(filteredElevation),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListView.separated(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.only(
                                bottom: isCompact ? 108 : 0,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final ride = filtered[index];
                                final bikeName =
                                    bikeById[ride.bikeId]?.name ?? 'Unknown';
                                final isStrava = ride.source == 'strava';
                                final isRwgps = ride.source == 'rwgps';
                                const rwgpsGreen = Color(0xFF10B981);
                                final tile = ListTile(
                                  onTap: isCompact
                                      ? () => showRideEditorDialog(
                                            context,
                                            ref,
                                            existingRide: ride,
                                          )
                                      : null,
                                  leading: CircleAvatar(
                                    backgroundColor: isStrava
                                        ? AppTheme.stravaOrange
                                            .withValues(alpha: 0.14)
                                        : isRwgps
                                            ? rwgpsGreen
                                                .withValues(alpha: 0.16)
                                            : scheme.primaryContainer,
                                    child: Icon(
                                      isStrava
                                          ? Icons.cloud_done_outlined
                                          : isRwgps
                                              ? Icons.explore_outlined
                                              : Icons.edit_calendar_outlined,
                                      size: 18,
                                      color: isStrava
                                          ? AppTheme.stravaOrange
                                          : isRwgps
                                              ? rwgpsGreen
                                              : scheme.onPrimaryContainer,
                                    ),
                                  ),
                                  title: Text(
                                    ride.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${dateFmt.format(ride.rideDate)}  •  $bikeName  •  ${ride.activityType}${ride.elevationGainMeters != null && ride.elevationGainMeters! > 0 ? '  •  ↑ ${unit.formatElevation(ride.elevationGainMeters!)}' : ''}',
                                    maxLines: isCompact ? 1 : 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: isCompact
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              unit.format(ride.distanceMeters),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  )
                                                  .merge(kTabularFigures),
                                            ),
                                            const SizedBox(width: 2),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ],
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              unit.format(ride.distanceMeters),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  )
                                                  .merge(kTabularFigures),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              tooltip: 'Edit ride',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  showRideEditorDialog(
                                                context,
                                                ref,
                                                existingRide: ride,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Delete ride',
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _confirmDeleteRide(
                                                context,
                                                ride,
                                              ),
                                            ),
                                          ],
                                        ),
                                );

                                if (!isCompact) return tile;

                                return Dismissible(
                                  key: ValueKey('ride_log_${ride.id}'),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    color: AppTheme.overdueColor
                                        .withValues(alpha: 0.22),
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Delete',
                                          style: TextStyle(
                                            color: AppTheme.overdueColor,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        SizedBox(width: 6),
                                        Icon(
                                          Icons.delete_outline,
                                          color: AppTheme.overdueColor,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                  confirmDismiss: (_) async {
                                    AppHaptics.medium();
                                    await _confirmDeleteRide(context, ride);
                                    return false;
                                  },
                                  child: tile,
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRide(BuildContext context, Ride ride) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Ride?'),
        content: Text('Remove "${ride.name}" from your ride log?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.overdueColor,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(repositoryProvider).deleteRide(ride.id);
    }
  }
}
