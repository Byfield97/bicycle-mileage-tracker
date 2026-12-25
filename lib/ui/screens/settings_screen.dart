import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/import/ride_auto_import_coordinator.dart';
import '../../data/import/rwgps_api_service.dart';
import '../../data/import/strava_api_service.dart';
import '../../data/sync/google_drive_sync_service.dart';
import '../../data/sync/icloud_sync_service.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/services/json_backup_service.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  bool _icloudSyncing = false;
  bool _gdriveBusy = false;
  bool _stravaBusy = false;
  bool _rwgpsBusy = false;

  ICloudStatus? _icloudStatus;
  GoogleDriveStatus? _gdriveStatus;
  StravaApiStatus? _stravaStatus;
  RwgpsApiStatus? _rwgpsStatus;
  List<GoogleDriveBackupEntry> _gdriveBackups = const [];
  bool _showGdriveConfig = false;
  bool _showStravaConfig = false;
  bool _showRwgpsConfig = false;
  bool _rwgpsUsePasswordSignIn = false;

  final _clientIdController = TextEditingController();
  final _clientSecretController = TextEditingController();
  final _stravaClientIdController = TextEditingController();
  final _stravaClientSecretController = TextEditingController();
  final _rwgpsApiKeyController = TextEditingController();
  final _rwgpsAuthTokenController = TextEditingController();
  final _rwgpsEmailController = TextEditingController();
  final _rwgpsPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshCloudStatuses();
  }

  @override
  void dispose() {
    _clientIdController.dispose();
    _clientSecretController.dispose();
    _stravaClientIdController.dispose();
    _stravaClientSecretController.dispose();
    _rwgpsApiKeyController.dispose();
    _rwgpsAuthTokenController.dispose();
    _rwgpsEmailController.dispose();
    _rwgpsPasswordController.dispose();
    super.dispose();
  }

  Future<void> _refreshCloudStatuses() async {
    try {
      final icloud = ref.read(iCloudSyncServiceProvider);
      final gdrive = ref.read(googleDriveSyncServiceProvider);
      final strava = ref.read(stravaApiServiceProvider);
      final rwgps = ref.read(rwgpsApiServiceProvider);

      final icloudStatus = await icloud.getStatus();
      final gdriveStatus = await gdrive.getStatus();
      final (clientId, clientSecret) = await gdrive.getOAuthConfig();

      final stravaStatus = await strava.getStatus();
      final (stravaId, stravaSecret) = await strava.getCredentials();

      final rwgpsStatus = await rwgps.getStatus();
      final rwgpsApiKey = await rwgps.getApiKey();

      if (!mounted) return;
      setState(() {
        _icloudStatus = icloudStatus;
        _gdriveStatus = gdriveStatus;
        _stravaStatus = stravaStatus;
        _rwgpsStatus = rwgpsStatus;
        if (_clientIdController.text.isEmpty && clientId.isNotEmpty) {
          _clientIdController.text = clientId;
        }
        if (_clientSecretController.text.isEmpty && clientSecret.isNotEmpty) {
          _clientSecretController.text = clientSecret;
        }
        if (_stravaClientIdController.text.isEmpty && stravaId.isNotEmpty) {
          _stravaClientIdController.text = stravaId;
        }
        if (_stravaClientSecretController.text.isEmpty &&
            stravaSecret.isNotEmpty) {
          _stravaClientSecretController.text = stravaSecret;
        }
        if (_rwgpsApiKeyController.text.isEmpty && rwgpsApiKey.isNotEmpty) {
          _rwgpsApiKeyController.text = rwgpsApiKey;
        }
      });

      if (gdriveStatus.isSignedIn) {
        await _loadDriveBackups();
      }
    } catch (_) {
      // Ignore status probe errors in headless widget tests.
    }
  }

  Future<void> _loadDriveBackups() async {
    try {
      final list = await ref.read(googleDriveSyncServiceProvider).listBackups();
      if (mounted) setState(() => _gdriveBackups = list);
    } catch (_) {
      // Silently ignore if offline.
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _formatSyncSummary(RideSyncSummary s) {
    final parts = <String>[
      '${s.ridesInserted} new ${s.ridesInserted == 1 ? 'ride' : 'rides'}',
    ];
    if (s.bikesCreated > 0) {
      parts.add('${s.bikesCreated} new ${s.bikesCreated == 1 ? 'bike' : 'bikes'}');
    }
    if (s.ridesSkippedDuplicate > 0) {
      parts.add('${s.ridesSkippedDuplicate} already imported');
    }
    if (s.ridesSkippedUnassigned > 0) {
      parts.add('${s.ridesSkippedUnassigned} skipped (no bike assigned)');
    }
    if (s.alertsDispatched > 0) {
      parts.add('${s.alertsDispatched} maintenance ${s.alertsDispatched == 1 ? 'alert' : 'alerts'}');
    }
    return '${s.providerName} sync: ${parts.join(', ')}.';
  }

  // --- Strava API Actions ---

  Future<void> _saveStravaCredentials() async {
    await ref.read(stravaApiServiceProvider).saveCredentials(
          clientId: _stravaClientIdController.text,
          clientSecret: _stravaClientSecretController.text,
        );
    setState(() => _showStravaConfig = false);
    await _refreshCloudStatuses();
    _showSnack('Saved Strava API credentials.');
  }

  Future<void> _connectStrava() async {
    setState(() => _stravaBusy = true);
    try {
      await ref.read(stravaApiServiceProvider).connectWithBrowser();
      ref.read(rideImporterRevisionProvider.notifier).bump();
      await _refreshCloudStatuses();
      _showSnack('Connected to Strava! Running initial ride sync...');
      await _syncStravaNow();
    } catch (e) {
      _showSnack('Strava connection failed: $e');
    } finally {
      if (mounted) setState(() => _stravaBusy = false);
    }
  }

  Future<void> _disconnectStrava() async {
    await ref.read(stravaApiServiceProvider).disconnect();
    ref.read(rideImporterRevisionProvider.notifier).bump();
    await _refreshCloudStatuses();
    _showSnack('Disconnected Strava.');
  }

  Future<void> _syncStravaNow() async {
    setState(() => _stravaBusy = true);
    try {
      final summary =
          await ref.read(rideAutoImportCoordinatorProvider).syncStrava(
                defaultBikeId: ref.read(defaultImportBikeIdProvider),
                unit: ref.read(distanceUnitProvider),
                alertsEnabled: ref.read(alertsEnabledProvider),
                dockBadgeEnabled: ref.read(dockBadgeEnabledProvider),
                dueSoonThreshold:
                    ref.read(dueSoonThresholdPctProvider) / 100.0,
              );
      await _refreshCloudStatuses();
      _showSnack(_formatSyncSummary(summary));
    } catch (e) {
      _showSnack('Strava sync failed: $e');
    } finally {
      if (mounted) setState(() => _stravaBusy = false);
    }
  }

  // --- Ride with GPS API Actions ---

  Future<void> _connectRwgps() async {
    setState(() => _rwgpsBusy = true);
    try {
      final rwgps = ref.read(rwgpsApiServiceProvider);
      if (_rwgpsUsePasswordSignIn) {
        await rwgps.connectWithCredentials(
          apiKey: _rwgpsApiKeyController.text,
          email: _rwgpsEmailController.text,
          password: _rwgpsPasswordController.text,
        );
        _rwgpsPasswordController.clear();
      } else {
        await rwgps.connectWithToken(
          apiKey: _rwgpsApiKeyController.text,
          authToken: _rwgpsAuthTokenController.text,
        );
        _rwgpsAuthTokenController.clear();
      }
      ref.read(rideImporterRevisionProvider.notifier).bump();
      if (mounted) setState(() => _showRwgpsConfig = false);
      await _refreshCloudStatuses();
      _showSnack('Connected to Ride with GPS! Running initial ride sync...');
      await _syncRwgpsNow();
    } catch (e) {
      _showSnack('Ride with GPS connection failed: $e');
    } finally {
      if (mounted) setState(() => _rwgpsBusy = false);
    }
  }

  Future<void> _disconnectRwgps() async {
    await ref.read(rwgpsApiServiceProvider).disconnect();
    ref.read(rideImporterRevisionProvider.notifier).bump();
    await _refreshCloudStatuses();
    _showSnack('Disconnected Ride with GPS.');
  }

  Future<void> _syncRwgpsNow() async {
    setState(() => _rwgpsBusy = true);
    try {
      final summary =
          await ref.read(rideAutoImportCoordinatorProvider).syncRwgps(
                defaultBikeId: ref.read(defaultImportBikeIdProvider),
                unit: ref.read(distanceUnitProvider),
                alertsEnabled: ref.read(alertsEnabledProvider),
                dockBadgeEnabled: ref.read(dockBadgeEnabledProvider),
                dueSoonThreshold:
                    ref.read(dueSoonThresholdPctProvider) / 100.0,
              );
      await _refreshCloudStatuses();
      _showSnack(_formatSyncSummary(summary));
    } catch (e) {
      _showSnack('Ride with GPS sync failed: $e');
    } finally {
      if (mounted) setState(() => _rwgpsBusy = false);
    }
  }

  // --- Maintenance Alert Actions ---

  Future<void> _sendTestNotification() async {
    try {
      await ref.read(alertServiceProvider).sendTestNotification();
      _showSnack('Test notification sent.');
    } catch (e) {
      _showSnack('Could not send test notification: $e');
    }
  }

  // --- iCloud Actions ---

  Future<void> _connectICloudFolder() async {
    setState(() => _icloudSyncing = true);
    try {
      final status = await ref
          .read(iCloudSyncServiceProvider)
          .connectMacOSDriveFolder();
      if (status != null && mounted) {
        setState(() => _icloudStatus = status);
        _showSnack('Connected iCloud Drive folder. Running initial sync...');
        await _syncICloudNow();
      }
    } catch (e) {
      _showSnack('Could not connect iCloud folder: $e');
    } finally {
      if (mounted) setState(() => _icloudSyncing = false);
    }
  }

  Future<void> _disconnectICloudFolder() async {
    await ref.read(iCloudSyncServiceProvider).disconnectMacOSDriveFolder();
    await _refreshCloudStatuses();
    _showSnack('Disconnected iCloud Drive folder.');
  }

  Future<void> _syncICloudNow() async {
    setState(() => _icloudSyncing = true);
    try {
      final result = await ref
          .read(syncCoordinatorProvider)
          .syncWith(ref.read(iCloudSyncServiceProvider));
      await _refreshCloudStatuses();
      _showSnack(
        'iCloud synced: ${result.bikesCount} bikes, ${result.componentsCount} parts, '
        '${result.ridesCount} rides'
        '${result.photosUploaded + result.photosDownloaded > 0 ? ' (${result.photosUploaded}↑ / ${result.photosDownloaded}↓ photos)' : ''}.',
      );
    } catch (e) {
      _showSnack('iCloud sync failed: $e');
    } finally {
      if (mounted) setState(() => _icloudSyncing = false);
    }
  }

  // --- Google Drive Actions ---

  Future<void> _saveGdriveOAuth() async {
    await ref.read(googleDriveSyncServiceProvider).saveOAuthConfig(
          clientId: _clientIdController.text,
          clientSecret: _clientSecretController.text,
        );
    setState(() => _showGdriveConfig = false);
    await _refreshCloudStatuses();
    _showSnack('Saved Google Drive OAuth credentials.');
  }

  Future<void> _signInGoogleDrive() async {
    setState(() => _gdriveBusy = true);
    try {
      await ref.read(googleDriveSyncServiceProvider).signIn();
      await _refreshCloudStatuses();
      _showSnack('Signed in to Google Drive!');
    } catch (e) {
      _showSnack('Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _gdriveBusy = false);
    }
  }

  Future<void> _signOutGoogleDrive() async {
    await ref.read(googleDriveSyncServiceProvider).signOut();
    setState(() => _gdriveBackups = const []);
    await _refreshCloudStatuses();
    _showSnack('Signed out of Google Drive.');
  }

  Future<void> _syncGoogleDriveNow() async {
    setState(() => _gdriveBusy = true);
    try {
      final result = await ref
          .read(syncCoordinatorProvider)
          .syncWith(ref.read(googleDriveSyncServiceProvider));
      await _refreshCloudStatuses();
      _showSnack(
        'Google Drive synced: ${result.bikesCount} bikes, ${result.componentsCount} parts, '
        '${result.ridesCount} rides'
        '${result.photosUploaded + result.photosDownloaded > 0 ? ' (${result.photosUploaded}↑ / ${result.photosDownloaded}↓ photos)' : ''}.',
      );
    } catch (e) {
      _showSnack('Google Drive sync failed: $e');
    } finally {
      if (mounted) setState(() => _gdriveBusy = false);
    }
  }

  Future<void> _createGoogleDriveBackup() async {
    setState(() => _gdriveBusy = true);
    try {
      final json = await JsonBackupService.exportToJson(
        ref.read(repositoryProvider),
      );
      final entry = await ref
          .read(googleDriveSyncServiceProvider)
          .createTimestampedBackup(json);
      await _loadDriveBackups();
      _showSnack('Created Google Drive backup "${entry.name}".');
    } catch (e) {
      _showSnack('Cloud backup failed: $e');
    } finally {
      if (mounted) setState(() => _gdriveBusy = false);
    }
  }

  Future<void> _restoreGoogleDriveBackup(GoogleDriveBackupEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Google Drive Backup?'),
        content: Text(
          'Restore "${entry.name}"? This replaces your current local database with this snapshot.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _gdriveBusy = true);
    try {
      final json = await ref
          .read(googleDriveSyncServiceProvider)
          .downloadBackupJson(entry.fileId);
      final summary = await JsonBackupService.importFromJson(
        ref.read(repositoryProvider),
        json,
      );
      _showSnack(
        'Restored ${summary.bikesCount} bikes, ${summary.componentsCount} parts, ${summary.ridesCount} rides.',
      );
    } catch (e) {
      _showSnack('Restore failed: $e');
    } finally {
      if (mounted) setState(() => _gdriveBusy = false);
    }
  }

  // --- Local JSON Backup Actions ---

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final fileName = 'bicycle_mileage_backup_$stamp.json';
      final json = await JsonBackupService.exportToJson(
        ref.read(repositoryProvider),
      );

      if (Platform.isIOS || Platform.isAndroid) {
        // Save directly into the app's Documents folder (exposed in Apple Files
        // via UIFileSharingEnabled + LSSupportsOpeningDocumentsInPlace).
        final docsDir = await getApplicationDocumentsDirectory();
        final outFile = File(p.join(docsDir.path, fileName));
        await outFile.writeAsString(json);
        _showSnack(
          Platform.isIOS
              ? 'Saved to Files → On My iPhone → Bicycle Mileage Tracker/$fileName'
              : 'Backup saved to ${outFile.path}',
        );
        return;
      }

      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'JSON Backup',
            extensions: ['json'],
            uniformTypeIdentifiers: ['public.json'],
          ),
        ],
      );
      if (location == null) return;

      await File(location.path).writeAsString(json);
      _showSnack('Backup exported to ${location.path}');
    } catch (e) {
      _showSnack('Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    XFile? file;
    try {
      const typeGroup = XTypeGroup(
        label: 'JSON Backup',
        extensions: ['json'],
        uniformTypeIdentifiers: [
          'public.json',
          'public.plain-text',
          'public.text',
        ],
      );
      file = await openFile(acceptedTypeGroups: [typeGroup]);
    } catch (e) {
      _showSnack('Could not open file browser: $e');
      return;
    }
    if (file == null || !mounted) return;
    final selectedFile = file;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: Text(
          'Restoring "${selectedFile.name}" will replace your current local bicycles, components, service events, and rides.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final content = await selectedFile.readAsString();
      final summary = await JsonBackupService.importFromJson(
        ref.read(repositoryProvider),
        content,
      );
      _showSnack(
        'Restored ${summary.bikesCount} bikes, ${summary.componentsCount} components, '
        '${summary.serviceEventsCount} service logs, and ${summary.ridesCount} rides.',
      );
    } catch (e) {
      _showSnack('Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDeleteAllUserData() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final canDelete = controller.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            icon: const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.overdueColor,
              size: 36,
            ),
            title: const Text('Delete All User Data?'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'This permanently erases all local bicycles, components, service logs, rides, and uploaded bike photos on this device. This action cannot be undone.',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Note: Any snapshots already saved on iCloud Drive or Google Drive remain untouched unless removed there.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Type DELETE to confirm',
                      hintText: 'DELETE',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.overdueColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: canDelete ? () => Navigator.of(ctx).pop(true) : null,
                child: const Text('Delete Everything'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();

    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await ref.read(repositoryProvider).deleteAllUserData();
      await ref.read(bikePhotoStorageProvider).deleteAllPhotos();
      ref.read(selectedBikeIdProvider.notifier).select(null);
      _showSnack('All local user data and bike photos have been deleted.');
    } catch (e) {
      _showSnack('Failed to delete data: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final autoSync = ref.watch(autoSyncEnabledProvider);
    final alertsEnabled = ref.watch(alertsEnabledProvider);
    final dockBadgeEnabled = ref.watch(dockBadgeEnabledProvider);
    final dueSoonPct = ref.watch(dueSoonThresholdPctProvider);
    final autoImportInterval = ref.watch(autoImportIntervalMinutesProvider);
    final defaultBikeId = ref.watch(defaultImportBikeIdProvider);
    final bikes = (ref.watch(bikesStreamProvider).value ?? const [])
        .where((b) => !b.isArchived)
        .toList();
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat.yMMMd().add_jm();

    final icloud = _icloudStatus;
    final gdrive = _gdriveStatus;
    final strava = _stravaStatus;
    final rwgps = _rwgpsStatus;
    final isCompact = AdaptiveLayout.isCompact(context);
    final cardPad = EdgeInsets.all(isCompact ? 16 : 20);

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: isCompact
          ? const EdgeInsets.fromLTRB(16, 14, 16, 112)
          : const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Settings',
                style: (isCompact
                        ? Theme.of(context).textTheme.headlineSmall
                        : Theme.of(context).textTheme.headlineMedium)
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              SizedBox(height: isCompact ? 14 : 20),
              // Display Units
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Display Units',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'All distances are stored precisely in meters internally, so switching units never causes rounding drift.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      if (isCompact)
                        LiquidGlassSegmentedControl<DistanceUnit>(
                          segments: const [
                            LiquidGlassSegment(
                              value: DistanceUnit.miles,
                              label: 'Miles (mi)',
                              icon: Icons.straighten,
                            ),
                            LiquidGlassSegment(
                              value: DistanceUnit.kilometers,
                              label: 'Kilometers (km)',
                              icon: Icons.straighten,
                            ),
                          ],
                          selected: unit,
                          onChanged: (next) => ref
                              .read(distanceUnitProvider.notifier)
                              .setUnit(next),
                        )
                      else
                        SegmentedButton<DistanceUnit>(
                          segments: const [
                            ButtonSegment(
                              value: DistanceUnit.miles,
                              label: Text('Miles (mi / ft)'),
                              icon: Icon(Icons.straighten),
                            ),
                            ButtonSegment(
                              value: DistanceUnit.kilometers,
                              label: Text('Kilometers (km / m)'),
                              icon: Icon(Icons.straighten),
                            ),
                          ],
                          selected: {unit},
                          onSelectionChanged: (sel) => ref
                              .read(distanceUnitProvider.notifier)
                              .setUnit(sel.first),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Ride Auto-Import (Strava & Ride with GPS)
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.sync_rounded,
                            color: AppTheme.stravaOrange,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ride Auto-Import (Strava & RWGPS)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Automatically pull new cycling activities directly from your Strava or Ride with GPS account with zero intermediary servers. Rides deduplicate seamlessly against existing CSV imports.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),

                      // Strava API v3 Subsection
                      Row(
                        children: [
                          const Icon(
                            Icons.cloud_done_outlined,
                            size: 18,
                            color: AppTheme.stravaOrange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Strava API',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _ConnectionBadge(
                            connected: strava?.isConnected ?? false,
                            connectedLabel: strava?.athleteName != null
                                ? strava!.athleteName!
                                : 'Connected',
                          ),
                        ],
                      ),
                      if (strava?.lastSyncedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Last synced: ${dateFmt.format(strava!.lastSyncedAt!.toLocal())}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (strava?.isConnected ?? false) ...[
                            FilledButton.icon(
                              onPressed: _stravaBusy ? null : _syncStravaNow,
                              icon: _stravaBusy
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync, size: 18),
                              label: const Text('Sync Strava Now'),
                            ),
                            OutlinedButton(
                              onPressed: _stravaBusy ? null : _disconnectStrava,
                              child: const Text('Disconnect'),
                            ),
                          ] else ...[
                            FilledButton.tonalIcon(
                              onPressed: (_stravaBusy ||
                                      !(strava?.hasCredentials ?? false))
                                  ? null
                                  : _connectStrava,
                              icon: const Icon(Icons.login, size: 18),
                              label: const Text('Connect with Strava'),
                            ),
                          ],
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _showStravaConfig = !_showStravaConfig,
                            ),
                            icon: const Icon(Icons.vpn_key_outlined, size: 17),
                            label: Text(
                              (strava?.hasCredentials ?? false)
                                  ? 'Edit Strava API Keys'
                                  : 'Configure Strava API',
                            ),
                          ),
                        ],
                      ),
                      if (_showStravaConfig) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Personal Strava API App Setup:',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '1. Visit strava.com/settings/api and create a free personal API application.\n'
                                '2. Set "Authorization Callback Domain" to: localhost\n'
                                '3. Copy your Client ID and Client Secret below (stored locally on your Mac only).',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _stravaClientIdController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Strava Client ID',
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _stravaClientSecretController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Strava Client Secret',
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<int>(
                                initialValue: strava?.lookbackDays ?? 90,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Initial Import Lookback',
                                  isDense: true,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text(
                                      'Last 30 days',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 90,
                                    child: Text(
                                      'Last 90 days (Recommended)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 365,
                                    child: Text(
                                      'Last 1 year',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text(
                                      'All history',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                onChanged: (days) async {
                                  if (days == null) return;
                                  await ref
                                      .read(stravaApiServiceProvider)
                                      .setLookbackDays(days);
                                  await _refreshCloudStatuses();
                                },
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _showStravaConfig = false,
                                    ),
                                    child: const Text('Cancel'),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: _saveStravaCredentials,
                                    child: const Text('Save Credentials'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      const Divider(height: 28),

                      // Ride with GPS API v1 Subsection
                      Row(
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 18,
                            color: Color(0xFF10B981),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Ride with GPS (RWGPS)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _ConnectionBadge(
                            connected: rwgps?.isConnected ?? false,
                            connectedLabel: rwgps?.userLabel != null
                                ? rwgps!.userLabel!
                                : 'Connected',
                          ),
                        ],
                      ),
                      if (rwgps?.lastSyncedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Last synced: ${dateFmt.format(rwgps!.lastSyncedAt!.toLocal())}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (rwgps?.isConnected ?? false) ...[
                            FilledButton.icon(
                              onPressed: _rwgpsBusy ? null : _syncRwgpsNow,
                              icon: _rwgpsBusy
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync, size: 18),
                              label: const Text('Sync RWGPS Now'),
                            ),
                            OutlinedButton(
                              onPressed: _rwgpsBusy ? null : _disconnectRwgps,
                              child: const Text('Disconnect'),
                            ),
                          ],
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _showRwgpsConfig = !_showRwgpsConfig,
                            ),
                            icon: const Icon(Icons.vpn_key_outlined, size: 17),
                            label: Text(
                              (rwgps?.isConnected ?? false)
                                  ? 'Update RWGPS Token'
                                  : 'Connect Ride with GPS',
                            ),
                          ),
                        ],
                      ),
                      if (_showRwgpsConfig) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Ride with GPS API v1 Setup:',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Create a free API client in your Ride with GPS account settings to obtain an API Key, then paste an Auth Token or sign in once to generate a token (your password is never saved).',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _rwgpsApiKeyController,
                                decoration: const InputDecoration(
                                  labelText: 'RWGPS API Key',
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(
                                    value: false,
                                    label: Text('Auth Token'),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    label: Text('One-Time Sign-In'),
                                  ),
                                ],
                                selected: {_rwgpsUsePasswordSignIn},
                                onSelectionChanged: (sel) => setState(
                                  () => _rwgpsUsePasswordSignIn = sel.first,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (!_rwgpsUsePasswordSignIn)
                                TextField(
                                  controller: _rwgpsAuthTokenController,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'RWGPS Auth Token',
                                    isDense: true,
                                  ),
                                )
                              else ...[
                                TextField(
                                  controller: _rwgpsEmailController,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'RWGPS Account Email',
                                    isDense: true,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _rwgpsPasswordController,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'RWGPS Password (used once, never stored)',
                                    isDense: true,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              DropdownButtonFormField<int>(
                                initialValue: rwgps?.lookbackDays ?? 90,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Initial Import Lookback',
                                  isDense: true,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text(
                                      'Last 30 days',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 90,
                                    child: Text(
                                      'Last 90 days (Recommended)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 365,
                                    child: Text(
                                      'Last 1 year',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text(
                                      'All history',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                onChanged: (days) async {
                                  if (days == null) return;
                                  await ref
                                      .read(rwgpsApiServiceProvider)
                                      .setLookbackDays(days);
                                  await _refreshCloudStatuses();
                                },
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _showRwgpsConfig = false,
                                    ),
                                    child: const Text('Cancel'),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed:
                                        _rwgpsBusy ? null : _connectRwgps,
                                    child: const Text('Connect & Sync'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      const Divider(height: 28),

                      // Shared Auto-Import Schedule & Default Bike
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: isCompact ? double.infinity : 260,
                            child: DropdownButtonFormField<int>(
                              initialValue: const [-1, 0, 15, 30, 60]
                                      .contains(autoImportInterval)
                                  ? autoImportInterval
                                  : 30,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Auto-Import Schedule',
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: -1,
                                  child: Text(
                                    'Off (Manual Sync Only)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 0,
                                  child: Text(
                                    'On App Launch Only',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 15,
                                  child: Text(
                                    'Every 15 minutes',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 30,
                                  child: Text(
                                    'Every 30 minutes',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 60,
                                  child: Text(
                                    'Every 60 minutes',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              onChanged: (mins) {
                                if (mins != null) {
                                  ref
                                      .read(
                                        autoImportIntervalMinutesProvider
                                            .notifier,
                                      )
                                      .setMinutes(mins);
                                }
                              },
                            ),
                          ),
                          SizedBox(
                            width: isCompact ? double.infinity : 300,
                            child: DropdownButtonFormField<int?>(
                              initialValue:
                                  bikes.any((b) => b.id == defaultBikeId)
                                      ? defaultBikeId
                                      : null,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Default Bike (Unassigned Rides)',
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(
                                    'Skip rides without bike gear',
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
                              onChanged: (bikeId) => ref
                                  .read(defaultImportBikeIdProvider.notifier)
                                  .setBikeId(bikeId),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Maintenance Alerts Card
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Maintenance Alerts',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Receive native macOS/iOS notifications once per service cycle whenever a component crosses its "Due Soon" or "Overdue" threshold.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Native OS Maintenance Notifications'),
                        subtitle: const Text(
                          'Show system banners when imported or logged rides push parts past service thresholds.',
                        ),
                        value: alertsEnabled,
                        onChanged: (enabled) async {
                          await ref
                              .read(alertsEnabledProvider.notifier)
                              .setEnabled(enabled);
                          if (enabled) {
                            await ref
                                .read(alertServiceProvider)
                                .requestPermission();
                          }
                        },
                      ),
                      if (Platform.isMacOS || Platform.isIOS)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            Platform.isMacOS
                                ? 'macOS Dock Icon Alert Badge'
                                : 'App Icon Alert Badge',
                          ),
                          subtitle: const Text(
                            'Display the count of Due Soon & Overdue components on the app icon.',
                          ),
                          value: dockBadgeEnabled,
                          onChanged: (enabled) async {
                            await ref
                                .read(dockBadgeEnabledProvider.notifier)
                                .setEnabled(enabled);
                            final fleet = ref.read(fleetOverviewProvider).value;
                            await ref.read(alertServiceProvider).syncDockBadge(
                                  alertCount: fleet?.totalAlertsCount ?? 0,
                                  dockBadgeEnabled: enabled,
                                );
                          },
                        ),
                      const SizedBox(height: 10),
                      Text(
                        'Due Soon Warning Threshold',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 75, label: Text('75%')),
                          ButtonSegment(value: 80, label: Text('80%')),
                          ButtonSegment(value: 85, label: Text('85%')),
                          ButtonSegment(value: 90, label: Text('90%')),
                        ],
                        selected: {
                          const [75, 80, 85, 90].contains(dueSoonPct)
                              ? dueSoonPct
                              : 80,
                        },
                        onSelectionChanged: (sel) => ref
                            .read(dueSoonThresholdPctProvider.notifier)
                            .setPercent(sel.first),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: _sendTestNotification,
                        icon: const Icon(
                          Icons.notifications_outlined,
                          size: 18,
                        ),
                        label: const Text('Send Test Notification'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // iCloud Sync Card (macOS & iOS)
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cloud_sync_outlined, color: scheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'iCloud Sync (macOS & iOS)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _ConnectionBadge(
                            connected: icloud?.isConnected ?? false,
                            connectedLabel: icloud?.mode ==
                                    ICloudMode.nativeUbiquityContainer
                                ? 'iCloud Container'
                                : 'iCloud Drive',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Platform.isIOS
                            ? 'Bidirectional merge sync of bikes, components, service history, rides, and bike photos using your Apple iCloud Documents Container.'
                            : 'Bidirectional merge sync of bikes, components, service history, rides, and bike photos. '
                                'Automatically uses Apple\'s native iCloud Container when signed with an Apple Developer Team (macOS & iOS), or an iCloud Drive folder right away on macOS.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (Platform.isIOS && !(icloud?.isConnected ?? false)) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Enable iCloud Documents in Xcode Signing & Capabilities with your Apple Developer Team to activate automatic Mac ↔ iPhone sync.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.primary),
                        ),
                      ],
                      if (icloud?.locationDescription != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Sync location: ${icloud!.locationDescription}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (icloud?.lastSyncedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Last synced: ${dateFmt.format(icloud!.lastSyncedAt!.toLocal())}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (icloud?.isConnected ?? false) ...[
                            FilledButton.icon(
                              onPressed: _icloudSyncing ? null : _syncICloudNow,
                              icon: _icloudSyncing
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync, size: 18),
                              label: const Text('Sync with iCloud Now'),
                            ),
                            if (icloud?.mode == ICloudMode.macOSDriveFolder)
                              OutlinedButton(
                                onPressed: _icloudSyncing
                                    ? null
                                    : _disconnectICloudFolder,
                                child: const Text('Disconnect Folder'),
                              ),
                          ] else if (Platform.isMacOS) ...[
                            FilledButton.tonalIcon(
                              onPressed:
                                  _icloudSyncing ? null : _connectICloudFolder,
                              icon: const Icon(
                                Icons.folder_shared_outlined,
                                size: 18,
                              ),
                              label: const Text('Connect iCloud Drive Folder'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Google Drive Sync & Backups Card
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.add_to_drive_outlined,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Google Drive Sync & Backups',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _ConnectionBadge(
                            connected: gdrive?.isSignedIn ?? false,
                            connectedLabel: 'Connected',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Cross-platform sync & timestamped cloud backups via Google Drive\'s private App Data folder — ideal for syncing across macOS, iOS, and future Android builds.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (gdrive?.lastSyncedAt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Last synced: ${dateFmt.format(gdrive!.lastSyncedAt!.toLocal())}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (gdrive?.isSignedIn ?? false) ...[
                            FilledButton.icon(
                              onPressed:
                                  _gdriveBusy ? null : _syncGoogleDriveNow,
                              icon: _gdriveBusy
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync, size: 18),
                              label: const Text('Sync Google Drive'),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _gdriveBusy
                                  ? null
                                  : _createGoogleDriveBackup,
                              icon: const Icon(
                                Icons.backup_outlined,
                                size: 18,
                              ),
                              label: const Text('Create Cloud Backup'),
                            ),
                            OutlinedButton(
                              onPressed:
                                  _gdriveBusy ? null : _signOutGoogleDrive,
                              child: const Text('Sign Out'),
                            ),
                          ] else ...[
                            FilledButton.tonalIcon(
                              onPressed: (_gdriveBusy ||
                                      !(gdrive?.hasOAuthConfig ?? false))
                                  ? null
                                  : _signInGoogleDrive,
                              icon: const Icon(Icons.login, size: 18),
                              label: const Text('Sign in with Google'),
                            ),
                          ],
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _showGdriveConfig = !_showGdriveConfig,
                            ),
                            icon: const Icon(Icons.vpn_key_outlined, size: 17),
                            label: Text(
                              (gdrive?.hasOAuthConfig ?? false)
                                  ? 'Edit OAuth Client ID'
                                  : 'Configure Google OAuth',
                            ),
                          ),
                        ],
                      ),
                      if (_showGdriveConfig) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Google Cloud Console Setup (Desktop OAuth):',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '1. Enable "Google Drive API" in Google Cloud Console.\n'
                                '2. Create OAuth 2.0 Credentials → Application type: "Desktop app".\n'
                                '3. Add your Google account as a Test User on the OAuth consent screen.\n'
                                '4. Paste the Client ID & Client Secret below (stored locally only).',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _clientIdController,
                                decoration: const InputDecoration(
                                  labelText: 'OAuth Desktop Client ID',
                                  hintText: 'xxxx.apps.googleusercontent.com',
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _clientSecretController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'OAuth Client Secret',
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _showGdriveConfig = false,
                                    ),
                                    child: const Text('Cancel'),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: _saveGdriveOAuth,
                                    child: const Text('Save Credentials'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      if ((gdrive?.isSignedIn ?? false) &&
                          _gdriveBackups.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Cloud Backups (${_gdriveBackups.length})',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        ..._gdriveBackups.take(6).map(
                              (entry) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.history_rounded,
                                  size: 18,
                                ),
                                title: Text(
                                  entry.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  entry.modifiedTime == null
                                      ? ''
                                      : dateFmt.format(
                                          entry.modifiedTime!.toLocal(),
                                        ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextButton(
                                      onPressed: _gdriveBusy
                                          ? null
                                          : () =>
                                              _restoreGoogleDriveBackup(entry),
                                      child: const Text('Restore'),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete backup',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 17,
                                      ),
                                      onPressed: _gdriveBusy
                                          ? null
                                          : () async {
                                              await ref
                                                  .read(
                                                    googleDriveSyncServiceProvider,
                                                  )
                                                  .deleteBackup(entry.fileId);
                                              await _loadDriveBackups();
                                            },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Auto-sync & Local JSON Backup
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto-sync on app launch'),
                        subtitle: const Text(
                          'Automatically merge changes from connected iCloud or Google Drive backends when opening the app.',
                        ),
                        value: autoSync,
                        onChanged: (v) => ref
                            .read(autoSyncEnabledProvider.notifier)
                            .setEnabled(v),
                      ),
                      const Divider(height: 24),
                      Text(
                        'Local JSON Backup',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Export or restore a portable JSON snapshot of your entire garage at any time.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : _exportBackup,
                            icon: const Icon(Icons.download_outlined, size: 18),
                            label: const Text('Export JSON Backup'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _restoreBackup,
                            icon: const Icon(Icons.restore_outlined, size: 18),
                            label: const Text('Restore from JSON'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Danger Zone — Delete All User Data
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppTheme.overdueColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: cardPad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.delete_forever_outlined,
                            color: AppTheme.overdueColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Danger Zone',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.overdueColor,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Permanently erase all local bicycles, components, service events, rides, and bike photos to start fresh.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.overdueColor,
                          side: BorderSide(
                            color: AppTheme.overdueColor.withValues(alpha: 0.6),
                          ),
                        ),
                        onPressed: _busy ? null : _confirmDeleteAllUserData,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete All User Data'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // About Card with Custom Logo
              Card(
                child: Padding(
                  padding: cardPad,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.pedal_bike_rounded,
                            size: 48,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bicycle Mileage Tracker',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Native macOS & iOS workshop app built with Flutter & local SQLite (Drift) with iCloud + Google Drive cross-device sync.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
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
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge({
    required this.connected,
    required this.connectedLabel,
  });

  final bool connected;
  final String connectedLabel;

  @override
  Widget build(BuildContext context) {
    final color = connected
        ? AppTheme.healthyColor
        : Theme.of(context).colorScheme.outline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            connected ? Icons.check_circle_outline : Icons.cloud_off_outlined,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            connected ? connectedLabel : 'Not Connected',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
