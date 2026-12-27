import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// The outline of the area that already shows the new theme.
///
/// Must return a closed path around [center] that covers at least a circle of
/// [radius]: the reveal ends when that circle covers the whole screen, so a
/// smaller shape would leave the corners to jump at the end.
typedef ThemeRevealShape = Path Function(Offset center, double radius);

/// How a theme change moves: its speed, its shape and where it starts.
///
/// ```dart
/// const ThemeRevealStyle(
///   duration: Duration(milliseconds: 900),
///   shape: ThemeRevealStyle.star,
/// )
/// ```
class ThemeRevealStyle {
  /// Creates a style; every option has the look of the video by default.
  const ThemeRevealStyle({
    this.duration = const Duration(milliseconds: 650),
    this.curve = Curves.easeInOutCubic,
    this.shape = circle,
    this.from = Alignment.center,
  });

  /// How long the new theme takes to cover the whole screen.
  final Duration duration;

  /// The pace of the growth. A curve that goes past 1 or below 0 is cut there.
  final Curve curve;

  /// What grows out of the button: [circle], [diamond], [star], or your own.
  final ThemeRevealShape shape;

  /// The starting point inside the widget that starts the change; its centre by
  /// default. `Alignment(0, 1)` starts from the middle of its bottom edge.
  final AlignmentGeometry from;

  /// A round reveal.
  static Path circle(Offset center, double radius) =>
      Path()..addOval(Rect.fromCircle(center: center, radius: radius));

  /// A square standing on its corner.
  static Path diamond(Offset center, double radius) {
    // The sides, not the corners, have to clear the circle.
    final reach = radius * math.sqrt2;
    return _star(center, points: 2, inner: reach, outer: reach);
  }

  /// A five-pointed star.
  static Path star(Offset center, double radius) =>
      // The inner corners are the closest points to the centre.
      _star(center, points: 5, inner: radius, outer: radius * 1.9);

  /// Alternates between the [outer] and [inner] distance, starting at the top.
  static Path _star(
    Offset center, {
    required int points,
    required double inner,
    required double outer,
  }) {
    final corners = [
      for (var i = 0; i < points * 2; i++)
        center +
            Offset.fromDirection(
              -math.pi / 2 + math.pi * i / points,
              i.isEven ? outer : inner,
            ),
    ];
    return Path()..addPolygon(corners, true);
  }

  /// A copy with the given options replaced.
  ThemeRevealStyle copyWith({
    Duration? duration,
    Curve? curve,
    ThemeRevealShape? shape,
    AlignmentGeometry? from,
  }) => ThemeRevealStyle(
    duration: duration ?? this.duration,
    curve: curve ?? this.curve,
    shape: shape ?? this.shape,
    from: from ?? this.from,
  );

  @override
  bool operator ==(Object other) =>
      other is ThemeRevealStyle &&
      other.duration == duration &&
      other.curve == curve &&
      other.shape == shape &&
      other.from == from;

  @override
  int get hashCode => Object.hash(duration, curve, shape, from);
}
