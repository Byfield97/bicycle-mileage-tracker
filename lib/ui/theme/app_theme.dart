import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/mileage_stats.dart';

/// Apple-style semantic colors (labels, fills, separators, grouped
/// backgrounds) exposed as a [ThemeExtension] so every screen can use the
/// same native palette in light and dark mode.
@immutable
class AppleColors extends ThemeExtension<AppleColors> {
  const AppleColors({
    required this.windowBackground,
    required this.contentBackground,
    required this.groupedBackground,
    required this.groupFill,
    required this.groupBorder,
    required this.sidebarFallback,
    required this.sidebarSelection,
    required this.hoverFill,
    required this.pressedFill,
    required this.separator,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.controlFill,
    required this.controlBorder,
    required this.fieldFill,
    required this.accent,
  });

  /// Window / toolbar background behind content.
  final Color windowBackground;

  /// Primary content area background (right of the sidebar).
  final Color contentBackground;

  /// Background behind inset grouped sections (Settings style).
  final Color groupedBackground;

  /// Fill of an inset grouped section / card.
  final Color groupFill;

  /// Hairline border around grouped sections (macOS only; transparent on iOS).
  final Color groupBorder;

  /// Sidebar color when native vibrancy isn't available (iPad, tests).
  final Color sidebarFallback;

  /// Selected sidebar row fill.
  final Color sidebarSelection;

  /// Subtle translucent hover tint for selectable items (preserves text contrast
  /// in both light and dark mode).
  final Color hoverFill;

  /// Slightly stronger pressed/active tint for selectable items.
  final Color pressedFill;
  final Color separator;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;

  /// Push button / segmented control track fill.
  final Color controlFill;
  final Color controlBorder;

  /// Text field background.
  final Color fieldFill;
  final Color accent;

  static AppleColors of(BuildContext context) =>
      Theme.of(context).extension<AppleColors>() ??
      AppleColors.resolve(
        brightness: Theme.of(context).brightness,
        accent: Theme.of(context).colorScheme.primary,
        macStyle: AppTheme.isMacStyle(Theme.of(context).platform),
      );

  factory AppleColors.resolve({
    required Brightness brightness,
    required Color accent,
    required bool macStyle,
  }) {
    final dark = brightness == Brightness.dark;
    if (macStyle) {
      return AppleColors(
        windowBackground: dark ? const Color(0xFF282828) : const Color(0xFFF6F6F6),
        contentBackground: dark ? const Color(0xFF1E1E1E) : const Color(0xFFFFFFFF),
        groupedBackground: dark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F7),
        groupFill: dark ? const Color(0xFF2A2A2A) : const Color(0xFFFFFFFF),
        groupBorder: dark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.black.withValues(alpha: 0.07),
        sidebarFallback: dark ? const Color(0xFF262626) : const Color(0xFFEBEBEB),
        sidebarSelection: dark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.black.withValues(alpha: 0.12),
        hoverFill: dark
            ? Colors.white.withValues(alpha: 0.105)
            : Colors.black.withValues(alpha: 0.095),
        pressedFill: dark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.black.withValues(alpha: 0.145),
        separator: dark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.09),
        label: dark
            ? Colors.white.withValues(alpha: 0.88)
            : Colors.black.withValues(alpha: 0.86),
        secondaryLabel: dark
            ? Colors.white.withValues(alpha: 0.55)
            : Colors.black.withValues(alpha: 0.50),
        tertiaryLabel: dark
            ? Colors.white.withValues(alpha: 0.28)
            : Colors.black.withValues(alpha: 0.26),
        controlFill: dark
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFFFFFFFF),
        controlBorder: dark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.14),
        fieldFill: dark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFFFFFFF),
        accent: accent,
      );
    }

    // iOS
    return AppleColors(
      windowBackground: dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
      contentBackground: dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
      groupedBackground: dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
      groupFill: dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF),
      groupBorder: Colors.transparent,
      sidebarFallback: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
      sidebarSelection: dark
          ? Colors.white.withValues(alpha: 0.15)
          : Colors.black.withValues(alpha: 0.12),
      hoverFill: dark
          ? Colors.white.withValues(alpha: 0.11)
          : Colors.black.withValues(alpha: 0.095),
      pressedFill: dark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.black.withValues(alpha: 0.145),
      separator: dark
          ? const Color(0xFF545458).withValues(alpha: 0.60)
          : const Color(0xFF3C3C43).withValues(alpha: 0.22),
      label: dark ? Colors.white : Colors.black,
      secondaryLabel: dark
          ? const Color(0xFFEBEBF5).withValues(alpha: 0.60)
          : const Color(0xFF3C3C43).withValues(alpha: 0.60),
      tertiaryLabel: dark
          ? const Color(0xFFEBEBF5).withValues(alpha: 0.30)
          : const Color(0xFF3C3C43).withValues(alpha: 0.30),
      controlFill: dark
          ? const Color(0xFF767680).withValues(alpha: 0.24)
          : const Color(0xFF767680).withValues(alpha: 0.12),
      controlBorder: Colors.transparent,
      fieldFill: dark
          ? const Color(0xFF767680).withValues(alpha: 0.24)
          : const Color(0xFF767680).withValues(alpha: 0.12),
      accent: accent,
    );
  }

  @override
  AppleColors copyWith({Color? accent}) => AppleColors(
        windowBackground: windowBackground,
        contentBackground: contentBackground,
        groupedBackground: groupedBackground,
        groupFill: groupFill,
        groupBorder: groupBorder,
        sidebarFallback: sidebarFallback,
        sidebarSelection: sidebarSelection,
        hoverFill: hoverFill,
        pressedFill: pressedFill,
        separator: separator,
        label: label,
        secondaryLabel: secondaryLabel,
        tertiaryLabel: tertiaryLabel,
        controlFill: controlFill,
        controlBorder: controlBorder,
        fieldFill: fieldFill,
        accent: accent ?? this.accent,
      );

  @override
  AppleColors lerp(ThemeExtension<AppleColors>? other, double t) {
    if (other is! AppleColors) return this;
    return AppleColors(
      windowBackground: Color.lerp(windowBackground, other.windowBackground, t)!,
      contentBackground:
          Color.lerp(contentBackground, other.contentBackground, t)!,
      groupedBackground:
          Color.lerp(groupedBackground, other.groupedBackground, t)!,
      groupFill: Color.lerp(groupFill, other.groupFill, t)!,
      groupBorder: Color.lerp(groupBorder, other.groupBorder, t)!,
      sidebarFallback: Color.lerp(sidebarFallback, other.sidebarFallback, t)!,
      sidebarSelection:
          Color.lerp(sidebarSelection, other.sidebarSelection, t)!,
      hoverFill: Color.lerp(hoverFill, other.hoverFill, t)!,
      pressedFill: Color.lerp(pressedFill, other.pressedFill, t)!,
      separator: Color.lerp(separator, other.separator, t)!,
      label: Color.lerp(label, other.label, t)!,
      secondaryLabel: Color.lerp(secondaryLabel, other.secondaryLabel, t)!,
      tertiaryLabel: Color.lerp(tertiaryLabel, other.tertiaryLabel, t)!,
      controlFill: Color.lerp(controlFill, other.controlFill, t)!,
      controlBorder: Color.lerp(controlBorder, other.controlBorder, t)!,
      fieldFill: Color.lerp(fieldFill, other.fieldFill, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  /// Default accent when the OS doesn't report one (Apple system blue).
  static const Color systemBlue = Color(0xFF007AFF);

  /// Kept for backwards compatibility with older call sites.
  static const Color seedColor = systemBlue;

  // Apple system status colors (light-mode variants; readable on both).
  static const Color healthyColor = Color(0xFF34C759);
  static const Color dueSoonColor = Color(0xFFFF9500);
  static const Color overdueColor = Color(0xFFFF3B30);

  /// Strava brand orange — only used where it means "Strava".
  static const Color stravaOrange = Color(0xFFFC4C02);

  /// Ride with GPS brand-adjacent green.
  static const Color rwgpsGreen = Color(0xFF10B981);

  static bool isMacStyle(TargetPlatform platform) =>
      platform == TargetPlatform.macOS ||
      platform == TargetPlatform.windows ||
      platform == TargetPlatform.linux;

  /// Whether native macOS window vibrancy sits behind the Flutter surface.
  static bool get hasNativeVibrancy =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static ThemeData light({Color accent = systemBlue, TargetPlatform? platform}) =>
      _build(Brightness.light, accent, platform ?? defaultTargetPlatform);

  static ThemeData dark({Color accent = systemBlue, TargetPlatform? platform}) =>
      _build(Brightness.dark, accent, platform ?? defaultTargetPlatform);

  static TextTheme _macTextTheme() => const TextTheme(
        // Large Title / big numbers
        displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        displayMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        displaySmall: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.3),
        headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.3),
        // Title 1 / Title 2
        headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        headlineSmall: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.1),
        // Title 3 / Headline
        titleLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0),
        titleMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0),
        titleSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 0),
        // Body / Callout / Subheadline
        bodyLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.3),
        bodyMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.3),
        bodySmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.3),
        labelLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 0),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0),
        labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: 0),
      );

  static TextTheme _iosTextTheme() => const TextTheme(
        displayLarge: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        displayMedium: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        displaySmall: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        // Large Title / Title 1 / Title 2
        headlineLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.3),
        headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        // Title 3 / Headline / Subheadline (semibold)
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.2),
        titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2),
        titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.1),
        // Body / Subheadline / Footnote
        bodyLarge: TextStyle(fontSize: 17, fontWeight: FontWeight.w400, letterSpacing: -0.2, height: 1.3),
        bodyMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, letterSpacing: -0.1, height: 1.3),
        bodySmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.3),
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.1),
        labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 0),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.1),
      );

  static ThemeData _build(
    Brightness brightness,
    Color accent,
    TargetPlatform platform,
  ) {
    final mac = isMacStyle(platform);
    final dark = brightness == Brightness.dark;
    final apple = AppleColors.resolve(
      brightness: brightness,
      accent: accent,
      macStyle: mac,
    );

    final systemRed = dark ? const Color(0xFFFF453A) : overdueColor;
    final base = ColorScheme.fromSeed(seedColor: accent, brightness: brightness);
    final scheme = base.copyWith(
      primary: accent,
      onPrimary: Colors.white,
      primaryContainer: Color.alphaBlend(
        accent.withValues(alpha: dark ? 0.24 : 0.14),
        apple.groupFill,
      ),
      onPrimaryContainer: accent,
      secondary: accent,
      onSecondary: Colors.white,
      secondaryContainer: apple.controlFill,
      onSecondaryContainer: apple.label,
      tertiary: stravaOrange,
      error: systemRed,
      onError: Colors.white,
      surface: apple.contentBackground,
      onSurface: apple.label,
      onSurfaceVariant: apple.secondaryLabel,
      surfaceContainerLowest: apple.contentBackground,
      surfaceContainerLow: apple.groupFill,
      surfaceContainer: apple.groupFill,
      surfaceContainerHigh: Color.alphaBlend(apple.controlFill, apple.groupFill),
      surfaceContainerHighest:
          Color.alphaBlend(apple.controlFill, apple.groupedBackground),
      outline: dark
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.black.withValues(alpha: 0.20),
      outlineVariant: apple.separator,
      shadow: Colors.black,
      inverseSurface: dark ? const Color(0xFFE5E5EA) : const Color(0xFF2C2C2E),
      onInverseSurface: dark ? Colors.black : Colors.white,
      inversePrimary: accent,
      surfaceTint: Colors.transparent,
    );

    final buttonRadius = BorderRadius.circular(mac ? 6 : 12);
    final cardRadius = BorderRadius.circular(mac ? 10 : 12);
    final controlHeight = mac ? 28.0 : 44.0;
    final buttonPadding = EdgeInsets.symmetric(horizontal: mac ? 12 : 18);
    final buttonText = TextStyle(
      fontSize: mac ? 13 : 15,
      fontWeight: mac ? FontWeight.w500 : FontWeight.w600,
      letterSpacing: mac ? 0 : -0.1,
    );

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(mac ? 6 : 10),
      borderSide: mac
          ? BorderSide(color: apple.controlBorder, width: 0.8)
          : BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: platform,
      colorScheme: scheme,
      textTheme: mac ? _macTextTheme() : _iosTextTheme(),
      visualDensity: mac ? VisualDensity.compact : VisualDensity.standard,
      materialTapTargetSize:
          mac ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
      splashFactory: NoSplash.splashFactory,
      highlightColor: apple.pressedFill,
      hoverColor: apple.hoverFill,
      focusColor: Colors.transparent,
      scaffoldBackgroundColor: apple.contentBackground,
      canvasColor: apple.contentBackground,
      dividerColor: apple.separator,
      extensions: [apple],
      iconTheme: IconThemeData(color: apple.secondaryLabel, size: mac ? 16 : 22),
      appBarTheme: AppBarTheme(
        backgroundColor: apple.contentBackground,
        foregroundColor: apple.label,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: !mac,
        titleTextStyle: TextStyle(
          fontSize: mac ? 15 : 17,
          fontWeight: FontWeight.w600,
          color: apple.label,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: apple.groupFill,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: mac
              ? BorderSide(color: apple.groupBorder, width: 0.8)
              : BorderSide.none,
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, controlHeight)),
          padding: WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: buttonRadius),
          ),
          textStyle: WidgetStatePropertyAll(buttonText),
          elevation: const WidgetStatePropertyAll(0),
          visualDensity: mac ? VisualDensity.compact : null,
          tapTargetSize: mac ? MaterialTapTargetSize.shrinkWrap : null,
          iconSize: WidgetStatePropertyAll(mac ? 15 : 18),
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed)
                ? Colors.black.withValues(alpha: 0.18)
                : s.contains(WidgetState.hovered)
                    ? Colors.black.withValues(alpha: 0.10)
                    : null,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, controlHeight)),
          padding: WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: buttonRadius),
          ),
          textStyle: WidgetStatePropertyAll(buttonText),
          visualDensity: mac ? VisualDensity.compact : null,
          tapTargetSize: mac ? MaterialTapTargetSize.shrinkWrap : null,
          iconSize: WidgetStatePropertyAll(mac ? 15 : 18),
          backgroundColor: WidgetStatePropertyAll(apple.controlFill),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? apple.tertiaryLabel
                : (mac ? apple.label : accent),
          ),
          side: WidgetStatePropertyAll(
            mac
                ? BorderSide(color: apple.controlBorder, width: 0.8)
                : BorderSide.none,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed)
                ? apple.pressedFill
                : s.contains(WidgetState.hovered)
                    ? apple.hoverFill
                    : null,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, controlHeight)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: mac ? 8 : 12),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: buttonRadius),
          ),
          textStyle: WidgetStatePropertyAll(buttonText),
          visualDensity: mac ? VisualDensity.compact : null,
          tapTargetSize: mac ? MaterialTapTargetSize.shrinkWrap : null,
          iconSize: WidgetStatePropertyAll(mac ? 15 : 18),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? apple.tertiaryLabel
                : accent,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed)
                ? accent.withValues(alpha: dark ? 0.22 : 0.17)
                : s.contains(WidgetState.hovered)
                    ? accent.withValues(alpha: dark ? 0.15 : 0.115)
                    : null,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.square(mac ? 26 : 40)),
          padding: WidgetStatePropertyAll(EdgeInsets.all(mac ? 5 : 8)),
          iconSize: WidgetStatePropertyAll(mac ? 16 : 22),
          visualDensity: mac ? VisualDensity.compact : null,
          tapTargetSize: mac ? MaterialTapTargetSize.shrinkWrap : null,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? apple.tertiaryLabel
                : apple.secondaryLabel,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed)
                ? apple.pressedFill
                : s.contains(WidgetState.hovered)
                    ? apple.hoverFill
                    : null,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorSize: TabBarIndicatorSize.label,
        labelPadding: EdgeInsets.symmetric(horizontal: mac ? 12 : 16),
        splashBorderRadius: BorderRadius.circular(6),
        overlayColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed)
              ? apple.pressedFill
              : s.contains(WidgetState.hovered)
                  ? apple.hoverFill
                  : Colors.transparent,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        selectedIcon: const SizedBox.shrink(),
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, mac ? 26 : 32)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: mac ? 10 : 12),
          ),
          visualDensity: mac ? VisualDensity.compact : null,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: WidgetStatePropertyAll(
            TextStyle(
              fontSize: mac ? 12 : 13,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
            ),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(mac ? 6 : 9)),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: apple.controlBorder, width: 0.7),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (dark ? const Color(0xFF5A5A5E) : accent.withValues(alpha: 0.14))
                : (dark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.03)),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (dark ? Colors.white : accent)
                : apple.label,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? Colors.transparent
                : s.contains(WidgetState.pressed)
                    ? apple.pressedFill
                    : s.contains(WidgetState.hovered)
                        ? apple.hoverFill
                        : Colors.transparent,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: apple.fieldFill,
        hoverColor: apple.hoverFill,
        isDense: mac,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(
            color: accent.withValues(alpha: 0.75),
            width: mac ? 2.5 : 2,
          ),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: systemRed, width: 1),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: systemRed, width: 2),
        ),
        labelStyle: TextStyle(color: apple.secondaryLabel, fontSize: mac ? 13 : 15),
        floatingLabelStyle: TextStyle(color: apple.secondaryLabel),
        hintStyle: TextStyle(color: apple.tertiaryLabel),
        prefixIconColor: apple.secondaryLabel,
        suffixIconColor: apple.secondaryLabel,
        contentPadding: mac
            ? const EdgeInsets.symmetric(horizontal: 9, vertical: 9)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(apple.groupFill),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(mac ? 6 : 12)),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFF8F8F8),
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mac ? 6 : 12),
          side: BorderSide(color: apple.groupBorder),
        ),
        textStyle: TextStyle(fontSize: mac ? 13 : 17, color: apple.label),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            dark ? const Color(0xFF2C2C2E) : const Color(0xFFF8F8F8),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(mac ? 6 : 12)),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: mac,
        iconColor: apple.secondaryLabel,
        textColor: apple.label,
        contentPadding: EdgeInsets.symmetric(horizontal: mac ? 12 : 16),
        horizontalTitleGap: mac ? 10 : 14,
        minVerticalPadding: mac ? 6 : 10,
        titleTextStyle: TextStyle(
          fontSize: mac ? 13 : 17,
          fontWeight: FontWeight.w500,
          color: apple.label,
          letterSpacing: mac ? 0 : -0.2,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: mac ? 11 : 15,
          color: apple.secondaryLabel,
          letterSpacing: 0,
        ),
        selectedColor: accent,
        selectedTileColor: apple.sidebarSelection,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? accent : apple.controlFill,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? accent : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? accent : apple.secondaryLabel,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: apple.controlFill,
        circularTrackColor: Colors.transparent,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: apple.controlFill,
        thumbColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: apple.controlFill,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(mac ? 6 : 8)),
        labelStyle: TextStyle(fontSize: mac ? 12 : 14, color: apple.label),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: systemRed,
        textColor: Colors.white,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: apple.sidebarFallback,
        indicatorColor: apple.sidebarSelection,
        selectedIconTheme: IconThemeData(color: accent),
      ),
      dividerTheme: DividerThemeData(
        color: apple.separator,
        thickness: 0.6,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xFF2C2C2E) : const Color(0xFFF6F6F6),
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mac ? 12 : 14),
          side: mac
              ? BorderSide(color: apple.groupBorder, width: 0.8)
              : BorderSide.none,
        ),
        titleTextStyle: TextStyle(
          fontSize: mac ? 13 : 17,
          fontWeight: FontWeight.w700,
          color: apple.label,
        ),
        contentTextStyle: TextStyle(
          fontSize: mac ? 12 : 13,
          color: apple.label,
          height: 1.35,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: apple.groupedBackground,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(
          color: scheme.onInverseSurface,
          fontSize: mac ? 13 : 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 4,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 600),
        textStyle: TextStyle(fontSize: 11, color: apple.label),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF3A3A3C) : const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: apple.separator),
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(6),
        thumbColor: WidgetStatePropertyAll(
          apple.label.withValues(alpha: 0.28),
        ),
      ),
    );
  }

  static Color statusColor(MaintenanceStatus status, ColorScheme scheme) {
    switch (status) {
      case MaintenanceStatus.overdue:
        return overdueColor;
      case MaintenanceStatus.dueSoon:
        return dueSoonColor;
      case MaintenanceStatus.healthy:
        return healthyColor;
      case MaintenanceStatus.untracked:
        return scheme.outline;
    }
  }

  static String statusLabel(MaintenanceStatus status) {
    switch (status) {
      case MaintenanceStatus.overdue:
        return 'Service Overdue';
      case MaintenanceStatus.dueSoon:
        return 'Due Soon';
      case MaintenanceStatus.healthy:
        return 'Healthy';
      case MaintenanceStatus.untracked:
        return 'No Interval';
    }
  }
}

const TextStyle kTabularFigures = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
);
