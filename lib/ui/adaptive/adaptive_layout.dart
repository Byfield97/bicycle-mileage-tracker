import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/liquid_glass.dart';

/// Centralized responsive breakpoints & iOS-native adaptive presentation helpers.
class AdaptiveLayout {
  const AdaptiveLayout._();

  static const double compactBreakpoint = 640;
  static const double expandedBreakpoint = 900;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactBreakpoint;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expandedBreakpoint;

  static bool get isMobilePlatform => Platform.isIOS || Platform.isAndroid;
  static bool get isIOS => Platform.isIOS;

  /// Pushes a route using [CupertinoPageRoute] on Apple platforms (giving
  /// native iOS left-edge swipe-to-go-back) and [MaterialPageRoute] elsewhere.
  static Future<T?> push<T>(BuildContext context, WidgetBuilder builder) {
    if (Platform.isIOS || Platform.isMacOS) {
      return Navigator.of(context).push<T>(
        CupertinoPageRoute<T>(builder: builder),
      );
    }
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(builder: builder),
    );
  }

  /// Presents a form or detail modal adaptively:
  /// - Compact (< 640pt / iPhone): Draggable rounded iOS Modal Bottom Sheet
  ///   with keyboard-aware bottom padding and safe-area support.
  /// - Expanded (>= 640pt / macOS & iPad): Clean centered Material [Dialog].
  static Future<T?> showModal<T>({
    required BuildContext context,
    required Widget Function(BuildContext context, bool isCompact) builder,
    double desktopMaxWidth = 560,
    double desktopMaxHeight = 760,
  }) {
    final compact = isCompact(context);
    if (!compact) {
      return showDialog<T>(
        context: context,
        builder: (ctx) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: desktopMaxWidth,
              maxHeight: desktopMaxHeight,
            ),
            child: builder(ctx, false),
          ),
        ),
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) {
        final maxH = MediaQuery.sizeOf(ctx).height * 0.92;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: LiquidGlassSurface(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              blurSigma: 28,
              tintColor: isDark ? const Color(0xFF0E1B22) : Colors.white,
              tintOpacity: isDark ? 0.82 : 0.90,
              elevated: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: (isDark
                              ? Colors.white
                              : Theme.of(ctx).colorScheme.onSurfaceVariant)
                          .withValues(alpha: 0.34),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Flexible(child: builder(ctx, true)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Consistent adaptive chrome (header + scrollable body + action bar) for forms
/// presented via [AdaptiveLayout.showModal].
class AdaptiveModalScaffold extends StatelessWidget {
  const AdaptiveModalScaffold({
    super.key,
    required this.title,
    required this.isCompact,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryEnabled = true,
    this.primaryColor,
    this.leadingAction,
  });

  final String title;
  final bool isCompact;
  final Widget body;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final bool primaryEnabled;
  final Color? primaryColor;
  final Widget? leadingAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (isCompact) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final accent = primaryColor ?? (isDark ? const Color(0xFF14B8A6) : scheme.primary);
      // iOS Liquid Glass sticky sheet header: Glass Cancel | Title | Tinted Glass Primary
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                LiquidGlassPill(
                  onTap: () => Navigator.of(context).pop(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: Text(
                    'Cancel',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Opacity(
                  opacity: primaryEnabled ? 1.0 : 0.45,
                  child: LiquidGlassPill(
                    tintColor: accent,
                    tintOpacity: isDark ? 0.68 : 0.85,
                    onTap: primaryEnabled ? onPrimary : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 7,
                    ),
                    child: Text(
                      primaryLabel,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              child: body,
            ),
          ),
        ],
      );
    }

    // Desktop modal chrome
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
            child: body,
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Row(
            children: [
              ?leadingAction,
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                style: primaryColor == null
                    ? null
                    : FilledButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                onPressed: primaryEnabled ? onPrimary : null,
                child: Text(primaryLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Mobile haptic feedback helper (no-op on desktop).
class AppHaptics {
  const AppHaptics._();

  static void selection() {
    if (AdaptiveLayout.isMobilePlatform) {
      HapticFeedback.selectionClick();
    }
  }

  static void light() {
    if (AdaptiveLayout.isMobilePlatform) {
      HapticFeedback.lightImpact();
    }
  }

  static void medium() {
    if (AdaptiveLayout.isMobilePlatform) {
      HapticFeedback.mediumImpact();
    }
  }
}
