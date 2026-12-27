import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Lets a finger pull the page down from its top, whether the finger is on a
/// list or on something that does not scroll.
class PullToClose extends StatefulWidget {
  /// Creates the area that can be pulled.
  const PullToClose({
    super.key,
    required this.pull,
    required this.distance,
    required this.velocity,
    required this.onClose,
    required this.isClosing,
    required this.child,
  });

  /// How far it is pulled, in pixels; written here, drawn by the route.
  final ValueNotifier<double> pull;

  /// How far to pull before letting go closes.
  final double distance;

  /// The speed of a flick that closes.
  final double velocity;

  /// Asks for the page to be closed.
  final VoidCallback onClose;

  /// Whether the page is on its way out.
  final bool Function() isClosing;

  /// The page.
  final Widget child;

  @override
  State<PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<PullToClose>
    with SingleTickerProviderStateMixin {
  late final AnimationController _back;
  late double _backFrom;
  int? _finger;
  VelocityTracker? _speed;

  /// Whether a list that bounces is what pulls the page.
  late bool _bouncing;

  /// A list that bounces moves half as far as the finger.
  static const double _bounceShare = 2;

  @override
  void initState() {
    super.initState();
    _backFrom = 0;
    _bouncing = false;
    _back =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 280),
        )..addListener(() {
          final left = 1 - Curves.easeOutCubic.transform(_back.value);
          widget.pull.value = _backFrom * left;
        });
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  /// Takes a finger's step down, or back up while pulled. Returns the part it
  /// did not use, which is for the list to scroll.
  double _take(double step) {
    if (_finger == null || widget.isClosing()) return step;
    final next = widget.pull.value + step;
    _back.stop();
    widget.pull.value = next < 0 ? 0 : next;
    return next < 0 ? next : 0;
  }

  /// A list with `BouncingScrollPhysics` of its own keeps the pull to itself, so
  /// its bounce is read instead.
  bool _onScroll(ScrollUpdateNotification note) {
    final list = note.metrics;
    if (_finger == null ||
        widget.isClosing() ||
        note.dragDetails == null ||
        list.axisDirection != AxisDirection.down) {
      return false;
    }
    final past = list.minScrollExtent - list.pixels;
    if (past > 0) {
      _bouncing = true;
      _back.stop();
      widget.pull.value = past * _bounceShare;
    } else if (_bouncing) {
      _bouncing = false;
      widget.pull.value = 0;
    }
    return false;
  }

  void _onDown(PointerDownEvent event) {
    if (_finger != null) return;
    _finger = event.pointer;
    _speed = VelocityTracker.withKind(event.kind);
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer == _finger) {
      _speed?.addPosition(event.timeStamp, event.position);
    }
  }

  void _onUp(PointerEvent event) {
    if (event.pointer != _finger) return;
    final down = _speed?.getVelocity().pixelsPerSecond.dy ?? 0;
    _finger = null;
    _speed = null;
    _bouncing = false;
    final pulled = widget.pull.value;
    if (pulled <= 0 || widget.isClosing()) return;
    final lifted = event is PointerUpEvent;
    final far = pulled >= widget.distance && down > -widget.velocity;
    if (lifted && (far || down >= widget.velocity)) {
      widget.onClose();
      // The page may refuse to leave, to ask about unsaved work for example.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.isClosing()) _goBack();
      });
      WidgetsBinding.instance.scheduleFrame();
    } else {
      _goBack();
    }
  }

  void _goBack() {
    _backFrom = widget.pull.value;
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return Listener(
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onUp,
      child: GestureDetector(
        excludeFromSemantics: true,
        onVerticalDragUpdate: (details) => _take(details.primaryDelta!),
        child: ScrollConfiguration(
          behavior: behavior.copyWith(
            physics: _PullPhysics(
              take: _take,
              isPulled: () => widget.pull.value > 0,
              parent: behavior.getScrollPhysics(context),
            ),
          ),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Hands a pull past the top of a list to the page around it.
class _PullPhysics extends ScrollPhysics {
  const _PullPhysics({
    required this.take,
    required this.isPulled,
    super.parent,
  });

  final double Function(double step) take;
  final bool Function() isPulled;

  @override
  _PullPhysics applyTo(ScrollPhysics? ancestor) => _PullPhysics(
    take: take,
    isPulled: isPulled,
    parent: buildParent(ancestor),
  );

  // A page shorter than the screen can be pulled too.
  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      position.axisDirection == AxisDirection.down ||
      super.shouldAcceptUserOffset(position);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final atTop = position.pixels <= position.minScrollExtent;
    if (position.axisDirection == AxisDirection.down &&
        (isPulled() || (atTop && offset > 0))) {
      final left = take(offset);
      if (left == 0) return 0;
      return super.applyPhysicsToUserOffset(position, left);
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }
}
