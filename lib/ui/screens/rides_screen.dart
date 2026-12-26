import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/database/app_database.dart';
import '../../domain/models/distance_unit.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../platform/window_chrome.dart';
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
  String _sourceFilter = 'all'; // all, strava, rwgps, manual
  String _sortMode = 'date'; // date, distance, elevation
  String _searchQuery = '';

  static String _csvCell(String raw) {
    if (raw.contains(',') || raw.contains('"') || raw.contains('\n')) {
      return '"${raw.replaceAll('"', '""')}"';
    }
    return raw;
  }

  Future<void> _exportFilteredCsv(
    List<Ride> rides,
    Map<int, Bike> bikeById,
    DistanceUnit unit,
  ) async {
    if (rides.isEmpty) return;
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final lines = <String>[
      'Date,Ride Name,Bicycle,Activity Type,Distance (${unit.shortLabel}),Elevation (${unit.elevationShortLabel}),Duration (min),Source,Notes',
      ...rides.map((r) {
        final bikeName = bikeById[r.bikeId]?.name ?? 'Unknown';
        final dist = unit.fromMeters(r.distanceMeters).toStringAsFixed(2);
        final elev = r.elevationGainMeters == null
            ? ''
            : unit.elevationFromMeters(r.elevationGainMeters!).round().toString();
        final dur = r.movingTimeSeconds == null
            ? ''
            : (r.movingTimeSeconds! / 60).round().toString();
        return [
          dateFmt.format(r.rideDate),
          r.name,
          bikeName,
          r.activityType,
          dist,
          elev,
          dur,
          r.source,
          r.notes,
        ].map(_csvCell).join(',');
      }),
    ];
    final csvText = '${lines.join('\n')}\n';
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final fileName = 'velotracker_rides_$stamp.csv';

    try {
      if (Platform.isIOS || Platform.isAndroid) {
        final docs = await getApplicationDocumentsDirectory();
        final file = File(p.join(docs.path, fileName));
        await file.writeAsString(csvText);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported ${rides.length} rides to $fileName.')),
        );
        return;
      }

      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'CSV File',
            extensions: ['csv'],
            uniformTypeIdentifiers: ['public.comma-separated-values-text'],
          ),
        ],
      );
      if (location == null) return;
      await File(location.path).writeAsString(csvText);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exported ${rides.length} rides to ${location.path}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSV export failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final filterYear = ref.watch(ridesFilterYearProvider);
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

    final filteredForActions = allRidesList.where((ride) {
      if (_filterBikeId != null && ride.bikeId != _filterBikeId) return false;
      if (filterYear != null && ride.rideDate.year != filterYear) return false;
      if (_sourceFilter != 'all' && ride.source != _sourceFilter) return false;
      if (_searchQuery.isNotEmpty &&
          !ride.name.toLowerCase().contains(_searchQuery)) {
        return false;
      }
      return true;
    }).toList();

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
          availableYears.contains(filterYear) ? filterYear : null,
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
      onChanged: (v) =>
          ref.read(ridesFilterYearProvider.notifier).setYear(v),
    );

    final sortDropdown = DropdownButtonFormField<String>(
      initialValue: _sortMode,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Sort',
        isDense: true,
      ),
      items: const [
        DropdownMenuItem(
          value: 'date',
          child: Text('Newest', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'distance',
          child: Text('Longest', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'elevation',
          child: Text('Most Climbing', overflow: TextOverflow.ellipsis),
        ),
      ],
      onChanged: (v) {
        if (v != null) setState(() => _sortMode = v);
      },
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

    final apple = AppleColors.of(context);
    return AppPage(
      title: 'Rides Log',
      subtitle:
          'All imported Strava, Ride with GPS, and manually logged sessions',
      grouped: true,
      actions: [
        ToolbarButton(
          icon: Icons.download_outlined,
          label: 'Export CSV',
          tooltip: 'Export filtered rides to CSV',
          onPressed: filteredForActions.isEmpty
              ? null
              : () => _exportFilteredCsv(filteredForActions, bikeById, unit),
        ),
        ToolbarButton(
          icon: Icons.file_upload_outlined,
          label: 'Import Strava CSV',
          tooltip: 'Import Strava CSV (⌘I)',
          onPressed: () => ref.read(navIndexProvider.notifier).setIndex(3),
        ),
        ToolbarButton(
          icon: Icons.add_rounded,
          label: 'Log Manual Ride',
          tooltip: 'Log a manual ride',
          color: apple.accent,
          onPressed:
              bikes.isEmpty ? null : () => showRideEditorDialog(context, ref),
        ),
      ],
      child: Padding(
        padding: isCompact
            ? const EdgeInsets.fromLTRB(16, 8, 16, 0)
            : const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isCompact)
                  LargeTitleHeader(
                    title: 'Rides Log',
                    trailing: Opacity(
                      opacity: bikes.isEmpty ? 0.45 : 1.0,
                      child: LiquidGlassPill(
                        tintColor: apple.accent,
                        tintOpacity:
                            Theme.of(context).brightness == Brightness.dark
                                ? 0.34
                                : 0.14,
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
                              color: apple.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Log',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: apple.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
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
                  Row(
                    children: [
                      Expanded(flex: 3, child: sourceSegment),
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: sortDropdown),
                    ],
                  ),
                ] else
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(width: 220, child: searchField),
                      SizedBox(width: 200, child: bikeDropdown),
                      SizedBox(width: 120, child: yearDropdown),
                      SizedBox(width: 145, child: sortDropdown),
                      sourceSegment,
                    ],
                  ),
                SizedBox(height: isCompact ? 12 : 14),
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
                      if (filterYear != null &&
                          ride.rideDate.year != filterYear) {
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

                    switch (_sortMode) {
                      case 'distance':
                        filtered.sort(
                          (a, b) =>
                              b.distanceMeters.compareTo(a.distanceMeters),
                        );
                      case 'elevation':
                        filtered.sort(
                          (a, b) => (b.elevationGainMeters ?? 0.0)
                              .compareTo(a.elevationGainMeters ?? 0.0),
                        );
                      default:
                        filtered.sort(
                          (a, b) => b.rideDate.compareTo(a.rideDate),
                        );
                    }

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
