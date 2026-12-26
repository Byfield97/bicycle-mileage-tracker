import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/tracker_repository.dart';
import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/services/strava_csv_parser.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../platform/window_chrome.dart';
import '../theme/app_theme.dart';
import '../widgets/cycling_visuals.dart';
import '../widgets/liquid_glass.dart';

enum _MappingMode { existingBike, createNewBike, skip }

class _GearMappingDecision {
  _GearMappingDecision({
    required this.mode,
    this.existingBikeId,
    required this.newBikeName,
  });

  _MappingMode mode;
  int? existingBikeId;
  String newBikeName;
}

class StravaImportScreen extends ConsumerStatefulWidget {
  const StravaImportScreen({super.key});

  @override
  ConsumerState<StravaImportScreen> createState() => _StravaImportScreenState();
}

class _StravaImportScreenState extends ConsumerState<StravaImportScreen> {
  bool _isDragging = false;
  bool _isParsing = false;
  bool _isImporting = false;
  String? _fileName;
  String? _errorMessage;

  StravaCsvParseResult? _parseResult;
  CsvDistanceUnit _selectedCsvUnit = CsvDistanceUnit.meters;
  final Map<String, _GearMappingDecision> _gearDecisions = {};
  ImportCommitResult? _commitResult;

  Future<void> _pickFile() async {
    try {
      const csvTypeGroup = XTypeGroup(
        label: 'Strava CSV',
        extensions: ['csv'],
        uniformTypeIdentifiers: [
          'public.comma-separated-values-text',
          'public.delimited-values-text',
          'public.plain-text',
          'public.text',
        ],
      );
      final file = await openFile(acceptedTypeGroups: [csvTypeGroup]);
      if (file == null) return;
      final content = await file.readAsString();
      await _processCsvContent(file.name, content);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not open file: $e');
      }
    }
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    if (details.files.isEmpty) return;
    final xfile = details.files.first;
    try {
      final content = await File(xfile.path).readAsString();
      await _processCsvContent(xfile.name, content);
    } catch (e) {
      setState(() => _errorMessage = 'Could not read dropped file: $e');
    }
  }

  Future<void> _processCsvContent(String fileName, String content) async {
    setState(() {
      _isParsing = true;
      _errorMessage = null;
      _commitResult = null;
      _fileName = fileName;
    });

    try {
      final repo = ref.read(repositoryProvider);
      final existingIds = await repo.getExistingStravaActivityIds();
      final existingBikes = await repo.getAllBikes();

      final result = StravaCsvParser.parse(
        content,
        existingStravaActivityIds: existingIds,
      );

      final gearSummaries = result.buildGearSummaries();
      final decisions = <String, _GearMappingDecision>{};

      for (final group in gearSummaries) {
        final matchedBike = _autoMatchBike(group.gearKey, existingBikes);
        if (matchedBike != null) {
          decisions[group.gearKey] = _GearMappingDecision(
            mode: _MappingMode.existingBike,
            existingBikeId: matchedBike.id,
            newBikeName: group.gearKey.isEmpty ? 'Unassigned Bike' : group.gearKey,
          );
        } else if (group.gearKey.isNotEmpty) {
          decisions[group.gearKey] = _GearMappingDecision(
            mode: _MappingMode.createNewBike,
            existingBikeId:
                existingBikes.isNotEmpty ? existingBikes.first.id : null,
            newBikeName: group.gearKey,
          );
        } else {
          // Unassigned Strava rides default to Skip unless user picks/creates a bike
          decisions[group.gearKey] = _GearMappingDecision(
            mode: existingBikes.isNotEmpty
                ? _MappingMode.skip
                : _MappingMode.createNewBike,
            existingBikeId:
                existingBikes.isNotEmpty ? existingBikes.first.id : null,
            newBikeName: 'Primary Bicycle',
          );
        }
      }

      setState(() {
        _parseResult = result;
        _selectedCsvUnit = result.detectedDistanceUnit;
        _gearDecisions
          ..clear()
          ..addAll(decisions);
      });
    } on FormatException catch (e) {
      setState(() {
        _parseResult = null;
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _parseResult = null;
        _errorMessage = 'Failed to parse CSV: $e';
      });
    } finally {
      if (mounted) setState(() => _isParsing = false);
    }
  }

  Bike? _autoMatchBike(String gearKey, List<Bike> bikes) {
    final normalized = gearKey.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    // 1. Exact Strava gear name match
    for (final bike in bikes) {
      if ((bike.stravaGearName ?? '').trim().toLowerCase() == normalized) {
        return bike;
      }
    }
    // 2. Exact bike name match
    for (final bike in bikes) {
      if (bike.name.trim().toLowerCase() == normalized) {
        return bike;
      }
    }
    return null;
  }

  Future<void> _commitImport() async {
    final result = _parseResult;
    if (result == null) return;

    setState(() {
      _isImporting = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(repositoryProvider);
      final gearToBikeId = <String, int>{};
      var bikesCreated = 0;

      for (final entry in _gearDecisions.entries) {
        final gearKey = entry.key;
        final decision = entry.value;

        switch (decision.mode) {
          case _MappingMode.skip:
            break;
          case _MappingMode.existingBike:
            if (decision.existingBikeId != null) {
              gearToBikeId[gearKey] = decision.existingBikeId!;
              if (gearKey.isNotEmpty) {
                await repo.setBikeStravaGearName(
                  decision.existingBikeId!,
                  gearKey,
                );
              }
            }
          case _MappingMode.createNewBike:
            final name = decision.newBikeName.trim().isEmpty
                ? (gearKey.isEmpty ? 'My Bicycle' : gearKey)
                : decision.newBikeName.trim();
            final gearActs = result.newActivities
                .where((a) => a.gearName == gearKey)
                .toList();
            final inferredType = _inferBikeTypeForActivities(name, gearActs);
            final inferredStyle = inferBikeBarStyle(
              name: name,
              bikeType: inferredType,
            );
            final newBikeId = await repo.addBike(
              name: name,
              bikeType: inferredType,
              stravaGearName: gearKey.isEmpty ? null : gearKey,
              iconStyle: inferredStyle.storageKey,
            );
            gearToBikeId[gearKey] = newBikeId;
            bikesCreated++;
        }
      }

      final inserts = <StravaRideInsert>[];
      for (final act in result.newActivities) {
        final targetBikeId = gearToBikeId[act.gearName];
        if (targetBikeId == null) continue;
        inserts.add(
          StravaRideInsert(
            bikeId: targetBikeId,
            stravaActivityId: act.activityId,
            name: act.name,
            activityType: act.activityType,
            rideDate: act.rideDate,
            distanceMeters: act.distanceMeters(_selectedCsvUnit),
            movingTimeSeconds: act.movingTimeSeconds,
            elevationGainMeters: act.elevationGainMeters,
            notes: act.description,
          ),
        );
      }

      final commit = await repo.importStravaRidesTransaction(
        rides: inserts,
        bikesCreated: bikesCreated,
      );

      setState(() {
        _commitResult = commit;
        _parseResult = null;
      });
    } catch (e) {
      setState(() => _errorMessage = 'Import failed: $e');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  void _reset() {
    setState(() {
      _parseResult = null;
      _commitResult = null;
      _errorMessage = null;
      _fileName = null;
      _gearDecisions.clear();
    });
  }

  static String _inferBikeTypeForActivities(
    String bikeName,
    List<ParsedStravaActivity> activities,
  ) {
    final lowerName = bikeName.toLowerCase();
    if (lowerName.contains('e-cargo') || lowerName.contains('ecargo')) {
      return 'E-Cargo Bike';
    }
    if (lowerName.contains('cargo')) return 'Cargo Bike';
    if (lowerName.contains('gravel')) return 'Gravel';
    if (lowerName.contains('mtb') || lowerName.contains('mountain')) {
      return 'Mountain';
    }
    if (lowerName.contains('e-bike') || lowerName.contains('ebike')) {
      return 'E-Bike';
    }
    for (final act in activities) {
      final t = act.activityType.toLowerCase();
      if (t.contains('gravel')) return 'Gravel';
      if (t.contains('mountain')) return 'Mountain';
      if (t.contains('e-bike')) return 'E-Bike';
      if (t.contains('virtual')) return 'Indoor Trainer';
    }
    return 'Road';
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final bikes = ref.watch(bikesStreamProvider).value ?? const [];
    final scheme = Theme.of(context).colorScheme;
    final isCompact = AdaptiveLayout.isCompact(context);

    return AppPage(
      title: 'Import Strava CSV',
      subtitle:
          'Import activities.csv from your Strava account export — duplicates are skipped automatically',
      grouped: true,
      actions: [
        if (_parseResult != null || _commitResult != null)
          ToolbarButton(
            icon: Icons.refresh_rounded,
            label: 'Choose Another File',
            tooltip: 'Choose another CSV file',
            onPressed: _reset,
          ),
      ],
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: isCompact
            ? const EdgeInsets.fromLTRB(16, 8, 16, 112)
            : const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isCompact) ...[
                  LargeTitleHeader(
                    title: 'Import Strava CSV',
                    trailing: (_parseResult != null || _commitResult != null)
                        ? TextButton(
                            onPressed: _reset,
                            child: const Text('Reset'),
                          )
                        : null,
                  ),
                  Text(
                    'Import activities.csv from your Strava account export. Duplicate rides are skipped automatically.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                ],
              if (_errorMessage != null) ...[
                Card(
                  color: AppTheme.overdueColor.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppTheme.overdueColor,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: AppTheme.overdueColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_commitResult != null)
                _ImportCompleteCard(
                  result: _commitResult!,
                  onGoToBicycles: () =>
                      ref.read(navIndexProvider.notifier).setIndex(1),
                  onGoToRides: () =>
                      ref.read(navIndexProvider.notifier).setIndex(2),
                  onImportMore: _reset,
                )
              else if (_isParsing)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_parseResult == null)
                _buildFilePickerStep(context, scheme)
              else
                _buildReviewStep(context, scheme, bikes, unit),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildFilePickerStep(BuildContext context, ColorScheme scheme) {
    final isCompact = AdaptiveLayout.isCompact(context);
    final useFilesCopy = AdaptiveLayout.isMobilePlatform || isCompact;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropTarget(
          onDragEntered: (_) => setState(() => _isDragging = true),
          onDragExited: (_) => setState(() => _isDragging = false),
          onDragDone: _handleDrop,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                color: _isDragging
                    ? AppTheme.stravaOrange.withValues(alpha: 0.14)
                    : Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  width: _isDragging ? 2 : 1.5,
                  color: _isDragging
                      ? AppTheme.stravaOrange
                      : scheme.outlineVariant,
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: TopographicBackdropPainter(
                        lineColor: (_isDragging
                                ? AppTheme.stravaOrange
                                : scheme.primary)
                            .withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 20 : 32,
                      vertical: isCompact ? 34 : 52,
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.stravaOrange.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.stravaOrange
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Icon(
                              useFilesCopy
                                  ? Icons.folder_open_rounded
                                  : Icons.file_upload_outlined,
                              size: 36,
                              color: AppTheme.stravaOrange,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _isDragging
                                ? 'Drop activities.csv here'
                                : useFilesCopy
                                    ? 'Import from Apple Files'
                                    : 'Drop your Strava activities.csv here',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            useFilesCopy
                                ? 'Select activities.csv from iCloud Drive, Downloads, or On My iPhone.'
                                : 'Or browse for a .csv file exported from Strava.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.stravaOrange,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _pickFile,
                            icon: const Icon(Icons.folder_open_outlined),
                            label: Text(
                              useFilesCopy
                                  ? 'Browse Files for activities.csv'
                                  : 'Select activities.csv',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How to get your Strava activities.csv',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  useFilesCopy
                      ? '1. Sign in on strava.com → Settings → My Account → "Download or Delete Your Account".\n'
                          '2. Download the archive zip to Apple Files and tap it once to unzip.\n'
                          '3. Tap "Browse Files" above and pick "activities.csv". Cycling rides are filtered automatically and duplicates are skipped.'
                      : '1. Sign in on strava.com → Settings → My Account → "Download or Delete Your Account".\n'
                          '2. Click "Get Started" → "Request Your Archive" and unzip the downloaded email link.\n'
                          '3. Drop the "activities.csv" file above. Cycling activities are automatically filtered, duplicate Distance columns are resolved, and previously imported rides are skipped.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewStep(
    BuildContext context,
    ColorScheme scheme,
    List<Bike> existingBikes,
    DistanceUnit displayUnit,
  ) {
    final result = _parseResult!;
    final isCompact = AdaptiveLayout.isCompact(context);
    final gearGroups = result.buildGearSummaries();
    final readyToImportCount = result.newActivities.where((act) {
      final decision = _gearDecisions[act.gearName];
      return decision != null && decision.mode != _MappingMode.skip;
    }).length;

    final unitDropdown = DropdownButtonFormField<CsvDistanceUnit>(
      initialValue: _selectedCsvUnit,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'CSV Distance Column Unit',
        isDense: true,
      ),
      items: CsvDistanceUnit.values
          .map(
            (u) => DropdownMenuItem(
              value: u,
              child: Text(
                u.label,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v != null) setState(() => _selectedCsvUnit = v);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(isCompact ? 16 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isCompact) ...[
                  Row(
                    children: [
                      const Icon(Icons.description_outlined),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _fileName ?? 'activities.csv',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  unitDropdown,
                ] else
                  Row(
                    children: [
                      const Icon(Icons.description_outlined),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _fileName ?? 'activities.csv',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(width: 210, child: unitDropdown),
                    ],
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.check_circle_outline, size: 17),
                      label: Text('${result.newActivities.length} new cycling rides'),
                    ),
                    if (result.duplicateCount > 0)
                      Chip(
                        avatar: const Icon(Icons.copy_all_outlined, size: 17),
                        label: Text('${result.duplicateCount} duplicates skipped'),
                      ),
                    if (result.skippedNonCyclingCount > 0)
                      Chip(
                        avatar: const Icon(Icons.filter_alt_outlined, size: 17),
                        label: Text(
                          '${result.skippedNonCyclingCount} non-cycling skipped',
                        ),
                      ),
                    if (result.usedDuplicateDistanceColumn)
                      const Chip(
                        avatar: Icon(Icons.auto_fix_high, size: 17),
                        label: Text('Auto-resolved Strava duplicate Distance columns'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Map Strava Gear to Your Bicycles',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Review how each Strava bike ("Activity Gear") should be mapped before importing.',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        if (gearGroups.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No cycling rides were found in this CSV file.'),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: gearGroups.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final group = gearGroups[index];
                final decision = _gearDecisions[group.gearKey]!;
                final groupMeters = group.totalMeters(_selectedCsvUnit);

                final gearInfo = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.displayLabel,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${group.newRideCount} new ride${group.newRideCount == 1 ? '' : 's'} (${displayUnit.format(groupMeters)})'
                      '${group.duplicateRideCount > 0 ? ' • ${group.duplicateRideCount} already imported' : ''}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)
                          .merge(kTabularFigures),
                    ),
                  ],
                );

                final Widget modeSegment = isCompact
                    ? LiquidGlassSegmentedControl<_MappingMode>(
                        segments: [
                          LiquidGlassSegment(
                            value: _MappingMode.existingBike,
                            label: 'Existing',
                            enabled: existingBikes.isNotEmpty,
                          ),
                          const LiquidGlassSegment(
                            value: _MappingMode.createNewBike,
                            label: 'Create New',
                          ),
                          const LiquidGlassSegment(
                            value: _MappingMode.skip,
                            label: 'Skip',
                          ),
                        ],
                        selected: decision.mode,
                        onChanged: (mode) {
                          setState(() {
                            decision.mode = mode;
                            if (decision.mode == _MappingMode.existingBike &&
                                decision.existingBikeId == null &&
                                existingBikes.isNotEmpty) {
                              decision.existingBikeId = existingBikes.first.id;
                            }
                          });
                        },
                      )
                    : SegmentedButton<_MappingMode>(
                        segments: [
                          ButtonSegment(
                            value: _MappingMode.existingBike,
                            label: const Text('Existing'),
                            enabled: existingBikes.isNotEmpty,
                          ),
                          const ButtonSegment(
                            value: _MappingMode.createNewBike,
                            label: Text('Create New'),
                          ),
                          const ButtonSegment(
                            value: _MappingMode.skip,
                            label: Text('Skip'),
                          ),
                        ],
                        selected: {decision.mode},
                        onSelectionChanged: (sel) {
                          setState(() {
                            decision.mode = sel.first;
                            if (decision.mode == _MappingMode.existingBike &&
                                decision.existingBikeId == null &&
                                existingBikes.isNotEmpty) {
                              decision.existingBikeId = existingBikes.first.id;
                            }
                          });
                        },
                      );

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isCompact) ...[
                        gearInfo,
                        const SizedBox(height: 10),
                        modeSegment,
                      ] else
                        Row(
                          children: [
                            Expanded(child: gearInfo),
                            const SizedBox(width: 12),
                            modeSegment,
                          ],
                        ),
                      if (decision.mode == _MappingMode.existingBike &&
                          existingBikes.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: existingBikes
                                  .any((b) => b.id == decision.existingBikeId)
                              ? decision.existingBikeId
                              : existingBikes.first.id,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Target Bicycle',
                            isDense: true,
                          ),
                          items: existingBikes
                              .map(
                                (b) => DropdownMenuItem(
                                  value: b.id,
                                  child: Text(
                                    b.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => decision.existingBikeId = v),
                        ),
                      ] else if (decision.mode ==
                          _MappingMode.createNewBike) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: decision.newBikeName,
                          decoration: const InputDecoration(
                            labelText: 'New Bicycle Name',
                            isDense: true,
                          ),
                          onChanged: (v) => decision.newBikeName = v,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: _isImporting ? null : _reset,
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed:
                  (_isImporting || readyToImportCount == 0) ? null : _commitImport,
              icon: _isImporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_done_rounded),
              label: Text(
                readyToImportCount == 0
                    ? 'Nothing to Import'
                    : 'Import $readyToImportCount Ride${readyToImportCount == 1 ? '' : 's'}',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ImportCompleteCard extends StatelessWidget {
  const _ImportCompleteCard({
    required this.result,
    required this.onGoToBicycles,
    required this.onGoToRides,
    required this.onImportMore,
  });

  final ImportCommitResult result;
  final VoidCallback onGoToBicycles;
  final VoidCallback onGoToRides;
  final VoidCallback onImportMore;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.healthyColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 40,
                color: AppTheme.healthyColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Strava Import Complete',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Imported ${result.ridesInserted} ride${result.ridesInserted == 1 ? '' : 's'}'
              '${result.bikesCreated > 0 ? ' and created ${result.bikesCreated} new bicycle${result.bikesCreated == 1 ? '' : 's'}' : ''}.'
              '${result.ridesSkippedDuplicate > 0 ? ' (${result.ridesSkippedDuplicate} duplicates skipped)' : ''}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onGoToBicycles,
                  icon: const Icon(Icons.pedal_bike_rounded, size: 18),
                  label: const Text('View Bicycles & Components'),
                ),
                OutlinedButton.icon(
                  onPressed: onGoToRides,
                  icon: const Icon(Icons.directions_bike, size: 18),
                  label: const Text('View Rides Log'),
                ),
                TextButton(
                  onPressed: onImportMore,
                  child: const Text('Import Another File'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
