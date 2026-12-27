import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'pile_card.dart';
import 'pile_gestures.dart';
import 'stacked_cards_controller.dart';
import 'stacked_cards_style.dart';

/// A pile of cards: drag the front one away and the next comes forward.
///
/// A card is any widget: a picture, a form, a whole little page. The front one
/// stays fully usable, buttons included.
///
/// ```dart
/// StackedCards(
///   itemCount: photos.length,
///   itemBuilder: (context, index) => Image(image: photos[index]),
///   onSwiped: (index, direction) => print('$index went $direction'),
/// )
/// ```
///
/// Each card is laid out as if it stood here alone, and the pile adds the room
/// for the edges that stick out. A card on its way out is drawn over what is
/// around the pile.
class StackedCards extends StatefulWidget {
  /// Builds the cards on demand, so the list can be of any length.
  const StackedCards({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.style = const StackedCardsStyle(),
    this.directions = const {AxisDirection.left, AxisDirection.right},
    this.loop = true,
    this.enabled = true,
    this.initialIndex = 0,
    this.overlayBuilder,
    this.empty = const SizedBox.shrink(),
    this.onSwiped,
    this.onChanged,
    this.onFinished,
  }) : assert(itemCount >= 0, 'itemCount cannot be negative'),
       assert(
         initialIndex >= 0 && (itemCount == 0 || initialIndex < itemCount),
         'initialIndex must be one of the items',
       );

  /// Makes a pile of the widgets in [children].
  StackedCards.children({
    Key? key,
    required List<Widget> children,
    StackedCardsController? controller,
    StackedCardsStyle style = const StackedCardsStyle(),
    Set<AxisDirection> directions = const {
      AxisDirection.left,
      AxisDirection.right,
    },
    bool loop = true,
    bool enabled = true,
    int initialIndex = 0,
    StackedCardsOverlayBuilder? overlayBuilder,
    Widget empty = const SizedBox.shrink(),
    void Function(int index, AxisDirection direction)? onSwiped,
    ValueChanged<int?>? onChanged,
    VoidCallback? onFinished,
  }) : this(
         key: key,
         itemCount: children.length,
         itemBuilder: (_, index) => children[index],
         controller: controller,
         style: style,
         directions: directions,
         loop: loop,
         enabled: enabled,
         initialIndex: initialIndex,
         overlayBuilder: overlayBuilder,
         empty: empty,
         onSwiped: onSwiped,
         onChanged: onChanged,
         onFinished: onFinished,
       );

  /// How many items there are. The list may change at any time: the card in
  /// front stays. When it gets shorter, the cards swiped last are taken to be
  /// the ones removed; after removing others, call
  /// [StackedCardsController.jumpTo].
  final int itemCount;

  /// Builds the card of an item. With [loop] on and few items, one item can be
  /// on two cards while the pile moves, so don't give a card a `GlobalKey`.
  final IndexedWidgetBuilder itemBuilder;

  /// Moves the pile from outside; without one it only follows the finger.
  final StackedCardsController? controller;

  /// The look of the pile and the feel of the drag.
  final StackedCardsStyle style;

  /// Where the user can send a card. With only left and right, a page around
  /// the pile still scrolls up and down through it, and the other way round.
  final Set<AxisDirection> directions;

  /// Whether a card that left goes to the back, so the pile never ends. When
  /// false it ends with [empty] and [onFinished].
  final bool loop;

  /// Whether the front card can be dragged. The controller works either way.
  final bool enabled;

  /// The item in front at the start.
  final int initialIndex;

  /// Draws over the front card while it is dragged; nothing by default.
  final StackedCardsOverlayBuilder? overlayBuilder;

  /// What is left when the last card has gone, or when there are no items.
  final Widget empty;

  /// Called when a card is sent away, with its item and where it went.
  final void Function(int index, AxisDirection direction)? onSwiped;

  /// Called when another card comes to the front, or when a change of the list
  /// gives the front one another index: with that index, or null when no card is
  /// left.
  final ValueChanged<int?>? onChanged;

  /// Called when the last card is sent away. Never with [loop] on.
  final VoidCallback? onFinished;

  @override
  State<StackedCards> createState() => _StackedCardsState();
}

/// A card on its way out of the screen.
class _Leaving {
  _Leaving({
    required this.number,
    required this.card,
    required this.from,
    required this.to,
    required this.depth,
    required this.tiltSign,
    required this.motion,
  });

  final int number;
  final Widget card;
  final Offset from;
  final Offset to;

  /// How far back it still was when it left.
  final double depth;
  final double tiltSign;
  final AnimationController motion;
}

/// Where a card that left has gone, to bring it back from there.
typedef _Gone = ({int position, int number, Offset offset, double tiltSign});

class _StackedCardsState extends State<StackedCards>
    with TickerProviderStateMixin
    implements StackedCardsHandle {
  /// Counts the cards that came to the front. It goes on past the last item
  /// when the pile loops, which gives each card in sight a number of its own
  /// even when two of them show the same item.
  late int _position;

  /// What to add to a position to get the card's own number, which stays the
  /// same when the list changes and positions move.
  late int _shift;

  /// The cards of the last build, by number: one that leaves is still shown
  /// when its item is no longer in the list.
  late Map<int, Widget> _built;

  /// How far the front card is from its place.
  late final ValueNotifier<Offset> _offset;

  /// Brings the front card back to its place.
  late final AnimationController _return;

  /// Brings the pile forward after a card left; [_lagFrom] is how far back it
  /// was, in cards, when this started.
  late final AnimationController _advance;
  late double _lagFrom;

  /// The front card's share of that. It is as far back as the rest after a
  /// swipe, but a card that was undone comes from outside, not from the back.
  late double _frontShare;

  late final List<_Leaving> _leaving;
  late final List<_Gone> _gone;

  late Size _cardSize;
  late Offset _returnFrom;
  late Offset _grabOffset;
  late Offset _grabPoint;

  /// A card held by its lower half turns the other way, as paper would.
  late double _tiltSign;
  late bool _dragging;

  /// Whether anything is out of its place.
  late bool _moving;

  StackedCardsStyle get _style => widget.style;

  @override
  void initState() {
    super.initState();
    _shift = 0;
    _built = const {};
    _lagFrom = 0;
    _frontShare = 1;
    _cardSize = const Size(1, 1);
    _returnFrom = Offset.zero;
    _grabOffset = Offset.zero;
    _grabPoint = Offset.zero;
    _tiltSign = 1;
    _dragging = false;
    _moving = false;
    _position = widget.initialIndex;
    _offset = ValueNotifier(Offset.zero);
    _return = AnimationController(vsync: this)
      ..addListener(_onReturn)
      ..addStatusListener(_onStop);
    _advance = AnimationController(vsync: this, value: 1)
      ..addStatusListener(_onStop);
    _leaving = [];
    _gone = [];
    widget.controller?.attach(this);
    // From now on it has an index to tell.
    _tellAfterFrame(callBack: false);
  }

  @override
  void didUpdateWidget(StackedCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach(this);
      widget.controller?.attach(this);
      _tellAfterFrame(callBack: false);
    }
    if (oldWidget.itemCount != widget.itemCount ||
        oldWidget.loop != widget.loop) {
      _keepFront(oldWidget);
    } else if (_dragging &&
        (!widget.enabled ||
            !setEquals(oldWidget.directions, widget.directions))) {
      // The finger's recognizer may be gone, and would never report the end.
      _onDragCancel();
    }
  }

  @override
  void dispose() {
    widget.controller?.detach(this);
    for (final card in _leaving) {
      card.motion.dispose();
    }
    _return.dispose();
    _advance.dispose();
    _offset.dispose();
    super.dispose();
  }

  // What is in front ---------------------------------------------------------

  bool _hasCard(int position) => widget.loop
      ? widget.itemCount > 0
      : position >= 0 && position < widget.itemCount;

  int _itemAt(int position) =>
      widget.loop ? position % widget.itemCount : position;

  @override
  int? get frontIndex => _front(widget, _position);

  @override
  bool get canUndo => _gone.isNotEmpty;

  /// The list changed: stay on the card in front.
  ///
  /// Nobody says which items were removed, so the cards swiped last are taken
  /// to be the ones, as when each is dropped from the list once it is swiped.
  void _keepFront(StackedCards old) {
    final before = _front(old, _position);
    final ended = !old.loop && _position >= old.itemCount;
    var position = old.loop && old.itemCount > 0
        ? _position % old.itemCount
        : _position;
    final removed = old.itemCount - widget.itemCount;
    if (removed > 0) {
      final swiped = _gone.reversed
          .take(removed)
          .map(
            (card) => old.loop ? card.position % old.itemCount : card.position,
          )
          .toSet();
      position -= swiped.where((item) => item < position).length;
    }
    final last = widget.loop
        ? (ended ? 0 : widget.itemCount - 1)
        : widget.itemCount;
    position = math.max(0, math.min(position, last));

    // Cards already in sight, one flying out included, stay who they were.
    _shift += _position - position;
    if (removed > 0 || position != _position) _gone.clear();
    _position = position;
    if (!_hasCard(_position)) {
      _dragging = false;
      _return.stop();
      _offset.value = Offset.zero;
    }
    if (frontIndex != before) _tellAfterFrame(callBack: true);
  }

  static int? _front(StackedCards pile, int position) => pile.loop
      ? (pile.itemCount == 0 ? null : position % pile.itemCount)
      : (position < pile.itemCount ? position : null);

  /// Listeners may rebuild widgets, which is not allowed while one is built.
  void _tellAfterFrame({required bool callBack}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (callBack) return _frontChanged();
      widget.controller?.frontChanged();
    });
  }

  void _reset(int position) {
    _return.stop();
    _advance.value = 1;
    for (final card in _leaving) {
      card.motion.dispose();
    }
    _leaving.clear();
    _gone.clear();
    _dragging = false;
    _moving = false;
    _offset.value = Offset.zero;
    _position = position;
  }

  void _frontChanged() {
    widget.onChanged?.call(frontIndex);
    widget.controller?.frontChanged();
  }

  // Geometry -----------------------------------------------------------------

  static Offset _unit(AxisDirection direction) => switch (direction) {
    AxisDirection.left => const Offset(-1, 0),
    AxisDirection.right => const Offset(1, 0),
    AxisDirection.up => const Offset(0, -1),
    AxisDirection.down => const Offset(0, 1),
  };

  /// How far [offset] goes along [direction]; negative when it goes away.
  static double _along(Offset offset, AxisDirection direction) {
    final unit = _unit(direction);
    return offset.dx * unit.dx + offset.dy * unit.dy;
  }

  /// The room on each side for the edges of the cards behind.
  EdgeInsetsDirectional get _room {
    final behind = _style.peek * (_shownCount - 1).toDouble();
    return EdgeInsetsDirectional.fromSTEB(
      math.max(0, -behind.dx),
      math.max(0, -behind.dy),
      math.max(0, behind.dx),
      math.max(0, behind.dy),
    );
  }

  /// Reads the size of the cards, without [_room]. Only when a move starts: a
  /// pile inside a lazy list is built while the page is being measured, when
  /// no size may be read.
  void _measure() {
    final box = context.findRenderObject()! as RenderBox;
    final size = _room.deflateSize(box.size);
    _cardSize = Size(math.max(1, size.width), math.max(1, size.height));
  }

  double _extent(AxisDirection direction) =>
      axisDirectionToAxis(direction) == Axis.horizontal
      ? _cardSize.width
      : _cardSize.height;

  /// Which allowed way [offset] leans to most; null when to none.
  AxisDirection? _headingOf(Offset offset) {
    AxisDirection? heading;
    var furthest = 0.0;
    for (final direction in widget.directions) {
      final distance = _along(offset, direction);
      if (distance > furthest) {
        furthest = distance;
        heading = direction;
      }
    }
    return heading;
  }

  /// How much of the front card's place is free, from 0 to 1. A card sent by
  /// the controller may go where a finger can't, so every way counts.
  double _freed(Offset offset) {
    final size = _cardSize;
    return math.min(
      1,
      math.max(offset.dx.abs() / size.width, offset.dy.abs() / size.height),
    );
  }

  double get _lag =>
      _lagFrom * (1 - _style.curve.transform(_advance.value).clamp(0.0, 1.0));

  /// Where a card must be moved to for nothing of it to stay on screen.
  Offset _outside(AxisDirection direction, Offset from) {
    final box = context.findRenderObject()! as RenderBox;
    final screen = MediaQuery.sizeOf(context);
    final place = box.localToGlobal(Offset.zero) & box.size;
    // A turned card reaches further than its own half width.
    final spare = place.size.longestSide * 0.5;
    final distance =
        spare +
        switch (direction) {
          AxisDirection.left => place.right,
          AxisDirection.right => screen.width - place.left,
          AxisDirection.up => place.bottom,
          AxisDirection.down => screen.height - place.top,
        };
    // Half of the sideways drift goes on, so the path bends instead of
    // turning a corner.
    final unit = _unit(direction);
    final drift = Offset(
      unit.dx == 0 ? from.dx * 1.5 : 0,
      unit.dy == 0 ? from.dy * 1.5 : 0,
    );
    return unit * math.max(distance, _along(from, direction)) + drift;
  }

  // The finger ---------------------------------------------------------------

  void _onDragStart(DragStartDetails details) {
    _measure();
    _return.stop();
    _dragging = true;
    if (!_moving) setState(() => _moving = true);
    _grabPoint = details.localPosition;
    _grabOffset = _offset.value;
    final box = context.findRenderObject()! as RenderBox;
    final middle = box.localToGlobal(box.size.center(Offset.zero)).dy;
    _tiltSign = details.globalPosition.dy > middle ? -1 : 1;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    // The position, not the delta: a one-way recognizer reports the delta of
    // its own axis only, and the card would slide on a rail.
    _offset.value = _grabOffset + details.localPosition - _grabPoint;
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final heading = _headingOf(_offset.value);
    if (heading == null) return _comeBack();
    final far =
        _along(_offset.value, heading) >=
        _extent(heading) * _style.swipeDistance;
    final speed = _along(details.velocity.pixelsPerSecond, heading);
    // A card thrown back towards its place is not leaving, however far it is.
    final thrownBack = speed < -_style.swipeVelocity;
    if ((far && !thrownBack) || speed > _style.swipeVelocity) {
      _send(heading);
    } else {
      _comeBack();
    }
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _comeBack();
  }

  // Moving -------------------------------------------------------------------

  Duration _timeOf(Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  void _onReturn() => _offset.value =
      _returnFrom * (1 - _style.returnCurve.transform(_return.value));

  void _onStop(AnimationStatus status) {
    if (status.isCompleted) _rest();
  }

  void _rest() {
    if (!_moving || _dragging) return;
    if (_return.isAnimating || _advance.isAnimating) return;
    setState(() => _moving = false);
  }

  void _comeBack() {
    _returnFrom = _offset.value;
    if (_returnFrom == Offset.zero) return _rest();
    _return.duration = _timeOf(_style.returnDuration);
    _return.forward(from: 0);
  }

  void _pullForward(double lag) {
    _lagFrom = lag;
    _advance.duration = _timeOf(_style.duration);
    _advance.forward(from: 0);
  }

  @override
  bool swipe(AxisDirection direction) {
    if (_dragging || !_hasCard(_position)) return false;
    _tiltSign = 1;
    _send(direction);
    return true;
  }

  void _send(AxisDirection direction) {
    _measure();
    _return.stop();
    final item = _itemAt(_position);
    final number = _position + _shift;
    final from = _offset.value;
    final to = _outside(direction, from);
    final lag = _lag;
    final frontDepth = lag * _frontShare;
    _frontShare = 1;
    final card = _Leaving(
      number: number,
      card: _built[number] ?? widget.itemBuilder(context, item),
      from: from,
      to: to,
      depth: frontDepth,
      tiltSign: _tiltSign,
      motion: AnimationController(
        vsync: this,
        duration: _timeOf(_style.duration),
      ),
    );
    setState(() {
      _moving = true;
      _leaving.add(card);
      _gone.add((
        position: _position,
        number: number,
        offset: to,
        tiltSign: _tiltSign,
      ));
      // An endless pile does not need an endless memory.
      if (_gone.length > widget.itemCount) _gone.removeAt(0);
      _position++;
    });
    // The next card is now the front one: what the drag had not freed yet is
    // what it still has to come forward.
    _pullForward(lag + 1 - _freed(from));
    _offset.value = Offset.zero;
    card.motion.forward().whenComplete(() => _forget(card));

    widget.onSwiped?.call(item, direction);
    if (!mounted) return;
    _frontChanged();
    if (mounted && !_hasCard(_position)) widget.onFinished?.call();
  }

  void _forget(_Leaving card) {
    if (!mounted || !_leaving.contains(card)) return;
    setState(() => _leaving.remove(card));
    card.motion.dispose();
  }

  @override
  bool undo() {
    if (_dragging || _gone.isEmpty) return false;
    // Once the last card has gone there is none to measure.
    if (_hasCard(_position)) _measure();
    final last = _gone.removeLast();
    // It may still be on its way out: then it turns around where it is.
    final onItsWay = _leaving.where((card) => card.number == last.number);
    var start = last.offset;
    var depth = 0.0;
    if (onItsWay.isNotEmpty) {
      final card = onItsWay.first;
      start = _leavingOffset(card);
      depth = _leavingDepth(card);
      _leaving.remove(card);
      card.motion.dispose();
    }
    _return.stop();
    final lag = math.max(0.0, _lag + _freed(start) - 1);
    _frontShare = lag == 0 ? 0 : depth / lag;
    setState(() {
      _moving = true;
      _position = last.position;
    });
    _tiltSign = last.tiltSign;
    _offset.value = start;
    _pullForward(lag);
    _comeBack();
    _frontChanged();
    return true;
  }

  @override
  void jumpTo(int index) {
    if (index < 0 || index >= widget.itemCount) {
      throw RangeError.index(index, this, 'index', null, widget.itemCount);
    }
    setState(() => _reset(index));
    _frontChanged();
  }

  // Drawing ------------------------------------------------------------------

  Offset _leavingOffset(_Leaving card) => Offset.lerp(
    card.from,
    card.to,
    _style.curve.transform(card.motion.value),
  )!;

  double _leavingDepth(_Leaving card) => card.depth * (1 - card.motion.value);

  double _tilt(Offset offset, double sign) =>
      (offset.dx / _cardSize.width).clamp(-1.5, 1.5) * _style.maxTilt * sign;

  /// Where the front card is going, and how near it is to leaving.
  (AxisDirection, double)? _heading() {
    final offset = _offset.value;
    final heading = _headingOf(offset);
    if (heading == null) return null;
    final needed = _extent(heading) * _style.swipeDistance;
    return (heading, math.min(1, _along(offset, heading) / needed));
  }

  PilePose _frontPose() => PilePose(
    depth: _lag * _frontShare,
    offset: _offset.value,
    tilt: _tilt(_offset.value, _tiltSign),
  );

  /// [behind] is how many cards are in front of it.
  PilePose _backPose(int behind) =>
      PilePose(depth: math.max(0, behind + _lag - _freed(_offset.value)));

  PilePose _leavingPose(_Leaving card) {
    final offset = _leavingOffset(card);
    return PilePose(
      depth: _leavingDepth(card),
      offset: offset,
      tilt: _tilt(offset, card.tiltSign),
    );
  }

  /// How many cards show at rest. A loop never shows one item twice.
  int get _shownCount => math.min(_style.visibleCount, widget.itemCount);

  @override
  Widget build(BuildContext context) {
    final overlay = widget.overlayBuilder;
    final pile = Listenable.merge([_offset, _advance]);
    // One more than what shows: it fades in at the back as the front leaves.
    // At rest it is left out when it would show an item for the second time.
    final repeats = widget.loop && widget.itemCount <= _shownCount;
    final last = repeats && !_moving ? _shownCount - 1 : _shownCount;
    final positions = [
      for (var i = last; i >= 0; i--)
        if (_hasCard(_position + i)) _position + i,
    ];
    _built = {
      for (final position in positions)
        position + _shift: widget.itemBuilder(context, _itemAt(position)),
    };
    final stack = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      alignment: _style.alignment,
      children: [
        if (!_hasCard(_position)) widget.empty,
        for (final position in positions)
          PileCard(
            key: ValueKey(position + _shift),
            style: _style,
            shownCount: _shownCount,
            motion: pile,
            pose: position == _position
                ? _frontPose
                : () => _backPose(position - _position),
            isFront: position == _position,
            overlay: position != _position || overlay == null
                ? null
                : PileOverlay(
                    motion: _offset,
                    read: _heading,
                    builder: overlay,
                  ),
            child: _built[position + _shift]!,
          ),
        // The first to leave is on top.
        for (final card in _leaving.reversed)
          PileCard(
            key: ValueKey(card.number),
            style: _style,
            shownCount: _shownCount,
            motion: card.motion,
            pose: () => _leavingPose(card),
            isFront: false,
            child: card.card,
          ),
      ],
    );

    return Padding(
      padding: _room,
      child: PileGestures(
        directions: widget.enabled && _hasCard(_position)
            ? widget.directions
            : const {},
        onStart: _onDragStart,
        onUpdate: _onDragUpdate,
        onEnd: _onDragEnd,
        onCancel: _onDragCancel,
        onSwipe: swipe,
        child: stack,
      ),
    );
  }
}
