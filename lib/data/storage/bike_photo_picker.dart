import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:image_picker/image_picker.dart';

/// Platform-adaptive bike photo picker:
/// - On iOS & Android: presents a native action sheet to take a photo with the
///   camera or pick from the photo library (resized nicely for cloud sync).
/// - On macOS & desktop: opens the native file picker via `file_selector`.
class BikePhotoPicker {
  const BikePhotoPicker._();

  static final ImagePicker _imagePicker = ImagePicker();

  static Future<String?> pickPhotoPath(BuildContext context) async {
    if (Platform.isIOS || Platform.isAndroid) {
      final source = await showCupertinoModalPopup<ImageSource>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: const Text('Bicycle Photo'),
          message: const Text('Snap a photo in your garage or choose one from your library.'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(ImageSource.camera),
              child: const Text('Take Photo'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(ImageSource.gallery),
              child: const Text('Choose from Photo Library'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ),
      );

      if (source == null) return null;
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 88,
      );
      return picked?.path;
    }

    const imageGroup = XTypeGroup(
      label: 'Images',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
      uniformTypeIdentifiers: ['public.image'],
    );
    final file = await openFile(acceptedTypeGroups: [imageGroup]);
    return file?.path;
  }
}
