import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'crack_field.dart';
import 'crack_surface.dart';
import 'golden_crack_controller.dart';
import 'golden_crack_style.dart';

/// A surface that cracks when something is wrong, and is mended with gold once
/// it is right, as in the Japanese art of kintsugi.
///
/// For a text field, tell it what is right, and it does the rest:
///
/// ```dart
/// GoldenCrack.field(
///   hint: 'Password',
///   check: (text) => text == '2468',
///   onRight: openTheDoor,
/// )
/// ```
///
/// Around anything else, change [status] and it moves there. It draws the
/// background and leaves [child] whole and usable on it.
///
/// ```dart
/// GoldenCrack(
///   status: wrong ? GoldenCrackStatus.broken : GoldenCrackStatus.whole,
///   child: const Padding(
///     padding: EdgeInsets.all(20),
///     child: Text('Table for two'),
///   ),
/// )
/// ```
class GoldenCrack extends StatelessWidget {
  /// Creates a surface under [child], which shows [status].
  const GoldenCrack({
    super.key,
    required Widget this.child,
    this.status = GoldenCrackStatus.whole,
    this.style = const GoldenCrackStyle(),
    this.hit = const AlignmentDirectional(0.5, -0.15),
    this.seed = 4,
    this.haptics = true,
    this.onSettled,
  }) : check = null,
       hint = null,
       wrongText = null,
       rightText = null,
       onRight = null,
       controller = null,
       textController = null,
       length = null,
       digitsOnly = false,
       inputFormatters = const [],
       showButton = true,
       keyboardType = null,
       obscureText = false,
       textStyle = null,
       submitLabel = null;

  /// Creates a text field with a button in it, which breaks when [check] says
  /// no, and is mended when it says yes.
  const GoldenCrack.field({
    super.key,
    required FutureOr<bool> Function(String text) this.check,
    this.hint,
    this.wrongText,
    this.rightText,
    this.onRight,
    this.controller,
    this.textController,
    this.length,
    this.digitsOnly = false,
    this.inputFormatters = const [],
    this.showButton = true,
    this.keyboardType,
    this.obscureText = false,
    this.textStyle,
    this.submitLabel,
    this.style = const GoldenCrackStyle(),
    this.hit = const AlignmentDirectional(0.2, -0.15),
    this.seed = 4,
    this.haptics = true,
    this.onSettled,
  }) : assert(length == null || length > 0, 'length must be more than 0'),
       child = null,
       status = GoldenCrackStatus.whole;

  /// What sits on the surface. The background and the borders that the theme
  /// gives to text fields are left out here; give it none of its own either, or
  /// the cracks cannot be seen.
  final Widget? child;

  /// What to show. A change is animated; the first one is not.
  final GoldenCrackStatus status;

  /// Whether the text is right. It can ask a server: the button waits with it.
  final FutureOr<bool> Function(String text)? check;

  /// What the empty field asks for.
  final String? hint;

  /// What is said under the field when it breaks.
  final String? wrongText;

  /// What is said under the field when it is mended.
  final String? rightText;

  /// Called when [check] said yes, as the gold starts to run. To wait for the
  /// gold, use [onSettled].
  final VoidCallback? onRight;

  /// Checks and empties the field from anywhere in the page.
  final GoldenCrackController? controller;

  /// The text of the field, if you need it outside.
  final TextEditingController? textController;

  /// How long the text is, such as 4 for a door code: no more can be written, and
  /// it is checked by itself once it is full.
  final int? length;

  /// Whether only digits can be written, also when something is pasted. Those of
  /// an Arabic keyboard are written as 0 to 9.
  final bool digitsOnly;

  /// Rules of your own for what can be written.
  final List<TextInputFormatter> inputFormatters;

  /// Whether the button is in the field. Without it, the field is checked by the
  /// keyboard's button, by [length], or by [controller].
  final bool showButton;

  /// The keyboard of the field; that of numbers with [digitsOnly].
  final TextInputType? keyboardType;

  /// Whether the text of the field is hidden, as a password is.
  final bool obscureText;

  /// The text of the field; its colour is chosen to be read on the surface.
  final TextStyle? textStyle;

  /// What a screen reader calls the button in the field; "Continue", in the
  /// app's language, by default.
  final String? submitLabel;

  /// The colours, the pieces and the speed.
  final GoldenCrackStyle style;

  /// Where it is hit, which is where the cracks start.
  final AlignmentGeometry hit;

  /// Which way it cracks. Another number, other cracks: give each field of a
  /// form its own.
  final int seed;

  /// Whether the phone knocks as it breaks.
  final bool haptics;

  /// Called when the move to a new status has ended: after
  /// [GoldenCrackStatus.mended], the gold is set. Not called for a move that
  /// another one cut short.
  final ValueChanged<GoldenCrackStatus>? onSettled;

  @override
  Widget build(BuildContext context) => switch (check) {
    null => CrackSurface(
      status: status,
      style: style,
      hit: hit,
      seed: seed,
      haptics: haptics,
      onSettled: onSettled,
      child: child!,
    ),
    final check => CrackField(
      check: check,
      hint: hint,
      wrongText: wrongText,
      rightText: rightText,
      onRight: onRight,
      controller: controller,
      textController: textController,
      length: length,
      digitsOnly: digitsOnly,
      inputFormatters: inputFormatters,
      showButton: showButton,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textStyle: textStyle,
      submitLabel: submitLabel,
      style: style,
      hit: hit,
      seed: seed,
      haptics: haptics,
      onSettled: onSettled,
    ),
  };
}
