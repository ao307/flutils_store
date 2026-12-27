import 'package:flutter/widgets.dart';

/// Which names a `LiquidNavBar` shows under its icons.
enum LiquidNavLabels {
  /// Only the name of the chosen item.
  selected,

  /// Every name.
  all,

  /// No names.
  none,
}

/// How a `LiquidNavBar` looks and moves.
///
/// Every colour left out follows the app's theme, in light and dark.
@immutable
class LiquidNavStyle {
  /// Creates a style; every value has a default.
  const LiquidNavStyle({
    this.barColor,
    this.borderColor,
    this.shadowColor,
    this.dropColor,
    this.activeIconColor,
    this.iconColor,
    this.labelColor,
    this.labelStyle,
    this.labels = LiquidNavLabels.selected,
    this.maxWidth,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 12),
    this.radius = 28,
    this.sidePadding = 14,
    this.minHeight = 66,
    this.dropSize = 52,
    this.dropGap = 7,
    this.dropRise = 6,
    this.glow = true,
    this.iconSize = 24,
    this.duration = const Duration(milliseconds: 620),
    this.curve = Curves.easeInOutCubic,
    this.pageDuration = const Duration(milliseconds: 420),
  }) : assert(radius >= 0, 'radius cannot be negative'),
       assert(maxWidth == null || maxWidth > 0, 'maxWidth must be over 0'),
       assert(sidePadding >= 0, 'sidePadding cannot be negative'),
       assert(dropSize > 0, 'dropSize must be more than 0'),
       assert(dropGap >= 0, 'dropGap cannot be negative'),
       assert(
         minHeight > dropSize / 2,
         'minHeight must hold the lower half of the drop',
       ),
       assert(iconSize > 0, 'iconSize must be more than 0');

  /// The bar. The theme's `surfaceContainer` by default, or `surface` in light.
  final Color? barColor;

  /// The thin line around the bar. By default a faint one in dark, where a
  /// shadow does not show, and none in light.
  final Color? borderColor;

  /// The shadow of the bar. A soft one in light by default.
  final Color? shadowColor;

  /// The drop that carries the chosen icon. The theme's primary by default.
  final Color? dropColor;

  /// The icon on the drop. The theme's `onPrimary` by default.
  final Color? activeIconColor;

  /// The other icons. The theme's `onSurfaceVariant` by default.
  final Color? iconColor;

  /// The names. The theme's `onSurface` by default.
  final Color? labelColor;

  /// The text of the names, over the theme's `labelMedium`.
  final TextStyle? labelStyle;

  /// Which names show.
  final LiquidNavLabels labels;

  /// The widest the bar gets, in the middle of a wider screen. By default 480
  /// for a bar that floats, and no limit for one that touches the edge.
  final double? maxWidth;

  /// The space around the bar. With none at the bottom, the bar reaches the
  /// edge of the screen and keeps its items above the system's own bar.
  final EdgeInsets margin;

  /// The corners of the bar.
  final double radius;

  /// The space before the first item and after the last.
  final double sidePadding;

  /// The least height of the bar; large text makes it taller.
  final double minHeight;

  /// The size of the drop.
  final double dropSize;

  /// The space between the drop and the bar that flows around it.
  final double dropGap;

  /// How far the middle of the drop sits above the edge of the bar.
  final double dropRise;

  /// Whether the drop lights what is under it with its own colour.
  final bool glow;

  /// The size of the icons.
  final double iconSize;

  /// How long the drop takes from one item to another.
  final Duration duration;

  /// The curve of its way along the bar.
  final Curve curve;

  /// How long one page takes to fade into another.
  final Duration pageDuration;

  /// The same style with some values changed.
  LiquidNavStyle copyWith({
    Color? barColor,
    Color? borderColor,
    Color? shadowColor,
    Color? dropColor,
    Color? activeIconColor,
    Color? iconColor,
    Color? labelColor,
    TextStyle? labelStyle,
    LiquidNavLabels? labels,
    double? maxWidth,
    EdgeInsets? margin,
    double? radius,
    double? sidePadding,
    double? minHeight,
    double? dropSize,
    double? dropGap,
    double? dropRise,
    bool? glow,
    double? iconSize,
    Duration? duration,
    Curve? curve,
    Duration? pageDuration,
  }) => LiquidNavStyle(
    barColor: barColor ?? this.barColor,
    borderColor: borderColor ?? this.borderColor,
    shadowColor: shadowColor ?? this.shadowColor,
    dropColor: dropColor ?? this.dropColor,
    activeIconColor: activeIconColor ?? this.activeIconColor,
    iconColor: iconColor ?? this.iconColor,
    labelColor: labelColor ?? this.labelColor,
    labelStyle: labelStyle ?? this.labelStyle,
    labels: labels ?? this.labels,
    maxWidth: maxWidth ?? this.maxWidth,
    margin: margin ?? this.margin,
    radius: radius ?? this.radius,
    sidePadding: sidePadding ?? this.sidePadding,
    minHeight: minHeight ?? this.minHeight,
    dropSize: dropSize ?? this.dropSize,
    dropGap: dropGap ?? this.dropGap,
    dropRise: dropRise ?? this.dropRise,
    glow: glow ?? this.glow,
    iconSize: iconSize ?? this.iconSize,
    duration: duration ?? this.duration,
    curve: curve ?? this.curve,
    pageDuration: pageDuration ?? this.pageDuration,
  );
}
