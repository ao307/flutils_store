import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'domino_list_style.dart';
import 'tumble.dart';

/// The domino list as a sliver, for a page that scrolls more than this list.
///
/// Give it a new list without an item, and that item falls, the ones after it
/// go down one by one, and they stand up again in their new places. An item
/// that is new to the list stands up where it is put, which makes an undo look
/// right with nothing more to do.
///
/// ```dart
/// CustomScrollView(
///   slivers: [
///     const SliverAppBar(title: Text('To pack')),
///     SliverDominoList<Task>(
///       items: tasks,
///       itemBuilder: (context, task, index) => TaskCard(task),
///     ),
///   ],
/// )
/// ```
class SliverDominoList<T> extends StatefulWidget {
  /// Creates the sliver.
  const SliverDominoList({
    super.key,
    required this.items,
    this.idOf,
    required this.itemBuilder,
    this.style = const DominoListStyle(),
    this.onSettled,
  });

  /// What to show, in order. Give a new list for each change; one that you add
  /// to or remove from in place cannot be compared with what it was.
  final List<T> items;

  /// What tells an item from the others, such as its id in your database. Two
  /// items cannot have the same. The item itself by default, which is enough for
  /// texts and numbers, and for objects that are kept or can be compared.
  final Object Function(T item)? idOf;

  /// Builds the tile of an item. The index is its place in [items]; an item
  /// that is falling out keeps the last it had.
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// How they fall and stand up.
  final DominoListStyle style;

  /// Called when every tile is standing again.
  final VoidCallback? onSettled;

  @override
  State<SliverDominoList<T>> createState() => _SliverDominoListState<T>();
}

class _SliverDominoListState<T> extends State<SliverDominoList<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time;
  late List<Tile<T>> _tiles;
  late Tumble _tumble;

  double get _now => _time.value * (_time.duration?.inMicroseconds ?? 0) / 1000;

  @override
  void initState() {
    super.initState();
    _time = AnimationController(vsync: this)..addStatusListener(_onStatus);
    _tumble = Tumble(widget.style, last: 0);
    _tiles = _standing();
  }

  @override
  void didUpdateWidget(SliverDominoList<T> old) {
    super.didUpdateWidget(old);
    final before = [
      for (final tile in _tiles)
        if (!tile.leaving) tile.id,
    ];
    final after = [for (final item in widget.items) _idOf(item)];
    final kept = after.toSet();
    final known = before.toSet();
    final changed =
        before.any((id) => !kept.contains(id)) ||
        after.any((id) => !known.contains(id));
    if (!changed) {
      // The same tiles, perhaps in another order or with other words.
      _tiles = _merged(
        _tiles,
        (tile) => (order: tile.order, lean: tile.lean, open: tile.open),
      );
      return;
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _time.stop();
      _tiles = _standing();
      // Not now: whoever listens may be building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSettled?.call();
      });
      return;
    }
    _fall(kept);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  Object _idOf(T item) => widget.idOf?.call(item) ?? item as Object;

  List<Tile<T>> _standing() {
    final tiles = [
      for (final (i, item) in widget.items.indexed)
        Tile<T>(id: _idOf(item), item: item, index: i),
    ];
    assert(
      tiles.map((tile) => tile.id).toSet().length == tiles.length,
      'Two items of a DominoList have the same id',
    );
    return tiles;
  }

  void _fall(Set<Object> kept) {
    final now = _now;
    final tumble = _tumble;
    final wasLeaving = {
      for (final tile in _tiles)
        if (tile.leaving) tile.id,
    };
    final next = _merged(
      _tiles,
      (tile) => (
        order: null,
        lean: tumble.lean(tile, now),
        open: tumble.open(tile, now),
      ),
    );
    // The first that leaves now is the first to fall.
    final first = next.indexWhere(
      (tile) => tile.leaving && !wasLeaving.contains(tile.id),
    );
    var turn = 0;
    final reach = widget.style.reach;
    final tiles = <Tile<T>>[
      for (final (i, tile) in next.indexed)
        if (first < 0 ||
            i < first ||
            (tile.leaving && wasLeaving.contains(tile.id)) ||
            (turn > reach && !tile.leaving))
          tile
        else
          Tile<T>(
            id: tile.id,
            item: tile.item,
            index: tile.index,
            leaving: tile.leaving,
            order: math.min(turn++, reach),
            lean: tile.lean,
            open: tile.open,
          ),
    ];
    _tumble = Tumble(
      widget.style,
      last: math.max(0, math.min(turn - 1, reach)),
    );
    _tiles = tiles;
    _time
      ..duration = _tumble.duration
      ..forward(from: 0);
  }

  /// The items of now, with the ones that are leaving kept beside the
  /// neighbour they had.
  List<Tile<T>> _merged(
    List<Tile<T>> old,
    ({int? order, double lean, double open}) Function(Tile<T> tile) stateOf,
  ) {
    final fresh = _standing();
    final ids = {for (final tile in fresh) tile.id};
    final was = {for (final tile in old) tile.id: tile};
    final after = <Object?, List<Tile<T>>>{};
    Object? neighbour;
    for (final tile in old) {
      if (ids.contains(tile.id)) {
        neighbour = tile.id;
        continue;
      }
      final state = stateOf(tile);
      (after[neighbour] ??= []).add(
        Tile<T>(
          id: tile.id,
          item: tile.item,
          index: tile.index,
          leaving: true,
          order: state.order,
          lean: state.lean,
          open: state.open,
        ),
      );
    }
    return [
      ...?after[null],
      for (final tile in fresh) ...[
        if (was[tile.id] case final before?)
          Tile<T>(
            id: tile.id,
            item: tile.item,
            index: tile.index,
            order: stateOf(before).order,
            lean: stateOf(before).lean,
            open: stateOf(before).open,
          )
        else
          // New here: it comes up from lying.
          Tile<T>(
            id: tile.id,
            item: tile.item,
            index: tile.index,
            lean: 1,
            open: 0,
          ),
        ...?after[tile.id],
      ],
    ];
  }

  void _onStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    setState(() => _tiles = _standing());
    widget.onSettled?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tiles = _tiles;
    return SliverList.builder(
      itemCount: tiles.length,
      findChildIndexCallback: (key) {
        final at = tiles.indexWhere((tile) => ValueKey(tile.id) == key);
        return at < 0 ? null : at;
      },
      itemBuilder: (context, i) {
        final tile = tiles[i];
        return _Standing(
          key: ValueKey(tile.id),
          time: _time,
          leanAt: () => _time.isAnimating ? _tumble.lean(tile, _now) : 0,
          openAt: () => _time.isAnimating ? _tumble.open(tile, _now) : 1,
          leaving: tile.leaving,
          style: widget.style,
          child: widget.itemBuilder(context, tile.item, tile.index),
        );
      },
    );
  }
}

/// One tile, turned around its lower edge.
class _Standing extends StatelessWidget {
  const _Standing({
    super.key,
    required this.time,
    required this.leanAt,
    required this.openAt,
    required this.leaving,
    required this.style,
    required this.child,
  });

  final Animation<double> time;
  final double Function() leanAt;
  final double Function() openAt;
  final bool leaving;
  final DominoListStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: leaving,
    child: IgnorePointer(
      ignoring: leaving,
      child: AnimatedBuilder(
        animation: time,
        builder: (context, tile) {
          final lean = leanAt();
          final open = openAt();
          final dark = lean.clamp(0.0, 1.0);
          return Align(
            alignment: Alignment.bottomCenter,
            heightFactor: open.clamp(0.0, 1.0),
            child: Opacity(
              // One that leaves is gone when its place is.
              opacity: leaving ? open.clamp(0.0, 1.0) : 1,
              child: Padding(
                padding: EdgeInsets.only(bottom: style.spacing),
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, style.depth)
                    ..rotateX(lean * style.angle),
                  child: ImageFiltered(
                    enabled: dark > 0,
                    imageFilter: ColorFilter.mode(
                      style.shade.withValues(alpha: style.shade.a * dark),
                      BlendMode.srcATop,
                    ),
                    child: tile,
                  ),
                ),
              ),
            ),
          );
        },
        child: RepaintBoundary(child: child),
      ),
    ),
  );
}
