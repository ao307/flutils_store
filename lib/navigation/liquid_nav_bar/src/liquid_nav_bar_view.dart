import 'package:flutter/material.dart';

import 'liquid_bar.dart';
import 'liquid_nav_item.dart';
import 'liquid_nav_style.dart';
import 'liquid_pages.dart';

/// A bottom bar whose edge flows around the chosen icon. Give it the items, each
/// with its page, and that is the whole screen:
///
/// ```dart
/// MaterialApp(
///   home: LiquidNavBar(
///     items: [
///       LiquidNavItem(icon: Icon(Icons.home), label: 'Home', page: Home()),
///       LiquidNavItem(icon: Icon(Icons.mail), label: 'Mail', page: Mail(), badge: 3),
///       LiquidNavItem(icon: Icon(Icons.person), label: 'Me', page: Me()),
///     ],
///   ),
/// )
/// ```
///
/// It remembers the chosen item, fades from page to page, keeps each page as it
/// was left, and leaves room under it for the bar.
///
/// When something else changes your pages, such as a router, leave the pages
/// out: it is then only the bar, for the `bottomNavigationBar` of your
/// `Scaffold`.
class LiquidNavBar extends StatefulWidget {
  /// Creates the bar, with its pages when the [items] have them.
  const LiquidNavBar({
    super.key,
    required this.items,
    this.currentIndex,
    this.initialIndex = 0,
    this.onChanged,
    this.onReselected,
    this.appBar,
    this.style = const LiquidNavStyle(),
  });

  /// The places to go; two to five read best. Either all of them have a page or
  /// none has.
  final List<LiquidNavItem> items;

  /// The chosen one, when you keep it yourself: change it, and the drop goes
  /// there. Without it, the bar keeps it.
  final int? currentIndex;

  /// The one that is open at first, when the bar keeps it.
  final int initialIndex;

  /// Called with the place of another item when it is tapped.
  final ValueChanged<int>? onChanged;

  /// Called when the chosen item is tapped again. A list in its page goes back
  /// to the top by itself.
  final ValueChanged<int>? onReselected;

  /// A bar at the top, the same over every page.
  final PreferredSizeWidget? appBar;

  /// The look and the feel.
  final LiquidNavStyle style;

  @override
  State<LiquidNavBar> createState() => _LiquidNavBarState();
}

class _LiquidNavBarState extends State<LiquidNavBar> {
  late int _kept;

  /// The key of the open page, to find it when the items change places.
  Key? _keptKey;

  int get _index => widget.currentIndex ?? _kept;

  @override
  void initState() {
    super.initState();
    _kept = widget.currentIndex ?? widget.initialIndex;
    _check();
    _keptKey = widget.items[_index].page?.key;
  }

  @override
  void didUpdateWidget(LiquidNavBar old) {
    super.didUpdateWidget(old);
    final last = widget.items.length - 1;
    final key = _keptKey;
    final place = key == null
        ? -1
        : widget.items.indexWhere((item) => item.page?.key == key);
    _kept =
        widget.currentIndex ??
        (place >= 0 ? place : (_kept > last ? last : _kept));
    _check();
    _keptKey = widget.items[_index].page?.key;
  }

  /// Here and not in the constructor, so that the bar can be const.
  void _check() {
    final items = widget.items;
    assert(items.isNotEmpty, 'A LiquidNavBar needs an item');
    assert(
      _index >= 0 && _index < items.length,
      'The chosen index must be the place of one of the items',
    );
    assert(
      items.map((item) => item.page == null).toSet().length == 1,
      'Give every item of a LiquidNavBar a page, or none of them',
    );
  }

  void _open(int index) {
    if (widget.currentIndex == null) {
      setState(() {
        _kept = index;
        _keptKey = widget.items[index].page?.key;
      });
    }
    widget.onChanged?.call(index);
  }

  @override
  Widget build(BuildContext context) => widget.items.first.page == null
      ? LiquidBar(
          items: widget.items,
          currentIndex: _index,
          onChanged: _open,
          onReselected: widget.onReselected,
          style: widget.style,
        )
      : LiquidPages(
          items: widget.items,
          currentIndex: _index,
          onChanged: _open,
          onReselected: widget.onReselected,
          appBar: widget.appBar,
          style: widget.style,
        );
}
