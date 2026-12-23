import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/sync/google_drive_sync_service.dart';
import '../../data/sync/icloud_sync_service.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/services/json_backup_service.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  bool _icloudSyncing = false;
  bool _gdriveBusy = false;

  ICloudStatus? _icloudStatus;
  GoogleDriveStatus? _gdriveStatus;
  List<GoogleDriveBackupEntry> _gdriveBackups = const [];
  bool _showGdriveConfig = false;

  final _clientIdController = TextEditingController();
  final _clientSecretController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshCloudStatuses();
  }

  @override
  void dispose() {
    _clientIdController.dispose();
    _clientSecretController.dispose();
    super.dispose();
  }

  Future<void> _refreshCloudStatuses() async {
    try {
      final icloud = ref.read(iCloudSyncServiceProvider);
      final gdrive = ref.read(googleDriveSyncServiceProvider);
      final icloudStatus = await icloud.getStatus();
      final gdriveStatus = await gdrive.getStatus();
      final (clientId, clientSecret) = await gdrive.getOAuthConfig();

      if (!mounted) return;
      setState(() {
        _icloudStatus = icloudStatus;
        _gdriveStatus = gdriveStatus;
        if (_clientIdController.text.isEmpty && clientId.isNotEmpty) {
          _clientIdController.text = clientId;
        }
        if (_clientSecretController.text.isEmpty && clientSecret.isNotEmpty) {
          _clientSecretController.text = clientSecret;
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
      final location = await getSaveLocation(
        suggestedName: 'bicycle_mileage_backup_$stamp.json',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON Backup', extensions: ['json']),
        ],
      );
      if (location == null) return;

      final json = await JsonBackupService.exportToJson(
        ref.read(repositoryProvider),
      );
      await File(location.path).writeAsString(json);
      _showSnack('Backup exported to ${location.path}');
    } catch (e) {
      _showSnack('Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    const typeGroup = XTypeGroup(label: 'JSON Backup', extensions: ['json']);
    final file = await openFile(acceptedTypeGroups: [typeGroup]);
    if (file == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: Text(
          'Restoring "${file.name}" will replace your current local bicycles, components, service events, and rides.',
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
      final content = await file.readAsString();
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
                    'This permanently erases all local bicycles, components, service logs, rides, and uploaded bike photos on this Mac. This action cannot be undone.',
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
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat.yMMMd().add_jm();

    final icloud = _icloudStatus;
    final gdrive = _gdriveStatus;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Settings',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              // Display Units
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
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

              // iCloud Sync Card (macOS & iOS)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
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
                        'Bidirectional merge sync of bikes, components, service history, rides, and bike photos. '
                        'Automatically uses Apple\'s native iCloud Container when signed with an Apple Developer Team (macOS & iOS), or an iCloud Drive folder right away on macOS.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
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
                  padding: const EdgeInsets.all(20),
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
                                title: Text(entry.name),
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
                  padding: const EdgeInsets.all(20),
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
                  padding: const EdgeInsets.all(20),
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
                          Text(
                            'Danger Zone',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.overdueColor,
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
                  padding: const EdgeInsets.all(20),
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
                              'Native macOS app built with Flutter & local SQLite (Drift), structured for iCloud + Google Drive cross-device sync and future iOS & Android builds.',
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
