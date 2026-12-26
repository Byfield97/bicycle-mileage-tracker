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
        final apple = AppleColors.of(sheetCtx);
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: LiquidGlassSurface(
            borderRadius: BorderRadius.circular(28),
            blurSigma: 28,
            tintColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
            tintOpacity: isDark ? 0.86 : 0.90,
            elevated: true,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: apple.tertiaryLabel,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: apple.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'QUICK WORKSHOP ACTION',
                      style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w600,
                            color: apple.secondaryLabel,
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
                        color: apple.accent,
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
                        color: apple.accent,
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
                        color: AppTheme.stravaOrange,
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
    final apple = AppleColors.of(context);
    final activeSlot = _activeTabSlot;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Row(
          children: [
            // Main Floating Apple Frosted Tab Capsule
            Expanded(
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(32),
                blurSigma: 28,
                tintColor: isDark
                    ? const Color(0xFF1C1C1E)
                    : const Color(0xFFFAFAFC),
                tintOpacity: isDark ? 0.76 : 0.84,
                elevated: true,
                padding: const EdgeInsets.all(4.5),
                child: SizedBox(
                  height: 54,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slotW = constraints.maxWidth / 4;
                      return Stack(
                        children: [
                          // Sliding active pill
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
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : apple.accent.withValues(alpha: 0.12),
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
            // Detached Accent '+' Orb
            Semantics(
              button: true,
              label: 'Quick Action',
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(31),
                blurSigma: 24,
                tintColor: apple.accent,
                tintOpacity: 0.90,
                rimOpacity: 0.45,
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
    final apple = AppleColors.of(context);
    final activeColor = apple.accent;
    final inactiveColor = apple.secondaryLabel;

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
    final apple = AppleColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: enabled ? 1.0 : 0.42,
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(16),
        blurSigma: 14,
        tintColor: isDark ? const Color(0xFF2C2C2E) : Colors.white,
        tintOpacity: isDark ? 0.72 : 0.86,
        rimOpacity: isDark ? 0.16 : 0.55,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600, color: apple.label),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: apple.secondaryLabel),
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
