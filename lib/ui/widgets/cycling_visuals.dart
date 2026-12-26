import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/distance_unit.dart';
import '../../domain/models/mileage_stats.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';

/// Returns a cycling-specific icon for a bicycle type.
IconData iconForBikeType(String bikeType) {
  final lower = bikeType.toLowerCase();
  if (lower.contains('e-cargo') || lower.contains('e-bike')) {
    return Icons.electric_bike_rounded;
  }
  if (lower.contains('cargo')) {
    return Icons.local_shipping_outlined;
  }
  if (lower.contains('mountain') || lower.contains('gravel')) {
    return Icons.terrain_rounded;
  }
  if (lower.contains('trainer') || lower.contains('indoor')) {
    return Icons.fitness_center_rounded;
  }
  if (lower.contains('commuter') || lower.contains('hybrid')) {
    return Icons.commute_rounded;
  }
  return Icons.pedal_bike_rounded;
}

/// Returns a workshop-oriented icon tailored to each bicycle component category.
IconData iconForComponentCategory(String category) {
  final lower = category.toLowerCase();
  if (lower.contains('chain') || lower.contains('cassette')) {
    return Icons.link_rounded;
  }
  if (lower.contains('tire') ||
      lower.contains('wheel') ||
      lower.contains('sealant')) {
    return Icons.tire_repair_rounded;
  }
  if (lower.contains('brake') || lower.contains('rotor')) {
    return Icons.motion_photos_on_rounded;
  }
  if (lower.contains('fork') || lower.contains('shock')) {
    return Icons.compress_rounded;
  }
  if (lower.contains('bottom bracket') || lower.contains('headset')) {
    return Icons.donut_large_rounded;
  }
  if (lower.contains('cable') || lower.contains('housing')) {
    return Icons.cable_rounded;
  }
  if (lower.contains('bar') || lower.contains('grip')) {
    return Icons.pan_tool_alt_outlined;
  }
  if (lower.contains('saddle')) {
    return Icons.chair_alt_rounded;
  }
  if (lower.contains('pedal')) {
    return Icons.pedal_bike_outlined;
  }
  if (lower.contains('derailleur')) {
    return Icons.settings_rounded;
  }
  return Icons.build_circle_outlined;
}

/// Bespoke geometric bicycle frame CAD/blueprint artwork tailored to bike type
/// (Road/Gravel/Touring diamond frame, Cargo/E-Cargo front-loader long-john, or
/// Mountain trail geometry) rendered over a workshop technical grid.
class BicycleFrameBlueprint extends StatelessWidget {
  const BicycleFrameBlueprint({
    super.key,
    required this.bikeType,
    this.height = 132,
  });

  final String bikeType;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lower = bikeType.toLowerCase();
    final isCargo = lower.contains('cargo');
    final isElectric = lower.contains('e-');
    final isMtb = lower.contains('mountain');

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF0B2226), Color(0xFF0E1820)]
                : const [Color(0xFF0F4C49), Color(0xFF0B2A30)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _BikeBlueprintPainter(
                  isCargo: isCargo,
                  isElectric: isElectric,
                  isMtb: isMtb,
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      iconForBikeType(bikeType),
                      size: 12,
                      color: isElectric
                          ? const Color(0xFFFF8A5B)
                          : const Color(0xFF5EEAD4),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      bikeType.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BikeBlueprintPainter extends CustomPainter {
  _BikeBlueprintPainter({
    required this.isCargo,
    required this.isElectric,
    required this.isMtb,
  });

  final bool isCargo;
  final bool isElectric;
  final bool isMtb;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle technical CAD grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..strokeWidth = 0.8;
    const step = 18.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 2. Ground telemetry line
    final groundY = size.height * 0.84;
    canvas.drawLine(
      Offset(16, groundY),
      Offset(size.width - 16, groundY),
      Paint()
        ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.25)
        ..strokeWidth = 1.2,
    );

    final wheelPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final tireAccentPaint = Paint()
      ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5;
    final spokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 0.9;
    final framePaint = Paint()
      ..color = const Color(0xFF5EEAD4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final coralPaint = Paint()
      ..color = AppTheme.stravaOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.54;
    final wheelR = math.min(size.height * 0.26, 30.0);
    final wheelY = groundY - wheelR;

    void drawWheel(Offset c, double r) {
      canvas.drawCircle(c, r, tireAccentPaint);
      canvas.drawCircle(c, r, wheelPaint);
      canvas.drawCircle(c, 3.2, Paint()..color = AppTheme.stravaOrange);
      for (var i = 0; i < 8; i++) {
        final a = (math.pi * 2 * i) / 8;
        canvas.drawLine(
          c,
          Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a)),
          spokePaint,
        );
      }
    }

    if (isCargo) {
      // Long-john front-loader cargo bike silhouette
      final rear = Offset(cx - wheelR * 2.1, wheelY);
      final frontR = wheelR * 0.78;
      final front = Offset(cx + wheelR * 2.25, groundY - frontR);
      drawWheel(rear, wheelR);
      drawWheel(front, frontR);

      final bb = Offset(cx - wheelR * 0.85, wheelY + 3);
      final seatTop = Offset(cx - wheelR * 1.25, wheelY - wheelR * 1.15);
      final steerTop = Offset(cx - wheelR * 0.2, wheelY - wheelR * 1.05);
      final cargoFrontTop = Offset(cx + wheelR * 1.75, wheelY - wheelR * 0.65);
      final cargoFrontBottom = Offset(cx + wheelR * 1.55, wheelY + 3);

      // Rear triangle + step-through + cargo bay
      canvas.drawLine(rear, bb, framePaint);
      canvas.drawLine(rear, seatTop, framePaint);
      canvas.drawLine(bb, seatTop, framePaint);
      canvas.drawLine(bb, cargoFrontBottom, framePaint);
      canvas.drawLine(cargoFrontBottom, front, framePaint);
      canvas.drawLine(bb, steerTop, framePaint);

      // Front cargo box outline with subtle fill
      final boxPath = Path()
        ..moveTo(cx - wheelR * 0.15, wheelY + 1)
        ..lineTo(cx - wheelR * 0.05, wheelY - wheelR * 0.72)
        ..lineTo(cargoFrontTop.dx, cargoFrontTop.dy)
        ..lineTo(cargoFrontBottom.dx, cargoFrontBottom.dy)
        ..close();
      canvas.drawPath(
        boxPath,
        Paint()..color = AppTheme.stravaOrange.withValues(alpha: 0.18),
      );
      canvas.drawPath(boxPath, coralPaint);

      // Saddle & handlebar
      canvas.drawLine(
        Offset(seatTop.dx - 9, seatTop.dy - 4),
        Offset(seatTop.dx + 8, seatTop.dy - 4),
        coralPaint,
      );
      canvas.drawLine(
        steerTop,
        Offset(steerTop.dx - 8, steerTop.dy - 10),
        wheelPaint,
      );
    } else {
      // Road / Gravel / Mountain diamond frame silhouette
      final rear = Offset(cx - wheelR * 1.55, wheelY);
      final front = Offset(cx + wheelR * 1.55, wheelY);
      drawWheel(rear, wheelR);
      drawWheel(front, wheelR);

      final bb = Offset(cx - wheelR * 0.2, wheelY + 3);
      final seatCluster = Offset(
        cx - wheelR * 0.55,
        wheelY - (isMtb ? wheelR * 0.92 : wheelR * 1.15),
      );
      final headTop = Offset(
        cx + wheelR * 0.92,
        wheelY - (isMtb ? wheelR * 1.18 : wheelR * 1.16),
      );
      final headBottom = Offset(cx + wheelR * 1.05, wheelY - wheelR * 0.72);

      // Chainstay, seatstay, seat tube, down tube, top tube, fork
      canvas.drawLine(rear, bb, framePaint);
      canvas.drawLine(rear, seatCluster, framePaint);
      canvas.drawLine(bb, seatCluster, framePaint);
      canvas.drawLine(bb, headBottom, framePaint);
      canvas.drawLine(seatCluster, headTop, framePaint);
      canvas.drawLine(headTop, front, coralPaint);

      // Chainring accent at bottom bracket
      canvas.drawCircle(bb, 7.5, coralPaint);

      // Saddle
      final saddleY = seatCluster.dy - 10;
      canvas.drawLine(seatCluster, Offset(seatCluster.dx - 2, saddleY), wheelPaint);
      canvas.drawLine(
        Offset(seatCluster.dx - 11, saddleY),
        Offset(seatCluster.dx + 9, saddleY),
        coralPaint,
      );

      // Stem + Drop bars or MTB flat bar
      final stemEnd = Offset(headTop.dx + 12, headTop.dy - 5);
      canvas.drawLine(headTop, stemEnd, wheelPaint);
      if (isMtb) {
        canvas.drawLine(
          Offset(stemEnd.dx - 6, stemEnd.dy - 2),
          Offset(stemEnd.dx + 10, stemEnd.dy - 4),
          wheelPaint,
        );
      } else {
        final dropArc = Path()
          ..moveTo(stemEnd.dx, stemEnd.dy)
          ..quadraticBezierTo(
            stemEnd.dx + 13,
            stemEnd.dy + 2,
            stemEnd.dx + 10,
            stemEnd.dy + 13,
          )
          ..lineTo(stemEnd.dx + 2, stemEnd.dy + 15);
        canvas.drawPath(dropArc, wheelPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BikeBlueprintPainter oldDelegate) {
    return oldDelegate.isCargo != isCargo ||
        oldDelegate.isElectric != isElectric ||
        oldDelegate.isMtb != isMtb;
  }
}

/// Interactive Annual & Lifetime Mileage breakdown card featuring a custom
/// painted vertical bar chart + per-year stats + overall lifetime summary.
class AnnualMileageBreakdownCard extends StatefulWidget {
  const AnnualMileageBreakdownCard({
    super.key,
    required this.title,
    required this.breakdown,
    required this.unit,
    this.onYearSelected,
    this.onViewYearRides,
    this.accentColor,
  });

  final String title;
  final LifetimeMileageBreakdown breakdown;
  final DistanceUnit unit;
  final ValueChanged<int>? onYearSelected;
  final ValueChanged<int>? onViewYearRides;
  final Color? accentColor;

  @override
  State<AnnualMileageBreakdownCard> createState() =>
      _AnnualMileageBreakdownCardState();
}

class _AnnualMileageBreakdownCardState
    extends State<AnnualMileageBreakdownCard> {
  int? _highlightedYear;
  int? _hoveredYear;

  @override
  Widget build(BuildContext context) {
    final breakdown = widget.breakdown;
    final unit = widget.unit;
    final scheme = Theme.of(context).colorScheme;
    final yearsChrono = breakdown.yearlyStats.reversed.toList();
    final peakYear = breakdown.peakYear;
    final activeYear = _highlightedYear ?? peakYear;

    YearlyMileageStat? activeStat;
    if (activeYear != null) {
      for (final y in breakdown.yearlyStats) {
        if (y.year == activeYear) {
          activeStat = y;
          break;
        }
      }
    }

    final isCompact = AdaptiveLayout.isCompact(context);
    final apple = AppleColors.of(context);
    final chartAccent = widget.accentColor ?? apple.accent;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Clean native section header
          Container(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 16 : 18,
              isCompact ? 13 : 14,
              isCompact ? 16 : 18,
              isCompact ? 13 : 14,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: apple.separator, width: 0.6),
              ),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 16,
                          color: chartAccent,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: apple.secondaryLabel,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Overall Lifetime: ${unit.format(breakdown.lifetimeTotalMeters)}',
                      style: (isCompact
                              ? Theme.of(context).textTheme.titleMedium
                              : Theme.of(context).textTheme.headlineSmall)
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: apple.label,
                          )
                          .merge(kTabularFigures),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _MiniTag(
                      label: 'LOGGED RIDES',
                      value: unit.format(breakdown.trackedRidesMeters),
                    ),
                    if (breakdown.baselineMeters > 0)
                      _MiniTag(
                        label: 'BASELINE / PRE-LOG',
                        value: unit.format(breakdown.baselineMeters),
                      ),
                    _MiniTag(
                      label: 'LIFETIME CLIMB',
                      value: '↑ ${unit.formatElevation(breakdown.totalElevationMeters)}',
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (breakdown.yearlyStats.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                breakdown.baselineMeters > 0
                    ? 'Starting baseline of ${unit.format(breakdown.baselineMeters)} recorded. Import Strava rides or log manual rides to see year-by-year charts.'
                    : 'No dated rides recorded yet. Import Strava activities.csv or log rides to populate your annual breakdown.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            )
          else
            Padding(
              padding: EdgeInsets.all(isCompact ? 14 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Interactive bar chart across years
                  if (yearsChrono.isNotEmpty) ...[
                    SizedBox(
                      height: 158,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: yearsChrono.map((stat) {
                          final maxDist = breakdown.maxYearDistanceMeters;
                          final ratio = maxDist <= 0
                              ? 0.0
                              : (stat.distanceMeters / maxDist).clamp(0.06, 1.0);
                          final isSelected = stat.year == activeYear;
                          final isHovered = stat.year == _hoveredYear;
                          final isPeak = stat.year == peakYear;

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    unit.format(
                                      stat.distanceMeters,
                                      decimals: 0,
                                      includeUnit: false,
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontWeight: isSelected || isHovered
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isSelected || isHovered
                                              ? chartAccent
                                              : apple.secondaryLabel,
                                        )
                                        .merge(kTabularFigures),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 5),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: FractionallySizedBox(
                                        heightFactor: ratio,
                                        widthFactor: yearsChrono.length <= 3
                                            ? 0.42
                                            : 0.72,
                                        child: MouseRegion(
                                          cursor: SystemMouseCursors.click,
                                          onEnter: (_) => setState(() {
                                            _hoveredYear = stat.year;
                                            _highlightedYear = stat.year;
                                          }),
                                          onExit: (_) => setState(() {
                                            if (_hoveredYear == stat.year) {
                                              _hoveredYear = null;
                                            }
                                          }),
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              setState(
                                                () =>
                                                    _highlightedYear = stat.year,
                                              );
                                              widget.onYearSelected
                                                  ?.call(stat.year);
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    const BorderRadius.vertical(
                                                  top: Radius.circular(6),
                                                  bottom: Radius.circular(2),
                                                ),
                                                color: isSelected || isPeak
                                                    ? (isHovered
                                                        ? Color.alphaBlend(
                                                            Colors.white
                                                                .withValues(
                                                              alpha: 0.14,
                                                            ),
                                                            chartAccent,
                                                          )
                                                        : chartAccent)
                                                    : chartAccent.withValues(
                                                        alpha: isHovered
                                                            ? 0.56
                                                            : 0.32,
                                                      ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    onEnter: (_) => setState(() {
                                      _hoveredYear = stat.year;
                                      _highlightedYear = stat.year;
                                    }),
                                    onExit: (_) => setState(() {
                                      if (_hoveredYear == stat.year) {
                                        _hoveredYear = null;
                                      }
                                    }),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        setState(
                                          () => _highlightedYear = stat.year,
                                        );
                                        widget.onYearSelected?.call(stat.year);
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? chartAccent
                                                  .withValues(alpha: 0.14)
                                              : isHovered
                                                  ? apple.hoverFill
                                                  : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${stat.year}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium
                                              ?.copyWith(
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? chartAccent
                                                    : apple.secondaryLabel,
                                              )
                                              .merge(kTabularFigures),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (activeStat != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: apple.controlFill,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Wrap(
                          spacing: 18,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${activeStat.year} Season',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              unit.format(activeStat.distanceMeters),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: chartAccent,
                                    fontWeight: FontWeight.w700,
                                  )
                                  .merge(kTabularFigures),
                            ),
                            Text(
                              '${activeStat.rideCount} rides • Avg ${unit.format(activeStat.averageRideMeters)} • ↑ ${unit.formatElevation(activeStat.elevationGainMeters)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)
                                  .merge(kTabularFigures),
                            ),
                            if (widget.onViewYearRides != null)
                              TextButton(
                                onPressed: () =>
                                    widget.onViewYearRides!(activeStat!.year),
                                child: Text('View ${activeStat.year} Rides →'),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],

                  // Detailed Year-by-Year Rows + Lifetime Total
                  ...breakdown.yearlyStats.map((stat) {
                    final share = breakdown.lifetimeTotalMeters <= 0
                        ? 0.0
                        : (stat.distanceMeters / breakdown.lifetimeTotalMeters)
                            .clamp(0.0, 1.0);
                    final sharePct = (share * 100).round();
                    final isPeak = stat.year == peakYear;
                    return Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(8),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          setState(() => _highlightedYear = stat.year);
                          widget.onYearSelected?.call(stat.year);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 7,
                          ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 56,
                                  child: Text(
                                    '${stat.year}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w800)
                                        .merge(kTabularFigures),
                                  ),
                                ),
                                if (isPeak && breakdown.yearlyStats.length > 1)
                                  Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          chartAccent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      'PEAK',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: chartAccent,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    '${stat.rideCount} ride${stat.rideCount == 1 ? '' : 's'}  •  ↑ ${unit.formatElevation(stat.elevationGainMeters)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        )
                                        .merge(kTabularFigures),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  unit.format(stat.distanceMeters),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800)
                                      .merge(kTabularFigures),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 38,
                                  child: Text(
                                    '$sharePct%',
                                    textAlign: TextAlign.right,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        )
                                        .merge(kTabularFigures),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: breakdown.maxYearDistanceMeters <= 0
                                    ? 0
                                    : (stat.distanceMeters /
                                            breakdown.maxYearDistanceMeters)
                                        .clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: scheme.surfaceContainerHighest,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isPeak
                                      ? chartAccent
                                      : chartAccent.withValues(alpha: 0.45),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                  if (breakdown.baselineMeters > 0) ...[
                    const Divider(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.flag_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pre-logged / Starting Baseline',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                          Text(
                            unit.format(breakdown.baselineMeters),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)
                                .merge(kTabularFigures),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontWeight: FontWeight.w800)
                .merge(kTabularFigures),
          ),
        ],
      ),
    );
  }
}

/// Topographic contour-line painter for the Strava CSV upload bay.
class TopographicBackdropPainter extends CustomPainter {
  TopographicBackdropPainter({required this.lineColor});

  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (var i = 0; i < 6; i++) {
      final yBase = size.height * (0.18 + i * 0.14);
      final path = Path()..moveTo(0, yBase);
      for (double x = 0; x <= size.width; x += 40) {
        final wave = math.sin((x / size.width) * math.pi * 2.5 + i * 0.8) * 14;
        path.lineTo(x, yBase + wave);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant TopographicBackdropPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

/// Styled bike-type badge with cycling-specific iconography.
class BikeTypeBadge extends StatelessWidget {
  const BikeTypeBadge({
    super.key,
    required this.bikeType,
    this.accentColor,
  });

  final String bikeType;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final isElectric = bikeType.toLowerCase().contains('e-');
    final highlight = accentColor ?? (isElectric ? AppTheme.dueSoonColor : null);
    final iconColor = highlight ?? apple.secondaryLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight != null
            ? highlight.withValues(alpha: 0.12)
            : apple.controlFill,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: highlight != null
              ? highlight.withValues(alpha: 0.30)
              : apple.groupBorder,
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconForBikeType(bikeType), size: 12.5, color: iconColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              bikeType,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: highlight ?? apple.label,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean Apple-native odometer readout pill.
class OdometerBadge extends StatelessWidget {
  const OdometerBadge({
    super.key,
    required this.value,
    this.label,
    this.accentColor,
    this.compact = false,
  });

  final String value;
  final String? label;
  final Color? accentColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final effectiveAccent = accentColor ?? apple.accent;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: accentColor != null
            ? accentColor!.withValues(alpha: 0.08)
            : apple.controlFill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: accentColor != null
              ? accentColor!.withValues(alpha: 0.28)
              : apple.groupBorder,
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.speed_rounded,
            size: compact ? 14 : 16,
            color: effectiveAccent,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label != null)
                  Text(
                    label!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: apple.secondaryLabel,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                Text(
                  value,
                  style: (compact
                          ? Theme.of(context).textTheme.titleSmall
                          : Theme.of(context).textTheme.titleMedium)
                      ?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: apple.label,
                      )
                      .merge(kTabularFigures),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bespoke bicycle chainring + radial wear gauge drawn with [CustomPainter].
class ChainringWearGauge extends StatelessWidget {
  const ChainringWearGauge({
    super.key,
    required this.stats,
    this.size = 56,
  });

  final ComponentMileageStats stats;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasInterval =
        stats.serviceIntervalMeters != null && stats.serviceIntervalMeters! > 0;
    final fraction = hasInterval ? (stats.wearFraction ?? 0.0) : 0.0;
    final color = stats.isRetired
        ? scheme.outline
        : AppTheme.statusColor(stats.status, scheme);
    final percent = (fraction * 100).round();

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _ChainringGaugePainter(
              progress: fraction.clamp(0.0, 1.0),
              hasInterval: hasInterval && !stats.isRetired,
              activeColor: color,
              trackColor: scheme.outlineVariant.withValues(alpha: 0.45),
              teethColor: scheme.onSurfaceVariant.withValues(alpha: 0.30),
            ),
          ),
          if (hasInterval && !stats.isRetired)
            Text(
              '${percent.clamp(0, 999)}%',
              style: TextStyle(
                fontSize: size * 0.21,
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          else
            Icon(
              iconForComponentCategory(stats.component.category),
              size: size * 0.36,
              color: stats.isRetired ? scheme.outline : scheme.primary,
            ),
        ],
      ),
    );
  }
}

class _ChainringGaugePainter extends CustomPainter {
  _ChainringGaugePainter({
    required this.progress,
    required this.hasInterval,
    required this.activeColor,
    required this.trackColor,
    required this.teethColor,
  });

  final double progress;
  final bool hasInterval;
  final Color activeColor;
  final Color trackColor;
  final Color teethColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final teethRadius = outerRadius - 1.5;
    final ringRadius = outerRadius - 5.5;

    const toothCount = 16;
    final toothPaint = Paint()
      ..color = teethColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < toothCount; i++) {
      final angle = (2 * math.pi * i) / toothCount;
      final inner = Offset(
        center.dx + (ringRadius + 1.5) * math.cos(angle),
        center.dy + (ringRadius + 1.5) * math.sin(angle),
      );
      final outer = Offset(
        center.dx + teethRadius * math.cos(angle),
        center.dy + teethRadius * math.sin(angle),
      );
      canvas.drawLine(inner, outer, toothPaint);
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    canvas.drawCircle(center, ringRadius - 2, trackPaint);

    if (hasInterval && progress > 0) {
      final arcPaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round;
      final sweep = 2 * math.pi * progress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius - 2),
        -math.pi / 2,
        sweep,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChainringGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.hasInterval != hasInterval ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Clean Apple-native fleet summary header with subtle chainring & elevation
/// watermark that adapts seamlessly to macOS and iOS Light & Dark appearances.
class CyclingHeroBanner extends StatelessWidget {
  const CyclingHeroBanner({
    super.key,
    required this.totalDistanceLabel,
    required this.totalElevationLabel,
    required this.activeBikesCount,
    required this.totalRidesCount,
    required this.alertCount,
    required this.actions,
    this.compact = false,
  });

  final String totalDistanceLabel;
  final String totalElevationLabel;
  final int activeBikesCount;
  final int totalRidesCount;
  final int alertCount;
  final List<Widget> actions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final mac = AppTheme.isMacStyle(Theme.of(context).platform);
    final radius = BorderRadius.circular(mac ? 10 : 14);

    return ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          color: apple.groupFill,
          borderRadius: radius,
          border: mac
              ? Border.all(color: apple.groupBorder, width: 0.8)
              : null,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CyclingHeroBackdropPainter(
                  ringColor: apple.label.withValues(alpha: 0.035),
                  accentColor: apple.accent,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 16 : 20,
                vertical: compact ? 16 : 18,
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.pedal_bike_rounded,
                            size: 13,
                            color: apple.accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Lifetime Fleet Odometer',
                            style: TextStyle(
                              fontSize: compact ? 12 : 11.5,
                              fontWeight: FontWeight.w600,
                              color: apple.secondaryLabel,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        totalDistanceLabel,
                        style: (compact
                                ? Theme.of(context).textTheme.headlineLarge
                                : Theme.of(context).textTheme.displayMedium)
                            ?.copyWith(
                              color: apple.label,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            )
                            .merge(kTabularFigures),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$activeBikesCount active '
                        '${activeBikesCount == 1 ? 'bicycle' : 'bicycles'}  •  '
                        '$totalRidesCount rides  •  ↑ $totalElevationLabel climbed',
                        style: TextStyle(
                          color: apple.secondaryLabel,
                          fontSize: compact ? 13 : 12,
                          fontWeight: FontWeight.w400,
                        ).merge(kTabularFigures),
                      ),
                    ],
                  ),
                  if (actions.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: actions,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CyclingHeroBackdropPainter extends CustomPainter {
  const _CyclingHeroBackdropPainter({
    required this.ringColor,
    required this.accentColor,
  });

  final Color ringColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ringCenter = Offset(size.width - 56, size.height * 0.54);
    final ringRadius = size.height * 0.68;
    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    canvas.drawCircle(ringCenter, ringRadius, ringPaint);
    canvas.drawCircle(
      ringCenter,
      ringRadius * 0.62,
      ringPaint..strokeWidth = 2.5,
    );

    const teeth = 24;
    final toothPaint = Paint()
      ..color = ringColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < teeth; i++) {
      final a = (2 * math.pi * i) / teeth;
      canvas.drawLine(
        Offset(
          ringCenter.dx + (ringRadius + 3) * math.cos(a),
          ringCenter.dy + (ringRadius + 3) * math.sin(a),
        ),
        Offset(
          ringCenter.dx + (ringRadius + 10) * math.cos(a),
          ringCenter.dy + (ringRadius + 10) * math.sin(a),
        ),
        toothPaint,
      );
    }

    final climbPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.88)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.78,
        size.width * 0.28,
        size.height * 0.92,
        size.width * 0.42,
        size.height * 0.74,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.56,
        size.width * 0.68,
        size.height * 0.82,
        size.width * 0.84,
        size.height * 0.64,
      )
      ..cubicTo(
        size.width * 0.92,
        size.height * 0.56,
        size.width * 0.96,
        size.height * 0.72,
        size.width,
        size.height * 0.62,
      )
      ..lineTo(size.width, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.06),
          accentColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(climbPath, fillPaint);

    final ridgeLine = Path()
      ..moveTo(0, size.height * 0.88)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.78,
        size.width * 0.28,
        size.height * 0.92,
        size.width * 0.42,
        size.height * 0.74,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.56,
        size.width * 0.68,
        size.height * 0.82,
        size.width * 0.84,
        size.height * 0.64,
      )
      ..cubicTo(
        size.width * 0.92,
        size.height * 0.56,
        size.width * 0.96,
        size.height * 0.72,
        size.width,
        size.height * 0.62,
      );

    final ridgePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(ridgeLine, ridgePaint);
  }

  @override
  bool shouldRepaint(covariant _CyclingHeroBackdropPainter oldDelegate) =>
      oldDelegate.ringColor != ringColor ||
      oldDelegate.accentColor != accentColor;
}

/// Telemetry summary bar for the Rides Log screen.
class RideTelemetryStrip extends StatelessWidget {
  const RideTelemetryStrip({
    super.key,
    required this.rideCount,
    required this.totalDistanceLabel,
    required this.avgDistanceLabel,
    required this.totalElevationLabel,
  });

  final int rideCount;
  final String totalDistanceLabel;
  final String avgDistanceLabel;
  final String totalElevationLabel;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final isCompact = AdaptiveLayout.isCompact(context);
    final metrics = [
      _TelemetryMetric(
        icon: Icons.directions_bike_rounded,
        color: apple.accent,
        label: 'Rides',
        value: '$rideCount',
      ),
      _TelemetryMetric(
        icon: Icons.route_rounded,
        color: apple.accent,
        label: 'Distance',
        value: totalDistanceLabel,
      ),
      _TelemetryMetric(
        icon: Icons.show_chart_rounded,
        color: apple.secondaryLabel,
        label: 'Avg Ride',
        value: avgDistanceLabel,
      ),
      _TelemetryMetric(
        icon: Icons.terrain_rounded,
        color: AppTheme.healthyColor,
        label: 'Climbing',
        value: '↑ $totalElevationLabel',
      ),
    ];

    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 14 : 16,
          vertical: isCompact ? 12 : 11,
        ),
        child: isCompact
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: metrics[0]),
                      const SizedBox(width: 10),
                      Expanded(child: metrics[1]),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: metrics[2]),
                      const SizedBox(width: 10),
                      Expanded(child: metrics[3]),
                    ],
                  ),
                ],
              )
            : Wrap(
                spacing: 24,
                runSpacing: 10,
                children: metrics,
              ),
      ),
    );
  }
}

class _TelemetryMetric extends StatelessWidget {
  const _TelemetryMetric({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: apple.secondaryLabel,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                value,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700, color: apple.label)
                    .merge(kTabularFigures),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
