import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/storage/bike_photo_picker.dart';
import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/component_categories.dart';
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
import '../widgets/liquid_glass_dropdown.dart';
import '../widgets/ride_dialogs.dart';
import '../widgets/status_badges.dart';

/// Pushes [BikeDetailPane] with a native Cupertino swipe-back transition on
/// Apple platforms and a live AppBar title reflecting the selected bicycle.
Future<void> pushBikeDetailScreen(
  BuildContext context,
  WidgetRef ref,
  int bikeId,
) {
  ref.read(selectedBikeIdProvider.notifier).select(bikeId);
  return AdaptiveLayout.push<void>(
    context,
    (_) => _MobileBikeDetailRoute(bikeId: bikeId),
  );
}

class _MobileBikeDetailRoute extends ConsumerWidget {
  const _MobileBikeDetailRoute({required this.bikeId});

  final int bikeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bikes = ref.watch(bikesStreamProvider).value ?? const <Bike>[];
    final isFavorite = ref.watch(favoriteBikeIdProvider) == bikeId;
    String title = 'Bicycle Detail';
    for (final b in bikes) {
      if (b.id == bikeId) {
        title = b.name;
        break;
      }
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: const LiquidGlassAppBarBackground(),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: isFavorite
                ? 'Remove favorite bike'
                : 'Set as favorite bike (App Icon)',
            onPressed: () async {
              AppHaptics.selection();
              await ref
                  .read(favoriteBikeIdProvider.notifier)
                  .toggleBike(bikeId);
              if (!context.mounted) return;
              showAppToast(
                context,
                isFavorite
                    ? 'Removed $title as favorite bike.'
                    : 'Set $title as your favorite bike.',
                kind: isFavorite
                    ? AppNotificationKind.info
                    : AppNotificationKind.success,
                duration: const Duration(seconds: 3),
              );
            },
            icon: Icon(
              isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFavorite ? const Color(0xFFF59E0B) : null,
            ),
          ),
        ],
      ),
      body: BikeDetailPane(bikeId: bikeId),
    );
  }
}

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

        return AppPage(
          title: 'Bicycles',
          subtitle: selectedBike == null
              ? null
              : '${visibleBikes.length} ${visibleBikes.length == 1 ? 'bicycle' : 'bicycles'} • Sorted by mileage',
          actions: [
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isMasterDetail = constraints.maxWidth >= 900;

              if (!isMasterDetail) {
                return _BikeListPane(
                  bikes: visibleBikes,
                  selectedBikeId: selectedBike?.bike.id,
                  showArchived: _showArchived,
                  archivedCount: allBikes.where((b) => b.bike.isArchived).length,
                  showChevron: true,
                  onToggleArchived: (v) => setState(() => _showArchived = v),
                  onSelectBike: (bikeId) {
                    AppHaptics.selection();
                    pushBikeDetailScreen(context, ref, bikeId);
                  },
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 286,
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
          ),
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
    this.showChevron = false,
  });

  final List<BikeMileageStats> bikes;
  final int? selectedBikeId;
  final bool showArchived;
  final int archivedCount;
  final ValueChanged<bool> onToggleArchived;
  final ValueChanged<int> onSelectBike;
  final bool showChevron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final favoriteBikeId = ref.watch(favoriteBikeIdProvider);
    final scheme = Theme.of(context).colorScheme;
    final apple = AppleColors.of(context);
    final isCompact = AdaptiveLayout.isCompact(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isCompact)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
            child: LargeTitleHeader(
              title: 'Bicycles',
              trailing: LiquidGlassPill(
                tintColor: apple.accent,
                tintOpacity: Theme.of(context).brightness == Brightness.dark
                    ? 0.34
                    : 0.14,
                onTap: () async {
                  final newId = await showBikeEditorDialog(context, ref);
                  if (newId != null) {
                    onSelectBike(newId);
                  }
                },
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
                      'Add',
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
        if (archivedCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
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
        if (isCompact) const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => triggerCloudPullToRefresh(context, ref),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                isCompact ? 16 : 8,
                10,
                isCompact ? 16 : 8,
                isCompact ? 112 : 16,
              ),
              itemCount: bikes.length,
              separatorBuilder: (_, _) => SizedBox(height: isCompact ? 8 : 3),
              itemBuilder: (context, index) {
                final bs = bikes[index];
                final isSelected = !showChevron && bs.bike.id == selectedBikeId;
                final bikeAccent = colorFromHex(bs.bike.accentColorHex);
                return Material(
                  color: isSelected
                      ? apple.sidebarSelection
                      : showChevron
                          ? apple.groupFill
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(isCompact ? 12 : 8),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(isCompact ? 12 : 8),
                    onTap: () => onSelectBike(bs.bike.id),
                    child: Padding(
                      padding: EdgeInsets.all(isCompact ? 12 : 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          BikePhotoView(
                            photoFileName: bs.bike.photoFileName,
                            bikeBarStyle: resolveBikeBarStyle(bs.bike),
                            bikeBarCompanion: resolveBikeBarCompanion(bs.bike),
                            accentColor: bikeAccent,
                            width: showChevron ? 64 : 56,
                            height: showChevron ? 48 : 44,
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
                                    if (bikeAccent != null) ...[
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: bikeAccent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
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
                                    if (bs.bike.id == favoriteBikeId)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 5),
                                        child: Tooltip(
                                          message: 'Favorite bike (App Icon)',
                                          child: Icon(
                                            Icons.star_rounded,
                                            size: 15,
                                            color: Color(0xFFF59E0B),
                                          ),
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
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          )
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
                          if (showChevron) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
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
    final path = await BikePhotoPicker.pickPhotoPath(context);
    if (path == null) return;
    final savedName =
        await ref.read(bikePhotoStorageProvider).savePhotoFromPath(path);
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
      if (ref.read(favoriteBikeIdProvider) == bike.id) {
        await ref.read(favoriteBikeIdProvider.notifier).setBikeId(null);
      }
      ref.read(selectedBikeIdProvider.notifier).select(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final favoriteBikeId = ref.watch(favoriteBikeIdProvider);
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
    final isFavorite = favoriteBikeId == bike.id;
    final bikeAccent = colorFromHex(bike.accentColorHex);
    final bikeRides = allRides.where((r) => r.bikeId == bike.id).toList();
    DateTime? firstRideDate;
    for (final r in bikeRides) {
      if (firstRideDate == null || r.rideDate.isBefore(firstRideDate)) {
        firstRideDate = r.rideDate;
      }
    }
    final scheme = Theme.of(context).colorScheme;
    final isCompact = AdaptiveLayout.isCompact(context);

    final headerWidget = Padding(
      padding: isCompact
          ? const EdgeInsets.fromLTRB(16, 12, 16, 12)
          : const EdgeInsets.fromLTRB(24, 20, 24, 16),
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
                    accentColor: bikeAccent,
                    width: isCompact ? 92 : 118,
                    height: isCompact ? 68 : 82,
                    borderRadius: BorderRadius.circular(14),
                    placeholderIconSize: isCompact ? 28 : 34,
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
              SizedBox(width: isCompact ? 12 : 16),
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
                          style: (isCompact
                                  ? Theme.of(context).textTheme.titleLarge
                                  : Theme.of(context).textTheme.headlineSmall)
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        BikeTypeBadge(
                          bikeType: bike.bikeType,
                          accentColor: bikeAccent,
                        ),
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
                        style: (isCompact
                                ? Theme.of(context).textTheme.bodySmall
                                : Theme.of(context).textTheme.bodyMedium)
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (!isCompact)
                IconButton(
                  tooltip: isFavorite
                      ? 'Remove favorite bike'
                      : 'Set as favorite bike (App Icon)',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    AppHaptics.selection();
                    await ref
                        .read(favoriteBikeIdProvider.notifier)
                        .toggleBike(bike.id);
                    if (!context.mounted) return;
                    showAppToast(
                      context,
                      isFavorite
                          ? 'Removed ${bike.name} as favorite bike.'
                          : 'Set ${bike.name} as your favorite bike.',
                      kind: isFavorite
                          ? AppNotificationKind.info
                          : AppNotificationKind.success,
                      duration: const Duration(seconds: 3),
                    );
                  },
                  icon: Icon(
                    isFavorite
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: isFavorite
                        ? const Color(0xFFF59E0B)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              LiquidGlassPopupMenuButton<String>(
                tooltip: 'Bicycle actions',
                iconSize: isCompact ? 20 : 18,
                minMenuWidth: 230,
                onSelected: (action) async {
                  switch (action) {
                    case 'ring_bell':
                      await ref
                          .read(alertServiceProvider)
                          .playBell(resolveBikeBarStyle(bike));
                    case 'favorite':
                      await ref
                          .read(favoriteBikeIdProvider.notifier)
                          .toggleBike(bike.id);
                      if (context.mounted) {
                        showAppToast(
                          context,
                          isFavorite
                              ? 'Removed ${bike.name} as favorite bike.'
                              : 'Set ${bike.name} as your favorite bike.',
                          kind: isFavorite
                              ? AppNotificationKind.info
                              : AppNotificationKind.success,
                          duration: const Duration(seconds: 3),
                        );
                      }
                    case 'edit':
                      await showBikeEditorDialog(
                        context,
                        ref,
                        existingBike: bike,
                      );
                    case 'starter_kit':
                      final added = await showStarterComponentKitDialog(
                        context,
                        ref,
                        bike: bike,
                        firstRideDate: firstRideDate,
                      );
                      if (added != null && added > 0 && context.mounted) {
                        showAppToast(
                          context,
                          'Added $added starter ${added == 1 ? 'component' : 'components'} to ${bike.name}.',
                          kind: AppNotificationKind.success,
                        );
                      }
                    case 'archive':
                      await ref.read(repositoryProvider).setBikeArchived(
                            bike.id,
                            archived: !bike.isArchived,
                          );
                    case 'delete':
                      await _confirmDeleteBike(context, bike);
                  }
                },
                items: [
                  LiquidGlassMenuItem(
                    value: 'ring_bell',
                    label:
                        'Ring Bell (${resolveBikeBarStyle(bike).bellDisplayName})',
                    icon: Icons.volume_up_rounded,
                  ),
                  LiquidGlassMenuItem(
                    value: 'favorite',
                    label: isFavorite
                        ? 'Remove Favorite Bike'
                        : 'Set as Favorite Bike',
                    icon: isFavorite
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    iconColor: isFavorite ? const Color(0xFFF59E0B) : null,
                  ),
                  const LiquidGlassMenuItem(
                    value: 'edit',
                    label: 'Edit Bicycle',
                    icon: Icons.edit_outlined,
                  ),
                  const LiquidGlassMenuItem(
                    value: 'starter_kit',
                    label: 'Add Starter Component Kit',
                    icon: Icons.checklist_rounded,
                  ),
                  LiquidGlassMenuItem(
                    value: 'archive',
                    label: bike.isArchived
                        ? 'Restore from Archive'
                        : 'Archive Bicycle',
                    icon: bike.isArchived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                  ),
                  const LiquidGlassMenuItem(
                    value: 'delete',
                    label: 'Delete Bicycle',
                    icon: Icons.delete_outline,
                    iconColor: AppTheme.overdueColor,
                    textColor: AppTheme.overdueColor,
                    dividerBefore: true,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                style: bikeAccent == null
                    ? null
                    : FilledButton.styleFrom(
                        backgroundColor: bikeAccent,
                        foregroundColor: Colors.white,
                      ),
                onPressed: () => showComponentEditorDialog(
                  context,
                  ref,
                  bikeId: bike.id,
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Component'),
              ),
              if (!isCompact)
                OutlinedButton.icon(
                  onPressed: () async {
                    final added = await showStarterComponentKitDialog(
                      context,
                      ref,
                      bike: bike,
                      firstRideDate: firstRideDate,
                    );
                    if (added != null && added > 0 && context.mounted) {
                      showAppToast(
                        context,
                        'Added $added starter ${added == 1 ? 'component' : 'components'} to ${bike.name}.',
                        kind: AppNotificationKind.success,
                      );
                    }
                  },
                  icon: const Icon(Icons.checklist_rounded, size: 17),
                  label: const Text('Starter Kit'),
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
              if (!isCompact)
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
          SizedBox(height: isCompact ? 12 : 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OdometerBadge(
                label: 'Odometer',
                value: unit.format(stats.totalDistanceMeters),
                accentColor: bikeAccent,
                compact: isCompact,
              ),
              if (bike.initialDistanceMeters > 0)
                _InlineStatChip(
                  icon: Icons.flag_outlined,
                  label: 'Baseline',
                  value: unit.format(bike.initialDistanceMeters),
                ),
              _InlineStatChip(
                icon: Icons.directions_bike,
                label: 'Rides',
                value: '${stats.rideCount}',
              ),
              _InlineStatChip(
                icon: Icons.link_rounded,
                label: 'Active Parts',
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
    );

    final tabHeight = isCompact ? 40.0 : 32.0;
    final tabBar = TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      indicatorColor: bikeAccent,
      labelColor: bikeAccent,
      tabs: [
        Tab(
          height: tabHeight,
          text: 'Active (${stats.activeComponentCount})',
        ),
        Tab(
          height: tabHeight,
          text: 'By Year (${stats.mileageBreakdown.yearlyStats.length})',
        ),
        Tab(
          height: tabHeight,
          text: 'Retired (${stats.retiredComponentCount})',
        ),
        Tab(
          height: tabHeight,
          text: 'Rides (${bikeRides.length})',
        ),
      ],
    );

    final tabViews = TabBarView(
      controller: _tabController,
      children: [
        _ComponentsTab(
          bike: bike,
          components: stats.activeComponents,
          isRetiredTab: false,
          firstRideDate: firstRideDate,
        ),
        SingleChildScrollView(
          padding: EdgeInsets.all(isCompact ? 14 : 20),
          child: AnnualMileageBreakdownCard(
            title: '${bike.name} — Annual & Lifetime',
            breakdown: stats.mileageBreakdown,
            unit: unit,
            accentColor: bikeAccent,
          ),
        ),
        _ComponentsTab(
          bike: bike,
          components: stats.retiredComponents,
          isRetiredTab: true,
        ),
        _BikeRidesTab(bike: bike, rides: bikeRides),
      ],
    );

    if (isCompact) {
      return NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(child: headerWidget),
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedTabBarDelegate(
              tabBar: tabBar,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              dividerColor: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ],
        body: tabViews,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerWidget,
        tabBar,
        const Divider(height: 1),
        Expanded(child: tabViews),
      ],
    );
  }
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedTabBarDelegate({
    required this.tabBar,
    required this.backgroundColor,
    required this.dividerColor,
  });

  final TabBar tabBar;
  final Color backgroundColor;
  final Color dividerColor;

  @override
  double get minExtent => tabBar.preferredSize.height + 1;

  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const LiquidGlassAppBarBackground(),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            tabBar,
            Divider(height: 1, color: dividerColor),
          ],
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) {
    return oldDelegate.tabBar != tabBar ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.dividerColor != dividerColor;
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
    this.firstRideDate,
  });

  final Bike bike;
  final List<ComponentMileageStats> components;
  final bool isRetiredTab;
  final DateTime? firstRideDate;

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
              accentColor: colorFromHex(bike.accentColorHex),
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
            secondaryAction: isRetiredTab
                ? null
                : OutlinedButton.icon(
                    onPressed: () => showStarterComponentKitDialog(
                      context,
                      ref,
                      bike: bike,
                      firstRideDate: firstRideDate,
                    ),
                    icon: const Icon(Icons.checklist_rounded, size: 18),
                    label: const Text('Quick Add Starter Kit'),
                  ),
          ),
        ],
      );
    }

    final showDiagram = !isRetiredTab;
    final isCompact = AdaptiveLayout.isCompact(context);
    return ListView.separated(
      padding: isCompact
          ? const EdgeInsets.fromLTRB(14, 14, 14, 40)
          : const EdgeInsets.all(20),
      itemCount: components.length + (showDiagram ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (showDiagram && index == 0) {
          return InteractiveBikeDiagramCard(
            style: resolveBikeBarStyle(bike),
            companion: resolveBikeBarCompanion(bike),
            accentColor: colorFromHex(bike.accentColorHex),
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

        final card = Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showComponentDetailDialog(
              context,
              ref,
              componentId: comp.id,
              bikeName: bike.name,
            ),
            child: Padding(
              padding: EdgeInsets.all(isCompact ? 14 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChainringWearGauge(
                        stats: stats,
                        size: isCompact ? 46 : 54,
                      ),
                      SizedBox(width: isCompact ? 12 : 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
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
                              style: (isCompact
                                      ? Theme.of(context).textTheme.bodySmall
                                      : Theme.of(context).textTheme.bodyMedium)
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            unit.format(stats.totalDistanceMeters),
                            style: (isCompact
                                    ? Theme.of(context).textTheme.titleMedium
                                    : Theme.of(context).textTheme.titleLarge)
                                ?.copyWith(fontWeight: FontWeight.w800)
                                .merge(kTabularFigures),
                          ),
                          Text(
                            'Total',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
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
                    const SizedBox(height: 10),
                    WearProgressBar(stats: stats, unit: unit),
                  ],
                  const SizedBox(height: 10),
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

        if (!isCompact || stats.isRetired) {
          return card;
        }

        // Native iOS swipe gestures: right = Log Service, left = Retire / Swap
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Dismissible(
            key: ValueKey('comp_swipe_${comp.id}'),
            background: Container(
              color: AppTheme.healthyColor.withValues(alpha: 0.22),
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
            secondaryBackground: Container(
              color: AppTheme.dueSoonColor.withValues(alpha: 0.22),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Retire / Swap',
                    style: TextStyle(
                      color: AppTheme.dueSoonColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.swap_horiz_rounded,
                    color: AppTheme.dueSoonColor,
                    size: 20,
                  ),
                ],
              ),
            ),
            confirmDismiss: (direction) async {
              AppHaptics.medium();
              if (direction == DismissDirection.startToEnd) {
                await showLogServiceDialog(context, ref, component: comp);
              } else {
                await showRetireReplaceDialog(context, ref, component: comp);
              }
              return false;
            },
            child: card,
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

    final isCompact = AdaptiveLayout.isCompact(context);
    return ListView.separated(
      padding: isCompact
          ? const EdgeInsets.fromLTRB(14, 14, 14, 40)
          : const EdgeInsets.all(20),
      itemCount: rides.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final ride = rides[index];
        final isStrava = ride.source == 'strava';
        final isRwgps = ride.source == 'rwgps';
        final tile = Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: isCompact
                ? () => showRideEditorDialog(
                      context,
                      ref,
                      existingRide: ride,
                    )
                : null,
            leading: CircleAvatar(
              backgroundColor: isStrava
                  ? AppTheme.stravaOrange.withValues(alpha: 0.14)
                  : isRwgps
                      ? AppTheme.rwgpsGreen.withValues(alpha: 0.16)
                      : Theme.of(context).colorScheme.primaryContainer,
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
                        ? AppTheme.rwgpsGreen
                        : Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            title: Text(
              ride.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${dateFmt.format(ride.rideDate)} • ${ride.activityType}${ride.elevationGainMeters != null && ride.elevationGainMeters! > 0 ? ' • ↑ ${unit.formatElevation(ride.elevationGainMeters!)}' : ''}',
              maxLines: 1,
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
                            ?.copyWith(fontWeight: FontWeight.w700)
                            .merge(kTabularFigures),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Ride?'),
                              content: Text(
                                'Remove "${ride.name}" from ${bike.name}?',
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
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await ref
                                .read(repositoryProvider)
                                .deleteRide(ride.id);
                          }
                        },
                      ),
                    ],
                  ),
          ),
        );

        if (!isCompact) return tile;

        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Dismissible(
            key: ValueKey('bike_ride_${ride.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              color: AppTheme.overdueColor.withValues(alpha: 0.22),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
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
              return false;
            },
            child: tile,
          ),
        );
      },
    );
  }
}
