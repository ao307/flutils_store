import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'stacked_cards_style.dart';

/// Draws something over the front card while it is dragged, such as a tick or a
/// cross. [progress] goes from 0 to 1, where letting go sends the card away
/// towards [direction].
typedef StackedCardsOverlayBuilder =
    Widget Function(
      BuildContext context,
      AxisDirection direction,
      double progress,
    );

/// Where a card is at one moment.
class PilePose {
  /// Creates a pose.
  const PilePose({
    required this.depth,
    this.offset = Offset.zero,
    this.tilt = 0,
  });

  /// How many cards are in front of it; a fraction while the pile moves.
  final double depth;

  /// How far it is from its place.
  final Offset offset;

  /// How far it is turned, in radians.
  final double tilt;
}

/// One card in its place. Front, back and leaving cards share this one widget,
/// so a card keeps its own state (a playing video, typed text) as it moves.
class PileCard extends StatelessWidget {
  /// Creates a card that is moved to [pose] whenever [motion] tells.
  const PileCard({
    super.key,
    required this.style,
    required this.shownCount,
    required this.motion,
    required this.pose,
    required this.isFront,
    required this.child,
    this.overlay,
  });

  /// The look of the pile.
  final StackedCardsStyle style;

  /// How many cards show at rest; one further back is not visible yet.
  final int shownCount;

  /// Tells when [pose] has changed.
  final Listenable motion;

  /// Reads where the card is now.
  final PilePose Function() pose;

  /// Whether it can be used: touched, focused and read out.
  final bool isFront;

  /// What is drawn over the card.
  final Widget? overlay;

  /// The card itself.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final peek = Offset(rtl ? -style.peek.dx : style.peek.dx, style.peek.dy);
    // Shrinking towards the edge that sticks out keeps the whole of `peek`
    // in sight, whatever the size of the card.
    final edge = Alignment(peek.dx.sign, peek.dy.sign);
    final overlay = this.overlay;
    return AnimatedBuilder(
      animation: motion,
      // Moving a card repaints none of it.
      child: RepaintBoundary(
        child: IgnorePointer(
          ignoring: !isFront,
          child: ExcludeSemantics(
            excluding: !isFront,
            // A pointer is not the only way in: the Tab key must not reach a
            // button on a hidden card.
            child: ExcludeFocus(
              excluding: !isFront,
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  child,
                  if (overlay != null) Positioned.fill(child: overlay),
                ],
              ),
            ),
          ),
        ),
      ),
      builder: (context, child) {
        final now = pose();
        final arriving = (shownCount - now.depth).clamp(0.0, 1.0);
        final faded = (1 - style.fadeStep * now.depth).clamp(0.0, 1.0);
        return Transform.translate(
          offset: now.offset + peek * now.depth,
          child: Transform.rotate(
            angle: now.tilt + style.fanStep * now.depth,
            child: Transform.scale(
              scale: math.max(0, 1 - style.scaleStep * now.depth),
              alignment: edge,
              child: Opacity(opacity: arriving * faded, child: child),
            ),
          ),
        );
      },
    );
  }
}

/// What the owner of the pile draws over the front card, redrawn with the drag.
class PileOverlay extends StatelessWidget {
  /// Creates an overlay that is built again whenever [motion] tells.
  const PileOverlay({
    super.key,
    required this.motion,
    required this.read,
    required this.builder,
  });

  /// Tells when the card has moved.
  final Listenable motion;

  /// Reads where the card is going and how near it is to leaving.
  final (AxisDirection, double)? Function() read;

  /// Builds what the owner wants to show.
  final StackedCardsOverlayBuilder builder;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: motion,
        builder: (context, _) {
          final heading = read();
          if (heading == null) return const SizedBox.shrink();
          final (direction, progress) = heading;
          return builder(context, direction, progress);
        },
      ),
    );
  }
}
