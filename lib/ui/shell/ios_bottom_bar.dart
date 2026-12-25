import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import '../widgets/bike_dialogs.dart';
import '../widgets/component_dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/ride_dialogs.dart';

/// iOS 26/27-inspired floating Liquid Glass dock with an animated sliding
/// refractive tab lens and a detached Strava-coral Liquid Glass `+` orb.
class IOSWorkshopBottomBar extends ConsumerWidget {
  const IOSWorkshopBottomBar({
    super.key,
    required this.selectedNavIndex,
    required this.alertCount,
    required this.overdueCount,
    required this.onSelectNavIndex,
  });

  final int selectedNavIndex;
  final int alertCount;
  final int overdueCount;
  final ValueChanged<int> onSelectNavIndex;

  int get _activeTabSlot {
    switch (selectedNavIndex) {
      case 0:
        return 0;
      case 1:
        return 1;
      case 2:
        return 2;
      default:
        return 3; // Settings & CSV Import highlight Settings slot
    }
  }

  Future<void> _openQuickActionSheet(BuildContext context, WidgetRef ref) async {
    AppHaptics.medium();
    final bikes = ref.read(bikesStreamProvider).value ?? const [];
    final activeComps = (ref.read(componentsStreamProvider).value ?? const [])
        .where((c) => c.retiredAt == null)
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetCtx) {
        final scheme = Theme.of(sheetCtx).colorScheme;
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: LiquidGlassSurface(
            borderRadius: BorderRadius.circular(30),
            blurSigma: 30,
            tintColor: isDark ? const Color(0xFF0D1B22) : Colors.white,
            tintOpacity: isDark ? 0.78 : 0.86,
            elevated: true,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: isDark ? 0.34 : 0.0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: isDark
                        ? null
                        : DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: AppTheme.stravaOrange,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'QUICK WORKSHOP ACTION',
                      style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? const Color(0xFF5EEAD4)
                                : scheme.primary,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionGlassTile(
                        icon: Icons.directions_bike_rounded,
                        color: AppTheme.stravaOrange,
                        title: 'Log Ride',
                        subtitle:
                            bikes.isEmpty ? 'Add a bike first' : 'Manual distance',
                        enabled: bikes.isNotEmpty,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          showRideEditorDialog(context, ref);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionGlassTile(
                        icon: Icons.build_rounded,
                        color: AppTheme.healthyColor,
                        title: 'Log Service',
                        subtitle: activeComps.isEmpty
                            ? 'No parts yet'
                            : '${activeComps.length} active parts',
                        enabled: activeComps.isNotEmpty,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          showQuickLogServicePickerSheet(context, ref);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionGlassTile(
                        icon: Icons.pedal_bike_rounded,
                        color: const Color(0xFF14B8A6),
                        title: 'Add Bicycle',
                        subtitle: 'Specs & BikeBar icon',
                        enabled: true,
                        onTap: () async {
                          Navigator.of(sheetCtx).pop();
                          final id = await showBikeEditorDialog(context, ref);
                          if (id != null) {
                            ref
                                .read(selectedBikeIdProvider.notifier)
                                .select(id);
                            onSelectNavIndex(1);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionGlassTile(
                        icon: Icons.file_upload_outlined,
                        color: const Color(0xFF38BDF8),
                        title: 'Import CSV',
                        subtitle: 'Strava via Files',
                        enabled: true,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          onSelectNavIndex(3);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeSlot = _activeTabSlot;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Row(
          children: [
            // Main Floating Liquid Glass Tab Capsule
            Expanded(
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(32),
                blurSigma: 28,
                tintColor: isDark
                    ? const Color(0xFF0D1E26)
                    : const Color(0xFFF6FAFA),
                tintOpacity: isDark ? 0.62 : 0.76,
                elevated: true,
                padding: const EdgeInsets.all(4.5),
                child: SizedBox(
                  height: 54,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slotW = constraints.maxWidth / 4;
                      return Stack(
                        children: [
                          // Sliding Liquid Glass active lens pill
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            left: slotW * activeSlot,
                            top: 0,
                            bottom: 0,
                            width: slotW,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: isDark
                                      ? [
                                          const Color(0xFF2DD4BF)
                                              .withValues(alpha: 0.24),
                                          const Color(0xFF0F766E)
                                              .withValues(alpha: 0.16),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.94),
                                          const Color(0xFFCCFBF1)
                                              .withValues(alpha: 0.65),
                                        ],
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF5EEAD4)
                                          .withValues(alpha: 0.36)
                                      : const Color(0xFF0F766E)
                                          .withValues(alpha: 0.20),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _GlassTabBarItem(
                                  label: 'Dashboard',
                                  icon: Icons.speed_outlined,
                                  activeIcon: Icons.speed_rounded,
                                  selected: activeSlot == 0,
                                  badgeCount: alertCount,
                                  badgeColor: overdueCount > 0
                                      ? AppTheme.overdueColor
                                      : AppTheme.dueSoonColor,
                                  onTap: () {
                                    AppHaptics.selection();
                                    onSelectNavIndex(0);
                                  },
                                ),
                              ),
                              Expanded(
                                child: _GlassTabBarItem(
                                  label: 'Bicycles',
                                  icon: Icons.pedal_bike_outlined,
                                  activeIcon: Icons.pedal_bike_rounded,
                                  selected: activeSlot == 1,
                                  onTap: () {
                                    AppHaptics.selection();
                                    onSelectNavIndex(1);
                                  },
                                ),
                              ),
                              Expanded(
                                child: _GlassTabBarItem(
                                  label: 'Rides',
                                  icon: Icons.route_outlined,
                                  activeIcon: Icons.route_rounded,
                                  selected: activeSlot == 2,
                                  onTap: () {
                                    AppHaptics.selection();
                                    onSelectNavIndex(2);
                                  },
                                ),
                              ),
                              Expanded(
                                child: _GlassTabBarItem(
                                  label: 'Settings',
                                  icon: Icons.tune_outlined,
                                  activeIcon: Icons.tune_rounded,
                                  selected: activeSlot == 3,
                                  onTap: () {
                                    AppHaptics.selection();
                                    onSelectNavIndex(4);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Detached Liquid Glass Strava-Coral '+' Orb
            Semantics(
              button: true,
              label: 'Quick Action',
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(31),
                blurSigma: 24,
                tintColor: AppTheme.stravaOrange,
                tintOpacity: 0.84,
                rimOpacity: 0.55,
                elevated: true,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _openQuickActionSheet(context, ref),
                  child: const SizedBox(
                    width: 60,
                    height: 60,
                    child: Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassTabBarItem extends StatelessWidget {
  const _GlassTabBarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeColor,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? const Color(0xFF5EEAD4) : scheme.primary;
    final inactiveColor = scheme.onSurfaceVariant;

    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Badge(
            isLabelVisible: badgeCount > 0,
            backgroundColor: badgeColor ?? AppTheme.overdueColor,
            label: Text('$badgeCount'),
            child: Icon(
              selected ? activeIcon : icon,
              size: 21,
              color: selected ? activeColor : inactiveColor,
            ),
          ),
          const SizedBox(height: 2.5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? activeColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionGlassTile extends StatelessWidget {
  const _QuickActionGlassTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: enabled ? 1.0 : 0.42,
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(20),
        blurSigma: 14,
        tintColor: isDark ? const Color(0xFF152730) : Colors.white,
        tintOpacity: isDark ? 0.56 : 0.72,
        rimOpacity: isDark ? 0.22 : 0.65,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.35)),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
