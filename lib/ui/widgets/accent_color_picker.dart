import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Curated Apple-native and cycling paint-inspired accent swatches.
class AccentSwatch {
  const AccentSwatch(this.name, this.color);

  final String name;
  final Color color;
}

const List<AccentSwatch> kAccentSwatches = [
  AccentSwatch('Blue', Color(0xFF007AFF)),
  AccentSwatch('Teal', Color(0xFF0F766E)),
  AccentSwatch('Sky', Color(0xFF0EA5E9)),
  AccentSwatch('Emerald', Color(0xFF10B981)),
  AccentSwatch('British Racing', Color(0xFF15803D)),
  AccentSwatch('Amber', Color(0xFFF59E0B)),
  AccentSwatch('Orange', Color(0xFFFC4C02)),
  AccentSwatch('Crimson', Color(0xFFFF3B30)),
  AccentSwatch('Pink', Color(0xFFFF2D55)),
  AccentSwatch('Purple', Color(0xFFAF52DE)),
  AccentSwatch('Indigo', Color(0xFF5856D6)),
  AccentSwatch('Graphite', Color(0xFF64748B)),
];

/// Parses a `#RRGGBB` or `RRGGBB` hex string into an opaque [Color].
Color? colorFromHex(String? hex) {
  if (hex == null) return null;
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length != 6) return null;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}

/// Formats a [Color] as an uppercase `#RRGGBB` string.
String colorToHex(Color color) {
  final r = (color.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final g = (color.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final b = (color.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#${(r + g + b).toUpperCase()}';
}

/// Compact Apple-style row of circular accent swatches with an optional
/// "Default" option (returning `null`) and a "Custom…" button that opens a
/// full HSL + Hex color picker dialog (zero external packages).
class AccentColorPickerRow extends StatelessWidget {
  const AccentColorPickerRow({
    super.key,
    required this.selectedColor,
    required this.defaultColor,
    required this.defaultLabel,
    required this.onChanged,
  });

  /// Currently chosen custom color, or `null` when using the default.
  final Color? selectedColor;

  /// Preview color shown for the "Default" swatch (e.g. macOS System Accent or
  /// the current App Accent).
  final Color defaultColor;

  /// Tooltip / label for the default swatch (e.g. `'System'` or `'App Default'`).
  final String defaultLabel;

  final ValueChanged<Color?> onChanged;

  bool _isSameColor(Color a, Color b) => colorToHex(a) == colorToHex(b);

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final selectedHex =
        selectedColor == null ? null : colorToHex(selectedColor!);
    final isPresetMatch = selectedColor != null &&
        kAccentSwatches.any((s) => _isSameColor(s.color, selectedColor!));
    final isCustomColor = selectedColor != null && !isPresetMatch;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Default / Follow System swatch
        Tooltip(
          message: defaultLabel,
          child: _HoverPill(
            selected: selectedColor == null,
            activeColor: defaultColor,
            onTap: () => onChanged(null),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: defaultColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  defaultLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selectedColor == null
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: selectedColor == null ? defaultColor : apple.label,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Preset circular swatches
        for (final swatch in kAccentSwatches)
          _ColorDot(
            color: swatch.color,
            tooltip: swatch.name,
            selected: selectedHex == colorToHex(swatch.color),
            onTap: () => onChanged(swatch.color),
          ),
        // Custom color button (shows active custom color when chosen)
        Tooltip(
          message: 'Pick any custom color',
          child: _HoverPill(
            selected: isCustomColor,
            activeColor: isCustomColor ? selectedColor! : apple.accent,
            onTap: () async {
              final picked = await showCustomColorPickerDialog(
                context,
                initialColor: selectedColor ?? defaultColor,
              );
              if (picked != null) {
                onChanged(picked);
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCustomColor ? selectedColor : null,
                    gradient: isCustomColor
                        ? null
                        : const SweepGradient(
                            colors: [
                              Color(0xFFFF3B30),
                              Color(0xFFFF9500),
                              Color(0xFF34C759),
                              Color(0xFF007AFF),
                              Color(0xFFAF52DE),
                              Color(0xFFFF3B30),
                            ],
                          ),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  isCustomColor ? colorToHex(selectedColor!) : 'Custom…',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                        isCustomColor ? FontWeight.w600 : FontWeight.w500,
                    color: isCustomColor ? selectedColor : apple.label,
                    fontFeatures: isCustomColor
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HoverPill extends StatefulWidget {
  const _HoverPill({
    required this.selected,
    required this.activeColor,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_HoverPill> createState() => _HoverPillState();
}

class _HoverPillState extends State<_HoverPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final baseFill = widget.selected
        ? widget.activeColor.withValues(alpha: 0.14)
        : apple.controlFill;
    final fill = _hovered
        ? Color.alphaBlend(apple.hoverFill, baseFill)
        : baseFill;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: widget.selected
                  ? widget.activeColor
                  : _hovered
                      ? apple.secondaryLabel.withValues(alpha: 0.35)
                      : apple.controlBorder,
              width: widget.selected ? 1.5 : 0.8,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _ColorDot extends StatefulWidget {
  const _ColorDot({
    required this.color,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ColorDot> createState() => _ColorDotState();
}

class _ColorDotState extends State<_ColorDot> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _hovered ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOutCubic,
              width: 24,
              height: 24,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.selected
                      ? apple.label
                      : _hovered
                          ? apple.label.withValues(alpha: 0.45)
                          : Colors.transparent,
                  width: 1.6,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.12),
                    width: 0.6,
                  ),
                ),
                child: widget.selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 12,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Zero-dependency HSL + Hex custom color picker dialog.
Future<Color?> showCustomColorPickerDialog(
  BuildContext context, {
  required Color initialColor,
}) {
  return showDialog<Color>(
    context: context,
    builder: (ctx) => _CustomColorPickerDialog(initialColor: initialColor),
  );
}

class _CustomColorPickerDialog extends StatefulWidget {
  const _CustomColorPickerDialog({required this.initialColor});

  final Color initialColor;

  @override
  State<_CustomColorPickerDialog> createState() =>
      _CustomColorPickerDialogState();
}

class _CustomColorPickerDialogState extends State<_CustomColorPickerDialog> {
  late HSLColor _hsl;
  late TextEditingController _hexController;

  @override
  void initState() {
    super.initState();
    _hsl = HSLColor.fromColor(widget.initialColor);
    _hexController = TextEditingController(text: colorToHex(_hsl.toColor()));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  void _updateHsl(HSLColor next) {
    setState(() {
      _hsl = next;
      final hex = colorToHex(next.toColor());
      if (_hexController.text.toUpperCase() != hex) {
        _hexController.text = hex;
      }
    });
  }

  void _onHexChanged(String value) {
    final parsed = colorFromHex(value);
    if (parsed != null) {
      setState(() => _hsl = HSLColor.fromColor(parsed));
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsl.toColor();
    final apple = AppleColors.of(context);

    return AlertDialog(
      title: const Text('Custom Accent Color'),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live swatch preview + hex code field
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _hexController,
                    onChanged: _onHexChanged,
                    decoration: const InputDecoration(
                      labelText: 'Hex Color',
                      hintText: '#007AFF',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Hue slider with rainbow track
            _SliderLabel(
              label: 'Hue',
              valueText: '${_hsl.hue.round()}°',
              color: apple.secondaryLabel,
            ),
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFF0000),
                        Color(0xFFFFFF00),
                        Color(0xFF00FF00),
                        Color(0xFF00FFFF),
                        Color(0xFF0000FF),
                        Color(0xFFFF00FF),
                        Color(0xFFFF0000),
                      ],
                    ),
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    thumbColor: Colors.white,
                  ),
                  child: Slider(
                    value: _hsl.hue,
                    min: 0,
                    max: 360,
                    onChanged: (v) => _updateHsl(_hsl.withHue(v)),
                  ),
                ),
              ],
            ),

            // Saturation slider
            _SliderLabel(
              label: 'Saturation',
              valueText: '${(_hsl.saturation * 100).round()}%',
              color: apple.secondaryLabel,
            ),
            Slider(
              value: _hsl.saturation,
              min: 0,
              max: 1,
              activeColor: color,
              onChanged: (v) => _updateHsl(_hsl.withSaturation(v)),
            ),

            // Lightness slider
            _SliderLabel(
              label: 'Lightness',
              valueText: '${(_hsl.lightness * 100).round()}%',
              color: apple.secondaryLabel,
            ),
            Slider(
              value: _hsl.lightness,
              min: 0.15,
              max: 0.85,
              activeColor: color,
              onChanged: (v) => _updateHsl(_hsl.withLightness(v)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(color),
          child: const Text('Apply Color'),
        ),
      ],
    );
  }
}

class _SliderLabel extends StatelessWidget {
  const _SliderLabel({
    required this.label,
    required this.valueText,
    required this.color,
  });

  final String label;
  final String valueText;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: color)),
        Text(
          valueText,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
