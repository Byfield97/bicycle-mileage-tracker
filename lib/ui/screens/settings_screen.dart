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
import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/services/json_backup_service.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../platform/window_chrome.dart';
import '../theme/app_theme.dart';
import '../widgets/accent_color_picker.dart';
import '../widgets/app_notifications.dart';
import '../widgets/bicycle_app_icon.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/liquid_glass_dropdown.dart';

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
    showAppToast(context, message);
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

  Future<void> _syncStravaNow({bool forceFullLookback = false}) async {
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
                forceFullLookback: forceFullLookback,
                bellStyle: ref.read(resolvedBellSoundProvider).channelKey,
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

  Future<void> _syncRwgpsNow({bool forceFullLookback = false}) async {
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
                forceFullLookback: forceFullLookback,
                bellStyle: ref.read(resolvedBellSoundProvider).channelKey,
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
      final bell = ref.read(resolvedBellSoundProvider);
      await ref
          .read(alertServiceProvider)
          .sendTestNotification(bellStyle: bell.channelKey);
      if (mounted) {
        showAppToast(
          context,
          'Test notification sent.',
          kind: AppNotificationKind.success,
          playSound: false,
        );
      }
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
      final fileName = 'velotracker_backup_$stamp.json';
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
              ? 'Saved to Files → On My iPhone → VeloTracker/$fileName'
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
      await ref.read(alertServiceProvider).clearNotifiedHistory();
      await ref
          .read(alertServiceProvider)
          .syncDockBadge(alertCount: 0, dockBadgeEnabled: false);
      await ref.read(favoriteBikeIdProvider.notifier).setBikeId(null);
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
    final apple = AppleColors.of(context);
    final customAccent = ref.watch(customAppAccentColorProvider);
    final systemAccent = ref.watch(systemAccentColorProvider);
    final favoriteBikeId = ref.watch(favoriteBikeIdProvider);
    final appIconBikeMode = ref.watch(appIconBikeModeProvider);
    final appIconColorMode = ref.watch(appIconColorModeProvider);
    final appIconConfig = ref.watch(resolvedAppIconConfigProvider);
    final bellOverride = ref.watch(notificationBellOverrideProvider);
    final resolvedBell = ref.watch(resolvedBellSoundProvider);
    final effectiveFavoriteBikeId =
        bikes.any((b) => b.id == favoriteBikeId) ? favoriteBikeId : null;
    final favoriteBikeHasCustomColor = bikes.any(
      (b) =>
          b.id == effectiveFavoriteBikeId &&
          colorFromHex(b.accentColorHex) != null,
    );
    final rowPad = EdgeInsets.symmetric(
      horizontal: isCompact ? 16 : 14,
      vertical: isCompact ? 12 : 11,
    );

    return AppPage(
      title: 'Settings',
      grouped: true,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: isCompact
            ? const EdgeInsets.fromLTRB(16, 8, 16, 112)
            : const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isCompact) const LargeTitleHeader(title: 'Settings'),

                // Appearance — Custom App Accent Color & Dynamic App Icon
                GroupedSection(
                  header: 'Appearance',
                  footer: Platform.isMacOS
                      ? 'Follows macOS Light & Dark appearance automatically. Your customized bicycle icon updates the macOS Dock live while the app is running.'
                      : 'Follows Light & Dark appearance automatically. Choose a custom accent color and preview your favorite bicycle icon.',
                  children: [
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: isCompact ? 29 : 22,
                                height: isCompact ? 29 : 22,
                                decoration: BoxDecoration(
                                  color: apple.accent,
                                  borderRadius: BorderRadius.circular(
                                    isCompact ? 7 : 5,
                                  ),
                                ),
                                child: Icon(
                                  Icons.palette_outlined,
                                  size: isCompact ? 17 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: isCompact ? 12 : 10),
                              Expanded(
                                child: Text(
                                  'App Accent Color',
                                  style: TextStyle(
                                    fontSize: isCompact ? 16 : 13,
                                    fontWeight: FontWeight.w500,
                                    color: apple.label,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AccentColorPickerRow(
                            selectedColor: customAccent,
                            defaultColor: systemAccent,
                            defaultLabel:
                                Platform.isMacOS ? 'System' : 'Default',
                            onChanged: (color) => ref
                                .read(customAppAccentColorProvider.notifier)
                                .setColor(color),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              BicycleAppIconWidget(
                                style: appIconConfig.style,
                                companion: appIconConfig.companion,
                                backgroundColor: appIconConfig.backgroundColor,
                                size: isCompact ? 56 : 62,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'App Icon',
                                      style: TextStyle(
                                        fontSize: isCompact ? 16 : 13,
                                        fontWeight: FontWeight.w600,
                                        color: apple.label,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      appIconBikeMode ==
                                                  AppIconBikeMode
                                                      .favoriteBike &&
                                              appIconConfig.favoriteBikeName !=
                                                  null
                                          ? 'Showing ${appIconConfig.favoriteBikeName} (${appIconConfig.style.displayName})'
                                          : 'Showing Default Road Bike silhouette',
                                      style: TextStyle(
                                        fontSize: isCompact ? 12.5 : 11.5,
                                        color: apple.secondaryLabel,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: isCompact ? double.infinity : 320,
                            child: LiquidGlassDropdown<int?>(
                              label: 'Favorite Bike (App Icon)',
                              value: effectiveFavoriteBikeId,
                              prefixIcon: const Icon(
                                Icons.star_rounded,
                                size: 17,
                                color: Color(0xFFF59E0B),
                              ),
                              items: [
                                const LiquidGlassMenuItem<int?>(
                                  value: null,
                                  label: 'None (Default Road Bike)',
                                ),
                                ...bikes.map(
                                  (b) => LiquidGlassMenuItem<int?>(
                                    value: b.id,
                                    label: b.name,
                                  ),
                                ),
                              ],
                              onChanged: (bikeId) => ref
                                  .read(favoriteBikeIdProvider.notifier)
                                  .setBikeId(bikeId),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (isCompact) ...[
                            Text(
                              'Bicycle Silhouette',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: apple.secondaryLabel,
                              ),
                            ),
                            const SizedBox(height: 6),
                            LiquidGlassSegmentedControl<AppIconBikeMode>(
                              segments: const [
                                LiquidGlassSegment(
                                  value: AppIconBikeMode.favoriteBike,
                                  label: 'Favorite Bike',
                                ),
                                LiquidGlassSegment(
                                  value: AppIconBikeMode.defaultBike,
                                  label: 'Default Road',
                                ),
                              ],
                              selected: appIconBikeMode,
                              onChanged: (mode) => ref
                                  .read(appIconBikeModeProvider.notifier)
                                  .setMode(mode),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Icon Background',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: apple.secondaryLabel,
                              ),
                            ),
                            const SizedBox(height: 6),
                            LiquidGlassSegmentedControl<AppIconColorMode>(
                              segments: const [
                                LiquidGlassSegment(
                                  value: AppIconColorMode.appAccent,
                                  label: 'App Accent',
                                ),
                                LiquidGlassSegment(
                                  value: AppIconColorMode.favoriteBikeColor,
                                  label: 'Bike Color',
                                ),
                                LiquidGlassSegment(
                                  value: AppIconColorMode.defaultBlue,
                                  label: 'Blue',
                                ),
                              ],
                              selected: appIconColorMode,
                              onChanged: (mode) => ref
                                  .read(appIconColorModeProvider.notifier)
                                  .setMode(mode),
                            ),
                          ] else ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Bicycle Silhouette',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: apple.label,
                                    ),
                                  ),
                                ),
                                SegmentedButton<AppIconBikeMode>(
                                  segments: const [
                                    ButtonSegment(
                                      value: AppIconBikeMode.favoriteBike,
                                      label: Text('Favorite Bike'),
                                    ),
                                    ButtonSegment(
                                      value: AppIconBikeMode.defaultBike,
                                      label: Text('Default Road'),
                                    ),
                                  ],
                                  selected: {appIconBikeMode},
                                  onSelectionChanged: (sel) => ref
                                      .read(appIconBikeModeProvider.notifier)
                                      .setMode(sel.first),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Icon Background',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: apple.label,
                                    ),
                                  ),
                                ),
                                SegmentedButton<AppIconColorMode>(
                                  segments: const [
                                    ButtonSegment(
                                      value: AppIconColorMode.appAccent,
                                      label: Text('App Accent'),
                                    ),
                                    ButtonSegment(
                                      value:
                                          AppIconColorMode.favoriteBikeColor,
                                      label: Text('Bike Color'),
                                    ),
                                    ButtonSegment(
                                      value: AppIconColorMode.defaultBlue,
                                      label: Text('Blue'),
                                    ),
                                  ],
                                  selected: {appIconColorMode},
                                  onSelectionChanged: (sel) => ref
                                      .read(appIconColorModeProvider.notifier)
                                      .setMode(sel.first),
                                ),
                              ],
                            ),
                          ],
                          if (appIconColorMode ==
                                  AppIconColorMode.favoriteBikeColor &&
                              !favoriteBikeHasCustomColor) ...[
                            const SizedBox(height: 8),
                            Text(
                              effectiveFavoriteBikeId == null
                                  ? 'Pick a Favorite Bike above (or star one in Bicycles) with a custom color to match it—falling back to your App Accent.'
                                  : 'Your favorite bike has no custom color set yet—falling back to your App Accent.',
                              style: TextStyle(
                                fontSize: isCompact ? 12 : 11,
                                color: apple.secondaryLabel,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Display Units
                GroupedSection(
                  header: 'Display Units',
                  footer:
                      'All distances are stored precisely in meters internally, so switching units never causes rounding drift.',
                  children: [
                    if (isCompact)
                      Padding(
                        padding: rowPad,
                        child: LiquidGlassSegmentedControl<DistanceUnit>(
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
                        ),
                      )
                    else
                      GroupedRow(
                        leading: Icons.straighten,
                        iconColor: apple.accent,
                        title: 'Measurement System',
                        trailing: SegmentedButton<DistanceUnit>(
                          segments: const [
                            ButtonSegment(
                              value: DistanceUnit.miles,
                              label: Text('Miles (mi / ft)'),
                            ),
                            ButtonSegment(
                              value: DistanceUnit.kilometers,
                              label: Text('Kilometers (km / m)'),
                            ),
                          ],
                          selected: {unit},
                          onSelectionChanged: (sel) => ref
                              .read(distanceUnitProvider.notifier)
                              .setUnit(sel.first),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),

                // Ride Auto-Import (Strava & Ride with GPS)
                GroupedSection(
                  header: 'Ride Auto-Import (Strava & RWGPS)',
                  footer:
                      'Pulls new cycling activities directly from your Strava or Ride with GPS account with zero intermediary servers. Rides deduplicate seamlessly against existing CSV imports.',
                  children: [
                    // Strava API v3 Row + Collapsible Setup
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: isCompact ? 29 : 22,
                                height: isCompact ? 29 : 22,
                                decoration: BoxDecoration(
                                  color: AppTheme.stravaOrange,
                                  borderRadius: BorderRadius.circular(
                                    isCompact ? 7 : 5,
                                  ),
                                ),
                                child: Icon(
                                  Icons.cloud_done_outlined,
                                  size: isCompact ? 17 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: isCompact ? 12 : 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Strava API',
                                      style: TextStyle(
                                        fontSize: isCompact ? 16 : 13,
                                        fontWeight: FontWeight.w500,
                                        color: apple.label,
                                      ),
                                    ),
                                    if (strava?.lastSyncedAt != null)
                                      Text(
                                        'Last synced: ${dateFmt.format(strava!.lastSyncedAt!.toLocal())}',
                                        style: TextStyle(
                                          fontSize: isCompact ? 12 : 11,
                                          color: apple.secondaryLabel,
                                        ),
                                      ),
                                  ],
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
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (strava?.isConnected ?? false) ...[
                                FilledButton.icon(
                                  onPressed:
                                      _stravaBusy ? null : _syncStravaNow,
                                  icon: _stravaBusy
                                      ? const SizedBox(
                                          width: 13,
                                          height: 13,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.sync, size: 15),
                                  label: const Text('Sync Strava Now'),
                                ),
                                OutlinedButton(
                                  onPressed: _stravaBusy
                                      ? null
                                      : () =>
                                          _syncStravaNow(forceFullLookback: true),
                                  child: const Text('Re-sync Full Lookback'),
                                ),
                                OutlinedButton(
                                  onPressed:
                                      _stravaBusy ? null : _disconnectStrava,
                                  child: const Text('Disconnect'),
                                ),
                              ] else ...[
                                FilledButton(
                                  onPressed: (_stravaBusy ||
                                          !(strava?.hasCredentials ?? false))
                                      ? null
                                      : _connectStrava,
                                  child: const Text('Connect with Strava'),
                                ),
                              ],
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => _showStravaConfig = !_showStravaConfig,
                                ),
                                icon: const Icon(
                                  Icons.vpn_key_outlined,
                                  size: 15,
                                ),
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
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: apple.controlFill,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: apple.groupBorder,
                                  width: 0.7,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Personal Strava API App Setup',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '1. Visit strava.com/settings/api and create a free personal API application.\n'
                                    '2. Set "Authorization Callback Domain" to: localhost\n'
                                    '3. Copy your Client ID and Client Secret below (stored locally on your Mac only).',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _stravaClientIdController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Strava Client ID',
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _stravaClientSecretController,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Strava Client Secret',
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  LiquidGlassDropdown<int>(
                                    label: 'Initial Import Lookback',
                                    value: strava?.lookbackDays ?? 90,
                                    items: const [
                                      LiquidGlassMenuItem(
                                        value: 30,
                                        label: 'Last 30 days',
                                      ),
                                      LiquidGlassMenuItem(
                                        value: 90,
                                        label: 'Last 90 days (Recommended)',
                                      ),
                                      LiquidGlassMenuItem(
                                        value: 365,
                                        label: 'Last 1 year',
                                      ),
                                      LiquidGlassMenuItem(
                                        value: 0,
                                        label: 'All history',
                                      ),
                                    ],
                                    onChanged: (days) async {
                                      await ref
                                          .read(stravaApiServiceProvider)
                                          .setLookbackDays(days);
                                      await _refreshCloudStatuses();
                                    },
                                  ),
                                  const SizedBox(height: 10),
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
                        ],
                      ),
                    ),

                    // Ride with GPS API v1 Row + Collapsible Setup
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: isCompact ? 29 : 22,
                                height: isCompact ? 29 : 22,
                                decoration: BoxDecoration(
                                  color: AppTheme.rwgpsGreen,
                                  borderRadius: BorderRadius.circular(
                                    isCompact ? 7 : 5,
                                  ),
                                ),
                                child: Icon(
                                  Icons.explore_outlined,
                                  size: isCompact ? 17 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: isCompact ? 12 : 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ride with GPS (RWGPS)',
                                      style: TextStyle(
                                        fontSize: isCompact ? 16 : 13,
                                        fontWeight: FontWeight.w500,
                                        color: apple.label,
                                      ),
                                    ),
                                    if (rwgps?.lastSyncedAt != null)
                                      Text(
                                        'Last synced: ${dateFmt.format(rwgps!.lastSyncedAt!.toLocal())}',
                                        style: TextStyle(
                                          fontSize: isCompact ? 12 : 11,
                                          color: apple.secondaryLabel,
                                        ),
                                      ),
                                  ],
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
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (rwgps?.isConnected ?? false) ...[
                                FilledButton.icon(
                                  onPressed:
                                      _rwgpsBusy ? null : _syncRwgpsNow,
                                  icon: _rwgpsBusy
                                      ? const SizedBox(
                                          width: 13,
                                          height: 13,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.sync, size: 15),
                                  label: const Text('Sync RWGPS Now'),
                                ),
                                OutlinedButton(
                                  onPressed: _rwgpsBusy
                                      ? null
                                      : () =>
                                          _syncRwgpsNow(forceFullLookback: true),
                                  child: const Text('Re-sync Full Lookback'),
                                ),
                                OutlinedButton(
                                  onPressed:
                                      _rwgpsBusy ? null : _disconnectRwgps,
                                  child: const Text('Disconnect'),
                                ),
                              ],
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => _showRwgpsConfig = !_showRwgpsConfig,
                                ),
                                icon: const Icon(
                                  Icons.vpn_key_outlined,
                                  size: 15,
                                ),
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
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: apple.controlFill,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: apple.groupBorder,
                                  width: 0.7,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Ride with GPS API v1 Setup',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Create a free API client in your Ride with GPS account settings to obtain an API Key, then paste an Auth Token or sign in once to generate a token (your password is never saved).',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _rwgpsApiKeyController,
                                    decoration: const InputDecoration(
                                      labelText: 'RWGPS API Key',
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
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
                                      () =>
                                          _rwgpsUsePasswordSignIn = sel.first,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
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
                                    const SizedBox(height: 8),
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
                                  const SizedBox(height: 8),
                                  LiquidGlassDropdown<int>(
                                    label: 'Initial Import Lookback',
                                    value: rwgps?.lookbackDays ?? 90,
                                    items: const [
                                      LiquidGlassMenuItem(
                                        value: 30,
                                        label: 'Last 30 days',
                                      ),
                                      LiquidGlassMenuItem(
                                        value: 90,
                                        label: 'Last 90 days (Recommended)',
                                      ),
                                      LiquidGlassMenuItem(
                                        value: 365,
                                        label: 'Last 1 year',
                                      ),
                                      LiquidGlassMenuItem(
                                        value: 0,
                                        label: 'All history',
                                      ),
                                    ],
                                    onChanged: (days) async {
                                      await ref
                                          .read(rwgpsApiServiceProvider)
                                          .setLookbackDays(days);
                                      await _refreshCloudStatuses();
                                    },
                                  ),
                                  const SizedBox(height: 10),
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
                        ],
                      ),
                    ),

                    // Shared Schedule & Default Bike
                    Padding(
                      padding: rowPad,
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: isCompact ? double.infinity : 250,
                            child: LiquidGlassDropdown<int>(
                              label: 'Auto-Import Schedule',
                              value: const [-1, 0, 15, 30, 60]
                                      .contains(autoImportInterval)
                                  ? autoImportInterval
                                  : 30,
                              items: const [
                                LiquidGlassMenuItem(
                                  value: -1,
                                  label: 'Off (Manual Sync Only)',
                                ),
                                LiquidGlassMenuItem(
                                  value: 0,
                                  label: 'On App Launch Only',
                                ),
                                LiquidGlassMenuItem(
                                  value: 15,
                                  label: 'Every 15 minutes',
                                ),
                                LiquidGlassMenuItem(
                                  value: 30,
                                  label: 'Every 30 minutes',
                                ),
                                LiquidGlassMenuItem(
                                  value: 60,
                                  label: 'Every 60 minutes',
                                ),
                              ],
                              onChanged: (mins) => ref
                                  .read(
                                    autoImportIntervalMinutesProvider.notifier,
                                  )
                                  .setMinutes(mins),
                            ),
                          ),
                          SizedBox(
                            width: isCompact ? double.infinity : 280,
                            child: LiquidGlassDropdown<int?>(
                              label: 'Default Bike (Unassigned Rides)',
                              value: bikes.any((b) => b.id == defaultBikeId)
                                  ? defaultBikeId
                                  : null,
                              items: [
                                const LiquidGlassMenuItem<int?>(
                                  value: null,
                                  label: 'Skip rides without bike gear',
                                ),
                                ...bikes.map(
                                  (b) => LiquidGlassMenuItem<int?>(
                                    value: b.id,
                                    label: b.name,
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
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Maintenance Alerts
                GroupedSection(
                  header: 'Maintenance Alerts',
                  footer:
                      'Receive native macOS/iOS notifications once per service cycle whenever a component crosses its "Due Soon" or "Overdue" threshold.',
                  children: [
                    GroupedRow(
                      leading: Icons.notifications_active_outlined,
                      iconColor: AppTheme.overdueColor,
                      title: 'Native OS Maintenance Notifications',
                      subtitle:
                          'Show system banners when rides push parts past service thresholds.',
                      trailing: Switch.adaptive(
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
                    ),
                    if (Platform.isMacOS || Platform.isIOS)
                      GroupedRow(
                        leading: Icons.mark_chat_unread_outlined,
                        iconColor: AppTheme.dueSoonColor,
                        title: Platform.isMacOS
                            ? 'macOS Dock Icon Alert Badge'
                            : 'App Icon Alert Badge',
                        subtitle:
                            'Display the count of Due Soon & Overdue components on the app icon.',
                        trailing: Switch.adaptive(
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
                      ),
                    GroupedRow(
                      leading: Icons.tune_rounded,
                      iconColor: apple.accent,
                      title: 'Due Soon Warning Threshold',
                      stackTrailingOnCompact: true,
                      trailing: SegmentedButton<int>(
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
                    ),
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: isCompact ? double.infinity : 340,
                                child: LiquidGlassDropdown<String?>(
                                  label: 'Notification Bell Sound (BikeBar)',
                                  value: bellOverride == kBellSoundSilentKey ||
                                          BikeBarStyle.tryFromStorageKey(
                                                bellOverride,
                                              ) !=
                                              null
                                      ? bellOverride
                                      : null,
                                  prefixIcon: Icon(
                                    resolvedBell.isSilent
                                        ? Icons.notifications_off_outlined
                                        : Icons.notifications_active_outlined,
                                    size: 17,
                                    color: resolvedBell.isSilent
                                        ? apple.secondaryLabel
                                        : apple.accent,
                                  ),
                                  items: [
                                    const LiquidGlassMenuItem<String?>(
                                      value: null,
                                      label: 'Follow Favorite Bike',
                                      icon: Icons.star_rounded,
                                      iconColor: Color(0xFFF59E0B),
                                    ),
                                    ...BikeBarStyle.values.map(
                                      (s) => LiquidGlassMenuItem<String?>(
                                        value: s.storageKey,
                                        label:
                                            '${s.displayName} — ${s.bellDisplayName}',
                                      ),
                                    ),
                                    const LiquidGlassMenuItem<String?>(
                                      value: kBellSoundSilentKey,
                                      label: 'Silent (No Bell Sound)',
                                      icon: Icons.volume_off_outlined,
                                      dividerBefore: true,
                                    ),
                                  ],
                                  onChanged: (nextKey) async {
                                    await ref
                                        .read(
                                          notificationBellOverrideProvider
                                              .notifier,
                                        )
                                        .setOverride(nextKey);
                                    final updated =
                                        ref.read(resolvedBellSoundProvider);
                                    if (!updated.isSilent &&
                                        updated.style != null) {
                                      await ref
                                          .read(alertServiceProvider)
                                          .playBell(updated.style!);
                                    }
                                  },
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: resolvedBell.isSilent ||
                                        resolvedBell.style == null
                                    ? null
                                    : () => ref
                                        .read(alertServiceProvider)
                                        .playBell(resolvedBell.style!),
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  size: 15,
                                ),
                                label: const Text('Test Bell'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            resolvedBell.summarySubtitle,
                            style: TextStyle(
                              fontSize: isCompact ? 12 : 11,
                              color: apple.secondaryLabel,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GroupedRow(
                      title: 'Test System Notification',
                      subtitle: 'Verify macOS / iOS banner & bell delivery',
                      stackTrailingOnCompact: true,
                      trailing: OutlinedButton(
                        onPressed: _sendTestNotification,
                        child: const Text('Send Test Notification'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Cloud Sync (iCloud & Google Drive)
                GroupedSection(
                  header: 'Cloud Sync & Backups',
                  children: [
                    // iCloud Sync
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: isCompact ? 29 : 22,
                                height: isCompact ? 29 : 22,
                                decoration: BoxDecoration(
                                  color: apple.accent,
                                  borderRadius: BorderRadius.circular(
                                    isCompact ? 7 : 5,
                                  ),
                                ),
                                child: Icon(
                                  Icons.cloud_sync_outlined,
                                  size: isCompact ? 17 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: isCompact ? 12 : 10),
                              Expanded(
                                child: Text(
                                  'iCloud Sync (macOS & iOS)',
                                  style: TextStyle(
                                    fontSize: isCompact ? 16 : 13,
                                    fontWeight: FontWeight.w500,
                                    color: apple.label,
                                  ),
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
                                : 'Bidirectional merge sync via Apple\'s native iCloud Container or an iCloud Drive folder bookmark on macOS.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          if (Platform.isIOS &&
                              !(icloud?.isConnected ?? false)) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Enable iCloud Documents in Xcode Signing & Capabilities with your Apple Developer Team to activate automatic Mac ↔ iPhone sync.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: apple.accent),
                            ),
                          ],
                          if (icloud?.locationDescription != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Sync location: ${icloud!.locationDescription}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          if (icloud?.lastSyncedAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Last synced: ${dateFmt.format(icloud!.lastSyncedAt!.toLocal())}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (icloud?.isConnected ?? false) ...[
                                FilledButton.icon(
                                  onPressed:
                                      _icloudSyncing ? null : _syncICloudNow,
                                  icon: _icloudSyncing
                                      ? const SizedBox(
                                          width: 13,
                                          height: 13,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.sync, size: 15),
                                  label: const Text('Sync with iCloud Now'),
                                ),
                                if (icloud?.mode ==
                                    ICloudMode.macOSDriveFolder)
                                  OutlinedButton(
                                    onPressed: _icloudSyncing
                                        ? null
                                        : _disconnectICloudFolder,
                                    child: const Text('Disconnect Folder'),
                                  ),
                              ] else if (Platform.isMacOS) ...[
                                OutlinedButton.icon(
                                  onPressed: _icloudSyncing
                                      ? null
                                      : _connectICloudFolder,
                                  icon: const Icon(
                                    Icons.folder_shared_outlined,
                                    size: 15,
                                  ),
                                  label:
                                      const Text('Connect iCloud Drive Folder'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Google Drive Sync & Backups
                    Padding(
                      padding: rowPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: isCompact ? 29 : 22,
                                height: isCompact ? 29 : 22,
                                decoration: BoxDecoration(
                                  color: AppTheme.healthyColor,
                                  borderRadius: BorderRadius.circular(
                                    isCompact ? 7 : 5,
                                  ),
                                ),
                                child: Icon(
                                  Icons.add_to_drive_outlined,
                                  size: isCompact ? 17 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: isCompact ? 12 : 10),
                              Expanded(
                                child: Text(
                                  'Google Drive Sync & Backups',
                                  style: TextStyle(
                                    fontSize: isCompact ? 16 : 13,
                                    fontWeight: FontWeight.w500,
                                    color: apple.label,
                                  ),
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
                            'Cross-platform sync & timestamped cloud backups via Google Drive\'s private App Data folder.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          if (gdrive?.lastSyncedAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Last synced: ${dateFmt.format(gdrive!.lastSyncedAt!.toLocal())}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (gdrive?.isSignedIn ?? false) ...[
                                FilledButton.icon(
                                  onPressed:
                                      _gdriveBusy ? null : _syncGoogleDriveNow,
                                  icon: _gdriveBusy
                                      ? const SizedBox(
                                          width: 13,
                                          height: 13,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.sync, size: 15),
                                  label: const Text('Sync Google Drive'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _gdriveBusy
                                      ? null
                                      : _createGoogleDriveBackup,
                                  icon: const Icon(
                                    Icons.backup_outlined,
                                    size: 15,
                                  ),
                                  label: const Text('Create Cloud Backup'),
                                ),
                                OutlinedButton(
                                  onPressed: _gdriveBusy
                                      ? null
                                      : _signOutGoogleDrive,
                                  child: const Text('Sign Out'),
                                ),
                              ] else ...[
                                OutlinedButton.icon(
                                  onPressed: (_gdriveBusy ||
                                          !(gdrive?.hasOAuthConfig ?? false))
                                      ? null
                                      : _signInGoogleDrive,
                                  icon: const Icon(Icons.login, size: 15),
                                  label: const Text('Sign in with Google'),
                                ),
                              ],
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => _showGdriveConfig = !_showGdriveConfig,
                                ),
                                icon: const Icon(
                                  Icons.vpn_key_outlined,
                                  size: 15,
                                ),
                                label: Text(
                                  (gdrive?.hasOAuthConfig ?? false)
                                      ? 'Edit OAuth Client ID'
                                      : 'Configure Google OAuth',
                                ),
                              ),
                            ],
                          ),
                          if (_showGdriveConfig) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: apple.controlFill,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: apple.groupBorder,
                                  width: 0.7,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Google Cloud Console Setup (Desktop OAuth)',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '1. Enable "Google Drive API" in Google Cloud Console.\n'
                                    '2. Create OAuth 2.0 Credentials → Application type: "Desktop app".\n'
                                    '3. Add your Google account as a Test User on the OAuth consent screen.\n'
                                    '4. Paste the Client ID & Client Secret below (stored locally only).',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _clientIdController,
                                    decoration: const InputDecoration(
                                      labelText: 'OAuth Desktop Client ID',
                                      hintText: 'xxxx.apps.googleusercontent.com',
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _clientSecretController,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      labelText: 'OAuth Client Secret',
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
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
                            const SizedBox(height: 12),
                            Text(
                              'Cloud Backups (${_gdriveBackups.length})',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            ..._gdriveBackups.take(6).map(
                                  (entry) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.history_rounded,
                                      size: 16,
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
                                                  _restoreGoogleDriveBackup(
                                                    entry,
                                                  ),
                                          child: const Text('Restore'),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete backup',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 16,
                                          ),
                                          onPressed: _gdriveBusy
                                              ? null
                                              : () async {
                                                  await ref
                                                      .read(
                                                        googleDriveSyncServiceProvider,
                                                      )
                                                      .deleteBackup(
                                                        entry.fileId,
                                                      );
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

                    // Auto-sync on launch
                    GroupedRow(
                      title: 'Auto-sync on app launch',
                      subtitle:
                          'Merge changes from connected iCloud or Google Drive backends when opening the app.',
                      trailing: Switch.adaptive(
                        value: autoSync,
                        onChanged: (v) => ref
                            .read(autoSyncEnabledProvider.notifier)
                            .setEnabled(v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Local Data & Danger Zone
                GroupedSection(
                  header: 'Local Data & Backup',
                  children: [
                    GroupedRow(
                      leading: Icons.folder_zip_outlined,
                      iconColor: apple.secondaryLabel,
                      title: 'Local JSON Backup',
                      subtitle:
                          'Export or restore a portable JSON snapshot of your entire garage.',
                      stackTrailingOnCompact: true,
                      trailing: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: _busy ? null : _exportBackup,
                            child: const Text('Export JSON'),
                          ),
                          OutlinedButton(
                            onPressed: _busy ? null : _restoreBackup,
                            child: const Text('Restore…'),
                          ),
                        ],
                      ),
                    ),
                    GroupedRow(
                      leading: Icons.delete_forever_outlined,
                      iconColor: AppTheme.overdueColor,
                      title: 'Delete All User Data',
                      subtitle:
                          'Permanently erase all local bicycles, components, service logs, rides, and photos.',
                      stackTrailingOnCompact: true,
                      trailing: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.overdueColor,
                        ),
                        onPressed: _busy ? null : _confirmDeleteAllUserData,
                        child: const Text('Delete…'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // About
                GroupedSection(
                  header: 'About',
                  children: [
                    Padding(
                      padding: rowPad,
                      child: Row(
                        children: [
                          BicycleAppIconWidget(
                            style: appIconConfig.style,
                            companion: appIconConfig.companion,
                            backgroundColor: appIconConfig.backgroundColor,
                            size: 52,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'VeloTracker',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Native macOS & iOS workshop app built with Flutter & local SQLite (Drift), Strava & RWGPS auto-import, and iCloud + Google Drive sync.',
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
                  ],
                ),
              ],
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            connected ? Icons.check_circle_outline : Icons.cloud_off_outlined,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            connected ? connectedLabel : 'Not Connected',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
