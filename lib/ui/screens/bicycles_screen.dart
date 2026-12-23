import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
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

class BicyclesScreen extends ConsumerStatefulWidget {
  const BicyclesScreen({super.key});

  @override
  ConsumerState<BicyclesScreen> createState() => _BicyclesScreenState();
}

class _BicyclesScreenState extends ConsumerState<BicyclesScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final bikesAsync = ref.watch(allBikeStatsProvider);
    final selectedId = ref.watch(selectedBikeIdProvider);

    return bikesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading bicycles: $err')),
      data: (allBikes) {
        final visibleBikes = _showArchived
            ? allBikes
            : allBikes.where((b) => !b.bike.isArchived).toList();

        if (allBikes.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyStateCard(
              icon: Icons.pedal_bike_rounded,
              title: 'No bicycles yet',
              subtitle:
                  'Add a bicycle to start tracking component mileage, install dates, and service history.',
              primaryAction: FilledButton.icon(
                onPressed: () async {
                  final id = await showBikeEditorDialog(context, ref);
                  if (id != null) {
                    ref.read(selectedBikeIdProvider.notifier).select(id);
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
            ),
          );
        }

        BikeMileageStats? selectedBike;
        if (selectedId != null) {
          for (final bs in visibleBikes) {
            if (bs.bike.id == selectedId) {
              selectedBike = bs;
              break;
            }
          }
        }
        selectedBike ??= visibleBikes.isNotEmpty ? visibleBikes.first : null;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMasterDetail = constraints.maxWidth >= 900;

            if (!isMasterDetail) {
              return _BikeListPane(
                bikes: visibleBikes,
                selectedBikeId: selectedBike?.bike.id,
                showArchived: _showArchived,
                archivedCount: allBikes.where((b) => b.bike.isArchived).length,
                onToggleArchived: (v) => setState(() => _showArchived = v),
                onSelectBike: (bikeId) {
                  ref.read(selectedBikeIdProvider.notifier).select(bikeId);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Bicycle Detail')),
                        body: BikeDetailPane(bikeId: bikeId),
                      ),
                    ),
                  );
                },
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 310,
                  child: _BikeListPane(
                    bikes: visibleBikes,
                    selectedBikeId: selectedBike?.bike.id,
                    showArchived: _showArchived,
                    archivedCount:
                        allBikes.where((b) => b.bike.isArchived).length,
                    onToggleArchived: (v) => setState(() => _showArchived = v),
                    onSelectBike: (bikeId) => ref
                        .read(selectedBikeIdProvider.notifier)
                        .select(bikeId),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: selectedBike == null
                      ? const Center(
                          child: Text('Select a bicycle to view components.'),
                        )
                      : BikeDetailPane(bikeId: selectedBike.bike.id),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _BikeListPane extends ConsumerWidget {
  const _BikeListPane({
    required this.bikes,
    required this.selectedBikeId,
    required this.showArchived,
    required this.archivedCount,
    required this.onToggleArchived,
    required this.onSelectBike,
  });

  final List<BikeMileageStats> bikes;
  final int? selectedBikeId;
  final bool showArchived;
  final int archivedCount;
  final ValueChanged<bool> onToggleArchived;
  final ValueChanged<int> onSelectBike;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Bicycles',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final newId = await showBikeEditorDialog(context, ref);
                  if (newId != null) {
                    onSelectBike(newId);
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
        ),
        if (archivedCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                FilterChip(
                  label: Text('Show archived ($archivedCount)'),
                  selected: showArchived,
                  onSelected: onToggleArchived,
                ),
              ],
            ),
          ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(10),
            itemCount: bikes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final bs = bikes[index];
              final isSelected = bs.bike.id == selectedBikeId;
              return Material(
                color: isSelected
                    ? scheme.primaryContainer.withValues(alpha: 0.6)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelectBike(bs.bike.id),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BikePhotoView(
                          photoFileName: bs.bike.photoFileName,
                          bikeBarStyle: resolveBikeBarStyle(bs.bike),
                          bikeBarCompanion: resolveBikeBarCompanion(bs.bike),
                          width: 56,
                          height: 44,
                          borderRadius: BorderRadius.circular(10),
                          placeholderIconSize: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      bs.bike.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (bs.bike.isArchived)
                                    const Padding(
                                      padding: EdgeInsets.only(left: 6),
                                      child: Icon(
                                        Icons.archive_outlined,
                                        size: 15,
                                      ),
                                    ),
                                  if (bs.alertsCount > 0)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: bs.overdueComponentCount > 0
                                            ? AppTheme.overdueColor
                                            : AppTheme.dueSoonColor,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatBikeMakeModel(bs.bike).isNotEmpty
                                    ? '${formatBikeMakeModel(bs.bike)} • ${bs.bike.bikeType}'
                                    : bs.bike.bikeType,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 2,
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  Text(
                                    unit.format(bs.totalDistanceMeters),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w700)
                                        .merge(kTabularFigures),
                                  ),
                                  Text(
                                    '${bs.activeComponentCount} parts',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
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
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class BikeDetailPane extends ConsumerStatefulWidget {
  const BikeDetailPane({super.key, required this.bikeId});

  final int bikeId;

  @override
  ConsumerState<BikeDetailPane> createState() => _BikeDetailPaneState();
}

class _BikeDetailPaneState extends ConsumerState<BikeDetailPane>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _uploadBikePhoto(Bike bike) async {
    const imageGroup = XTypeGroup(
      label: 'Images',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    final file = await openFile(acceptedTypeGroups: [imageGroup]);
    if (file == null) return;
    final savedName =
        await ref.read(bikePhotoStorageProvider).savePhotoFromPath(file.path);
    await ref.read(repositoryProvider).setBikePhoto(bike.id, savedName);
  }

  Future<void> _confirmDeleteBike(BuildContext context, Bike bike) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${bike.name}"?'),
        content: const Text(
          'This permanently deletes the bicycle along with all of its components, service events, and rides.',
        ),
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
            child: const Text('Delete Bicycle'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(repositoryProvider).deleteBike(bike.id);
      ref.read(selectedBikeIdProvider.notifier).select(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final allBikeStats = ref.watch(allBikeStatsProvider).value ?? const [];
    final allRides = ref.watch(ridesStreamProvider).value ?? const [];

    BikeMileageStats? stats;
    for (final bs in allBikeStats) {
      if (bs.bike.id == widget.bikeId) {
        stats = bs;
        break;
      }
    }

    if (stats == null) {
      return const Center(child: Text('Bicycle not found.'));
    }

    final bike = stats.bike;
    final bikeRides = allRides.where((r) => r.bikeId == bike.id).toList();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      BikePhotoView(
                        photoFileName: bike.photoFileName,
                        bikeBarStyle: resolveBikeBarStyle(bike),
                        bikeBarCompanion: resolveBikeBarCompanion(bike),
                        width: 118,
                        height: 82,
                        borderRadius: BorderRadius.circular(14),
                        placeholderIconSize: 34,
                        enableFullScreenTap: true,
                        bikeName: bike.name,
                      ),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.62),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _uploadBikePhoto(bike),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                Icons.photo_camera_outlined,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              bike.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            BikeTypeBadge(bikeType: bike.bikeType),
                            if (bike.isArchived)
                              const Chip(
                                label: Text('Archived'),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        if (formatBikeMakeModel(bike).isNotEmpty ||
                            bike.serialNumber.trim().isNotEmpty ||
                            bike.stravaGearName != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            [
                              if (formatBikeMakeModel(bike).isNotEmpty)
                                formatBikeMakeModel(bike),
                              if (bike.serialNumber.trim().isNotEmpty)
                                'S/N: ${bike.serialNumber.trim()}',
                              if (bike.stravaGearName != null)
                                'Strava Gear: ${bike.stravaGearName}',
                            ].join('  •  '),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Bicycle actions',
                    onSelected: (action) async {
                      switch (action) {
                        case 'edit':
                          await showBikeEditorDialog(
                            context,
                            ref,
                            existingBike: bike,
                          );
                        case 'archive':
                          await ref
                              .read(repositoryProvider)
                              .setBikeArchived(
                                bike.id,
                                archived: !bike.isArchived,
                              );
                        case 'delete':
                          await _confirmDeleteBike(context, bike);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit Bicycle'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'archive',
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            bike.isArchived
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                          ),
                          title: Text(
                            bike.isArchived
                                ? 'Restore from Archive'
                                : 'Archive Bicycle',
                          ),
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.delete_outline,
                            color: AppTheme.overdueColor,
                          ),
                          title: Text(
                            'Delete Bicycle',
                            style: TextStyle(color: AppTheme.overdueColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => showComponentEditorDialog(
                      context,
                      ref,
                      bikeId: bike.id,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Component'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showRideEditorDialog(
                      context,
                      ref,
                      initialBikeId: bike.id,
                    ),
                    icon: const Icon(Icons.directions_bike, size: 17),
                    label: const Text('Log Ride'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showBikeEditorDialog(
                      context,
                      ref,
                      existingBike: bike,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit Bike'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OdometerBadge(
                    label: 'Odometer',
                    value: unit.format(stats.totalDistanceMeters),
                  ),
                  if (bike.initialDistanceMeters > 0)
                    _InlineStatChip(
                      icon: Icons.flag_outlined,
                      label: 'Starting Baseline',
                      value: unit.format(bike.initialDistanceMeters),
                    ),
                  _InlineStatChip(
                    icon: Icons.directions_bike,
                    label: 'Logged Rides',
                    value: '${stats.rideCount}',
                  ),
                  _InlineStatChip(
                    icon: Icons.link_rounded,
                    label: 'Active Components',
                    value: '${stats.activeComponentCount}',
                  ),
                ],
              ),
              if (bike.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  bike.notes,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        ),
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Active Components (${stats.activeComponentCount})'),
            Tab(text: 'Mileage by Year (${stats.mileageBreakdown.yearlyStats.length})'),
            Tab(text: 'Retired (${stats.retiredComponentCount})'),
            Tab(text: 'Rides (${bikeRides.length})'),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _ComponentsTab(
                bike: bike,
                components: stats.activeComponents,
                isRetiredTab: false,
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: AnnualMileageBreakdownCard(
                  title: '${bike.name} — Annual & Lifetime',
                  breakdown: stats.mileageBreakdown,
                  unit: unit,
                ),
              ),
              _ComponentsTab(
                bike: bike,
                components: stats.retiredComponents,
                isRetiredTab: true,
              ),
              _BikeRidesTab(bike: bike, rides: bikeRides),
            ],
          ),
        ),
      ],
    );
  }
}

class _InlineStatChip extends StatelessWidget {
  const _InlineStatChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontWeight: FontWeight.w700)
                .merge(kTabularFigures),
          ),
        ],
      ),
    );
  }
}

class _ComponentsTab extends ConsumerWidget {
  const _ComponentsTab({
    required this.bike,
    required this.components,
    required this.isRetiredTab,
  });

  final Bike bike;
  final List<ComponentMileageStats> components;
  final bool isRetiredTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat.yMMMd();

    if (components.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!isRetiredTab) ...[
            InteractiveBikeDiagramCard(
              style: resolveBikeBarStyle(bike),
              companion: resolveBikeBarCompanion(bike),
              components: const [],
              unit: unit,
              onSelectComponent: (_) {},
            ),
            const SizedBox(height: 16),
          ],
          EmptyStateCard(
            icon: isRetiredTab
                ? Icons.inventory_2_outlined
                : Icons.build_circle_outlined,
            title: isRetiredTab
                ? 'No retired components'
                : 'No components tracked on ${bike.name}',
            subtitle: isRetiredTab
                ? 'When you swap or retire a worn part, it will appear here with its final historical mileage preserved.'
                : 'Add chains, tires, cassettes, brake pads, or suspension parts with install dates and descriptions to track mileage automatically.',
            primaryAction: isRetiredTab
                ? null
                : FilledButton.icon(
                    onPressed: () => showComponentEditorDialog(
                      context,
                      ref,
                      bikeId: bike.id,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Component'),
                  ),
          ),
        ],
      );
    }

    final showDiagram = !isRetiredTab;
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: components.length + (showDiagram ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (showDiagram && index == 0) {
          return InteractiveBikeDiagramCard(
            style: resolveBikeBarStyle(bike),
            companion: resolveBikeBarCompanion(bike),
            components: components,
            unit: unit,
            onSelectComponent: (selected) => showComponentDetailDialog(
              context,
              ref,
              componentId: selected.component.id,
              bikeName: bike.name,
            ),
          );
        }
        final stats = components[showDiagram ? index - 1 : index];
        final comp = stats.component;

        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showComponentDetailDialog(
              context,
              ref,
              componentId: comp.id,
              bikeName: bike.name,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChainringWearGauge(stats: stats, size: 54),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  comp.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        iconForComponentCategory(comp.category),
                                        size: 12.5,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        comp.category,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                                MaintenanceStatusPill(
                                  status: stats.status,
                                  isRetired: stats.isRetired,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              comp.description,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            unit.format(stats.totalDistanceMeters),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800)
                                .merge(kTabularFigures),
                          ),
                          Text(
                            'Component total',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _SmallMeta(
                        icon: Icons.event_available_outlined,
                        text: 'Installed ${dateFmt.format(comp.installedAt)}',
                      ),
                      if (comp.retiredAt != null)
                        _SmallMeta(
                          icon: Icons.event_busy_outlined,
                          text: 'Retired ${dateFmt.format(comp.retiredAt!)}',
                        ),
                      _SmallMeta(
                        icon: Icons.build_outlined,
                        text: stats.lastServicedAt == null
                            ? 'Not serviced yet'
                            : 'Serviced ${dateFmt.format(stats.lastServicedAt!)} (${stats.serviceCount})',
                      ),
                      _SmallMeta(
                        icon: Icons.restart_alt_rounded,
                        text:
                            'Since service: ${unit.format(stats.distanceSinceServiceMeters)}',
                      ),
                    ],
                  ),
                  if (!stats.isRetired &&
                      stats.serviceIntervalMeters != null) ...[
                    const SizedBox(height: 12),
                    WearProgressBar(stats: stats, unit: unit),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      if (!stats.isRetired) ...[
                        TextButton.icon(
                          onPressed: () => showLogServiceDialog(
                            context,
                            ref,
                            component: comp,
                          ),
                          icon: const Icon(Icons.build_outlined, size: 16),
                          label: const Text('Log Service'),
                        ),
                        TextButton.icon(
                          onPressed: () => showRetireReplaceDialog(
                            context,
                            ref,
                            component: comp,
                          ),
                          icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                          label: const Text('Retire / Swap'),
                        ),
                      ],
                      TextButton(
                        onPressed: () => showComponentDetailDialog(
                          context,
                          ref,
                          componentId: comp.id,
                          bikeName: bike.name,
                        ),
                        child: const Text('Details & History'),
                      ),
                    ],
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

class _SmallMeta extends StatelessWidget {
  const _SmallMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: color)
              .merge(kTabularFigures),
        ),
      ],
    );
  }
}

class _BikeRidesTab extends ConsumerWidget {
  const _BikeRidesTab({required this.bike, required this.rides});

  final Bike bike;
  final List<Ride> rides;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final dateFmt = DateFormat.yMMMd();

    if (rides.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyStateCard(
          icon: Icons.directions_bike,
          title: 'No rides logged on ${bike.name}',
          subtitle:
              'Log a manual ride or import your Strava activities.csv to populate mileage.',
          primaryAction: FilledButton.icon(
            onPressed: () => showRideEditorDialog(
              context,
              ref,
              initialBikeId: bike.id,
            ),
            icon: const Icon(Icons.add),
            label: const Text('Log Manual Ride'),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: rides.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final ride = rides[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: ride.source == 'strava'
                  ? AppTheme.stravaOrange.withValues(alpha: 0.14)
                  : Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                ride.source == 'strava'
                    ? Icons.cloud_done_outlined
                    : Icons.edit_calendar_outlined,
                size: 18,
                color: ride.source == 'strava'
                    ? AppTheme.stravaOrange
                    : Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            title: Text(
              ride.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${dateFmt.format(ride.rideDate)} • ${ride.activityType}${ride.elevationGainMeters != null && ride.elevationGainMeters! > 0 ? ' • ↑ ${unit.formatElevation(ride.elevationGainMeters!)}' : ''}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  unit.format(ride.distanceMeters),
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)
                      .merge(kTabularFigures),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Edit ride',
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => showRideEditorDialog(
                    context,
                    ref,
                    existingRide: ride,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete ride',
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () =>
                      ref.read(repositoryProvider).deleteRide(ride.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
