import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/bike_bar_style.dart';
import '../theme/app_theme.dart';
import 'bike_bar_icons.dart';

enum AppIconBikeMode {
  favoriteBike('favorite_bike'),
  defaultBike('default_bike');

  const AppIconBikeMode(this.storageKey);
  final String storageKey;

  static AppIconBikeMode fromStorageKey(String? key) {
    for (final v in values) {
      if (v.storageKey == key) return v;
    }
    return AppIconBikeMode.favoriteBike;
  }
}

enum AppIconColorMode {
  appAccent('app_accent'),
  favoriteBikeColor('favorite_bike_color'),
  defaultBlue('default_blue');

  const AppIconColorMode(this.storageKey);
  final String storageKey;

  static AppIconColorMode fromStorageKey(String? key) {
    for (final v in values) {
      if (v.storageKey == key) return v;
    }
    return AppIconColorMode.appAccent;
  }
}

@immutable
class AppIconConfig {
  const AppIconConfig({
    required this.style,
    required this.companion,
    required this.backgroundColor,
    this.favoriteBikeName,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final Color backgroundColor;
  final String? favoriteBikeName;

  @override
  bool operator ==(Object other) =>
      other is AppIconConfig &&
      other.style == style &&
      other.companion == companion &&
      other.backgroundColor.toARGB32() == backgroundColor.toARGB32() &&
      other.favoriteBikeName == favoriteBikeName;

  @override
  int get hashCode => Object.hash(
        style,
        companion,
        backgroundColor.toARGB32(),
        favoriteBikeName,
      );
}

/// Renders the native Apple-style bicycle app icon (matching macOS Big Sur+
/// squircle geometry when [fullBleed] is false, or opaque full-bleed for iOS
/// icon assets when [fullBleed] is true).
class BicycleAppIconWidget extends StatelessWidget {
  const BicycleAppIconWidget({
    super.key,
    required this.style,
    this.companion = BikeBarCompanion.none,
    this.backgroundColor = AppTheme.systemBlue,
    this.size = 56,
    this.fullBleed = false,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final Color backgroundColor;
  final double size;
  final bool fullBleed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: BicycleAppIconPainter(
          style: style,
          companion: style.supportsCompanion ? companion : BikeBarCompanion.none,
          backgroundColor: backgroundColor,
          fullBleed: fullBleed,
        ),
      ),
    );
  }
}

class BicycleAppIconPainter extends CustomPainter {
  const BicycleAppIconPainter({
    required this.style,
    this.companion = BikeBarCompanion.none,
    required this.backgroundColor,
    this.fullBleed = false,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final Color backgroundColor;

  /// `false` = macOS HIG squircle inset (~80.5%) with drop shadow on a
  /// transparent canvas (for macOS Dock & macOS `.appiconset`).
  /// `true` = full-bleed opaque square (for iOS `.appiconset` & clipped UI cards).
  final bool fullBleed;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final originX = (size.width - s) / 2;
    final originY = (size.height - s) / 2;

    final double inset = fullBleed ? 0.0 : s * 0.0976; // ~100px at 1024px
    final innerSize = s - inset * 2;
    final rect = Rect.fromLTWH(
      originX + inset,
      originY + inset,
      innerSize,
      innerSize,
    );
    final cornerRadius = fullBleed ? 0.0 : innerSize * 0.2237;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(cornerRadius),
    );

    // Derive rich Apple-style top-to-bottom lighting gradient from any accent color
    final hsl = HSLColor.fromColor(backgroundColor);
    final topColor = hsl
        .withLightness((hsl.lightness + 0.09).clamp(0.24, 0.72))
        .withSaturation((hsl.saturation * 0.96).clamp(0.0, 1.0))
        .toColor();
    final midColor = hsl
        .withLightness(hsl.lightness.clamp(0.18, 0.62))
        .toColor();
    final bottomColor = hsl
        .withLightness((hsl.lightness - 0.14).clamp(0.08, 0.46))
        .withSaturation((hsl.saturation * 1.06).clamp(0.0, 1.0))
        .toColor();

    // 1. Soft macOS Dock drop shadow behind the squircle
    if (!fullBleed) {
      final shadowRRect = rrect.shift(Offset(0, s * 0.022));
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.30)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.028);
      canvas.drawRRect(shadowRRect, shadowPaint);
    }

    canvas.save();
    if (!fullBleed) {
      canvas.clipRRect(rrect);
    } else {
      canvas.clipRect(rect);
    }

    // 2. Vertical rich gradient base
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.52, 1.0],
        colors: [topColor, midColor, bottomColor],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 3. Soft overhead Apple-style ambient gloss
    final sheenPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.85),
        radius: 1.05,
        colors: [
          Colors.white.withValues(alpha: 0.22),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, sheenPaint);

    // 4. Subtle rolling-hill / road contour in lower third
    final hillPath = Path()
      ..moveTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + innerSize * 0.76)
      ..cubicTo(
        rect.left + innerSize * 0.28,
        rect.top + innerSize * 0.67,
        rect.left + innerSize * 0.62,
        rect.top + innerSize * 0.83,
        rect.right,
        rect.top + innerSize * 0.72,
      )
      ..lineTo(rect.right, rect.bottom)
      ..close();
    canvas.drawPath(
      hillPath,
      Paint()..color = Colors.black.withValues(alpha: 0.13),
    );

    // Crisp subtle road baseline right under the wheels
    final roadY = rect.top + innerSize * 0.745;
    canvas.drawLine(
      Offset(rect.left + innerSize * 0.13, roadY),
      Offset(rect.right - innerSize * 0.13, roadY),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..strokeWidth = (innerSize * 0.014).clamp(0.75, 16.0)
        ..strokeCap = StrokeCap.round,
    );

    // 5. Crisp Vector Bicycle (BikeBarPainter) with subtle elevation shadow
    final bikeBoxW = innerSize * 0.78;
    final bikeBoxH = innerSize * 0.54;
    final bikeLeft = rect.left + (innerSize - bikeBoxW) / 2;
    final bikeTop = rect.top + (innerSize - bikeBoxH) / 2 - innerSize * 0.025;

    final effectiveCompanion =
        style.supportsCompanion ? companion : BikeBarCompanion.none;

    // Subtle soft shadow copy of the bicycle
    canvas.save();
    canvas.translate(bikeLeft, bikeTop + innerSize * 0.018);
    BikeBarPainter(
      style: style,
      companion: effectiveCompanion,
      color: Colors.black.withValues(alpha: 0.22),
      accentColor: Colors.black.withValues(alpha: 0.18),
      landingGearDeployed: style.hasLandingGear,
    ).paint(canvas, Size(bikeBoxW, bikeBoxH));
    canvas.restore();

    // Foreground crisp white bicycle silhouette with subtle warm-white accent
    canvas.save();
    canvas.translate(bikeLeft, bikeTop);
    BikeBarPainter(
      style: style,
      companion: effectiveCompanion,
      color: Colors.white,
      accentColor: const Color(0xFFFFE4C4),
      landingGearDeployed: style.hasLandingGear,
    ).paint(canvas, Size(bikeBoxW, bikeBoxH));
    canvas.restore();

    // 6. Subtle top-lit glass inner border on macOS squircle
    if (!fullBleed) {
      final rimStroke = (innerSize * 0.012).clamp(0.8, 10.0);
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimStroke
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.04),
            Colors.black.withValues(alpha: 0.18),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect.deflate(rimStroke / 2), rimPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BicycleAppIconPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.companion != companion ||
      oldDelegate.backgroundColor.toARGB32() !=
          backgroundColor.toARGB32() ||
      oldDelegate.fullBleed != fullBleed;
}

/// Renders [BicycleAppIconPainter] off-screen into PNG bytes suitable for
/// `NSApplication.shared.applicationIconImage` on macOS or saving icon assets.
Future<Uint8List?> renderAppIconPngBytes({
  required BikeBarStyle style,
  BikeBarCompanion companion = BikeBarCompanion.none,
  required Color backgroundColor,
  int pixelSize = 512,
  bool fullBleed = false,
}) async {
  final recorder = ui.PictureRecorder();
  final size = Size(pixelSize.toDouble(), pixelSize.toDouble());
  final canvas = Canvas(recorder, Offset.zero & size);
  BicycleAppIconPainter(
    style: style,
    companion: style.supportsCompanion ? companion : BikeBarCompanion.none,
    backgroundColor: backgroundColor,
    fullBleed: fullBleed,
  ).paint(canvas, size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(pixelSize, pixelSize);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}
