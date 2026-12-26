import 'package:material_ui/material_ui.dart';

import '../../domain/models/distance_unit.dart';
import '../../domain/models/mileage_stats.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';

class MaintenanceStatusPill extends StatelessWidget {
  const MaintenanceStatusPill({
    super.key,
    required this.status,
    this.isRetired = false,
  });

  final MaintenanceStatus status;
  final bool isRetired;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isRetired
        ? scheme.outline
        : AppTheme.statusColor(status, scheme);
    final label = isRetired ? 'Retired' : AppTheme.statusLabel(status);
    final icon = isRetired
        ? Icons.inventory_2_outlined
        : switch (status) {
            MaintenanceStatus.overdue => Icons.warning_amber_rounded,
            MaintenanceStatus.dueSoon => Icons.schedule_rounded,
            MaintenanceStatus.healthy => Icons.check_circle_outline_rounded,
            MaintenanceStatus.untracked => Icons.horizontal_rule_rounded,
          };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class WearProgressBar extends StatelessWidget {
  const WearProgressBar({
    super.key,
    required this.stats,
    required this.unit,
  });

  final ComponentMileageStats stats;
  final DistanceUnit unit;

  @override
  Widget build(BuildContext context) {
    final interval = stats.serviceIntervalMeters;
    if (interval == null || interval <= 0) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;
    final fraction = (stats.wearFraction ?? 0.0).clamp(0.0, 1.0);
    final percent = ((stats.wearFraction ?? 0.0) * 100).round();
    final color = AppTheme.statusColor(stats.status, scheme);
    final remaining = stats.remainingMetersBeforeService ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'Since service: ${unit.format(stats.distanceSinceServiceMeters)} / ${unit.format(interval, decimals: 0)}',
              style: Theme.of(context).textTheme.bodySmall?.merge(kTabularFigures),
            ),
            Text(
              remaining >= 0
                  ? '$percent% (${unit.format(remaining, decimals: 0)} left)'
                  : '$percent% (${unit.format(-remaining, decimals: 0)} over)',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 7,
            backgroundColor: scheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class KpiStatCard extends StatelessWidget {
  const KpiStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.accentColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final apple = AppleColors.of(context);
    final color = accentColor ?? apple.accent;
    final compact = AdaptiveLayout.isCompact(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 13 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(compact ? 5.5 : 6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(icon, size: compact ? 15 : 15, color: color),
                  ),
                  SizedBox(width: compact ? 8 : 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: apple.secondaryLabel,
                            fontWeight: FontWeight.w500,
                            fontSize: compact ? 12 : 12,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 8 : 10),
              Text(
                value,
                style: (compact
                        ? Theme.of(context).textTheme.titleLarge
                        : Theme.of(context).textTheme.headlineMedium)
                    ?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: apple.label,
                    )
                    .merge(kTabularFigures),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.primaryAction,
    this.secondaryAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? primaryAction;
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 32, color: scheme.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                if (primaryAction != null || secondaryAction != null) ...[
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      ?primaryAction,
                      ?secondaryAction,
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
