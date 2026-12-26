import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/bike_bar_style.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import 'bike_bar_icons.dart';
import 'liquid_glass.dart';

/// Displays a bicycle's uploaded photo from [BikePhotoStorage], falling back
/// cleanly to the bicycle's BikeBar vector icon if no photo is set.
class BikePhotoView extends ConsumerWidget {
  const BikePhotoView({
    super.key,
    required this.photoFileName,
    this.bikeBarStyle = BikeBarStyle.classic,
    this.bikeBarCompanion = BikeBarCompanion.none,
    this.accentColor,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.placeholderIconSize = 28,
    this.enableFullScreenTap = false,
    this.bikeName,
  });

  final String? photoFileName;
  final BikeBarStyle bikeBarStyle;
  final BikeBarCompanion bikeBarCompanion;
  final Color? accentColor;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final double placeholderIconSize;
  final bool enableFullScreenTap;
  final String? bikeName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(bikePhotoStorageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget buildPlaceholder() {
      final iconW = (width ?? (placeholderIconSize * 2.2)) * 0.78;
      final iconH = (height ?? (placeholderIconSize * 1.4)) * 0.68;

      final apple = AppleColors.of(context);
      final effectiveAccent = accentColor ?? apple.accent;
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: accentColor != null
              ? Color.alphaBlend(
                  accentColor!.withValues(alpha: isDark ? 0.14 : 0.08),
                  isDark ? const Color(0xFF232325) : const Color(0xFFF3F4F6),
                )
              : (isDark ? const Color(0xFF232325) : const Color(0xFFF3F4F6)),
          border: Border.all(
            color: accentColor != null
                ? accentColor!.withValues(alpha: isDark ? 0.35 : 0.28)
                : apple.groupBorder,
            width: accentColor != null ? 0.9 : 0.6,
          ),
        ),
        child: Center(
          child: BikeBarIcon(
            style: bikeBarStyle,
            companion: bikeBarCompanion,
            color: apple.label.withValues(alpha: 0.86),
            accentColor: effectiveAccent,
            width: iconW,
            height: iconH,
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
          onTap: () {
            if (AdaptiveLayout.isCompact(context)) {
              showDialog<void>(
                context: context,
                barrierColor: Colors.black.withValues(alpha: 0.88),
                builder: (ctx) => SafeArea(
                  child: Stack(
                    children: [
                      Center(
                        child: InteractiveViewer(
                          minScale: 0.8,
                          maxScale: 4.0,
                          child: Image.file(file, fit: BoxFit.contain),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        top: 12,
                        child: Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: LiquidGlassPill(
                                  tintColor: const Color(0xFF1C1C1E),
                                  tintOpacity: 0.68,
                                  child: Text(
                                    bikeName ?? 'Bicycle Photo',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            LiquidGlassIconButton(
                              icon: Icons.close_rounded,
                              iconColor: Colors.white,
                              tintColor: const Color(0xFF1C1C1E),
                              onTap: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
              return;
            }

            showDialog<void>(
              context: context,
              builder: (ctx) => Dialog(
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: 820, maxHeight: 680),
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
            );
          },
          child: imageWidget,
        );
      },
    );
  }
}
