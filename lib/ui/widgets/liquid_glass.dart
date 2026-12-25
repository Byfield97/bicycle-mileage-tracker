import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../adaptive/adaptive_layout.dart';

/// True Apple iOS 26/27-inspired Liquid Glass surface:
/// - Live background refraction via [BackdropFilter]
/// - Translucent tinted glass body with diagonal top-left sheen
/// - Specular directional rim highlight drawn via [CustomPainter]
/// - Optional soft ambient shadow for floating dock & orb elements
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blurSigma = 24,
    this.tintColor,
    this.tintOpacity,
    this.padding,
    this.elevated = false,
    this.rimOpacity,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final double? tintOpacity;
  final EdgeInsetsGeometry? padding;
  final bool elevated;
  final double? rimOpacity;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTint = tintColor ??
        (isDark ? const Color(0xFF102028) : const Color(0xFFFFFFFF));
    final fillAlpha = tintOpacity ?? (isDark ? 0.56 : 0.68);
    final topSheenAlpha = isDark ? 0.14 : 0.55;
    final bottomSheenAlpha = isDark ? 0.03 : 0.12;
    final effectiveRim = rimOpacity ?? (isDark ? 0.28 : 0.65);

    final glassBody = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: CustomPaint(
          foregroundPainter: _SpecularRimPainter(
            borderRadius: borderRadius,
            isDark: isDark,
            rimOpacity: effectiveRim,
            tintColor: tintColor,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: topSheenAlpha),
                      baseTint.withValues(alpha: fillAlpha),
                    ),
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: bottomSheenAlpha),
                      baseTint.withValues(alpha: (fillAlpha + 0.08).clamp(0, 1)),
                    ),
                  ],
                ),
              ),
              child: padding != null
                  ? Padding(padding: padding!, child: child)
                  : child,
            ),
          ),
        ),
      ),
    );

    if (!elevated) return glassBody;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 10),
          ),
          if (tintColor != null)
            BoxShadow(
              color: tintColor!.withValues(alpha: isDark ? 0.28 : 0.22),
              blurRadius: 18,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: glassBody,
    );
  }
}

/// Paints an angled top-left to bottom-right specular light rim so glass
/// capsules and sheets catch light like curved refractive glass.
class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({
    required this.borderRadius,
    required this.isDark,
    required this.rimOpacity,
    this.tintColor,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final double rimOpacity;
  final Color? tintColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.5);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.35, 0.72, 1.0],
        colors: [
          Colors.white.withValues(alpha: rimOpacity),
          (tintColor ?? Colors.white).withValues(alpha: rimOpacity * 0.35),
          Colors.white.withValues(alpha: isDark ? 0.04 : 0.18),
          Colors.white.withValues(alpha: rimOpacity * 0.55),
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.rimOpacity != rimOpacity ||
        oldDelegate.tintColor != tintColor;
  }
}

/// Interactive capsule-shaped Liquid Glass button / pill.
class LiquidGlassPill extends StatelessWidget {
  const LiquidGlassPill({
    super.key,
    required this.child,
    this.onTap,
    this.tintColor,
    this.tintOpacity,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    this.blurSigma = 18,
    this.elevated = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? tintColor;
  final double? tintOpacity;
  final EdgeInsetsGeometry padding;
  final double blurSigma;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(999));
    return LiquidGlassSurface(
      borderRadius: radius,
      blurSigma: blurSigma,
      tintColor: tintColor,
      tintOpacity: tintOpacity,
      elevated: elevated,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.selection();
                onTap!();
              },
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Circular refractive Liquid Glass icon button (header actions, close orbs).
class LiquidGlassIconButton extends StatelessWidget {
  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 40,
    this.iconSize = 20,
    this.tintColor,
    this.iconColor,
    this.elevated = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? tintColor;
  final Color? iconColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = LiquidGlassSurface(
      borderRadius: BorderRadius.circular(size / 2),
      blurSigma: 20,
      tintColor: tintColor,
      elevated: elevated,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.selection();
                onTap!();
              },
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: iconSize,
            color: iconColor ?? scheme.onSurface,
          ),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Smooth Liquid Glass segmented capsule control with an animated sliding glass
/// refraction thumb pill — an iOS 26/27 replacement for Material SegmentedButton.
class LiquidGlassSegmentedControl<T> extends StatelessWidget {
  const LiquidGlassSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<LiquidGlassSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final selectedIndex = segments
        .indexWhere((s) => s.value == selected)
        .clamp(0, segments.length - 1);

    final trackColor = isDark
        ? const Color(0xFF0E1B22)
        : const Color(0xFFE6EFEF);

    return LiquidGlassSurface(
      borderRadius: BorderRadius.circular(999),
      blurSigma: 18,
      tintColor: trackColor,
      tintOpacity: isDark ? 0.62 : 0.72,
      padding: const EdgeInsets.all(3.5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / segments.length;
          return SizedBox(
            height: 36,
            child: Stack(
              children: [
                // Animated sliding refractive glass thumb
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  left: itemWidth * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: itemWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                const Color(0xFF1E4C4E).withValues(alpha: 0.92),
                                const Color(0xFF133338).withValues(alpha: 0.88),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.96),
                                const Color(0xFFF0F9F8).withValues(alpha: 0.92),
                              ],
                      ),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF5EEAD4).withValues(alpha: 0.38)
                            : scheme.primary.withValues(alpha: 0.25),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.28 : 0.08,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: segments.map((seg) {
                    final isSelected = seg.value == selected;
                    final fg = !seg.enabled
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.35)
                        : isSelected
                            ? (isDark
                                ? const Color(0xFFCCFBF1)
                                : scheme.primary)
                            : scheme.onSurfaceVariant;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: seg.enabled
                            ? () {
                                if (!isSelected) {
                                  AppHaptics.selection();
                                  onChanged(seg.value);
                                }
                              }
                            : null,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (seg.icon != null) ...[
                                  Icon(seg.icon, size: 14, color: fg),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: Text(
                                    seg.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class LiquidGlassSegment<T> {
  const LiquidGlassSegment({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
}

/// Translucent Liquid Glass AppBar background for pushed iOS detail screens.
class LiquidGlassAppBarBackground extends StatelessWidget {
  const LiquidGlassAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF0A141A) : Colors.white)
                .withValues(alpha: isDark ? 0.72 : 0.78),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
