import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the native macOS file picker to select a bicycle photo.
class BikePhotoPicker {
  const BikePhotoPicker._();

  static Future<String?> pickPhotoPath(BuildContext context) async {
    const imageGroup = XTypeGroup(
      label: 'Images',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
      uniformTypeIdentifiers: ['public.image'],
    );
    final file = await openFile(acceptedTypeGroups: [imageGroup]);
    return file?.path;
  }
}
