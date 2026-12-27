import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme_reveal_icon.dart';
import 'theme_reveal_style.dart';
import 'theme_reveal_wrapper.dart';

/// Draws a button's icon at one moment of the change: [moon] goes from 0, the
/// light theme, to 1, the dark one, and back.
typedef ThemeRevealIconBuilder =
    Widget Function(BuildContext context, double moon);

/// A button that switches the theme and spreads the new one from itself.
///
/// It goes anywhere in the page, and needs a [ThemeReveal] above it to animate;
/// without one it still switches.
///
/// ```dart
/// ThemeRevealButton()
/// ```
///
/// Under a [ThemeReveal.app] that is all. When you keep the mode yourself, take
/// the new one from [onChanged].
///
/// Its icon is a sun that turns into a moon. To use your own, give [lightIcon]
/// and [darkIcon], or draw every moment of the change with [iconBuilder].
class ThemeRevealButton extends StatelessWidget {
  /// Creates the button; it reads the current theme by itself.
  const ThemeRevealButton({
    super.key,
    this.onChanged,
    this.lightIcon,
    this.darkIcon,
    this.iconBuilder,
    this.size = 24,
    this.color,
    this.buttonStyle,
    this.tooltip,
    this.style,
    this.onCompleted,
  }) : assert(size > 0, 'size must be above zero'),
       assert(
         (lightIcon == null) == (darkIcon == null),
         'give lightIcon and darkIcon together',
       ),
       assert(
         iconBuilder == null || lightIcon == null,
         'give either iconBuilder or the two icons, not both',
       );

  /// Called on a tap with the mode to change to: [ThemeMode.light] when the
  /// theme around the button is dark, [ThemeMode.dark] when it is light. Give
  /// it to your `MaterialApp` straight away, unless a [ThemeReveal.app] above
  /// does. With neither, the button is disabled.
  final ValueChanged<ThemeMode>? onChanged;

  /// Any widget to show while the theme is light, in place of the sun. It
  /// shrinks away as [darkIcon] grows in.
  final Widget? lightIcon;

  /// Any widget to show while the theme is dark, in place of the moon.
  final Widget? darkIcon;

  /// Draws the icon yourself, frame by frame, in place of the sun and moon.
  final ThemeRevealIconBuilder? iconBuilder;

  /// The size of the icon, in logical pixels; the tap area is larger. An [Icon]
  /// of yours follows it, other widgets keep their own size.
  final double size;

  /// The colour of the icon; the button colour of your theme by default.
  final Color? color;

  /// The background, border, shape and padding of the button, for example
  /// `IconButton.styleFrom(backgroundColor: ...)`; your theme's by default.
  final ButtonStyle? buttonStyle;

  /// What a long press shows and a screen reader says, in your app's
  /// language, for example "Switch theme". Worth giving: there is no default.
  final String? tooltip;

  /// The speed, shape and starting point of the change; those of the
  /// [ThemeReveal] above by default.
  final ThemeRevealStyle? style;

  /// Called when the new theme covers the whole screen, when a newer change
  /// takes over, or straight after [onChanged] when there is no animation. Not
  /// called once the button is off the screen.
  final VoidCallback? onCompleted;

  /// Whether the nearest reveal is around the app and keeps its mode; one around
  /// a part of a page is changed by [onChanged].
  static bool _inApp(BuildContext context) =>
      context.findAncestorWidgetOfExactType<ThemeReveal>()?.builder != null;

  Future<void> _change(BuildContext context, ThemeMode mode) async {
    var changed = false;
    void tell() {
      changed = true;
      onChanged?.call(mode);
    }

    if (_inApp(context)) {
      await ThemeReveal.setMode(context, mode, style: style, onSet: tell);
    } else {
      await ThemeReveal.run(context, tell, style: style);
    }
    // The second half of a double tap changes nothing, and by now the page
    // with this button may be closed.
    if (changed && context.mounted) onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final motion =
        style ??
        context.findAncestorWidgetOfExactType<ThemeReveal>()?.style ??
        const ThemeRevealStyle();
    return IconButton(
      tooltip: tooltip,
      color: color,
      iconSize: size,
      style: buttonStyle,
      onPressed: onChanged == null && !_inApp(context)
          ? null
          : () => _change(context, isDark ? ThemeMode.light : ThemeMode.dark),
      icon: TweenAnimationBuilder<double>(
        tween: Tween(end: isDark ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : motion.duration,
        curve: motion.curve,
        builder: (context, value, _) {
          // A curve that overshoots would hand out moments that don't exist.
          final moon = value.clamp(0.0, 1.0);
          final builder = iconBuilder;
          if (builder != null) return builder(context, moon);
          final light = lightIcon;
          final dark = darkIcon;
          if (light == null || dark == null) {
            return ThemeRevealIcon(moon: moon, size: size);
          }
          return _IconSwap(light: light, dark: dark, moon: moon);
        },
      ),
    );
  }
}

/// One icon turns and shrinks to nothing, then the other grows out of it.
class _IconSwap extends StatelessWidget {
  const _IconSwap({
    required this.light,
    required this.dark,
    required this.moon,
  });

  final Widget light;
  final Widget dark;
  final double moon;

  @override
  Widget build(BuildContext context) {
    // 1 at either end and 0 halfway, where the two trade places unseen.
    final shown = (moon * 2 - 1).abs();
    return Transform.rotate(
      angle: (moon < 0.5 ? moon : moon - 1) * math.pi,
      child: Transform.scale(
        scale: shown,
        // Keyed, so two icons of the same kind don't inherit each other's state.
        child: KeyedSubtree(
          key: ValueKey(moon < 0.5),
          child: moon < 0.5 ? light : dark,
        ),
      ),
    );
  }
}
