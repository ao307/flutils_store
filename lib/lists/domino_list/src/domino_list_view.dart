import 'package:flutter/widgets.dart';

import 'domino_list_style.dart';
import 'sliver_domino_list.dart';

/// A scrolling list whose tiles are dominoes: take one out, and the ones after
/// it fall one by one, then stand up again in their new places.
///
/// ```dart
/// DominoList<Task>(
///   items: tasks,
///   itemBuilder: (context, task, index) => TaskCard(
///     task,
///     onDone: () => setState(
///       () => tasks = [...tasks.where((other) => other.id != task.id)],
///     ),
///   ),
/// )
/// ```
///
/// On a page that scrolls more than this list, use a [SliverDominoList].
class DominoList<T> extends StatelessWidget {
  /// Creates the list.
  const DominoList({
    super.key,
    required this.items,
    this.idOf,
    required this.itemBuilder,
    this.style = const DominoListStyle(),
    this.padding = EdgeInsets.zero,
    this.controller,
    this.physics,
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

  /// The space around the tiles, inside the scroll.
  final EdgeInsetsGeometry padding;

  /// Reads and moves the scroll.
  final ScrollController? controller;

  /// How it scrolls.
  final ScrollPhysics? physics;

  /// Called when every tile is standing again.
  final VoidCallback? onSettled;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    physics: physics,
    slivers: [
      SliverPadding(
        padding: padding,
        sliver: SliverDominoList<T>(
          items: items,
          idOf: idOf,
          itemBuilder: itemBuilder,
          style: style,
          onSettled: onSettled,
        ),
      ),
    ],
  );
}
