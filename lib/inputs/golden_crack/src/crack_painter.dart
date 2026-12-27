import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'crack_shape.dart';

/// Draws the surface: whole, coming apart, or held together with gold.
class CrackPainter extends CustomPainter {
  /// Creates the painter of one moment.
  const CrackPainter({
    required this.shape,
    required this.color,
    required this.edgeColor,
    required this.gold,
    required this.goldEdge,
    required this.shadow,
    required this.gap,
    required this.tilt,
    required this.seamWidth,
    required this.crack,
    required this.open,
    required this.filled,
    required this.glint,
  });

  /// The pieces and the cracks.
  final CrackShape shape;

  /// The surface.
  final Color color;

  /// The line around it and around each piece.
  final Color edgeColor;

  /// The colours of the gold.
  final List<Color> gold;

  /// The line under the gold.
  final Color goldEdge;

  /// The shadows under it.
  final List<BoxShadow> shadow;

  /// How far a piece moves when fully open.
  final double gap;

  /// How much a piece turns when fully open.
  final double tilt;

  /// The width of the gold where it starts.
  final double seamWidth;

  /// How far the cracks have run, 0 to 1.
  final double crack;

  /// How far apart the pieces are; a little over 1 as they bounce.
  final double open;

  /// How far the gold has run, 0 to 1.
  final double filled;

  /// Where the light passes over the gold, 0 to 1.
  final double glint;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    final edge = Paint()
      ..color = edgeColor
      ..style = PaintingStyle.stroke;
    for (final drop in shadow) {
      canvas.drawPath(shape.surface.shift(drop.offset), drop.toPaint());
    }
    if (open.abs() < 0.001) {
      canvas
        ..drawPath(shape.surface, fill)
        ..drawPath(shape.surface, edge);
    } else {
      for (final shard in shape.shards) {
        final moved = shard.away * gap * open;
        canvas
          ..save()
          ..translate(shard.middle.dx + moved.dx, shard.middle.dy + moved.dy)
          ..rotate(shard.turn * tilt * open)
          ..translate(-shard.middle.dx, -shard.middle.dy)
          ..drawPath(shard.path, fill)
          ..drawPath(shard.path, edge)
          ..restore();
      }
    }
    canvas
      ..save()
      ..clipPath(shape.surface);
    if (crack > 0) _drawCracks(canvas);
    if (filled > 0) _drawGold(canvas, size);
    canvas.restore();
  }

  void _drawCracks(Canvas canvas) {
    final line = Paint()
      ..color = const Color(
        0xFF000000,
      ).withValues(alpha: 0.6 * math.min(1, crack * 4))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    for (final ray in shape.rays) {
      canvas.drawPath(_upTo(ray, crack), line);
    }
    for (final twig in shape.twigs) {
      canvas.drawPath(_upTo(twig, (crack * 2 - 1).clamp(0.0, 1.0)), line);
    }
  }

  void _drawGold(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shine = Paint()
      ..shader = LinearGradient(
        colors: gold,
        begin: const Alignment(-1, -0.6),
        end: const Alignment(1, 0.6),
      ).createShader(box);
    final under = Paint()..color = goldEdge;
    for (final (paint, more) in [(under, 1.1), (shine, 0.0)]) {
      for (final ray in shape.rays) {
        canvas.drawPath(_seam(ray, filled, seamWidth + more, 0.4), paint);
      }
      final late = ((filled - 0.45) / 0.55).clamp(0.0, 1.0);
      for (final twig in shape.twigs) {
        canvas.drawPath(_seam(twig, late, seamWidth * 0.55 + more, 0.2), paint);
      }
      // Gold gathers where the cracks meet.
      canvas.drawCircle(
        shape.hit,
        (seamWidth * 0.95 + more / 2) * math.min(1, filled * 6),
        paint,
      );
    }
    if (glint > 0 && glint < 1) {
      final at = -0.3 + glint * 1.6;
      final light = Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = LinearGradient(
          colors: const [
            Color(0x00FFFFFF),
            Color(0xF2FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [
            (at - 0.12).clamp(0.0, 1.0),
            at.clamp(0.0, 1.0),
            (at + 0.12).clamp(0.0, 1.0),
          ],
        ).createShader(box);
      for (final ray in shape.rays) {
        canvas.drawPath(_seam(ray, 1, seamWidth, 0.4), light);
      }
    }
  }

  static Path _upTo(List<Offset> points, double part) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in _along(points, part).skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path;
  }

  /// The points of the first [part] of a line, its end between two of them.
  static List<Offset> _along(List<Offset> points, double part) {
    final at = part * (points.length - 1);
    final full = at.floor();
    return [
      ...points.take(full + 1),
      if (full < points.length - 1)
        Offset.lerp(points[full], points[full + 1], at - full)!,
    ];
  }

  /// A line that is [width] wide where it starts and [thin] of that where it
  /// ends, with a round tip while it runs.
  static Path _seam(
    List<Offset> points,
    double part,
    double width,
    double thin,
  ) {
    final line = _along(points, part);
    if (part <= 0 || line.length < 2) return Path();
    final over = <Offset>[];
    final under = <Offset>[];
    for (var i = 0; i < line.length; i++) {
      final before = line[math.max(0, i - 1)];
      final after = line[math.min(line.length - 1, i + 1)];
      final way = after - before;
      if (way.distance == 0) continue;
      final side = Offset(-way.dy, way.dx) / way.distance;
      final share = i / (points.length - 1);
      final half = width / 2 * (1 - (1 - thin) * share);
      over.add(line[i] + side * half);
      under.add(line[i] - side * half);
    }
    return Path()
      ..addPolygon([...over, ...under.reversed], true)
      ..addOval(
        Rect.fromCircle(
          center: line.last,
          radius: width * (1 - part * 0.5) / 2,
        ),
      );
  }

  @override
  bool shouldRepaint(CrackPainter old) =>
      shape != old.shape ||
      color != old.color ||
      edgeColor != old.edgeColor ||
      gold != old.gold ||
      goldEdge != old.goldEdge ||
      shadow != old.shadow ||
      gap != old.gap ||
      tilt != old.tilt ||
      seamWidth != old.seamWidth ||
      crack != old.crack ||
      open != old.open ||
      filled != old.filled ||
      glint != old.glint;
}
