import 'package:material_ui/material_ui.dart';

import '../../domain/models/mileage_stats.dart';

class AppTheme {
  const AppTheme._();

  static const Color seedColor = Color(0xFF0F766E); // Deep Cycling Teal
  static const Color pelotonDeep = Color(0xFF0A2E30);
  static const Color healthyColor = Color(0xFF16A34A);
  static const Color dueSoonColor = Color(0xFFF59E0B);
  static const Color overdueColor = Color(0xFFEF4444);
  static const Color stravaOrange = Color(0xFFFC4C02);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      surface: const Color(0xFFF5F8F9),
    );
    return _buildTheme(scheme);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );
    return _buildTheme(scheme);
  }

  static ThemeData _buildTheme(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF0B1116) : const Color(0xFFF1F5F6),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? const Color(0xFF131C24) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFF0F766E).withValues(alpha: 0.10),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.045)
            : const Color(0xFF0F766E).withValues(alpha: 0.035),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? const Color(0xFF0F171E) : Colors.white,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
        selectedLabelTextStyle: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.08),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
