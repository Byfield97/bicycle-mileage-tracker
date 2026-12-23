import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cloud_sync_provider.dart';

class GoogleDriveBackupEntry {
  const GoogleDriveBackupEntry({
    required this.fileId,
    required this.name,
    required this.modifiedTime,
    required this.sizeBytes,
  });

  final String fileId;
  final String name;
  final DateTime? modifiedTime;
  final int? sizeBytes;
}

class GoogleDriveStatus {
  const GoogleDriveStatus({
    required this.hasOAuthConfig,
    required this.isSignedIn,
    this.clientIdPreview,
    this.lastSyncedAt,
  });

  final bool hasOAuthConfig;
  final bool isSignedIn;
  final String? clientIdPreview;
  final DateTime? lastSyncedAt;
}

/// Manages Google Drive cloud sync (`appDataFolder`) and timestamped cloud
/// backups using OAuth 2.0 desktop loopback authentication (`googleapis_auth`).
///
/// Credentials and OAuth tokens are stored locally in Application Support so
/// users stay signed in across app launches and no secrets are hardcoded.
class GoogleDriveSyncService implements CloudSyncBackend {
  GoogleDriveSyncService({Future<Directory> Function()? baseDirProvider})
      : _baseDirProvider = baseDirProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _baseDirProvider;

  static const String _syncFileName = 'bicycle_mileage_sync.json';
  static const String _photoPrefix = 'bike_photo_';
  static const String _backupPrefix = 'bicycle_mileage_backup_';

  static const String _prefClientIdKey = 'gdrive_oauth_client_id';
  static const String _prefClientSecretKey = 'gdrive_oauth_client_secret';
  static const String _prefLastSyncKey = 'gdrive_last_sync_iso';

  static const List<String> _scopes = [
    drive.DriveApi.driveAppdataScope,
  ];

  @override
  String get displayName => 'Google Drive';

  Future<File> _credentialsFile() async {
    final dir = await _baseDirProvider();
    return File(p.join(dir.path, 'gdrive_credentials.json'));
  }

  Future<GoogleDriveStatus> getStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final clientId = prefs.getString(_prefClientIdKey)?.trim() ?? '';
    final lastSyncStr = prefs.getString(_prefLastSyncKey);
    final lastSync =
        lastSyncStr == null ? null : DateTime.tryParse(lastSyncStr);
    final credFile = await _credentialsFile();
    final signedIn = clientId.isNotEmpty && await credFile.exists();

    String? preview;
    if (clientId.isNotEmpty) {
      preview = clientId.length > 24
          ? '${clientId.substring(0, 12)}...${clientId.substring(clientId.length - 10)}'
          : clientId;
    }

    return GoogleDriveStatus(
      hasOAuthConfig: clientId.isNotEmpty,
      isSignedIn: signedIn,
      clientIdPreview: preview,
      lastSyncedAt: lastSync,
    );
  }

  Future<(String clientId, String clientSecret)> getOAuthConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      prefs.getString(_prefClientIdKey)?.trim() ?? '',
      prefs.getString(_prefClientSecretKey)?.trim() ?? '',
    );
  }

  Future<void> saveOAuthConfig({
    required String clientId,
    required String clientSecret,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefClientIdKey, clientId.trim());
    await prefs.setString(_prefClientSecretKey, clientSecret.trim());
  }

  /// Launches the user's browser for Google OAuth 2.0 sign-in and persists the
  /// resulting access + refresh tokens locally.
  Future<void> signIn() async {
    final (clientIdStr, clientSecretStr) = await getOAuthConfig();
    if (clientIdStr.isEmpty) {
      throw StateError(
        'Enter your Google Cloud Desktop OAuth Client ID first.',
      );
    }

    final clientId = ClientId(clientIdStr, clientSecretStr);
    final authClient = await clientViaUserConsent(
      clientId,
      _scopes,
      (url) {
        final uri = Uri.parse(url);
        launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      customPostAuthPage:
          '<html><body style="font-family:-apple-system,sans-serif;text-align:center;padding:48px;">'
          '<h2>Signed in to Bicycle Mileage Tracker</h2>'
          '<p>You can close this tab and return to the app.</p>'
          '</body></html>',
    );

    try {
      await _saveCredentials(authClient.credentials);
    } finally {
      authClient.close();
    }
  }

  Future<void> signOut() async {
    final file = await _credentialsFile();
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> _saveCredentials(AccessCredentials credentials) async {
    final file = await _credentialsFile();
    await file.writeAsString(jsonEncode(credentials.toJson()), flush: true);
  }

  Future<AccessCredentials?> _loadCredentials() async {
    final file = await _credentialsFile();
    if (!await file.exists()) return null;
    try {
      final map = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return AccessCredentials.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<T> _withDriveApi<T>(Future<T> Function(drive.DriveApi api) fn) async {
    final (clientIdStr, clientSecretStr) = await getOAuthConfig();
    final saved = await _loadCredentials();
    if (clientIdStr.isEmpty || saved == null) {
      throw StateError('Sign in to Google Drive first.');
    }

    final baseClient = http.Client();
    final refreshing = autoRefreshingClient(
      ClientId(clientIdStr, clientSecretStr),
      saved,
      baseClient,
    );

    final sub = refreshing.credentialUpdates.listen(_saveCredentials);
    try {
      final api = drive.DriveApi(refreshing);
      return await fn(api);
    } finally {
      await sub.cancel();
      refreshing.close();
    }
  }

  Future<void> markSyncedNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefLastSyncKey,
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  // --- CloudSyncBackend Implementation ---

  @override
  Future<String?> readRemoteSnapshotJson() {
    return _withDriveApi((api) async {
      final existingId = await _findAppDataFileId(api, _syncFileName);
      if (existingId == null) return null;
      final bytes = await _downloadFileBytes(api, existingId);
      return utf8.decode(bytes);
    });
  }

  @override
  Future<void> writeRemoteSnapshotJson(String jsonContent) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));
    await _withDriveApi((api) async {
      await _upsertAppDataFile(
        api,
        fileName: _syncFileName,
        bytes: bytes,
        mimeType: 'application/json',
      );
    });
    await markSyncedNow();
  }

  @override
  Future<Set<String>> listRemotePhotoNames() {
    return _withDriveApi((api) async {
      final list = await api.files.list(
        spaces: 'appDataFolder',
        q: "name contains '$_photoPrefix' and trashed = false",
        $fields: 'files(id, name)',
        pageSize: 500,
      );
      final names = <String>{};
      for (final f in list.files ?? const <drive.File>[]) {
        final name = f.name;
        if (name != null && name.startsWith(_photoPrefix)) {
          names.add(name.substring(_photoPrefix.length));
        }
      }
      return names;
    });
  }

  @override
  Future<Uint8List?> readRemotePhotoBytes(String fileName) {
    return _withDriveApi((api) async {
      final id = await _findAppDataFileId(api, '$_photoPrefix$fileName');
      if (id == null) return null;
      return _downloadFileBytes(api, id);
    });
  }

  @override
  Future<void> writeRemotePhotoBytes(String fileName, Uint8List bytes) {
    return _withDriveApi((api) async {
      await _upsertAppDataFile(
        api,
        fileName: '$_photoPrefix$fileName',
        bytes: bytes,
        mimeType: 'application/octet-stream',
      );
    });
  }

  // --- Timestamped Cloud Backups ---

  Future<GoogleDriveBackupEntry> createTimestampedBackup(
    String jsonContent,
  ) {
    final stamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
    final fileName = '$_backupPrefix$stamp.json';
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));

    return _withDriveApi((api) async {
      final created = await api.files.create(
        drive.File(name: fileName, parents: ['appDataFolder']),
        uploadMedia: drive.Media(
          Stream.value(bytes),
          bytes.length,
          contentType: 'application/json',
        ),
        $fields: 'id, name, modifiedTime, size',
      );
      return GoogleDriveBackupEntry(
        fileId: created.id ?? '',
        name: created.name ?? fileName,
        modifiedTime: created.modifiedTime,
        sizeBytes: created.size != null ? int.tryParse(created.size!) : bytes.length,
      );
    });
  }

  Future<List<GoogleDriveBackupEntry>> listBackups() {
    return _withDriveApi((api) async {
      final list = await api.files.list(
        spaces: 'appDataFolder',
        q: "name contains '$_backupPrefix' and trashed = false",
        orderBy: 'modifiedTime desc',
        $fields: 'files(id, name, modifiedTime, size)',
        pageSize: 50,
      );
      return (list.files ?? const <drive.File>[])
          .where((f) => f.id != null && f.name != null)
          .map(
            (f) => GoogleDriveBackupEntry(
              fileId: f.id!,
              name: f.name!,
              modifiedTime: f.modifiedTime,
              sizeBytes: f.size != null ? int.tryParse(f.size!) : null,
            ),
          )
          .toList();
    });
  }

  Future<String> downloadBackupJson(String fileId) {
    return _withDriveApi((api) async {
      final bytes = await _downloadFileBytes(api, fileId);
      return utf8.decode(bytes);
    });
  }

  Future<void> deleteBackup(String fileId) {
    return _withDriveApi((api) async {
      await api.files.delete(fileId);
    });
  }

  // --- Helpers ---

  Future<String?> _findAppDataFileId(drive.DriveApi api, String name) async {
    final escaped = name.replaceAll("'", "\\'");
    final list = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$escaped' and trashed = false",
      $fields: 'files(id, name)',
      pageSize: 1,
    );
    if (list.files == null || list.files!.isEmpty) return null;
    return list.files!.first.id;
  }

  Future<void> _upsertAppDataFile(
    drive.DriveApi api, {
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final existingId = await _findAppDataFileId(api, fileName);
    final media = drive.Media(
      Stream.value(bytes),
      bytes.length,
      contentType: mimeType,
    );

    if (existingId != null) {
      await api.files.update(
        drive.File(name: fileName),
        existingId,
        uploadMedia: media,
      );
    } else {
      await api.files.create(
        drive.File(name: fileName, parents: ['appDataFolder']),
        uploadMedia: media,
      );
    }
  }

  Future<Uint8List> _downloadFileBytes(
    drive.DriveApi api,
    String fileId,
  ) async {
    final media = await api.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;
    final builder = BytesBuilder(copy: false);
    await for (final chunk in media.stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}
