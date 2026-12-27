import 'package:flutter/widgets.dart';

/// One place to go, in a `LiquidNavBar`.
@immutable
class LiquidNavItem {
  /// Creates an item.
  const LiquidNavItem({
    required this.icon,
    required this.label,
    this.activeIcon,
    this.page,
    this.color,
    this.badge,
    this.dot = false,
    this.badgeWidget,
  }) : assert(badge == null || badge >= 0, 'badge is a count: 0 or more');

  /// What it shows in the bar.
  final Widget icon;

  /// What it shows once chosen, on the drop. [icon] by default.
  final Widget? activeIcon;

  /// Its name. A screen reader always says it, also when the bar shows no
  /// labels.
  final String label;

  /// What opens for this item. Leave it out in every item, and the bar is only
  /// a bar. When items come, go or change places while the app runs, give each
  /// page a `key`: it then keeps its state wherever it moves.
  final Widget? page;

  /// The drop while this item is chosen; it turns from one colour into the next
  /// on its way. The style's `dropColor` by default. The icon on it is white or
  /// near black, whichever reads better, unless the style says otherwise.
  final Color? color;

  /// How many new things wait here, on the corner of the icon: 3 shows "3",
  /// over 999 shows "999+", and 0 shows nothing, so a count can be given as it
  /// is. A screen reader says it after the [label].
  final int? badge;

  /// Whether a small dot is on the corner of the icon: something is new, with
  /// no count. A [badge] over 0 takes its place.
  final bool dot;

  /// Anything of your own on the corner, in place of [badge] and [dot].
  final Widget? badgeWidget;
}
