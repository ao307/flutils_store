import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'sun_clock_scope.dart';
import 'sun_light.dart';

/// Makes [child] stand in the light of the `SunClock` above: its shadow turns
/// and stretches as the time changes.
///
/// ```dart
/// SunClockShadow(
///   height: 14,
///   radius: 24,
///   child: Card(child: Text('Table 4')),
/// )
/// ```
class SunClockShadow extends StatelessWidget {
  /// Creates the shadow of a box with round corners.
  const SunClockShadow({
    super.key,
    required this.child,
    this.height = 12,
    this.radius = 20,
    this.color,
    this.longest = 5,
  }) : assert(height >= 0, 'height cannot be negative'),
       assert(radius >= 0, 'radius cannot be negative'),
       assert(longest > 0, 'longest must be more than 0');

  /// What throws the shadow. It has to be solid: the shadow runs under it.
  final Widget child;

  /// How high it stands over the page. Twice the height, twice the shadow.
  final double height;

  /// The corners of [child], so that the shadow has its shape. Half its size or
  /// more makes it round.
  final double radius;

  /// The darkest the shadow gets, right beside [child]. A soft blue-black by
  /// default, stronger on a dark theme.
  final Color? color;

  /// The longest shadow, in times the [height]: what stops it from crossing the
  /// whole page when the sun is low.
  final double longest;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: _ShadowPainter(
        light: SunClock.lightOf(context),
        height: height,
        radius: radius,
        longest: longest,
        color:
            color ?? (dark ? const Color(0xB3000000) : const Color(0x8C0F1B3D)),
      ),
      child: child,
    );
  }
}

class _ShadowPainter extends CustomPainter {
  const _ShadowPainter({
    required this.light,
    required this.height,
    required this.radius,
    required this.longest,
    required this.color,
  });

  final SunLight light;
  final double height;
  final double radius;
  final double longest;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strength = light.strength;
    if (strength == 0 || height == 0 || size.isEmpty) return;
    final by = light.shadow(longest: longest) * height;
    final outline = _boxPoints(size);
    // The shadow of a solid thing is everything its outline passes on the way
    // from its foot to where its top lands.
    final path = Path()
      ..addPolygon(
        _around([...outline, for (final point in outline) point + by]),
        true,
      );
    final middle = size.center(Offset.zero);
    final reach = by / by.distance * (size.longestSide / 2);
    canvas.drawPath(
      path,
      Paint()
        ..shader =
            ui.Gradient.linear(middle + reach * 0.6, middle + by + reach, [
              color.withValues(alpha: color.a * strength),
              color.withValues(alpha: color.a * strength * 0.12),
            ])
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1 + height * 0.18),
    );
  }

  List<Offset> _boxPoints(Size size) {
    final round = math.min(radius, size.shortestSide / 2);
    final inner = (Offset.zero & size).deflate(round);
    const quarter = 6;
    return [
      for (final (i, corner) in [
        inner.bottomRight,
        inner.bottomLeft,
        inner.topLeft,
        inner.topRight,
      ].indexed)
        for (var k = 0; k <= quarter; k++)
          corner + Offset.fromDirection((i + k / quarter) * math.pi / 2, round),
    ];
  }

  /// The tightest outline around [points], by Andrew's monotone chain.
  static List<Offset> _around(List<Offset> points) {
    final sorted = [...points]
      ..sort((a, b) {
        final across = a.dx.compareTo(b.dx);
        return across != 0 ? across : a.dy.compareTo(b.dy);
      });
    List<Offset> half(Iterable<Offset> from) {
      final line = <Offset>[];
      for (final point in from) {
        while (line.length > 1) {
          final a = line[line.length - 2];
          final b = line.last;
          final turn =
              (b.dx - a.dx) * (point.dy - a.dy) -
              (b.dy - a.dy) * (point.dx - a.dx);
          if (turn > 0) break;
          line.removeLast();
        }
        line.add(point);
      }
      return line..removeLast();
    }

    return [...half(sorted), ...half(sorted.reversed)];
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      light != old.light ||
      height != old.height ||
      radius != old.radius ||
      longest != old.longest ||
      color != old.color;
}
