import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'expanding_card_style.dart';
import 'pull_to_close.dart';

/// The card as it stands on the screen.
class CardInPlace {
  /// Creates the reading of a card.
  const CardInPlace({
    required this.rect,
    required this.size,
    required this.child,
  });

  /// Where it is on the screen.
  final Rect rect;

  /// Its own size, before any scaling around it.
  final Size size;

  /// What it shows.
  final Widget child;
}

/// The page of an `ExpandingCard`, which grows out of the card and goes back
/// into it.
class ExpandingCardRoute extends PageRoute<void> {
  /// Creates the route. [still] changes the page at once, without a move.
  ExpandingCardRoute({
    required this.style,
    required this.still,
    required this.page,
    required this.readCard,
    required this.onOpened,
  }) : _card = readCard();

  /// The look and the feel.
  final ExpandingCardStyle style;

  /// Whether to skip the move.
  final bool still;

  /// Builds the page, given how to close it.
  final Widget Function(BuildContext context, VoidCallback close) page;

  /// Reads where the card is now; null when it is no longer there.
  final CardInPlace? Function() readCard;

  /// Called when the page has filled the screen.
  final VoidCallback onOpened;

  CardInPlace? _card;

  /// The way between the card and the page. Turned back half way it keeps its
  /// curve, so the box never jumps.
  late final CurvedAnimation _way = CurvedAnimation(
    parent: controller!,
    curve: style.curve,
    reverseCurve: style.closeCurve,
  );

  /// How far the page is pulled down now, in pixels.
  final ValueNotifier<double> _pull = ValueNotifier(0);

  // What is behind shows around the page while it is pulled.
  @override
  bool get opaque => false;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => still ? Duration.zero : style.duration;

  @override
  Duration get reverseTransitionDuration =>
      still ? Duration.zero : style.closeDuration;

  @override
  TickerFuture didPush() => super.didPush()..then((_) => onOpened());

  @override
  bool didPop(void result) {
    _card = readCard();
    return super.didPop(result);
  }

  @override
  void dispose() {
    _way.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _close() {
    if (isCurrent) navigator?.maybePop();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final content = Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Builder(builder: (context) => page(context, _close)),
    );
    if (!style.pullToClose) return content;
    return PullToClose(
      pull: _pull,
      distance: style.pullDistance,
      velocity: style.pullVelocity,
      onClose: _close,
      isClosing: () => !isActive || animation.status == AnimationStatus.reverse,
      child: content,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Flight(route: this, animation: animation, page: child);
}

/// Draws the card and the page as one box on its way between the two.
class _Flight extends StatelessWidget {
  const _Flight({
    required this.route,
    required this.animation,
    required this.page,
  });

  final ExpandingCardRoute route;
  final Animation<double> animation;
  final Widget page;

  /// The share of the way in which the card gives way to the page.
  static const double _handOver = 0.45;

  /// The page as the finger holds it: smaller, and lower.
  static Rect _held(Size size, double pull, ExpandingCardStyle style) {
    // It gives less and less, so it feels held and not loose.
    final part = 1 - 1 / (1 + pull / style.pullDistance);
    final scale = 1 - (1 - style.pulledScale) * math.min(1, part * 2);
    final held = Rect.fromCenter(
      center: size.center(Offset(0, pull * 0.35)),
      width: size.width * scale,
      height: size.height * scale,
    );
    return held;
  }

  @override
  Widget build(BuildContext context) {
    final style = route.style;
    final color = style.color ?? Theme.of(context).colorScheme.surface;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final fullPage = SizedBox.fromSize(size: size, child: page);
        return AnimatedBuilder(
          animation: Listenable.merge([animation, route._pull]),
          child: fullPage,
          builder: (context, fullPage) {
            final card = route._card;
            final t = route._way.value;
            final pull = route._pull.value;
            final open = _held(size, pull, style);
            final rect = card == null ? open : Rect.lerp(card.rect, open, t)!;
            final pulled = math.min(1.0, pull / style.pullDistance);
            final cardRadius =
                style.radius *
                (card == null ? 1 : card.rect.width / card.size.width);
            final corners = BorderRadius.circular(
              cardRadius + (style.radius * pulled - cardRadius) * t,
            );
            final cardShows = card == null
                ? 0.0
                : (1 - t / _handOver).clamp(0.0, 1.0);
            return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: style.scrimColor.withValues(
                        alpha:
                            style.scrimColor.a *
                            t.clamp(0.0, 1.0) *
                            (1 - pulled * 0.4),
                      ),
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: rect,
                  child: Opacity(
                    // With no card to go back to, the page just fades.
                    opacity: card == null ? animation.value : 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: corners,
                        boxShadow: t < 1 ? style.shadow : null,
                      ),
                      child: ClipRRect(
                        borderRadius: corners,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _FitWidth(
                              child: IgnorePointer(
                                ignoring: !animation.isCompleted,
                                child: fullPage,
                              ),
                            ),
                            if (cardShows > 0)
                              IgnorePointer(
                                child: ExcludeSemantics(
                                  child: Opacity(
                                    opacity: cardShows,
                                    child: _FitWidth(
                                      child: SizedBox.fromSize(
                                        size: card!.size,
                                        child: card.child,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Scales [child] to the width there is, from the top, without laying it out
/// again.
class _FitWidth extends StatelessWidget {
  const _FitWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.fitWidth,
    alignment: Alignment.topCenter,
    child: child,
  );
}
