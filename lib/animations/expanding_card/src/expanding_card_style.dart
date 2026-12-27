import 'package:flutter/widgets.dart';

/// How an `ExpandingCard` looks and moves.
@immutable
class ExpandingCardStyle {
  /// Creates a style; every value has a default.
  const ExpandingCardStyle({
    this.radius = 28,
    this.color,
    this.shadow = const [],
    this.scrimColor = const Color(0x8A000000),
    this.pressedScale = 0.97,
    this.duration = const Duration(milliseconds: 560),
    this.curve = const Cubic(0.2, 0.9, 0.2, 1),
    this.closeDuration = const Duration(milliseconds: 440),
    this.closeCurve = Curves.easeInOutCubic,
    this.pullToClose = true,
    this.pullDistance = 110,
    this.pullVelocity = 800,
    this.pulledScale = 0.82,
  }) : assert(radius >= 0, 'radius cannot be negative'),
       assert(
         pressedScale > 0 && pressedScale <= 1,
         'pressedScale must be more than 0, up to 1',
       ),
       assert(pullDistance > 0, 'pullDistance must be more than 0'),
       assert(
         pulledScale > 0 && pulledScale <= 1,
         'pulledScale must be more than 0, up to 1',
       );

  /// The corners of the card. They straighten as it fills the screen.
  final double radius;

  /// What is behind the card and the page while they move. The theme's surface
  /// by default.
  final Color? color;

  /// The shadow of the card, which it keeps on its way.
  final List<BoxShadow> shadow;

  /// What darkens the rest of the screen while the card is open.
  final Color scrimColor;

  /// How small the card gets under a finger; 1 keeps it still.
  final double pressedScale;

  /// How long it takes to open.
  final Duration duration;

  /// The curve of [duration].
  final Curve curve;

  /// How long it takes to close.
  final Duration closeDuration;

  /// The curve of [closeDuration].
  final Curve closeCurve;

  /// Whether pulling the page down from its top closes it.
  final bool pullToClose;

  /// How far to pull before letting go closes it, in pixels.
  final double pullDistance;

  /// The speed of a flick down that closes it, in pixels a second.
  final double pullVelocity;

  /// How small the page gets when it is pulled [pullDistance] and beyond.
  final double pulledScale;

  /// The same style with some values changed.
  ExpandingCardStyle copyWith({
    double? radius,
    Color? color,
    List<BoxShadow>? shadow,
    Color? scrimColor,
    double? pressedScale,
    Duration? duration,
    Curve? curve,
    Duration? closeDuration,
    Curve? closeCurve,
    bool? pullToClose,
    double? pullDistance,
    double? pullVelocity,
    double? pulledScale,
  }) => ExpandingCardStyle(
    radius: radius ?? this.radius,
    color: color ?? this.color,
    shadow: shadow ?? this.shadow,
    scrimColor: scrimColor ?? this.scrimColor,
    pressedScale: pressedScale ?? this.pressedScale,
    duration: duration ?? this.duration,
    curve: curve ?? this.curve,
    closeDuration: closeDuration ?? this.closeDuration,
    closeCurve: closeCurve ?? this.closeCurve,
    pullToClose: pullToClose ?? this.pullToClose,
    pullDistance: pullDistance ?? this.pullDistance,
    pullVelocity: pullVelocity ?? this.pullVelocity,
    pulledScale: pulledScale ?? this.pulledScale,
  );
}
