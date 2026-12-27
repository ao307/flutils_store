import 'package:flutter/widgets.dart';

/// What a `GoldenCrack` shows.
enum GoldenCrackStatus {
  /// Untouched.
  whole,

  /// In pieces: something is wrong.
  broken,

  /// Put together again, with gold where the cracks were.
  mended,
}

/// How a `GoldenCrack` looks and moves.
///
/// Every colour left out follows the app's theme, in light and dark.
@immutable
class GoldenCrackStyle {
  /// Creates a style; every value has a default.
  const GoldenCrackStyle({
    this.color,
    this.brokenColor,
    this.edgeColor,
    this.gold = const [
      Color(0xFFC08A2B),
      Color(0xFFF6DD94),
      Color(0xFFD29C34),
      Color(0xFFFFF3C9),
      Color(0xFFB9811F),
    ],
    this.goldEdge = const Color(0xFF7D5414),
    this.shadow = const [],
    this.radius = 22,
    this.cracks = 7,
    this.gap = 3.5,
    this.tilt = 0.012,
    this.seamWidth = 3,
    this.breakDuration = const Duration(milliseconds: 620),
    this.mendDuration = const Duration(milliseconds: 1500),
  }) : assert(radius >= 0, 'radius cannot be negative'),
       assert(
         cracks >= 3 && cracks <= 16,
         'cracks must be from 3 to 16: fewer cannot make pieces',
       ),
       assert(gap >= 0, 'gap cannot be negative'),
       assert(seamWidth > 0, 'seamWidth must be more than 0');

  /// The surface behind the child. The theme's `surfaceContainerHigh` by
  /// default.
  final Color? color;

  /// What the surface leans to while it is broken. The theme's `errorContainer`
  /// by default, or a redder [color] when that is given; give it [color] itself
  /// for no change.
  final Color? brokenColor;

  /// The thin line around each piece. A light tint of the theme's `onSurface`
  /// by default.
  final Color? edgeColor;

  /// The colours that run through the gold, from one end of the surface to the
  /// other: two or more.
  final List<Color> gold;

  /// The darker line that lifts the gold off a light surface.
  final Color goldEdge;

  /// Shadows under the pieces. None by default.
  final List<BoxShadow> shadow;

  /// The corners of the surface.
  final double radius;

  /// How many cracks leave the point it was hit at, so also how many pieces
  /// there are.
  final int cracks;

  /// How far the pieces move away, in logical pixels.
  final double gap;

  /// The most a piece turns, in radians. A wide surface needs very little.
  final double tilt;

  /// The width of the gold where the cracks meet; it thins on its way out.
  final double seamWidth;

  /// How long the cracks take to run and the pieces to come apart.
  final Duration breakDuration;

  /// How long the pieces take to close and the gold to fill the cracks.
  final Duration mendDuration;

  /// The same style with some values changed.
  GoldenCrackStyle copyWith({
    Color? color,
    Color? brokenColor,
    Color? edgeColor,
    List<Color>? gold,
    Color? goldEdge,
    List<BoxShadow>? shadow,
    double? radius,
    int? cracks,
    double? gap,
    double? tilt,
    double? seamWidth,
    Duration? breakDuration,
    Duration? mendDuration,
  }) => GoldenCrackStyle(
    color: color ?? this.color,
    brokenColor: brokenColor ?? this.brokenColor,
    edgeColor: edgeColor ?? this.edgeColor,
    gold: gold ?? this.gold,
    goldEdge: goldEdge ?? this.goldEdge,
    shadow: shadow ?? this.shadow,
    radius: radius ?? this.radius,
    cracks: cracks ?? this.cracks,
    gap: gap ?? this.gap,
    tilt: tilt ?? this.tilt,
    seamWidth: seamWidth ?? this.seamWidth,
    breakDuration: breakDuration ?? this.breakDuration,
    mendDuration: mendDuration ?? this.mendDuration,
  );
}
