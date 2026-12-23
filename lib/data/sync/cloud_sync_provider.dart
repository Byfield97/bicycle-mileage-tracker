import 'dart:typed_data';

import '../../domain/services/sync_payload.dart';
import '../repositories/tracker_repository.dart';
import '../storage/bike_photo_storage.dart';

class SyncRunResult {
  const SyncRunResult({
    required this.providerName,
    required this.syncedAt,
    required this.bikesCount,
    required this.componentsCount,
    required this.ridesCount,
    required this.photosUploaded,
    required this.photosDownloaded,
    required this.hadRemoteData,
  });

  final String providerName;
  final DateTime syncedAt;
  final int bikesCount;
  final int componentsCount;
  final int ridesCount;
  final int photosUploaded;
  final int photosDownloaded;
  final bool hadRemoteData;
}

abstract class CloudSyncBackend {
  String get displayName;

  Future<String?> readRemoteSnapshotJson();
  Future<void> writeRemoteSnapshotJson(String jsonContent);

  Future<Set<String>> listRemotePhotoNames();
  Future<Uint8List?> readRemotePhotoBytes(String fileName);
  Future<void> writeRemotePhotoBytes(String fileName, Uint8List bytes);
}

/// Runs bidirectional sync (database merge + bike photo sync) against any
/// [CloudSyncBackend] such as iCloud or Google Drive.
class SyncCoordinator {
  const SyncCoordinator({
    required this.repository,
    required this.photoStorage,
  });

  final TrackerRepository repository;
  final BikePhotoStorage photoStorage;

  Future<SyncRunResult> syncWith(CloudSyncBackend backend) async {
    final localSnapshot = await SyncMergeService.captureLocal(repository);
    final remoteRaw = await backend.readRemoteSnapshotJson();

    final SyncSnapshot merged;
    final hadRemote = remoteRaw != null && remoteRaw.trim().isNotEmpty;
    if (hadRemote) {
      final remoteSnapshot = SyncSnapshot.fromJsonString(remoteRaw);
      merged = SyncMergeService.merge(localSnapshot, remoteSnapshot);
      await SyncMergeService.applySnapshotToLocal(repository, merged);
    } else {
      merged = localSnapshot;
    }

    // Write merged snapshot back to remote
    await backend.writeRemoteSnapshotJson(merged.toJsonString());

    // Synchronize referenced bike photos bidirectionally
    final referencedPhotos = merged.referencedPhotoFileNames;
    var uploaded = 0;
    var downloaded = 0;

    if (referencedPhotos.isNotEmpty) {
      final localPhotos = await photoStorage.listLocalPhotoFileNames();
      final remotePhotos = await backend.listRemotePhotoNames();

      for (final fileName in referencedPhotos) {
        final hasLocal = localPhotos.contains(fileName);
        final hasRemote = remotePhotos.contains(fileName);

        if (hasLocal && !hasRemote) {
          final bytes = await photoStorage.readPhotoBytes(fileName);
          if (bytes != null) {
            await backend.writeRemotePhotoBytes(fileName, bytes);
            uploaded++;
          }
        } else if (!hasLocal && hasRemote) {
          final bytes = await backend.readRemotePhotoBytes(fileName);
          if (bytes != null) {
            await photoStorage.savePhotoBytes(fileName, bytes);
            downloaded++;
          }
        }
      }
    }

    return SyncRunResult(
      providerName: backend.displayName,
      syncedAt: DateTime.now(),
      bikesCount: merged.bikes.length,
      componentsCount: merged.components.length,
      ridesCount: merged.rides.length,
      photosUploaded: uploaded,
      photosDownloaded: downloaded,
      hadRemoteData: hadRemote,
    );
  }
}
