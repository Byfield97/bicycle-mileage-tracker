import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Stores user-uploaded bicycle photos inside app-managed local storage so
/// images remain accessible across macOS App Sandbox restarts and can be
/// synchronized cleanly alongside cloud sync payloads.
class BikePhotoStorage {
  BikePhotoStorage({Future<Directory> Function()? baseDirProvider})
      : _baseDirProvider = baseDirProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _baseDirProvider;
  static const _uuid = Uuid();

  Future<Directory> getPhotosDirectory() async {
    final base = await _baseDirProvider();
    final dir = Directory(p.join(base.path, 'bike_photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies a selected image file into app-managed storage and returns its
  /// stable relative filename (e.g. `<uuid>.jpg`).
  Future<String> savePhotoFromPath(String sourcePath) async {
    final sourceFile = File(sourcePath);
    final bytes = await sourceFile.readAsBytes();
    final rawExt = p.extension(sourcePath).toLowerCase();
    final ext = _allowedExtensions.contains(rawExt) ? rawExt : '.jpg';
    final fileName = '${_uuid.v4()}$ext';
    await savePhotoBytes(fileName, bytes);
    return fileName;
  }

  Future<void> savePhotoBytes(String fileName, Uint8List bytes) async {
    final safeName = p.basename(fileName);
    final dir = await getPhotosDirectory();
    final target = File(p.join(dir.path, safeName));
    await target.writeAsBytes(bytes, flush: true);
  }

  Future<File?> resolvePhotoFile(String? fileName) async {
    if (fileName == null || fileName.trim().isEmpty) return null;
    final safeName = p.basename(fileName);
    final dir = await getPhotosDirectory();
    final file = File(p.join(dir.path, safeName));
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  Future<Uint8List?> readPhotoBytes(String fileName) async {
    final file = await resolvePhotoFile(fileName);
    if (file == null) return null;
    return file.readAsBytes();
  }

  Future<void> deletePhoto(String? fileName) async {
    if (fileName == null || fileName.trim().isEmpty) return;
    final file = await resolvePhotoFile(fileName);
    if (file != null && await file.exists()) {
      await file.delete();
    }
  }

  Future<void> deleteAllPhotos() async {
    final dir = await getPhotosDirectory();
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File) {
        await entity.delete();
      }
    }
  }

  Future<Set<String>> listLocalPhotoFileNames() async {
    final dir = await getPhotosDirectory();
    if (!await dir.exists()) return {};
    final names = <String>{};
    await for (final entity in dir.list()) {
      if (entity is File) {
        names.add(p.basename(entity.path));
      }
    }
    return names;
  }

  static const Set<String> _allowedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.gif',
  };
}
