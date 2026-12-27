import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'liquid_bar.dart';
import 'liquid_nav_item.dart';
import 'liquid_nav_style.dart';

/// The page of the chosen item, with the bar under it.
class LiquidPages extends StatefulWidget {
  /// Creates the screen; every one of [items] has a page.
  const LiquidPages({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
    required this.style,
    this.onReselected,
    this.appBar,
  });

  /// The places to go.
  final List<LiquidNavItem> items;

  /// The one that is open.
  final int currentIndex;

  /// Called with the place of another item when it is tapped.
  final ValueChanged<int> onChanged;

  /// Called when the open one is tapped again.
  final ValueChanged<int>? onReselected;

  /// A bar at the top.
  final PreferredSizeWidget? appBar;

  /// The look and the feel.
  final LiquidNavStyle style;

  @override
  State<LiquidPages> createState() => _LiquidPagesState();
}

class _LiquidPagesState extends State<LiquidPages> {
  late final Object _first;

  /// The pages opened so far; the others are not built until they are.
  late Set<Object> _opened;

  /// One for each page, so that each list keeps its own place.
  late final Map<Object, ScrollController> _scrolls;

  /// What tells a page from the others: its key, which stays with it when the
  /// items change places, or else its place.
  Object _idOf(int index) => widget.items[index].page?.key ?? index;

  ScrollController _scrollOf(int index) =>
      _scrolls.putIfAbsent(_idOf(index), ScrollController.new);

  @override
  void initState() {
    super.initState();
    _first = _idOf(widget.currentIndex);
    _opened = {_first};
    _scrolls = {};
  }

  @override
  void didUpdateWidget(LiquidPages old) {
    super.didUpdateWidget(old);
    final all = {for (var i = 0; i < widget.items.length; i++) _idOf(i)};
    _opened = {..._opened.intersection(all), _idOf(widget.currentIndex)};
  }

  @override
  void dispose() {
    for (final scroll in _scrolls.values) {
      scroll.dispose();
    }
    super.dispose();
  }

  void _toTop(int index) {
    widget.onReselected?.call(index);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    void visit(Element element) {
      final page = element.widget;
      if (page is _Page && !page.shown) return;
      if (element is StatefulElement && element.state is ScrollableState) {
        final position = (element.state as ScrollableState).position;
        if (position.axis == Axis.vertical && position.hasContentDimensions) {
          still
              ? position.jumpTo(position.minScrollExtent)
              : position.animateTo(
                  position.minScrollExtent,
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                );
          return;
        }
      }
      element.visitChildren(visit);
    }

    // Found by looking, so that it works with a list's own controller too.
    context.visitChildElements(visit);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final style = widget.style;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final screen = Scaffold(
      extendBody: true,
      appBar: widget.appBar,
      body: _RoomForDrop(
        // The keyboard covers the bar, and the drop with it.
        height: keyboard ? 0 : style.dropSize / 2 + style.dropRise,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < items.length; i++)
              if (_opened.contains(_idOf(i)))
                _Page(
                  key: ValueKey(_idOf(i)),
                  shown: i == widget.currentIndex,
                  first: _idOf(i) == _first,
                  duration: still ? Duration.zero : style.pageDuration,
                  scroll: _scrollOf(i),
                  child: items[i].page ?? const SizedBox.shrink(),
                ),
          ],
        ),
      ),
      bottomNavigationBar: LiquidBar(
        items: items,
        currentIndex: widget.currentIndex,
        onChanged: widget.onChanged,
        onReselected: _toTop,
        style: style,
      ),
    );
    // For the top of an iPhone, which takes the open page's list up.
    return PrimaryScrollController(
      controller: _scrollOf(widget.currentIndex),
      child: screen,
    );
  }
}

/// Adds the part of the drop that is above the bar to the room the bar takes,
/// so that a list, a `SafeArea` or a floating button ends clear of both.
class _RoomForDrop extends StatelessWidget {
  const _RoomForDrop({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottom = media.padding.bottom + height;
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(bottom: bottom),
        viewPadding: media.viewPadding.copyWith(
          bottom: math.max(media.viewPadding.bottom, bottom),
        ),
      ),
      child: child,
    );
  }
}

/// One page: there, or faded out and at rest until it is opened again.
class _Page extends StatelessWidget {
  const _Page({
    super.key,
    required this.shown,
    required this.first,
    required this.duration,
    required this.scroll,
    required this.child,
  });

  final bool shown;
  final bool first;
  final Duration duration;
  final ScrollController scroll;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !shown,
    child: ExcludeSemantics(
      excluding: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: first ? 1 : 0, end: shown ? 1 : 0),
          duration: duration,
          curve: Curves.easeInOut,
          builder: (context, there, page) =>
              Opacity(opacity: there, child: page),
          child: HeroMode(
            enabled: shown,
            child: TickerMode(
              enabled: shown,
              child: PrimaryScrollController(controller: scroll, child: child),
            ),
          ),
        ),
      ),
    ),
  );
}
