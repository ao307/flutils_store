import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'liquid_bar_painter.dart';
import 'liquid_nav_item.dart';
import 'liquid_nav_style.dart';

/// The bar alone.
///
/// Choosing another item sinks the drop into the bar, slides it along, and
/// lifts it again under the new icon, the edge closing and opening with it. The
/// top of the drop is drawn above the bar, over the page.
class LiquidBar extends StatefulWidget {
  /// Creates a bar with [items], the one at [currentIndex] chosen.
  const LiquidBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
    required this.style,
    this.onReselected,
  });

  /// The places to go.
  final List<LiquidNavItem> items;

  /// The chosen one. Change it and the drop goes there.
  final int currentIndex;

  /// Called with the place of another item when it is tapped.
  final ValueChanged<int> onChanged;

  /// Called when the chosen item is tapped again, usually to scroll its page
  /// back to the top.
  final ValueChanged<int>? onReselected;

  /// The look and the feel.
  final LiquidNavStyle style;

  @override
  State<LiquidBar> createState() => _LiquidBarState();
}

class _LiquidBarState extends State<LiquidBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _move;

  /// Where the drop set off from, in items, and how high it was: a new choice
  /// half way carries on from there.
  late double _from;
  late double _fromLift;

  /// The chosen item's own colour, as it was last given.
  Color? _ownColor;

  /// The colour it set off with.
  Color? _fromColor;

  /// The icon it set off with.
  late int _fromIndex;

  /// How high the drop stays while it slides along inside the bar.
  static const double _sunk = 0.12;

  /// The widest a floating bar gets when the style does not say.
  static const double _widest = 480;

  @override
  void initState() {
    super.initState();
    _fromLift = 1;
    _ownColor = widget.items[widget.currentIndex].color;
    _from = widget.currentIndex.toDouble();
    _fromIndex = widget.currentIndex;
    _move = AnimationController(vsync: this, value: 1);
  }

  @override
  void didUpdateWidget(LiquidBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex == widget.currentIndex) return;
    final last = widget.items.length - 1;
    final before = _ownColor;
    _ownColor = widget.items[widget.currentIndex].color;
    _fromColor = _colorTo(before ?? _Look.of(context, old.style).drop);
    _from = _positionTo(old.currentIndex).clamp(0, last).toDouble();
    _fromLift = _lift;
    _fromIndex = math.min(_shownIndexTo(old.currentIndex), last);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _move.value = 0;
    if (still) {
      _move.value = 1;
    } else {
      _move.animateTo(1, duration: widget.style.duration);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  double _positionTo(int index) =>
      _from + (index - _from) * widget.style.curve.transform(_move.value);

  Color _colorTo(Color color) => Color.lerp(
    _fromColor ?? color,
    color,
    widget.style.curve.transform(_move.value),
  )!;

  int _shownIndexTo(int index) => _move.value < 0.5 ? _fromIndex : index;

  /// 1 is up in its hollow, [_sunk] inside the bar.
  double get _lift {
    final t = _move.value;
    if (t < 0.5) {
      return _fromLift +
          (_sunk - _fromLift) * Curves.easeInOut.transform(t * 2);
    }
    return _sunk + (1 - _sunk) * Curves.easeOutBack.transform(t * 2 - 1);
  }

  void _onTap(int index) {
    if (index == widget.currentIndex) {
      widget.onReselected?.call(index);
    } else {
      widget.onChanged(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final look = _Look.of(context, style);
    final system = MediaQuery.maybePaddingOf(context)?.bottom ?? 0;
    // A bar that touches the edge fills the space of the system's bar; one that
    // floats stays above it.
    final touches = style.margin.bottom == 0;
    final sides = EdgeInsets.symmetric(horizontal: style.sidePadding);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final count = widget.items.length;
    final widest = style.maxWidth ?? (touches ? double.infinity : _widest);

    final slots = Padding(
      padding: sides.copyWith(bottom: touches ? system : 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < count; i++)
              Expanded(
                child: _Slot(
                  item: widget.items[i],
                  index: i,
                  count: count,
                  selected: i == widget.currentIndex,
                  style: style,
                  look: look,
                  motion: _move,
                  // How much of the drop is over this item.
                  covered: () {
                    final near = (_positionTo(widget.currentIndex) - i).abs();
                    return (1 - near).clamp(0.0, 1.0) * _lift.clamp(0.0, 1.0);
                  },
                  onTap: () => _onTap(i),
                ),
              ),
          ],
        ),
      ),
    );

    final bar = Padding(
      padding: style.margin.copyWith(
        bottom: style.margin.bottom + (touches ? 0 : system),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _move,
            child: slots,
            builder: (context, slots) {
              final position = _positionTo(widget.currentIndex);
              final lift = _lift;
              final shown = _shownIndexTo(widget.currentIndex);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final inner = box.maxWidth - style.sidePadding * 2;
                        final along =
                            style.sidePadding +
                            inner * (position + 0.5) / count;
                        return CustomPaint(
                          painter: LiquidBarPainter(
                            color: look.bar,
                            borderColor: look.border,
                            shadowColor: look.shadow,
                            radius: style.radius,
                            roundBottom: !touches,
                            center: rtl ? box.maxWidth - along : along,
                            hollow: style.dropSize / 2 + style.dropGap,
                            rise: style.dropRise,
                            open: ((lift - _sunk) / (1 - _sunk)).clamp(0, 1.1),
                          ),
                        );
                      },
                    ),
                  ),
                  // Over the bar, or the light of a focused item would be
                  // hidden under it.
                  Material(
                    type: MaterialType.transparency,
                    borderRadius: BorderRadius.circular(style.radius),
                    clipBehavior: Clip.antiAlias,
                    child: slots,
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Padding(
                          padding: sides,
                          child: FractionallySizedBox(
                            widthFactor: 1 / count,
                            alignment: AlignmentDirectional(
                              count == 1 ? 0 : 2 * position / (count - 1) - 1,
                              -1,
                            ),
                            child: _Drop(
                              item: widget.items[math.min(shown, count - 1)],
                              lift: lift,
                              color: _colorTo(
                                widget.items[widget.currentIndex].color ??
                                    look.drop,
                              ),
                              look: look,
                              style: style,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    return Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widest + style.margin.horizontal),
        child: bar,
      ),
    );
  }
}

/// The colours of one build: the style's, or the theme's where it has none.
class _Look {
  const _Look({
    required this.bar,
    required this.border,
    required this.shadow,
    required this.drop,
    required this.activeIcon,
    required this.onDrop,
    required this.icon,
    required this.label,
  });

  factory _Look.of(BuildContext context, LiquidNavStyle style) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return _Look(
      bar: style.barColor ?? (dark ? colors.surfaceContainer : colors.surface),
      border:
          style.borderColor ??
          colors.outlineVariant.withValues(alpha: dark ? 0.5 : 0),
      shadow:
          style.shadowColor ??
          const Color(0xFF1B2A4A).withValues(alpha: dark ? 0 : 0.12),
      drop: style.dropColor ?? colors.primary,
      activeIcon: style.activeIconColor,
      onDrop: colors.onPrimary,
      icon: style.iconColor ?? colors.onSurfaceVariant,
      label: (theme.textTheme.labelMedium ?? const TextStyle())
          .copyWith(fontWeight: FontWeight.w600)
          .merge(style.labelStyle)
          .copyWith(color: style.labelColor ?? colors.onSurface),
    );
  }

  final Color bar;
  final Color border;
  final Color shadow;
  final Color drop;
  final Color? activeIcon;
  final Color onDrop;
  final Color icon;
  final TextStyle label;

  /// The icon on a drop whose item has a [color] of its own, or none.
  Color activeIconOn(Color? color) {
    if (activeIcon case final chosen?) return chosen;
    if (color == null) return onDrop;
    // White reads as well as black does at a luminance of about 0.18.
    return color.computeLuminance() > 0.18
        ? const Color(0xFF16181D)
        : const Color(0xFFFFFFFF);
  }
}

/// One item as it rests in the bar.
class _Slot extends StatelessWidget {
  const _Slot({
    required this.item,
    required this.index,
    required this.count,
    required this.selected,
    required this.style,
    required this.look,
    required this.motion,
    required this.covered,
    required this.onTap,
  });

  final LiquidNavItem item;
  final int index;
  final int count;
  final bool selected;
  final LiquidNavStyle style;
  final _Look look;
  final Listenable motion;
  final double Function() covered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hollow = style.dropSize / 2 + style.dropGap - style.dropRise;
    final names = style.labels != LiquidNavLabels.none;
    final label = names
        ? Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 9),
            child: Text(
              item.label,
              style: look.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          )
        : const SizedBox.shrink();
    final icon = _Icon(
      icon: item.icon,
      item: item,
      color: look.icon,
      size: style.iconSize,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        excludeFromSemantics: true,
        radius: style.dropSize * 0.7,
        // The drop is the answer to a touch; only a mouse and the keyboard's
        // focus light an item up.
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: style.minHeight),
          child: AnimatedBuilder(
            animation: motion,
            builder: (context, _) {
              final over = covered();
              final all = style.labels == LiquidNavLabels.all;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Under the hollow, so the height is there before the name.
                  Padding(
                    padding: EdgeInsets.only(top: hollow + 6),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ExcludeSemantics(
                        child: Opacity(opacity: all ? 1 : over, child: label),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    // With every name shown, the icon keeps clear of its own.
                    bottom: all ? style.iconSize : 0,
                    child: Center(
                      child: Transform.scale(
                        scale: 1 - over * 0.5,
                        child: Opacity(
                          opacity: (1 - over * 1.6).clamp(0.0, 1.0),
                          // So a badge such as "3" is read when chosen too.
                          alwaysIncludeSemantics: true,
                          child: icon,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The drop with the chosen icon, in a box as wide as one item.
class _Drop extends StatelessWidget {
  const _Drop({
    required this.item,
    required this.lift,
    required this.color,
    required this.look,
    required this.style,
  });

  final LiquidNavItem item;
  final double lift;
  final Color color;
  final _Look look;
  final LiquidNavStyle style;

  @override
  Widget build(BuildContext context) {
    final size = style.dropSize;
    final up = lift.clamp(0.0, 1.2);
    // From the middle of the bar to its place over the edge.
    final middle = style.minHeight / 2 * (1 - up) - style.dropRise * up;
    final scale = 0.28 + 0.72 * up;
    return Align(
      alignment: Alignment.topCenter,
      child: Transform.translate(
        offset: Offset(0, middle - size / 2),
        child: Transform.scale(
          // Flat while it slides, round when it is up.
          scaleX: scale + (1 - up.clamp(0.0, 1.0)) * 0.22,
          scaleY: scale - (1 - up.clamp(0.0, 1.0)) * 0.06,
          child: SizedBox.square(
            dimension: size,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  if (style.glow)
                    BoxShadow(
                      color: color.withValues(alpha: 0.38 * up.clamp(0.0, 1.0)),
                      offset: const Offset(0, 6),
                      blurRadius: 16,
                    ),
                ],
              ),
              child: Center(
                child: Transform.scale(
                  scale: ((up - 0.3) / 0.7).clamp(0.0, 1.2),
                  child: _Icon(
                    icon: item.activeIcon ?? item.icon,
                    item: item,
                    color: look.activeIconOn(item.color),
                    size: style.iconSize,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon({
    required this.icon,
    required this.item,
    required this.color,
    required this.size,
  });

  final Widget icon;
  final LiquidNavItem item;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final count = item.badge ?? 0;
    final own = item.badgeWidget;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconTheme.merge(
          data: IconThemeData(color: color, size: size),
          child: icon,
        ),
        if (own != null || count > 0 || item.dot)
          PositionedDirectional(
            top: -5,
            end: -7,
            child:
                own ?? (count > 0 ? Badge.count(count: count) : const Badge()),
          ),
      ],
    );
  }
}
