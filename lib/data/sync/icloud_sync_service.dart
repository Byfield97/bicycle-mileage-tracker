import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_sync_provider.dart';

enum ICloudMode {
  unavailable,
  nativeUbiquityContainer,
  macOSDriveFolder,
}

class ICloudStatus {
  const ICloudStatus({
    required this.mode,
    required this.isConnected,
    this.locationDescription,
    this.lastSyncedAt,
  });

  final ICloudMode mode;
  final bool isConnected;
  final String? locationDescription;
  final DateTime? lastSyncedAt;
}

/// Bridges Flutter to Apple iCloud sync on macOS and iOS:
/// 1. Uses Apple's native iCloud Ubiquity Container (`FileManager` +
///    `NSFileCoordinator`) automatically whenever the app is signed with an
///    Apple Developer iCloud capability (macOS & iOS).
/// 2. On macOS builds without a paid Apple Developer iCloud provisioning
///    profile, seamlessly supports a user-selected iCloud Drive folder persisted
///    via a macOS security-scoped bookmark so sync works immediately.
class ICloudSyncService implements CloudSyncBackend {
  ICloudSyncService();

  static const MethodChannel _channel =
      MethodChannel('com.bicycletracker/icloud');

  static const String _prefBookmarkKey = 'icloud_folder_bookmark_base64';
  static const String _prefFolderPathKey = 'icloud_folder_display_path';
  static const String _prefLastSyncKey = 'icloud_last_sync_iso';

  @override
  String get displayName => 'iCloud';

  bool get isSupportedPlatform => Platform.isMacOS || Platform.isIOS;

  Future<ICloudStatus> getStatus() async {
    if (!isSupportedPlatform) {
      return const ICloudStatus(
        mode: ICloudMode.unavailable,
        isConnected: false,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final lastSyncStr = prefs.getString(_prefLastSyncKey);
    final lastSync =
        lastSyncStr == null ? null : DateTime.tryParse(lastSyncStr);

    try {
      final nativeInfo =
          await _channel.invokeMapMethod<String, dynamic>('checkNativeICloud');
      final available = (nativeInfo?['available'] as bool?) ?? false;
      if (available) {
        return ICloudStatus(
          mode: ICloudMode.nativeUbiquityContainer,
          isConnected: true,
          locationDescription:
              (nativeInfo?['path'] as String?) ?? 'iCloud Documents Container',
          lastSyncedAt: lastSync,
        );
      }
    } on PlatformException {
      // Fall through to folder bookmark check on macOS
    } on MissingPluginException {
      return const ICloudStatus(
        mode: ICloudMode.unavailable,
        isConnected: false,
      );
    }

    // Check saved macOS iCloud Drive folder bookmark
    if (Platform.isMacOS) {
      final bookmark = prefs.getString(_prefBookmarkKey);
      final displayPath = prefs.getString(_prefFolderPathKey);
      if (bookmark != null && bookmark.isNotEmpty) {
        return ICloudStatus(
          mode: ICloudMode.macOSDriveFolder,
          isConnected: true,
          locationDescription: displayPath ?? 'iCloud Drive Folder',
          lastSyncedAt: lastSync,
        );
      }
    }

    return ICloudStatus(
      mode: ICloudMode.unavailable,
      isConnected: false,
      lastSyncedAt: lastSync,
    );
  }

  /// Opens a native macOS folder picker (defaulting to iCloud Drive) and stores
  /// a security-scoped bookmark so the folder remains accessible after restart.
  Future<ICloudStatus?> connectMacOSDriveFolder() async {
    if (!Platform.isMacOS) return null;

    final result = await _channel
        .invokeMapMethod<String, dynamic>('pickICloudDriveFolder');
    if (result == null) return null;

    final bookmark = result['bookmark'] as String?;
    final path = result['path'] as String?;
    if (bookmark == null || bookmark.isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBookmarkKey, bookmark);
    if (path != null) {
      await prefs.setString(_prefFolderPathKey, path);
    }
    return getStatus();
  }

  Future<void> disconnectMacOSDriveFolder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefBookmarkKey);
    await prefs.remove(_prefFolderPathKey);
  }

  Future<void> markSyncedNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefLastSyncKey,
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  Future<String?> _getBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefBookmarkKey);
  }

  @override
  Future<String?> readRemoteSnapshotJson() async {
    final bookmark = await _getBookmark();
    return _channel.invokeMethod<String>('readSyncFile', {
      'fileName': 'bicycle_mileage_sync.json',
      'bookmark': bookmark,
    });
  }

  @override
  Future<void> writeRemoteSnapshotJson(String jsonContent) async {
    final bookmark = await _getBookmark();
    await _channel.invokeMethod<void>('writeSyncFile', {
      'fileName': 'bicycle_mileage_sync.json',
      'content': jsonContent,
      'bookmark': bookmark,
    });
    await markSyncedNow();
  }

  @override
  Future<Set<String>> listRemotePhotoNames() async {
    final bookmark = await _getBookmark();
    final list = await _channel.invokeListMethod<String>('listPhotos', {
      'bookmark': bookmark,
    });
    return (list ?? const []).toSet();
  }

  @override
  Future<Uint8List?> readRemotePhotoBytes(String fileName) async {
    final bookmark = await _getBookmark();
    return _channel.invokeMethod<Uint8List>('readPhoto', {
      'fileName': fileName,
      'bookmark': bookmark,
    });
  }

  @override
  Future<void> writeRemotePhotoBytes(String fileName, Uint8List bytes) async {
    final bookmark = await _getBookmark();
    await _channel.invokeMethod<void>('writePhoto', {
      'fileName': fileName,
      'bytes': bytes,
      'bookmark': bookmark,
    });
  }
}
