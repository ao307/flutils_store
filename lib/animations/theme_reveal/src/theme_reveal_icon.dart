import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A sun that turns into a moon.
///
/// It only draws one moment of the change, so you can drive it with anything:
///
/// ```dart
/// ThemeRevealIcon(moon: 0)   // a sun
/// ThemeRevealIcon(moon: 1)   // a moon
/// ```
class ThemeRevealIcon extends StatelessWidget {
  /// Draws the icon at the moment [moon].
  const ThemeRevealIcon({
    super.key,
    required this.moon,
    this.size = 24,
    this.color,
  }) : assert(size > 0, 'size must be above zero');

  /// From 0, a sun, to 1, a moon. Values outside are cut to that range.
  final double moon;

  /// The width and height, in logical pixels.
  final double size;

  /// The colour of the lines; the surrounding icon colour by default.
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _SunMoonPainter(
      moon: moon.clamp(0.0, 1.0),
      color:
          color ??
          IconTheme.of(context).color ??
          Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _SunMoonPainter extends CustomPainter {
  const _SunMoonPainter({required this.moon, required this.color});

  final double moon;
  final Color color;

  static const int _rays = 8;

  // All shares of the icon's side.
  static const double _stroke = 0.073;
  static const double _sunRadius = 0.2;
  static const double _moonRadius = 0.36;
  static const double _rayStart = 0.32;
  static const double _rayEnd = 0.43;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final centre = size.center(Offset.zero);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * _stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // The rays are gone halfway, before the bite reaches the disc.
    final rays = (1 - moon * 2).clamp(0.0, 1.0);
    if (rays > 0) {
      for (var i = 0; i < _rays; i++) {
        final direction = Offset.fromDirection(
          2 * math.pi * i / _rays + moon * math.pi / 2,
        );
        canvas.drawLine(
          centre + direction * side * _rayStart,
          centre +
              direction * side * (_rayStart + (_rayEnd - _rayStart) * rays),
          paint,
        );
      }
    }

    final radius = side * (_sunRadius + (_moonRadius - _sunRadius) * moon);
    final disc = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: radius));
    // A second disc starts clear of the first, up and to the right, and slides
    // over it: what it covers is cut away, and a crescent is left.
    final bite = Path()
      ..addOval(
        Rect.fromCircle(
          center: centre + const Offset(1, -1) * radius * (1.5 - 0.95 * moon),
          radius: radius * 0.95,
        ),
      );
    canvas.drawPath(
      moon == 0 ? disc : Path.combine(PathOperation.difference, disc, bite),
      paint,
    );
  }

  @override
  bool shouldRepaint(_SunMoonPainter oldDelegate) =>
      moon != oldDelegate.moon || color != oldDelegate.color;
}
