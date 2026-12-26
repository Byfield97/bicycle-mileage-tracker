import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/models/mileage_stats.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import 'cycling_visuals.dart';
import 'liquid_glass.dart';

/// 1:1 Flutter vector port of the Mac BikeBar bicycle silhouettes and
/// Cargo & Companions (Classic, Road Bike, MTB, Long-Tail Cargo,
/// Tarran T1 Pro, and Univega Gran Turismo).
class BikeBarIcon extends StatelessWidget {
  const BikeBarIcon({
    super.key,
    required this.style,
    this.companion = BikeBarCompanion.none,
    this.color,
    this.accentColor,
    this.width = 48,
    this.height = 28,
    this.wheelAngle = -0.35,
    this.crankAngle = -0.45,
    this.landingGearDeployed = false,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final Color? color;
  final Color? accentColor;
  final double width;
  final double height;
  final double wheelAngle;
  final double crankAngle;
  final bool landingGearDeployed;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: BikeBarPainter(
          style: style,
          companion: style.supportsCompanion ? companion : BikeBarCompanion.none,
          color: resolvedColor,
          accentColor: accentColor,
          wheelAngle: wheelAngle,
          crankAngle: crankAngle,
          landingGearDeployed: landingGearDeployed,
        ),
      ),
    );
  }
}

class BikeBarPainter extends CustomPainter {
  BikeBarPainter({
    required this.style,
    this.companion = BikeBarCompanion.none,
    required this.color,
    this.accentColor,
    this.wheelAngle = -0.35,
    this.crankAngle = -0.45,
    this.progress = 0.12,
    this.landingGearDeployed = false,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final Color color;
  final Color? accentColor;
  final double wheelAngle;
  final double crankAngle;
  final double progress;
  final bool landingGearDeployed;

  @override
  void paint(Canvas canvas, Size size) {
    final designW = style.designWidth;
    final designH = style.designHeight;
    final scale = math.min(size.width / designW, size.height / designH);
    final offsetX = (size.width - designW * scale) / 2;
    final offsetY = (size.height - designH * scale) / 2;

    // saveLayer isolates BlendMode.clear (used by the Tarran T1 Pro front
    // wheel-well arch cutout) AND composites any opacity ONCE across the whole
    // silhouette so overlapping frame tubes/joints never double-darken or clip.
    final layerPaint = Paint()
      ..color = Color.fromRGBO(255, 255, 255, color.a.clamp(0.0, 1.0));
    canvas.saveLayer(Offset.zero & size, layerPaint);
    canvas.translate(offsetX, offsetY + designH * scale);
    // Flip Y so coordinate system matches CoreGraphics (y=0 at bottom, y upward).
    canvas.scale(scale, -scale);
    canvas.translate(0, 0.15);

    switch (style) {
      case BikeBarStyle.classic:
        _drawClassicBike(canvas);
      case BikeBarStyle.road:
        _drawRoadBike(canvas);
      case BikeBarStyle.mtb:
        _drawMTBBike(canvas);
      case BikeBarStyle.longTailCargo:
        _drawLongTailCargoBike(canvas);
        if (companion != BikeBarCompanion.none) {
          _drawCompanion(canvas);
        }
      case BikeBarStyle.tarranT1Pro:
        _drawTarranT1ProBike(canvas);
        if (companion != BikeBarCompanion.none) {
          _drawCompanion(canvas);
        }
      case BikeBarStyle.univegaGranTurismo:
        _drawUnivegaGranTurismoBike(canvas);
    }

    canvas.restore();
  }

  Color get _solidColor => color.withValues(alpha: 1.0);
  Color? get _solidAccentColor => accentColor?.withValues(alpha: 1.0);

  Paint _stroke(double width, [Color? overrideColor]) => Paint()
    ..color = (overrideColor ?? _solidColor).withValues(alpha: 1.0)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  Paint _fill([Color? overrideColor]) => Paint()
    ..color = (overrideColor ?? _solidColor).withValues(alpha: 1.0)
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  void _line(Canvas canvas, Offset a, Offset b, double width, [Color? c]) {
    canvas.drawLine(a, b, _stroke(width, c));
  }

  Offset _polar(Offset c, double r, double angle) =>
      Offset(c.dx + r * math.cos(angle), c.dy + r * math.sin(angle));

  void _drawWheel(
    Canvas canvas,
    Offset hub,
    double radius,
    double tyreWidth,
    double angle,
  ) {
    canvas.drawCircle(hub, radius, _stroke(tyreWidth));

    final spokePaint = _stroke(0.6);
    final spokeR = radius - math.max(0.55, tyreWidth * 0.48);
    for (var i = 0; i < 2; i++) {
      final a = angle + i * math.pi / 2;
      final dx = spokeR * math.cos(a);
      final dy = spokeR * math.sin(a);
      canvas.drawLine(
        Offset(hub.dx + dx, hub.dy + dy),
        Offset(hub.dx - dx, hub.dy - dy),
        spokePaint,
      );
    }
    if (_solidAccentColor != null) {
      canvas.drawCircle(hub, 0.85, _fill(_solidAccentColor));
    }
  }

  void _drawDrivetrain(
    Canvas canvas,
    Offset bb, {
    double crankLength = 3.2,
  }) {
    canvas.drawCircle(bb, 1.3, _fill(accentColor ?? color));
    for (var i = 0; i < 2; i++) {
      final a = crankAngle + i * math.pi;
      final pedal = _polar(bb, crankLength, a);
      _line(canvas, bb, pedal, 1.0);
      _line(
        canvas,
        Offset(pedal.dx - 1.15, pedal.dy),
        Offset(pedal.dx + 1.15, pedal.dy),
        1.15,
      );
    }
  }

  /// 1. Classic — 30×18 diamond-frame commuter bicycle.
  void _drawClassicBike(Canvas canvas) {
    const rear = Offset(6.5, 6.5);
    const front = Offset(23.5, 6.5);
    const bb = Offset(13.5, 6.5);
    const seatCluster = Offset(11.6, 13.0);
    const headTube = Offset(20.6, 13.0);

    _drawWheel(canvas, rear, 5.2, 1.3, wheelAngle);
    _drawWheel(canvas, front, 5.2, 1.3, wheelAngle);

    final frame = Path()
      ..moveTo(rear.dx, rear.dy)
      ..lineTo(bb.dx, bb.dy)
      ..lineTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(rear.dx, rear.dy)
      ..moveTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(headTube.dx, headTube.dy)
      ..lineTo(bb.dx, bb.dy)
      ..moveTo(headTube.dx, headTube.dy)
      ..lineTo(front.dx, front.dy);
    canvas.drawPath(frame, _stroke(1.2));

    _line(canvas, seatCluster, const Offset(11.1, 14.8), 1.0);
    _line(canvas, const Offset(9.3, 15.2), const Offset(12.9, 15.2), 1.5);
    _line(canvas, headTube, const Offset(20.1, 15.4), 1.0);
    _line(canvas, const Offset(20.1, 15.4), const Offset(22.6, 15.9), 1.3);

    _drawDrivetrain(canvas, bb);
  }

  /// 2. Road Bike — slim tyres, horizontal top tube, tall race saddle, drop bars.
  void _drawRoadBike(Canvas canvas) {
    const rear = Offset(6.5, 6.6);
    const front = Offset(23.5, 6.6);
    const bb = Offset(13.6, 6.3);
    const seatCluster = Offset(11.3, 13.3);
    const headTop = Offset(20.8, 13.3);
    const headBot = Offset(21.3, 11.5);

    _drawWheel(canvas, rear, 5.3, 1.0, wheelAngle);
    _drawWheel(canvas, front, 5.3, 1.0, wheelAngle);

    final frame = Path()
      ..moveTo(rear.dx, rear.dy)
      ..lineTo(bb.dx, bb.dy)
      ..lineTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(rear.dx, rear.dy)
      ..moveTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(headTop.dx, headTop.dy)
      ..lineTo(headBot.dx, headBot.dy)
      ..lineTo(bb.dx, bb.dy)
      ..moveTo(headBot.dx, headBot.dy)
      ..lineTo(front.dx, front.dy);
    canvas.drawPath(frame, _stroke(1.0));

    _line(canvas, seatCluster, const Offset(10.6, 15.8), 0.95);
    _line(canvas, const Offset(8.8, 16.0), const Offset(12.1, 16.0), 1.25);

    final bars = Path()
      ..moveTo(headTop.dx, headTop.dy)
      ..lineTo(20.5, 14.9)
      ..lineTo(23.1, 14.9)
      ..arcTo(
        Rect.fromCircle(center: const Offset(23.1, 13.4), radius: 1.5),
        math.pi / 2,
        -math.pi,
        false,
      )
      ..lineTo(21.9, 11.9);
    canvas.drawPath(bars, _stroke(1.05));

    _drawDrivetrain(canvas, bb, crankLength: 3.1);
  }

  /// 3. MTB — chunky tyres, slack suspension fork, sloped top tube, rear shock, riser bar.
  void _drawMTBBike(Canvas canvas) {
    const rear = Offset(6.6, 6.4);
    const front = Offset(25.4, 6.4);
    const bb = Offset(14.6, 6.5);
    const seatCluster = Offset(12.2, 11.4);
    const headTop = Offset(20.6, 13.7);
    const headBot = Offset(21.3, 11.9);
    const forkMid = Offset(23.2, 9.2);

    _drawWheel(canvas, rear, 5.1, 1.75, wheelAngle);
    _drawWheel(canvas, front, 5.1, 1.75, wheelAngle);

    final frame = Path()
      ..moveTo(rear.dx, rear.dy)
      ..lineTo(bb.dx, bb.dy)
      ..lineTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(rear.dx, rear.dy)
      ..moveTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(headTop.dx, headTop.dy)
      ..lineTo(headBot.dx, headBot.dy)
      ..lineTo(bb.dx, bb.dy);
    canvas.drawPath(frame, _stroke(1.25));

    // Rear shock
    _line(canvas, const Offset(12.6, 10.6), const Offset(16.4, 12.4), 0.9);
    _line(
      canvas,
      const Offset(13.7, 11.1),
      const Offset(15.4, 11.9),
      1.75,
      accentColor ?? color,
    );

    // Front suspension fork
    _line(canvas, headBot, forkMid, 0.95);
    _line(canvas, forkMid, front, 1.7);

    // Dropper post & saddle
    _line(canvas, seatCluster, const Offset(11.2, 14.5), 1.0);
    _line(canvas, const Offset(9.5, 14.8), const Offset(12.9, 14.6), 1.45);

    // Stem & wide riser bar
    _line(canvas, headTop, const Offset(20.2, 15.4), 1.05);
    _line(canvas, const Offset(18.8, 15.7), const Offset(21.6, 15.9), 1.3);

    _drawDrivetrain(canvas, bb, crankLength: 3.1);
  }

  /// 4. Long-Tail Cargo — Xtracycle-style 26"/20" mullet cargo bike.
  void _drawLongTailCargoBike(Canvas canvas) {
    const rear = Offset(6.5, 5.1);
    const front = Offset(29.4, 6.2);
    const bb = Offset(18.8, 5.7);
    const seatCluster = Offset(17.0, 11.8);
    const headTop = Offset(26.2, 13.3);
    const headBot = Offset(26.8, 11.2);

    _drawWheel(canvas, rear, 3.85, 1.5, wheelAngle * 1.25);
    _drawWheel(canvas, front, 4.95, 1.3, wheelAngle);

    // Rear fender
    canvas.drawArc(
      Rect.fromCircle(center: rear, radius: 4.95),
      math.pi * 0.14,
      math.pi * (0.92 - 0.14),
      false,
      _stroke(0.8),
    );

    // Swooping step-through main frame + fork
    _line(canvas, bb, headBot, 1.5);
    _line(canvas, const Offset(17.6, 9.8), headTop, 1.2);
    _line(canvas, bb, seatCluster, 1.4);
    _line(canvas, headTop, headBot, 1.35);
    _line(canvas, headBot, front, 1.25);

    // Long low cargo deck + truss + running board
    _line(canvas, const Offset(1.8, 10.9), const Offset(17.2, 10.9), 1.5);
    _line(canvas, const Offset(2.8, 10.9), rear, 0.95);
    _line(canvas, const Offset(11.4, 10.9), const Offset(12.2, 5.1), 0.95);
    _line(canvas, const Offset(11.4, 10.9), rear, 0.8);
    _line(canvas, rear, bb, 1.25);
    _line(canvas, const Offset(4.6, 4.6), const Offset(16.0, 4.6), 1.1);

    // Seat post + saddle
    _line(canvas, seatCluster, const Offset(16.2, 14.9), 1.0);
    _line(canvas, const Offset(14.5, 15.2), const Offset(18.0, 15.2), 1.5);

    // Upright stem + swept-back bar
    _line(canvas, headTop, const Offset(25.6, 15.5), 1.05);
    _line(canvas, const Offset(25.6, 15.5), const Offset(23.3, 15.9), 1.3);

    _drawDrivetrain(canvas, bb, crankLength: 2.85);
  }

  /// 5. Tarran T1 Pro — compact monocoque e-cargo bike with solid EPP front pod
  /// and circular wheel-well arch cutout.
  void _drawTarranT1ProBike(Canvas canvas) {
    const rear = Offset(6.3, 5.3);
    const front = Offset(32.8, 5.3);
    const bb = Offset(14.2, 5.9);
    const seatCluster = Offset(12.0, 11.5);
    const steerBase = Offset(18.0, 6.0);
    const steerTop = Offset(16.9, 14.4);
    const frontHeadTop = Offset(29.8, 10.4);
    const frontHeadBot = Offset(30.8, 8.4);

    _drawWheel(canvas, rear, 4.0, 1.55, wheelAngle);

    // Rear MIK rack
    _line(canvas, const Offset(2.2, 10.8), const Offset(11.6, 10.8), 1.15);
    _line(canvas, const Offset(3.4, 10.8), rear, 0.9);

    // Monocoque swingarm, seatmast, rear shock
    _line(canvas, rear, bb, 1.35);
    _line(canvas, bb, seatCluster, 1.75);
    _line(canvas, const Offset(8.4, 8.6), const Offset(12.6, 9.9), 1.35);
    _line(canvas, rear, const Offset(8.8, 8.9), 0.95);

    // Dual-battery main beam
    _line(canvas, bb, const Offset(27.2, 6.0), 1.8);

    // Solid-filled EPP front cargo pod with crisp wheel-well cutout
    final boxRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(17.7, 6.0, 17.1, 6.2),
      const Radius.circular(1.0),
    );
    canvas.drawRRect(boxRRect, _fill());

    final clearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..isAntiAlias = true;
    canvas.drawCircle(front, 5.45, clearPaint);

    // Suntour 20" front fork + front wheel
    _line(canvas, frontHeadTop, frontHeadBot, 1.35);
    _line(canvas, frontHeadBot, front, 1.3);
    _drawWheel(canvas, front, 4.0, 1.55, wheelAngle);

    // Dynamic Dualdrive landing gear
    const gearX = 22.8;
    if (landingGearDeployed) {
      _line(canvas, const Offset(gearX, 5.6), const Offset(gearX, 2.23), 1.05);
      canvas.drawCircle(const Offset(gearX, 2.23), 1.25, _stroke(0.9));
    } else {
      canvas.drawCircle(
        const Offset(gearX, 4.75),
        0.85,
        _fill(accentColor ?? color),
      );
    }

    // Steering column, bar, cockpit display
    _line(canvas, steerBase, steerTop, 1.3);
    _line(canvas, steerTop, const Offset(14.9, 14.9), 1.25);
    _line(
      canvas,
      const Offset(16.9, 14.6),
      const Offset(18.4, 15.5),
      1.35,
      accentColor ?? color,
    );

    // Seat post + saddle
    _line(canvas, seatCluster, const Offset(11.1, 14.7), 1.05);
    _line(canvas, const Offset(9.4, 15.0), const Offset(12.9, 14.9), 1.5);

    // Mid-drive motor housing & cranks
    canvas.drawCircle(bb, 1.7, _fill(accentColor ?? color));
    _drawDrivetrain(canvas, bb, crankLength: 2.8);
  }

  /// 6. Univega Gran Turismo — 1979 sport-touring with hammered fenders,
  /// fluttering safety flag, and Wald basket on a Jack rack.
  void _drawUnivegaGranTurismoBike(Canvas canvas) {
    const rear = Offset(7.1, 5.95);
    const front = Offset(27.3, 5.95);
    const bb = Offset(15.2, 5.9);
    const seatCluster = Offset(12.4, 12.8);
    const headTop = Offset(22.6, 13.4);
    const headBot = Offset(23.3, 11.2);

    const wheelR = 4.85;
    const fenderR = 6.35;
    _drawWheel(canvas, rear, wheelR, 1.25, wheelAngle);
    _drawWheel(canvas, front, wheelR, 1.25, wheelAngle);

    // Relaxed sport-touring diamond frame
    final frame = Path()
      ..moveTo(rear.dx, rear.dy)
      ..lineTo(bb.dx, bb.dy)
      ..lineTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(rear.dx, rear.dy)
      ..moveTo(seatCluster.dx, seatCluster.dy)
      ..lineTo(headTop.dx, headTop.dy)
      ..lineTo(headBot.dx, headBot.dy)
      ..lineTo(bb.dx, bb.dy)
      ..moveTo(headBot.dx, headBot.dy)
      ..lineTo(front.dx, front.dy);
    canvas.drawPath(frame, _stroke(1.1));

    // Seat post & touring saddle
    _line(canvas, seatCluster, const Offset(11.4, 15.6), 0.95);
    _line(canvas, const Offset(9.2, 15.9), const Offset(13.4, 15.9), 1.4);

    // Rando drop bars
    final bars = Path()
      ..moveTo(headTop.dx, headTop.dy)
      ..lineTo(22.1, 15.8)
      ..lineTo(24.1, 15.8)
      ..arcTo(
        Rect.fromCircle(center: const Offset(24.1, 14.6), radius: 1.2),
        math.pi / 2,
        -math.pi,
        false,
      )
      ..lineTo(23.2, 13.4);
    canvas.drawPath(bars, _stroke(0.95));

    // Hammered fenders + stays
    canvas.drawArc(
      Rect.fromCircle(center: rear, radius: fenderR),
      math.pi * 0.12,
      math.pi * (0.92 - 0.12),
      false,
      _stroke(0.85),
    );
    canvas.drawArc(
      Rect.fromCircle(center: front, radius: fenderR),
      math.pi * 0.24,
      math.pi * (0.96 - 0.24),
      false,
      _stroke(0.85),
    );
    _line(canvas, _polar(rear, fenderR, math.pi * 0.88), rear, 0.55);
    _line(canvas, _polar(front, fenderR, math.pi * 0.94), front, 0.55);

    // Safety flag on whippy pole off rear axle
    final flutter = math.sin(wheelAngle * 2);
    final flagTop = Offset(4.3 + 0.15 * flutter, 16.5);
    final flagTip = Offset(
      0.6 - 0.3 * flutter,
      15.65 + 0.45 * math.cos(wheelAngle * 2),
    );
    _line(canvas, rear, flagTop, 0.6);
    final flagPath = Path()
      ..moveTo(flagTop.dx, flagTop.dy)
      ..lineTo(flagTip.dx, flagTip.dy)
      ..lineTo(4.6 + 0.1 * flutter, 14.6)
      ..close();
    canvas.drawPath(flagPath, _fill(accentColor ?? color));

    // Jack the Front Rack + compact Wald basket
    const rackY = 12.95;
    _line(canvas, const Offset(25.4, rackY), const Offset(30.3, rackY), 0.85);
    _line(canvas, const Offset(25.8, rackY), const Offset(23.5, 11.7), 0.65);
    final basket = Path()
      ..moveTo(26.0, rackY)
      ..lineTo(25.7, 15.25)
      ..lineTo(30.6, 15.25)
      ..lineTo(30.1, rackY)
      ..close();
    canvas.drawPath(basket, _stroke(0.85));
    for (final slatX in const [27.3, 29.0]) {
      _line(canvas, Offset(slatX, rackY + 0.1), Offset(slatX, 15.15), 0.5);
    }
    _line(canvas, const Offset(25.85, 14.1), const Offset(30.35, 14.1), 0.5);

    _drawDrivetrain(canvas, bb, crankLength: 2.95);
  }

  // MARK: - Cargo & Companions

  void _drawCompanion(Canvas canvas) {
    if (style == BikeBarStyle.longTailCargo) {
      const deckY = 10.9;
      switch (companion) {
        case BikeBarCompanion.none:
          break;
        case BikeBarCompanion.dog:
          _drawLongTailDeckBasket(canvas, 3.6, 12.2, deckY, deckY + 1.25);
          _drawDog(canvas, 8.1, deckY + 1.05, includeTail: true);
        case BikeBarCompanion.cat:
          _drawLongTailDeckBasket(canvas, 3.6, 12.2, deckY, deckY + 1.25);
          _drawCat(canvas, 8.1, deckY + 0.95);
        case BikeBarCompanion.dogAndCat:
          _drawLongTailDeckBasket(canvas, 2.6, 13.0, deckY, deckY + 1.25);
          _drawCat(canvas, 5.5, deckY + 0.95);
          _drawDog(canvas, 9.9, deckY + 0.95, includeTail: false);
        case BikeBarCompanion.kid:
          _drawLongTailKid(canvas, 8.0, deckY);
        case BikeBarCompanion.groceries:
          _drawLongTailDeckBasket(canvas, 2.6, 12.4, deckY, deckY + 1.35);
          _drawGroceries(canvas, 8.8, deckY + 0.3, onLongTail: true);
        case BikeBarCompanion.cargoBoxes:
          _drawCargoBoxes(canvas, 7.9, deckY, onLongTail: true);
      }
      return;
    }

    // Tarran T1 Pro front cargo pod
    const rimY = 12.1;
    const centerX = 25.4;
    switch (companion) {
      case BikeBarCompanion.none:
        break;
      case BikeBarCompanion.dog:
        _drawDog(canvas, centerX, rimY, includeTail: true);
      case BikeBarCompanion.cat:
        _drawCat(canvas, centerX, rimY);
      case BikeBarCompanion.dogAndCat:
        _drawCat(canvas, 22.2, rimY);
        _drawDog(canvas, 28.4, rimY, includeTail: false);
      case BikeBarCompanion.kid:
        _drawKid(canvas, centerX, rimY);
      case BikeBarCompanion.groceries:
        _drawGroceries(canvas, centerX, rimY - 0.1, onLongTail: false);
      case BikeBarCompanion.cargoBoxes:
        _drawCargoBoxes(canvas, centerX, rimY, onLongTail: false);
    }
  }

  void _drawLongTailDeckBasket(
    Canvas canvas,
    double left,
    double right,
    double deckY,
    double topY,
  ) {
    final p = Path()
      ..moveTo(left, deckY)
      ..lineTo(left - 0.25, topY)
      ..lineTo(right + 0.25, topY)
      ..lineTo(right, deckY);
    canvas.drawPath(p, _stroke(0.9));
  }

  void _drawLongTailKid(Canvas canvas, double x, double deckY) {
    final rail = Path()
      ..moveTo(2.6, deckY)
      ..lineTo(2.6, deckY + 2.3)
      ..lineTo(12.6, deckY + 2.3)
      ..lineTo(13.0, deckY);
    canvas.drawPath(rail, _stroke(0.9));
    _drawKid(canvas, x, deckY + 1.05);
  }

  void _drawGroceries(
    Canvas canvas,
    double x,
    double baseY, {
    required bool onLongTail,
  }) {
    final bob = 0.10 * math.sin(2 * math.pi * progress);
    final bagH = onLongTail ? 2.55 : 2.25;

    final bag = Path()
      ..moveTo(x - 2.1, baseY)
      ..lineTo(x - 2.4, baseY + bagH)
      ..lineTo(x + 2.2, baseY + bagH)
      ..lineTo(x + 1.9, baseY)
      ..close();
    canvas.drawPath(bag, _fill());

    // Baguette
    _line(
      canvas,
      Offset(x + 0.4, baseY + bagH - 0.3),
      Offset(x + 2.4, baseY + bagH + 1.85 + bob),
      1.15,
      accentColor ?? color,
    );
    // Leafy greens
    _line(
      canvas,
      Offset(x - 0.8, baseY + bagH - 0.2),
      Offset(x - 2.2, baseY + bagH + 1.55 + bob * 1.2),
      0.85,
    );
    _line(
      canvas,
      Offset(x - 0.35, baseY + bagH - 0.1),
      Offset(x - 0.85, baseY + bagH + 1.75 + bob),
      0.8,
    );

    if (onLongTail) {
      canvas.drawRect(Rect.fromLTWH(x - 5.1, baseY + 0.2, 2.4, 2.1), _fill());
    }
  }

  void _drawCargoBoxes(
    Canvas canvas,
    double x,
    double baseY, {
    required bool onLongTail,
  }) {
    if (onLongTail) {
      canvas.drawRect(Rect.fromLTWH(x - 4.9, baseY + 0.3, 6.2, 2.9), _fill());
      canvas.drawRect(Rect.fromLTWH(x + 1.8, baseY + 0.3, 3.0, 2.4), _fill());
      canvas.drawRect(
        Rect.fromLTWH(x - 3.6, baseY + 3.65, 4.1, 2.1),
        _fill(accentColor ?? color),
      );
      _line(
        canvas,
        Offset(x - 5.1, baseY + 0.1),
        Offset(x - 3.4, baseY + 5.65),
        0.65,
      );
    } else {
      canvas.drawRect(Rect.fromLTWH(x - 4.1, baseY - 0.2, 4.3, 3.0), _fill());
      canvas.drawRect(Rect.fromLTWH(x + 0.7, baseY - 0.2, 3.5, 2.2), _fill());
      canvas.drawRect(
        Rect.fromLTWH(x - 3.2, baseY + 3.25, 3.3, 1.5),
        _fill(accentColor ?? color),
      );
    }
  }

  void _drawDog(
    Canvas canvas,
    double x,
    double rimY, {
    required bool includeTail,
  }) {
    final bob = 0.22 * math.sin(2 * math.pi * progress);
    final earFlap = 0.55 * math.sin(2 * math.pi * progress);
    final tailWag = 0.65 * math.sin(4 * math.pi * progress);

    _line(canvas, Offset(x - 0.6, rimY - 0.2), Offset(x + 0.4, rimY + 2.2 + bob), 2.5);
    canvas.drawOval(
      Rect.fromLTWH(x - 0.65, rimY + 1.5 + bob, 2.85, 2.85),
      _fill(),
    );
    _line(
      canvas,
      Offset(x + 1.4, rimY + 2.75 + bob),
      Offset(x + 3.25, rimY + 2.6 + bob),
      1.45,
    );
    canvas.drawOval(
      Rect.fromLTWH(x + 3.1, rimY + 2.65 + bob, 0.9, 0.85),
      _fill(accentColor ?? color),
    );

    final ear = Path()
      ..moveTo(x + 0.1, rimY + 3.75 + bob)
      ..quadraticBezierTo(
        x - 1.0,
        rimY + 3.55 + bob + earFlap * 0.6,
        x - 1.55,
        rimY + 2.3 + bob + earFlap,
      );
    canvas.drawPath(ear, _stroke(1.15));

    if (includeTail) {
      final tail = Path()
        ..moveTo(x - 2.3, rimY + 0.1)
        ..quadraticBezierTo(
          x - 3.0 + tailWag * 0.4,
          rimY + 1.2,
          x - 3.3 + tailWag,
          rimY + 2.35,
        );
      canvas.drawPath(tail, _stroke(0.9));
    }
  }

  void _drawCat(Canvas canvas, double x, double rimY) {
    final bob = 0.16 * math.sin(2 * math.pi * progress);
    final tailSway = 0.50 * math.sin(2 * math.pi * progress);

    canvas.drawOval(Rect.fromLTWH(x - 1.5, rimY - 0.5, 3.1, 2.3), _fill());
    canvas.drawOval(
      Rect.fromLTWH(x - 0.75, rimY + 1.3 + bob, 2.7, 2.65),
      _fill(),
    );

    final leftEar = Path()
      ..moveTo(x - 0.55, rimY + 3.3 + bob)
      ..lineTo(x - 0.35, rimY + 4.95 + bob)
      ..lineTo(x + 0.45, rimY + 3.75 + bob)
      ..close();
    canvas.drawPath(leftEar, _fill());

    final rightEar = Path()
      ..moveTo(x + 0.55, rimY + 3.75 + bob)
      ..lineTo(x + 1.45, rimY + 4.9 + bob)
      ..lineTo(x + 1.75, rimY + 3.3 + bob)
      ..close();
    canvas.drawPath(rightEar, _fill());

    final tail = Path()
      ..moveTo(x - 1.55, rimY + 0.2)
      ..quadraticBezierTo(
        x - 2.85,
        rimY + 1.6,
        x - 2.35 + tailSway * 0.5,
        rimY + 3.1,
      )
      ..quadraticBezierTo(
        x - 2.25 + tailSway * 0.8,
        rimY + 3.95,
        x - 1.6 + tailSway,
        rimY + 4.15,
      );
    canvas.drawPath(tail, _stroke(0.9));
  }

  void _drawKid(Canvas canvas, double x, double rimY) {
    final bob = 0.20 * math.sin(2 * math.pi * progress);
    canvas.drawOval(Rect.fromLTWH(x - 1.9, rimY - 0.7, 3.9, 2.3), _fill());
    canvas.drawOval(
      Rect.fromLTWH(x - 1.2, rimY + 1.15 + bob, 2.6, 2.55),
      _fill(),
    );

    final hc = Offset(x + 0.05, rimY + 2.85 + bob);
    final helmet = Path()
      ..moveTo(hc.dx - 1.7, hc.dy)
      ..arcTo(
        Rect.fromCircle(center: hc, radius: 1.7),
        math.pi,
        -math.pi,
        false,
      )
      ..close();
    canvas.drawPath(helmet, _fill(accentColor ?? color));
    _line(
      canvas,
      Offset(hc.dx - 1.6, hc.dy + 0.1),
      Offset(hc.dx + 2.25, hc.dy + 0.25),
      0.9,
      accentColor ?? color,
    );
  }

  @override
  bool shouldRepaint(covariant BikeBarPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.companion != companion ||
        oldDelegate.color != color ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.wheelAngle != wheelAngle ||
        oldDelegate.crankAngle != crankAngle ||
        oldDelegate.landingGearDeployed != landingGearDeployed;
  }
}

/// Workshop CAD blueprint card powered by the bike's exact BikeBar vector icon
/// (used on Dashboard Quiver cards whenever no photo is uploaded).
class BikeBarBlueprintCard extends StatelessWidget {
  const BikeBarBlueprintCard({
    super.key,
    required this.style,
    required this.companion,
    required this.bikeTypeLabel,
    this.accentColor,
    this.height = 132,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final String bikeTypeLabel;
  final Color? accentColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final apple = AppleColors.of(context);
    final effectiveAccent = accentColor ?? apple.accent;
    final isElectric = bikeTypeLabel.toLowerCase().contains('e-');
    // Deep workshop slate canvas in both light & dark modes so the solid white
    // bicycle silhouette pops with crisp contrast.
    final baseCanvas =
        isDark ? const Color(0xFF20242A) : const Color(0xFF2A313C);
    final canvasBg = accentColor != null
        ? Color.alphaBlend(
            accentColor!.withValues(alpha: isDark ? 0.16 : 0.18),
            baseCanvas,
          )
        : baseCanvas;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          color: canvasBg,
          border: Border(
            top: accentColor != null
                ? BorderSide(color: accentColor!, width: 2.5)
                : BorderSide.none,
            bottom: BorderSide(color: apple.separator, width: 0.6),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CadGridPainter(
                  gridColor: Colors.white.withValues(alpha: 0.055),
                  groundColor: accentColor != null
                      ? accentColor!.withValues(alpha: 0.45)
                      : Colors.white.withValues(alpha: 0.18),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                child: BikeBarIcon(
                  style: style,
                  companion: companion,
                  color: Colors.white,
                  accentColor: effectiveAccent,
                  width: 210,
                  height: height - 38,
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: accentColor != null
                        ? accentColor!.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.14),
                    width: 0.7,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      iconForBikeType(bikeTypeLabel),
                      size: 12,
                      color: accentColor ??
                          (isElectric ? AppTheme.dueSoonColor : Colors.white),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      bikeTypeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  style.displayName,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.80),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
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

/// Interactive Bike Component Diagram shown in Bike Detail: renders the bike's
/// exact BikeBar vector silhouette over a technical grid with live color-coded
/// component hotspot pins anchored to each bike style's real geometry.
class InteractiveBikeDiagramCard extends StatelessWidget {
  const InteractiveBikeDiagramCard({
    super.key,
    required this.style,
    required this.companion,
    required this.components,
    required this.unit,
    required this.onSelectComponent,
    this.accentColor,
  });

  final BikeBarStyle style;
  final BikeBarCompanion companion;
  final List<ComponentMileageStats> components;
  final DistanceUnit unit;
  final ValueChanged<ComponentMileageStats> onSelectComponent;
  final Color? accentColor;

  /// Returns the normalized (0..1, 0..1 from top-left) anchor coordinates inside
  /// the BikeBar design box for a given component category.
  Offset _anchorForCategory(String category) {
    final lower = category.toLowerCase();
    final w = style.designWidth;
    final h = style.designHeight;

    Offset toNorm(double x, double yUp) => Offset(x / w, (h - yUp) / h);

    // Style-specific real coordinates matching BikeBar.swift!
    final (rear, front, bb, fork, saddle, bars) = switch (style) {
      BikeBarStyle.classic => (
          const Offset(6.5, 6.5),
          const Offset(23.5, 6.5),
          const Offset(13.5, 6.5),
          const Offset(22.0, 10.0),
          const Offset(11.1, 15.2),
          const Offset(21.4, 15.6),
        ),
      BikeBarStyle.road => (
          const Offset(6.5, 6.6),
          const Offset(23.5, 6.6),
          const Offset(13.6, 6.3),
          const Offset(22.4, 9.2),
          const Offset(10.5, 16.0),
          const Offset(23.0, 14.5),
        ),
      BikeBarStyle.mtb => (
          const Offset(6.6, 6.4),
          const Offset(25.4, 6.4),
          const Offset(14.6, 6.5),
          const Offset(23.2, 9.5),
          const Offset(11.2, 14.8),
          const Offset(20.4, 15.8),
        ),
      BikeBarStyle.longTailCargo => (
          const Offset(6.5, 5.1),
          const Offset(29.4, 6.2),
          const Offset(18.8, 5.7),
          const Offset(28.0, 9.0),
          const Offset(16.2, 15.2),
          const Offset(24.8, 15.7),
        ),
      BikeBarStyle.tarranT1Pro => (
          const Offset(6.3, 5.3),
          const Offset(32.8, 5.3),
          const Offset(14.2, 5.9),
          const Offset(31.2, 8.2),
          const Offset(11.1, 15.0),
          const Offset(16.9, 14.8),
        ),
      BikeBarStyle.univegaGranTurismo => (
          const Offset(7.1, 5.95),
          const Offset(27.3, 5.95),
          const Offset(15.2, 5.9),
          const Offset(25.3, 8.6),
          const Offset(11.3, 15.9),
          const Offset(23.8, 15.4),
        ),
    };

    if (lower.contains('rear tire') || lower.contains('cassette') || lower.contains('derailleur')) {
      return toNorm(rear.dx, rear.dy);
    }
    if (lower.contains('front tire') || lower.contains('wheelset') || lower.contains('sealant')) {
      return toNorm(front.dx, front.dy);
    }
    if (lower.contains('chain') || lower.contains('bottom bracket') || lower.contains('pedal')) {
      return toNorm(bb.dx, bb.dy);
    }
    if (lower.contains('brake') || lower.contains('rotor') || lower.contains('fork')) {
      return toNorm(fork.dx, fork.dy);
    }
    if (lower.contains('shock')) {
      return toNorm((rear.dx + bb.dx) / 2, bb.dy + 4.5);
    }
    if (lower.contains('saddle')) {
      return toNorm(saddle.dx, saddle.dy);
    }
    if (lower.contains('bar') || lower.contains('grip') || lower.contains('headset') || lower.contains('cable')) {
      return toNorm(bars.dx, bars.dy);
    }
    return toNorm((bb.dx + bars.dx) / 2, (bb.dy + bars.dy) / 2);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = AdaptiveLayout.isCompact(context);
    final apple = AppleColors.of(context);
    final effectiveAccent = accentColor ?? apple.accent;
    // Deep workshop slate backdrop in both light & dark modes so the solid
    // white bicycle diagram and status wear pins always read with high contrast.
    final baseCanvas =
        isDark ? const Color(0xFF20242A) : const Color(0xFF2A313C);
    final canvasBg = accentColor != null
        ? Color.alphaBlend(
            accentColor!.withValues(alpha: isDark ? 0.16 : 0.18),
            baseCanvas,
          )
        : baseCanvas;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          color: canvasBg,
          border: accentColor != null
              ? Border(top: BorderSide(color: accentColor!, width: 2.5))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.architecture_rounded,
                        size: 15,
                        color: effectiveAccent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'WORKSHOP DIAGRAM • ${style.displayName.toUpperCase()}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 10.5,
                            letterSpacing: 0.7,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (companion != BikeBarCompanion.none) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: effectiveAccent.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '+ ${companion.displayName}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (components.isNotEmpty)
                    Text(
                      isCompact
                          ? 'Tap a pin or pill below to inspect'
                          : 'Click a pin to inspect component',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: isCompact ? 156 : 168,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final padH = isCompact ? 24.0 : 36.0;
                  const padV = 14.0;
                  final availW = math.max(120.0, constraints.maxWidth - padH * 2);
                  final availH = math.max(80.0, constraints.maxHeight - padV * 2);
                  final scale = math.min(
                    availW / style.designWidth,
                    availH / style.designHeight,
                  );
                  final drawnW = style.designWidth * scale;
                  final drawnH = style.designHeight * scale;
                  final leftOrigin = (constraints.maxWidth - drawnW) / 2;
                  final topOrigin = (constraints.maxHeight - drawnH) / 2;

                  // Group hotspots slightly if multiple components map to the same zone
                  final usedOffsets = <String, int>{};

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CadGridPainter(
                            gridColor: Colors.white.withValues(alpha: 0.055),
                            groundColor: accentColor != null
                                ? accentColor!.withValues(alpha: 0.45)
                                : Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                      Positioned(
                        left: leftOrigin,
                        top: topOrigin,
                        width: drawnW,
                        height: drawnH,
                        child: CustomPaint(
                          painter: BikeBarPainter(
                            style: style,
                            companion: companion,
                            color: Colors.white,
                            accentColor: effectiveAccent,
                            landingGearDeployed: style.hasLandingGear,
                          ),
                        ),
                      ),
                      ...components.map((compStats) {
                        final norm = _anchorForCategory(
                          compStats.component.category,
                        );
                        final bucketKey =
                            '${(norm.dx * 10).round()}_${(norm.dy * 10).round()}';
                        final dupIdx = usedOffsets[bucketKey] ?? 0;
                        usedOffsets[bucketKey] = dupIdx + 1;

                        final jitterX = (dupIdx % 2 == 0 ? 1 : -1) *
                            ((dupIdx + 1) ~/ 2) *
                            14.0;
                        final jitterY = dupIdx > 0 ? -10.0 : 0.0;

                        final pinTouch = isCompact ? 30.0 : 22.0;
                        final pinVisual = isCompact ? 24.0 : 22.0;
                        final px = (leftOrigin + norm.dx * drawnW + jitterX)
                            .clamp(16.0, constraints.maxWidth - 28.0);
                        final py = (topOrigin + norm.dy * drawnH + jitterY)
                            .clamp(12.0, constraints.maxHeight - 28.0);

                        final pinColor =
                            AppTheme.statusColor(compStats.status, scheme);
                        final pct = compStats.wearFraction == null
                            ? ''
                            : ' (${(compStats.wearFraction! * 100).round()}%)';

                        return Positioned(
                          left: px - pinTouch / 2,
                          top: py - pinTouch / 2,
                          child: _WorkshopPin(
                            tooltip:
                                '${compStats.component.name}$pct\n${compStats.component.category} • ${unit.format(compStats.totalDistanceMeters)}',
                            pinTouch: pinTouch,
                            pinVisual: pinVisual,
                            pinColor: pinColor,
                            icon: iconForComponentCategory(
                              compStats.component.category,
                            ),
                            iconSize: isCompact ? 12.5 : 11.5,
                            onTap: () {
                              AppHaptics.selection();
                              onSelectComponent(compStats);
                            },
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
            if (isCompact && components.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < components.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        _DiagramPinLegendPill(
                          stats: components[i],
                          onTap: () {
                            AppHaptics.selection();
                            onSelectComponent(components[i]);
                          },
                        ),
                      ],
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

class _DiagramPinLegendPill extends StatelessWidget {
  const _DiagramPinLegendPill({
    required this.stats,
    required this.onTap,
  });

  final ComponentMileageStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppTheme.statusColor(stats.status, scheme);
    final pct = stats.wearFraction == null
        ? null
        : '${(stats.wearFraction! * 100).round()}%';

    return LiquidGlassPill(
      onTap: onTap,
      tintColor: color,
      tintOpacity: 0.18,
      blurSigma: 12,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.7),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: Text(
              stats.component.name,
              style: TextStyle(
                color: AppleColors.of(context).label,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (pct != null) ...[
            const SizedBox(width: 5),
            Text(
              pct,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CadGridPainter extends CustomPainter {
  const _CadGridPainter({
    required this.gridColor,
    required this.groundColor,
  });

  final Color gridColor;
  final Color groundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;
    const step = 18.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final groundY = size.height - 14;
    canvas.drawLine(
      Offset(16, groundY),
      Offset(size.width - 16, groundY),
      Paint()
        ..color = groundColor
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _CadGridPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor ||
      oldDelegate.groundColor != groundColor;
}

class _WorkshopPin extends StatefulWidget {
  const _WorkshopPin({
    required this.tooltip,
    required this.pinTouch,
    required this.pinVisual,
    required this.pinColor,
    required this.icon,
    required this.iconSize,
    required this.onTap,
  });

  final String tooltip;
  final double pinTouch;
  final double pinVisual;
  final Color pinColor;
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;

  @override
  State<_WorkshopPin> createState() => _WorkshopPinState();
}

class _WorkshopPinState extends State<_WorkshopPin> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox(
            width: widget.pinTouch,
            height: widget.pinTouch,
            child: Center(
              child: AnimatedScale(
                scale: _hovered ? 1.16 : 1.0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  width: widget.pinVisual,
                  height: widget.pinVisual,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.pinColor,
                    border: Border.all(
                      color: Colors.white,
                      width: _hovered ? 2.4 : 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.pinColor.withValues(
                          alpha: _hovered ? 0.85 : 0.60,
                        ),
                        blurRadius: _hovered ? 12 : 7,
                        spreadRadius: _hovered ? 1 : 0,
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.icon,
                    size: widget.iconSize,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
