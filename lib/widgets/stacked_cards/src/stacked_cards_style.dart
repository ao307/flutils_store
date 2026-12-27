import 'package:flutter/widgets.dart';

/// How a pile of cards looks and moves.
///
/// ```dart
/// const StackedCardsStyle(visibleCount: 4, peek: Offset(0, 20))
/// ```
class StackedCardsStyle {
  /// Creates a style; every option has the look of the video by default.
  const StackedCardsStyle({
    this.visibleCount = 3,
    this.peek = const Offset(0, -16),
    this.scaleStep = 0.06,
    this.fadeStep = 0,
    this.fanStep = 0,
    this.alignment = Alignment.center,
    this.maxTilt = 0.22,
    this.swipeDistance = 0.3,
    this.swipeVelocity = 700,
    this.duration = const Duration(milliseconds: 380),
    this.curve = Curves.easeOutCubic,
    this.returnDuration = const Duration(milliseconds: 450),
    this.returnCurve = Curves.easeOutBack,
  }) : assert(visibleCount > 0, 'visibleCount must be at least 1'),
       assert(
         scaleStep >= 0 && scaleStep * visibleCount < 1,
         'scaleStep * visibleCount must stay below 1, or a card disappears',
       ),
       assert(fadeStep >= 0 && fadeStep <= 1, 'fadeStep is from 0 to 1'),
       assert(
         swipeDistance > 0 && swipeDistance <= 1,
         'swipeDistance is a share of the card, above 0 and up to 1',
       ),
       assert(swipeVelocity > 0, 'swipeVelocity must be above zero');

  /// How many cards show at rest, the front one included.
  final int visibleCount;

  /// How far each card sticks out from behind the one before it, in logical
  /// pixels. A negative `dy` shows them above the front card, a positive one
  /// below; a positive `dx` shows them at the end side, which is the left in a
  /// right-to-left app.
  final Offset peek;

  /// How much smaller each card is than the one before it: 0.06 is 6%.
  final double scaleStep;

  /// How much more transparent each card is than the one before it, from 0,
  /// not at all, to 1.
  final double fadeStep;

  /// How much each card is turned against the one before it, in radians. Try
  /// 0.05 for a loose, hand-laid pile.
  final double fanStep;

  /// Where cards of different sizes line up.
  final AlignmentGeometry alignment;

  /// How far the front card turns when dragged by its whole width, in radians;
  /// 0 keeps it straight.
  final double maxTilt;

  /// How far to drag before letting go sends the card away, as a share of its
  /// width, or of its height when dragged up or down.
  final double swipeDistance;

  /// How fast a flick sends the card away however short it was, in logical
  /// pixels a second.
  final double swipeVelocity;

  /// How long a card takes to leave, and the ones behind it to come forward.
  final Duration duration;

  /// The pace of leaving and coming forward.
  final Curve curve;

  /// How long a card takes to come back, when let go too early or undone.
  final Duration returnDuration;

  /// The pace of coming back; the default goes a little past and settles.
  final Curve returnCurve;

  /// A copy with the given options replaced.
  StackedCardsStyle copyWith({
    int? visibleCount,
    Offset? peek,
    double? scaleStep,
    double? fadeStep,
    double? fanStep,
    AlignmentGeometry? alignment,
    double? maxTilt,
    double? swipeDistance,
    double? swipeVelocity,
    Duration? duration,
    Curve? curve,
    Duration? returnDuration,
    Curve? returnCurve,
  }) => StackedCardsStyle(
    visibleCount: visibleCount ?? this.visibleCount,
    peek: peek ?? this.peek,
    scaleStep: scaleStep ?? this.scaleStep,
    fadeStep: fadeStep ?? this.fadeStep,
    fanStep: fanStep ?? this.fanStep,
    alignment: alignment ?? this.alignment,
    maxTilt: maxTilt ?? this.maxTilt,
    swipeDistance: swipeDistance ?? this.swipeDistance,
    swipeVelocity: swipeVelocity ?? this.swipeVelocity,
    duration: duration ?? this.duration,
    curve: curve ?? this.curve,
    returnDuration: returnDuration ?? this.returnDuration,
    returnCurve: returnCurve ?? this.returnCurve,
  );
}
