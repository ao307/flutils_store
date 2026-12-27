import 'package:flutter/widgets.dart';

/// Hears the drags the pile allows, and only those: a pile that moves sideways
/// leaves up and down to the page that scrolls around it.
class PileGestures extends StatelessWidget {
  /// Creates the drag area of the pile; with no [directions] it hears nothing.
  const PileGestures({
    super.key,
    required this.directions,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
    required this.onSwipe,
    required this.child,
  });

  /// Where the front card can go now.
  final Set<AxisDirection> directions;

  /// A drag started.
  final GestureDragStartCallback onStart;

  /// The finger moved.
  final GestureDragUpdateCallback onUpdate;

  /// The finger was lifted.
  final GestureDragEndCallback onEnd;

  /// The drag was taken away.
  final VoidCallback onCancel;

  /// A screen reader asked for a card to be sent away.
  final ValueChanged<AxisDirection> onSwipe;

  /// The cards.
  final Widget child;

  VoidCallback? _actionTo(AxisDirection direction) =>
      directions.contains(direction) ? () => onSwipe(direction) : null;

  @override
  Widget build(BuildContext context) {
    final axes = directions.map(axisDirectionToAxis).toSet();
    final free = axes.length == 2;
    final horizontal = !free && axes.contains(Axis.horizontal);
    final vertical = !free && axes.contains(Axis.vertical);
    return Semantics(
      container: true,
      // The scroll gestures of a screen reader. The detector's own would
      // report a drag with no position, which moves nothing.
      onScrollLeft: _actionTo(AxisDirection.left),
      onScrollRight: _actionTo(AxisDirection.right),
      onScrollUp: _actionTo(AxisDirection.up),
      onScrollDown: _actionTo(AxisDirection.down),
      child: GestureDetector(
        excludeFromSemantics: true,
        // A card with a bare background can be held anywhere too.
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: horizontal ? onStart : null,
        onHorizontalDragUpdate: horizontal ? onUpdate : null,
        onHorizontalDragEnd: horizontal ? onEnd : null,
        onHorizontalDragCancel: horizontal ? onCancel : null,
        onVerticalDragStart: vertical ? onStart : null,
        onVerticalDragUpdate: vertical ? onUpdate : null,
        onVerticalDragEnd: vertical ? onEnd : null,
        onVerticalDragCancel: vertical ? onCancel : null,
        onPanStart: free ? onStart : null,
        onPanUpdate: free ? onUpdate : null,
        onPanEnd: free ? onEnd : null,
        onPanCancel: free ? onCancel : null,
        child: child,
      ),
    );
  }
}
