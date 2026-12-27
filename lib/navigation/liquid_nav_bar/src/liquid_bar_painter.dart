import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The bar, with its top edge flowing around the drop.
class LiquidBarPainter extends CustomPainter {
  /// Creates the painter for one moment.
  const LiquidBarPainter({
    required this.color,
    required this.borderColor,
    required this.shadowColor,
    required this.radius,
    required this.roundBottom,
    required this.center,
    required this.hollow,
    required this.rise,
    required this.open,
  });

  /// The bar.
  final Color color;

  /// The line around it.
  final Color borderColor;

  /// The shadow under it.
  final Color shadowColor;

  /// Its corners.
  final double radius;

  /// Whether the two lower corners are round too.
  final bool roundBottom;

  /// Where the drop is, from the left.
  final double center;

  /// The radius of the hollow around the drop.
  final double hollow;

  /// How far above the edge its middle is.
  final double rise;

  /// How open the hollow is: 0 a straight edge, 1 the whole of it.
  final double open;

  /// How softly the edge turns into the hollow.
  static const double _soft = 16;

  /// How deep the bar starts at [x]. The corners and the hollow are both just a
  /// depth, and the soft maximum of the two melts them into one line, however
  /// close to a corner the drop is.
  double _top(double x, double width, double corner) {
    final fromEdge = math.min(x, width - x);
    var depth = 0.0;
    if (fromEdge < corner) {
      final inner = corner - fromEdge;
      depth = corner - math.sqrt(corner * corner - inner * inner);
    }
    final middle = -rise - hollow * (1 - open);
    final away = (x - center).abs();
    final around = away < hollow
        ? middle + math.sqrt(hollow * hollow - away * away)
        : middle - (away - hollow) * 2;
    final blend = math.max(0, _soft - (depth - around).abs()) / _soft;
    // Near its corner the bar has no room for a wide turn.
    final room = (fromEdge / _soft).clamp(0.0, 1.0);
    return math.max(depth, around) + blend * blend * _soft / 4 * room;
  }

  /// The outline of the bar in a box of [size].
  Path outline(Size size) {
    final corner = math.min(radius, math.min(size.height, size.width) / 2);
    final path = Path()..moveTo(0, _top(0, size.width, corner));
    // The corners turn fast, so they get points by angle, not by distance.
    for (var i = 1; i <= 12; i++) {
      final x = corner * (1 - math.cos(i / 12 * math.pi / 2));
      path.lineTo(x, _top(x, size.width, corner));
    }
    for (var x = corner + 1; x < size.width - corner; x += 1.5) {
      path.lineTo(x, _top(x, size.width, corner));
    }
    for (var i = 12; i >= 0; i--) {
      final x = size.width - corner * (1 - math.cos(i / 12 * math.pi / 2));
      path.lineTo(x, _top(x, size.width, corner));
    }
    final below = roundBottom ? corner : 0.0;
    path.lineTo(size.width, size.height - below);
    if (below > 0) {
      path.arcToPoint(
        Offset(size.width - below, size.height),
        radius: Radius.circular(below),
      );
    }
    path.lineTo(below, size.height);
    if (below > 0) {
      path.arcToPoint(
        Offset(0, size.height - below),
        radius: Radius.circular(below),
      );
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bar = outline(size);
    if (shadowColor.a > 0) {
      canvas.drawPath(
        bar.shift(const Offset(0, 8)),
        Paint()
          ..color = shadowColor
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
    canvas.drawPath(bar, Paint()..color = color);
    if (borderColor.a > 0) {
      canvas.drawPath(
        bar,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = borderColor,
      );
    }
  }

  @override
  bool shouldRepaint(LiquidBarPainter old) =>
      color != old.color ||
      borderColor != old.borderColor ||
      shadowColor != old.shadowColor ||
      radius != old.radius ||
      roundBottom != old.roundBottom ||
      center != old.center ||
      hollow != old.hollow ||
      rise != old.rise ||
      open != old.open;
}
