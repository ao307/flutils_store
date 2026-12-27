import 'package:flutter/widgets.dart';

/// One place to go, on a `LiquidNavBar`.
@immutable
class LiquidNavItem {
  /// Creates an item.
  const LiquidNavItem({
    required this.icon,
    required this.label,
    this.activeIcon,
    this.badge,
  });

  /// What it shows in the bar.
  final Widget icon;

  /// What it shows once chosen, on the drop. [icon] by default.
  final Widget? activeIcon;

  /// Its name. A screen reader always says it, also when the bar shows no
  /// labels.
  final String label;

  /// Something small on the corner of the icon, such as a `Badge`. A screen
  /// reader says its text after the [label].
  final Widget? badge;
}
