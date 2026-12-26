import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import '../widgets/accent_color_picker.dart';

/// Bridge to the native macOS window (`MacWindowBridge` in
/// `MainFlutterWindow.swift`): system accent color, window dragging from
/// Flutter-drawn toolbars, and the title-bar double-click action.
class MacWindowChannel {
  const MacWindowChannel._();

  static const MethodChannel _channel =
      MethodChannel('com.bicycletracker/window');

  static bool get _isMac =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static Future<Color?> getAccentColor() async {
    if (!_isMac) return null;
    try {
      final argb = await _channel.invokeMethod<int>('getAccentColor');
      return argb == null ? null : Color(argb);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> startDrag() async {
    if (!_isMac) return;
    try {
      await _channel.invokeMethod<void>('startDrag');
    } on MissingPluginException {
      // Headless tests.
    } on PlatformException {
      // Ignore.
    }
  }

  static Future<void> titlebarDoubleClick() async {
    if (!_isMac) return;
    try {
      await _channel.invokeMethod<void>('titlebarDoubleClick');
    } on MissingPluginException {
      // Headless tests.
    } on PlatformException {
      // Ignore.
    }
  }

  /// Dynamically updates the live macOS Dock / app switcher icon from PNG
  /// bytes, or resets to the bundled static icon when `pngBytes` is `null`.
  static Future<void> setAppIcon(Uint8List? pngBytes) async {
    if (!_isMac) return;
    try {
      await _channel.invokeMethod<void>('setAppIcon', pngBytes);
    } on MissingPluginException {
      // Headless tests.
    } on PlatformException {
      // Ignore.
    }
  }

  static void setAccentListener(void Function(Color color) onChanged) {
    if (!_isMac) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'accentColorChanged' && call.arguments is int) {
        onChanged(Color(call.arguments as int));
      }
      return null;
    });
  }
}

/// The user's macOS accent color (System Settings → Appearance), updated live.
/// Falls back to Apple system blue on iOS, other platforms, and in tests.
class SystemAccentColorNotifier extends Notifier<Color> {
  @override
  Color build() {
    _load();
    MacWindowChannel.setAccentListener((color) {
      if (color != state) state = color;
    });
    return AppTheme.systemBlue;
  }

  Future<void> _load() async {
    final color = await MacWindowChannel.getAccentColor();
    if (color != null && color != state) state = color;
  }
}

final systemAccentColorProvider =
    NotifierProvider<SystemAccentColorNotifier, Color>(
  SystemAccentColorNotifier.new,
);

const String kCustomAppAccentHexKey = 'custom_app_accent_hex';

/// Optional user-selected override for the app accent color.
/// `null` means follow the macOS System Settings accent color (or Apple Blue
/// on iOS / platforms without a reported accent).
class CustomAppAccentColorNotifier extends Notifier<Color?> {
  bool _mutated = false;

  @override
  Color? build() {
    _mutated = false;
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_mutated || !ref.mounted) return;
      final saved = colorFromHex(prefs.getString(kCustomAppAccentHexKey));
      if (saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> setColor(Color? color) async {
    _mutated = true;
    state = color;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (color == null) {
        await prefs.remove(kCustomAppAccentHexKey);
      } else {
        await prefs.setString(kCustomAppAccentHexKey, colorToHex(color));
      }
    } catch (_) {}
  }
}

final customAppAccentColorProvider =
    NotifierProvider<CustomAppAccentColorNotifier, Color?>(
  CustomAppAccentColorNotifier.new,
);

/// Active accent color applied across the entire app: custom user override if
/// set, otherwise the live macOS system accent color.
final effectiveAppAccentColorProvider = Provider<Color>((ref) {
  return ref.watch(customAppAccentColorProvider) ??
      ref.watch(systemAccentColorProvider);
});

/// Height of the unified macOS title bar + toolbar.
const double kMacToolbarHeight = 52;

/// Background layer that drags the window (and zooms/minimizes on
/// double-click per the user's preference). Place it *behind* interactive
/// toolbar content in a [Stack] so buttons keep receiving taps.
class WindowDragArea extends StatelessWidget {
  const WindowDragArea({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (!AppTheme.hasNativeVibrancy) {
      return child ?? const SizedBox.expand();
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => MacWindowChannel.startDrag(),
      onDoubleTap: MacWindowChannel.titlebarDoubleClick,
      child: child ?? const SizedBox.expand(),
    );
  }
}

/// Unified macOS-style toolbar: page title (and optional subtitle) on the
/// leading edge, actions on the trailing edge, draggable empty space.
class MacToolbar extends StatelessWidget {
  const MacToolbar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showSeparator = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showSeparator;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    return SizedBox(
      height: kMacToolbarHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: apple.contentBackground,
          border: showSeparator
              ? Border(bottom: BorderSide(color: apple.separator, width: 0.6))
              : null,
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: WindowDragArea()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: IgnorePointer(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: apple.label,
                              letterSpacing: -0.1,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty)
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: apple.secondaryLabel,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    actions[i],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Borderless macOS toolbar button (icon, optional label) with a subtle
/// hover/press background like native `NSToolbarItem`s.
class ToolbarButton extends StatefulWidget {
  const ToolbarButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.label,
    this.color,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final String? label;
  final Color? color;
  final bool busy;

  @override
  State<ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<ToolbarButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final enabled = widget.onPressed != null && !widget.busy;
    final fg = !enabled
        ? apple.tertiaryLabel
        : (widget.color ?? apple.secondaryLabel);
    final bg = !enabled
        ? Colors.transparent
        : _pressed
            ? apple.pressedFill
            : _hovered
                ? apple.hoverFill
                : Colors.transparent;

    final icon = widget.busy
        ? SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 1.6, color: fg),
          )
        : Icon(widget.icon, size: 17, color: fg);

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.label ?? widget.tooltip,
        enabled: enabled,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTap: enabled ? widget.onPressed : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              height: 28,
              constraints: const BoxConstraints(minWidth: 30),
              padding: EdgeInsets.symmetric(
                horizontal: widget.label == null ? 6 : 8,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  if (widget.label != null) ...[
                    const SizedBox(width: 5),
                    Text(
                      widget.label!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: enabled
                            ? (widget.color ?? apple.label)
                            : apple.tertiaryLabel,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Adaptive page chrome shared by every top-level screen:
/// - Wide (macOS / iPad): a unified [MacToolbar] above the page body.
/// - Compact (iPhone): the body only (screens render an iOS large title
///   inside their scroll view via [LargeTitleHeader]).
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.grouped = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Uses the grouped (Settings-style) background behind the body.
  final bool grouped;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final bg = grouped ? apple.groupedBackground : apple.contentBackground;
    if (AdaptiveLayout.isCompact(context)) {
      return ColoredBox(color: bg, child: child);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MacToolbar(title: title, subtitle: subtitle, actions: actions),
        Expanded(child: ColoredBox(color: bg, child: child)),
      ],
    );
  }
}

/// iOS-style large title (34pt bold) with optional trailing controls, used at
/// the top of compact scroll views.
class LargeTitleHeader extends StatelessWidget {
  const LargeTitleHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: apple.label,
                  ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Settings-style section: small uppercase-free caption above an inset
/// rounded group, with optional footer text (macOS System Settings / iOS
/// inset grouped list).
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.trailingHeader,
    this.padding,
    this.dividers = true,
  });

  final String? header;
  final Widget? trailingHeader;
  final String? footer;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  /// Inserts hairline separators between [children] rows.
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final mac = AppTheme.isMacStyle(Theme.of(context).platform);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0 && dividers) {
        rows.add(
          Padding(
            padding: EdgeInsets.symmetric(horizontal: mac ? 12 : 16),
            child: Divider(height: 1, color: apple.separator),
          ),
        );
      }
      rows.add(children[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null || trailingHeader != null)
          Padding(
            padding: EdgeInsets.fromLTRB(mac ? 4 : 16, 0, mac ? 4 : 16, mac ? 6 : 7),
            child: Row(
              children: [
                if (header != null)
                  Expanded(
                    child: Text(
                      header!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: mac ? apple.label : apple.secondaryLabel,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                ?trailingHeader,
              ],
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: apple.groupFill,
            borderRadius: BorderRadius.circular(mac ? 10 : 12),
            border: mac ? Border.all(color: apple.groupBorder, width: 0.8) : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(mac ? 10 : 12),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: padding ?? EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows,
                ),
              ),
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: EdgeInsets.fromLTRB(mac ? 4 : 16, 6, mac ? 4 : 16, 0),
            child: Text(
              footer!,
              style: TextStyle(
                fontSize: mac ? 11 : 13,
                color: apple.secondaryLabel,
                height: 1.3,
              ),
            ),
          ),
      ],
    );
  }
}

/// A single row inside a [GroupedSection]: leading icon tile, title,
/// optional subtitle, and trailing control.
class GroupedRow extends StatelessWidget {
  const GroupedRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.iconColor,
    this.trailing,
    this.stackTrailingOnCompact = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;

  /// Icon shown in a small rounded colored tile (like System Settings).
  final IconData? leading;
  final Color? iconColor;
  final Widget? trailing;

  /// On narrow / compact screens, places [trailing] cleanly beneath the title
  /// instead of beside it so wide controls (segmented buttons, button groups)
  /// never overflow.
  final bool stackTrailingOnCompact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final mac = AppTheme.isMacStyle(Theme.of(context).platform);
    final stackNow = stackTrailingOnCompact && AdaptiveLayout.isCompact(context);
    final headerRow = Row(
      children: [
        if (leading != null) ...[
          Container(
            width: mac ? 22 : 29,
            height: mac ? 22 : 29,
            decoration: BoxDecoration(
              color: iconColor ?? apple.accent,
              borderRadius: BorderRadius.circular(mac ? 5 : 7),
            ),
            child: Icon(leading, size: mac ? 14 : 18, color: Colors.white),
          ),
          SizedBox(width: mac ? 10 : 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: mac ? 13 : 16,
                  color: apple.label,
                  letterSpacing: mac ? 0 : -0.2,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: mac ? 11 : 13,
                    color: apple.secondaryLabel,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null && !stackNow) ...[
          const SizedBox(width: 10),
          Flexible(
            flex: 0,
            child: trailing!,
          ),
        ],
      ],
    );

    final row = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: mac ? 12 : 16,
        vertical: mac ? 9 : 11,
      ),
      child: stackNow && trailing != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                headerRow,
                const SizedBox(height: 10),
                trailing!,
              ],
            )
          : headerRow,
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
