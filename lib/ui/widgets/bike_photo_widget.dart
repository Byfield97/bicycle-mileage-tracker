import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';

/// Displays a bicycle's uploaded photo from [BikePhotoStorage], falling back
/// cleanly to a styled icon placeholder if no photo is set or the file has not
/// synced yet.
class BikePhotoView extends ConsumerWidget {
  const BikePhotoView({
    super.key,
    required this.photoFileName,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.placeholderIconSize = 28,
    this.enableFullScreenTap = false,
    this.bikeName,
  });

  final String? photoFileName;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final double placeholderIconSize;
  final bool enableFullScreenTap;
  final String? bikeName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(bikePhotoStorageProvider);
    final scheme = Theme.of(context).colorScheme;

    Widget buildPlaceholder() {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.65),
              scheme.surfaceContainerHighest.withValues(alpha: 0.85),
            ],
          ),
        ),
        child: Center(
          child: Icon(
            Icons.pedal_bike_rounded,
            size: placeholderIconSize,
            color: scheme.primary.withValues(alpha: 0.75),
          ),
        ),
      );
    }

    if (photoFileName == null || photoFileName!.trim().isEmpty) {
      return buildPlaceholder();
    }

    return FutureBuilder<File?>(
      future: storage.resolvePhotoFile(photoFileName),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null) {
          return buildPlaceholder();
        }

        final imageWidget = ClipRRect(
          borderRadius: borderRadius,
          child: Image.file(
            file,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => buildPlaceholder(),
          ),
        );

        if (!enableFullScreenTap) {
          return imageWidget;
        }

        return InkWell(
          borderRadius: borderRadius,
          onTap: () => showDialog<void>(
            context: context,
            builder: (ctx) => Dialog(
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820, maxHeight: 680),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              bikeName ?? 'Bicycle Photo',
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: InteractiveViewer(
                        child: Image.file(file, fit: BoxFit.contain),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          child: imageWidget,
        );
      },
    );
  }
}
