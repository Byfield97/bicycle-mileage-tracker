import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';
import '../widgets/app_notifications.dart';
import 'adaptive_layout.dart';

/// Pull-to-refresh cloud sync trigger shared by compact iOS screens.
/// Syncs whichever cloud backend (iCloud / Google Drive) is currently connected
/// and reports a concise status banner.
Future<void> triggerCloudPullToRefresh(
  BuildContext context,
  WidgetRef ref,
) async {
  AppHaptics.light();
  final syncedNames = <String>[];
  final errors = <String>[];

  try {
    final icloud = ref.read(iCloudSyncServiceProvider);
    final status = await icloud.getStatus();
    if (status.isConnected) {
      await ref.read(syncCoordinatorProvider).syncWith(icloud);
      syncedNames.add('iCloud');
    }
  } catch (e) {
    errors.add('iCloud: $e');
  }

  try {
    final gdrive = ref.read(googleDriveSyncServiceProvider);
    final status = await gdrive.getStatus();
    if (status.isSignedIn) {
      await ref.read(syncCoordinatorProvider).syncWith(gdrive);
      syncedNames.add('Google Drive');
    }
  } catch (e) {
    errors.add('Google Drive: $e');
  }

  try {
    final rideResults =
        await ref.read(rideAutoImportCoordinatorProvider).syncAllConnected(
              defaultBikeId: ref.read(defaultImportBikeIdProvider),
              unit: ref.read(distanceUnitProvider),
              alertsEnabled: ref.read(alertsEnabledProvider),
              dockBadgeEnabled: ref.read(dockBadgeEnabledProvider),
              dueSoonThreshold: ref.read(dueSoonThresholdPctProvider) / 100.0,
              bellStyle: ref.read(resolvedBellSoundProvider).channelKey,
            );
    for (final r in rideResults) {
      syncedNames.add(
        r.ridesInserted > 0
            ? '${r.providerName} (+${r.ridesInserted})'
            : r.providerName,
      );
    }
  } catch (e) {
    errors.add('Ride import: $e');
  }

  if (!context.mounted) return;

  final String message;
  final AppNotificationKind kind;
  if (syncedNames.isNotEmpty) {
    message = 'Synced with ${syncedNames.join(' & ')}.';
    kind = AppNotificationKind.success;
  } else if (errors.isNotEmpty) {
    message = 'Sync check failed (${errors.first}).';
    kind = AppNotificationKind.error;
  } else {
    message =
        'Up to date locally • Connect Strava, RWGPS, or Cloud Sync in Settings.';
    kind = AppNotificationKind.info;
  }

  showAppToast(
    context,
    message,
    kind: kind,
    duration: const Duration(seconds: 3),
  );
}
