import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// A selectable option inside [LiquidGlassDropdown] or [LiquidGlassPopupMenuButton].
@immutable
class LiquidGlassMenuItem<T> {
  const LiquidGlassMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.iconColor,
    this.textColor,
    this.dividerBefore = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final Color? textColor;
  final bool dividerBefore;
}

/// Native macOS / Apple Liquid Glass pop-up dropdown button with a translucent
/// refractive glass popover menu, concentric rounded selection pills, leading
/// checkmarks, smooth hover transitions, and keyboard navigation.
class LiquidGlassDropdown<T> extends StatefulWidget {
  const LiquidGlassDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select…',
    this.prefixIcon,
    this.maxMenuHeight = 320,
    this.minMenuWidth,
    this.enabled = true,
  });

  final T value;
  final List<LiquidGlassMenuItem<T>> items;
  final ValueChanged<T>? onChanged;

  /// Optional small caption label rendered cleanly inside the top of the glass
  /// bezel (macOS Inspector / Tahoe pop-up style without Material border notches).
  final String? label;
  final String placeholder;
  final Widget? prefixIcon;
  final double maxMenuHeight;
  final double? minMenuWidth;
  final bool enabled;

  @override
  State<LiquidGlassDropdown<T>> createState() => _LiquidGlassDropdownState<T>();
}

class _LiquidGlassDropdownState<T> extends State<LiquidGlassDropdown<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _hovered = false;
  bool _pressed = false;
  bool _open = false;

  LiquidGlassMenuItem<T>? get _selectedItem {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return null;
  }

  Future<void> _openMenu() async {
    if (!widget.enabled || widget.onChanged == null || widget.items.isEmpty) {
      return;
    }
    final triggerBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    final navigator = Navigator.of(context);
    final overlayBox =
        navigator.overlay?.context.findRenderObject() as RenderBox?;
    if (triggerBox == null || overlayBox == null) return;

    final topLeft = triggerBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final anchorRect = topLeft & triggerBox.size;

    AppHaptics.selection();
    setState(() {
      _open = true;
      _pressed = false;
    });

    final result = await navigator.push<_MenuSelection<T>>(
      _LiquidGlassMenuRoute<T>(
        anchorRect: anchorRect,
        overlaySize: overlayBox.size,
        items: widget.items,
        selectedValue: widget.value,
        showCheckmarks: true,
        maxMenuHeight: widget.maxMenuHeight,
        minMenuWidth: widget.minMenuWidth ?? anchorRect.width,
      ),
    );

    if (!mounted) return;
    setState(() => _open = false);

    if (result != null && result.selected) {
      AppHaptics.selection();
      widget.onChanged?.call(result.value as T);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = AdaptiveLayout.isCompact(context);
    final enabled = widget.enabled && widget.onChanged != null;
    final selected = _selectedItem;
    final hasLabel = widget.label != null && widget.label!.isNotEmpty;
    final radius = BorderRadius.circular(isCompact ? 11 : 8);

    // Subtle glass-bezel fill: light translucent top sheen over control fill,
    // easing gently darker/richer on hover or press.
    final baseTop = isDark
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: 0.085),
            apple.groupFill,
          )
        : Color.alphaBlend(
            Colors.white.withValues(alpha: 0.92),
            apple.controlFill,
          );
    final baseBottom = isDark
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: 0.035),
            apple.groupFill,
          )
        : Color.alphaBlend(
            Colors.black.withValues(alpha: 0.025),
            Colors.white,
          );

    final overlay = !enabled
        ? Colors.transparent
        : _pressed
            ? apple.pressedFill
            : _hovered || _open
                ? apple.hoverFill
                : Colors.transparent;

    final borderColor = _open
        ? apple.accent.withValues(alpha: isDark ? 0.78 : 0.72)
        : _hovered && enabled
            ? (isDark
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.black.withValues(alpha: 0.24))
            : (isDark
                ? Colors.white.withValues(alpha: 0.13)
                : Colors.black.withValues(alpha: 0.14));

    final chevronPillBg = _open
        ? apple.accent
        : _hovered && enabled
            ? (isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.black.withValues(alpha: 0.09))
            : (isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.05));

    final chevronFg = _open
        ? Colors.white
        : enabled
            ? (_hovered ? apple.label : apple.secondaryLabel)
            : apple.tertiaryLabel;

    final minHeight = hasLabel
        ? (isCompact ? 46.0 : 38.0)
        : (isCompact ? 40.0 : 32.0);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label ?? selected?.label ?? widget.placeholder,
      value: selected?.label,
      child: MouseRegion(
        cursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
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
          onTap: enabled ? _openMenu : null,
          child: Opacity(
            opacity: enabled ? 1.0 : 0.55,
            child: AnimatedContainer(
              key: _triggerKey,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              constraints: BoxConstraints(minHeight: minHeight),
              padding: EdgeInsets.fromLTRB(
                isCompact ? 11 : 10,
                hasLabel ? (isCompact ? 5 : 3.5) : (isCompact ? 8 : 5),
                isCompact ? 8 : 6,
                hasLabel ? (isCompact ? 5 : 3.5) : (isCompact ? 8 : 5),
              ),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(overlay, baseTop),
                    Color.alphaBlend(overlay, baseBottom),
                  ],
                ),
                border: Border.all(
                  color: borderColor,
                  width: _open ? 1.4 : 0.85,
                ),
                boxShadow: [
                  if (_open)
                    BoxShadow(
                      color: apple.accent.withValues(
                        alpha: isDark ? 0.24 : 0.18,
                      ),
                      blurRadius: 8,
                      spreadRadius: 0.5,
                    )
                  else if (!isDark)
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                ],
              ),
              child: Row(
                children: [
                  if (widget.prefixIcon != null) ...[
                    widget.prefixIcon!,
                    const SizedBox(width: 7),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (hasLabel) ...[
                          Text(
                            widget.label!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isCompact ? 10.5 : 10,
                              fontWeight: FontWeight.w500,
                              height: 1.15,
                              color: _open
                                  ? apple.accent
                                  : apple.secondaryLabel,
                            ),
                          ),
                          const SizedBox(height: 1),
                        ],
                        Text(
                          selected?.label ?? widget.placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isCompact ? 14 : 13,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                            color: selected != null
                                ? apple.label
                                : apple.tertiaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Native macOS NSPopUpButton up/down chevron pill
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    width: isCompact ? 22 : 19,
                    height: isCompact ? 24 : 20,
                    decoration: BoxDecoration(
                      color: chevronPillBg,
                      borderRadius: BorderRadius.circular(5.5),
                    ),
                    child: Icon(
                      Icons.unfold_more_rounded,
                      size: isCompact ? 15 : 13.5,
                      color: chevronFg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Liquid Glass action popup menu button (e.g. `⋮` more-actions button) using
/// the exact same frosted glass popover as [LiquidGlassDropdown].
class LiquidGlassPopupMenuButton<T> extends StatefulWidget {
  const LiquidGlassPopupMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.tooltip = 'More actions',
    this.icon = Icons.more_vert_rounded,
    this.iconSize,
    this.minMenuWidth = 210,
  });

  final List<LiquidGlassMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final String tooltip;
  final IconData icon;
  final double? iconSize;
  final double minMenuWidth;

  @override
  State<LiquidGlassPopupMenuButton<T>> createState() =>
      _LiquidGlassPopupMenuButtonState<T>();
}

class _LiquidGlassPopupMenuButtonState<T>
    extends State<LiquidGlassPopupMenuButton<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _hovered = false;
  bool _open = false;

  Future<void> _openMenu() async {
    final triggerBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    final navigator = Navigator.of(context);
    final overlayBox =
        navigator.overlay?.context.findRenderObject() as RenderBox?;
    if (triggerBox == null || overlayBox == null) return;

    final topLeft = triggerBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final anchorRect = topLeft & triggerBox.size;

    AppHaptics.selection();
    setState(() => _open = true);

    final result = await navigator.push<_MenuSelection<T>>(
      _LiquidGlassMenuRoute<T>(
        anchorRect: anchorRect,
        overlaySize: overlayBox.size,
        items: widget.items,
        selectedValue: null,
        showCheckmarks: false,
        maxMenuHeight: 340,
        minMenuWidth: widget.minMenuWidth,
        alignRight: true,
      ),
    );

    if (!mounted) return;
    setState(() => _open = false);

    if (result != null && result.selected) {
      AppHaptics.selection();
      widget.onSelected(result.value as T);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final isCompact = AdaptiveLayout.isCompact(context);
    final size = isCompact ? 34.0 : 28.0;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openMenu,
          child: AnimatedContainer(
            key: _triggerKey,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _open
                  ? apple.pressedFill
                  : _hovered
                      ? apple.hoverFill
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              widget.icon,
              size: widget.iconSize ?? (isCompact ? 20 : 18),
              color: _open || _hovered ? apple.label : apple.secondaryLabel,
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuSelection<T> {
  const _MenuSelection.selected(this.value) : selected = true;
  final T? value;
  final bool selected;
}

class _LiquidGlassMenuRoute<T> extends PopupRoute<_MenuSelection<T>> {
  _LiquidGlassMenuRoute({
    required this.anchorRect,
    required this.overlaySize,
    required this.items,
    required this.selectedValue,
    required this.showCheckmarks,
    required this.maxMenuHeight,
    required this.minMenuWidth,
    this.alignRight = false,
  });

  final Rect anchorRect;
  final Size overlaySize;
  final List<LiquidGlassMenuItem<T>> items;
  final T? selectedValue;
  final bool showCheckmarks;
  final double maxMenuHeight;
  final double minMenuWidth;
  final bool alignRight;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 175);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 115);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final isCompact = AdaptiveLayout.isCompact(context);
    final rowHeight = isCompact ? 38.0 : 30.0;
    final dividerCount = items.where((i) => i.dividerBefore).length;
    final estimatedHeight =
        12.0 + items.length * rowHeight + dividerCount * 9.0;
    const edgeMargin = 12.0;
    const gap = 5.0;

    final spaceBelow =
        overlaySize.height - anchorRect.bottom - gap - edgeMargin;
    final spaceAbove = anchorRect.top - gap - edgeMargin;
    final openUpward =
        spaceBelow < math.min(estimatedHeight, maxMenuHeight) &&
            spaceAbove > spaceBelow;

    final availableHeight = math.max(
      120.0,
      math.min(maxMenuHeight, openUpward ? spaceAbove : spaceBelow),
    );

    final menuWidth = math.min(
      overlaySize.width - edgeMargin * 2,
      math.max(minMenuWidth, anchorRect.width),
    );

    double left = alignRight
        ? anchorRect.right - menuWidth
        : anchorRect.left;
    left = left.clamp(
      edgeMargin,
      math.max(edgeMargin, overlaySize.width - menuWidth - edgeMargin),
    );

    final menuHeight = math.min(estimatedHeight, availableHeight);
    final top = openUpward
        ? math.max(edgeMargin, anchorRect.top - gap - menuHeight)
        : math.min(
            overlaySize.height - edgeMargin - menuHeight,
            anchorRect.bottom + gap,
          );

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: menuWidth,
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              alignment:
                  openUpward ? Alignment.bottomCenter : Alignment.topCenter,
              child: _LiquidGlassMenuSheet<T>(
                items: items,
                selectedValue: selectedValue,
                showCheckmarks: showCheckmarks,
                maxHeight: availableHeight,
                rowHeight: rowHeight,
                onSelect: (val) =>
                    Navigator.of(context).pop(_MenuSelection<T>.selected(val)),
                onDismiss: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LiquidGlassMenuSheet<T> extends StatefulWidget {
  const _LiquidGlassMenuSheet({
    required this.items,
    required this.selectedValue,
    required this.showCheckmarks,
    required this.maxHeight,
    required this.rowHeight,
    required this.onSelect,
    required this.onDismiss,
  });

  final List<LiquidGlassMenuItem<T>> items;
  final T? selectedValue;
  final bool showCheckmarks;
  final double maxHeight;
  final double rowHeight;
  final ValueChanged<T> onSelect;
  final VoidCallback onDismiss;

  @override
  State<_LiquidGlassMenuSheet<T>> createState() =>
      _LiquidGlassMenuSheetState<T>();
}

class _LiquidGlassMenuSheetState<T> extends State<_LiquidGlassMenuSheet<T>> {
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _activeIndex = -1;

  @override
  void initState() {
    super.initState();
    if (widget.showCheckmarks) {
      final idx =
          widget.items.indexWhere((i) => i.value == widget.selectedValue);
      if (idx >= 0) {
        _activeIndex = idx;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scrollController.hasClients) return;
          final targetOffset = math.max(
            0.0,
            idx * widget.rowHeight - widget.maxHeight / 2 + widget.rowHeight,
          );
          final clamped = targetOffset.clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.jumpTo(clamped);
        });
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    if (widget.items.isEmpty) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _activeIndex = (_activeIndex + 1) % widget.items.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _activeIndex = _activeIndex <= 0
            ? widget.items.length - 1
            : _activeIndex - 1;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      if (_activeIndex >= 0 && _activeIndex < widget.items.length) {
        widget.onSelect(widget.items[_activeIndex].value);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final apple = AppleColors.of(context);

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKey,
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(12),
        blurSigma: 28,
        tintColor: isDark ? const Color(0xFF28282B) : const Color(0xFFFAFAFC),
        tintOpacity: isDark ? 0.78 : 0.84,
        rimOpacity: isDark ? 0.24 : 0.72,
        elevated: true,
        padding: const EdgeInsets.all(5),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          child: Scrollbar(
            controller: _scrollController,
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: widget.items.length,
              itemBuilder: (context, index) {
                final item = widget.items[index];
                final isSelected =
                    widget.showCheckmarks && item.value == widget.selectedValue;
                final isHighlighted = _activeIndex == index;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (item.dividerBefore && index > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Divider(height: 1, color: apple.separator),
                      ),
                    _LiquidGlassMenuRow(
                      item: item,
                      height: widget.rowHeight,
                      showCheckColumn: widget.showCheckmarks,
                      selected: isSelected,
                      highlighted: isHighlighted,
                      onHover: (hovering) {
                        if (hovering && _activeIndex != index) {
                          setState(() => _activeIndex = index);
                        } else if (!hovering && _activeIndex == index) {
                          setState(() => _activeIndex = -1);
                        }
                      },
                      onTap: () => widget.onSelect(item.value),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassMenuRow<T> extends StatelessWidget {
  const _LiquidGlassMenuRow({
    required this.item,
    required this.height,
    required this.showCheckColumn,
    required this.selected,
    required this.highlighted,
    required this.onHover,
    required this.onTap,
  });

  final LiquidGlassMenuItem<T> item;
  final double height;
  final bool showCheckColumn;
  final bool selected;
  final bool highlighted;
  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = AdaptiveLayout.isCompact(context);

    // Translucent Liquid Glass highlight pill — gentle, gradual, and crisp to
    // read in both light and dark mode.
    final bgColor = highlighted
        ? apple.accent.withValues(alpha: isDark ? 0.30 : 0.16)
        : Colors.transparent;
    final borderColor = highlighted
        ? apple.accent.withValues(alpha: isDark ? 0.42 : 0.26)
        : Colors.transparent;

    final fgColor = item.textColor ??
        (highlighted && !isDark ? apple.label : apple.label);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          height: height,
          padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: borderColor, width: 0.7),
          ),
          child: Row(
            children: [
              if (showCheckColumn)
                SizedBox(
                  width: 18,
                  child: selected
                      ? Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: apple.accent,
                        )
                      : null,
                ),
              if (item.icon != null) ...[
                Icon(
                  item.icon,
                  size: isCompact ? 17 : 15,
                  color: item.iconColor ??
                      item.textColor ??
                      (highlighted ? apple.accent : apple.secondaryLabel),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isCompact ? 14 : 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
