import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'crack_surface.dart';
import 'digits_only.dart';
import 'golden_crack_controller.dart';
import 'golden_crack_style.dart';

/// The text field of `GoldenCrack.field`: it checks its text, and breaks or is
/// mended by what comes out.
class CrackField extends StatefulWidget {
  /// Creates the field.
  const CrackField({
    super.key,
    required this.check,
    required this.hint,
    required this.wrongText,
    required this.rightText,
    required this.onRight,
    required this.controller,
    required this.textController,
    required this.length,
    required this.digitsOnly,
    required this.inputFormatters,
    required this.showButton,
    required this.keyboardType,
    required this.obscureText,
    required this.textStyle,
    required this.submitLabel,
    required this.style,
    required this.hit,
    required this.seed,
    required this.haptics,
    required this.onSettled,
  });

  /// Whether the text is right.
  final FutureOr<bool> Function(String text) check;

  /// What the empty field asks for.
  final String? hint;

  /// What is said when it breaks.
  final String? wrongText;

  /// What is said when it is mended.
  final String? rightText;

  /// Called when the text was right.
  final VoidCallback? onRight;

  /// Moves it from outside.
  final GoldenCrackController? controller;

  /// The text, if it is needed outside.
  final TextEditingController? textController;

  /// How long the text is, if that is known.
  final int? length;

  /// Whether only digits can be written.
  final bool digitsOnly;

  /// More rules for what can be written.
  final List<TextInputFormatter> inputFormatters;

  /// Whether the button is in the field.
  final bool showButton;

  /// The keyboard.
  final TextInputType? keyboardType;

  /// Whether the text is hidden.
  final bool obscureText;

  /// The text's look.
  final TextStyle? textStyle;

  /// The name of the button.
  final String? submitLabel;

  /// The colours, the pieces and the speed.
  final GoldenCrackStyle style;

  /// Where the cracks start.
  final AlignmentGeometry hit;

  /// Which way it cracks.
  final int seed;

  /// Whether the phone knocks as it breaks.
  final bool haptics;

  /// Called when a move has ended.
  final ValueChanged<GoldenCrackStatus>? onSettled;

  @override
  State<CrackField> createState() => _CrackFieldState();
}

class _CrackFieldState extends State<CrackField> implements GoldenCrackHandle {
  /// Its own text, for as long as none is given.
  late final TextEditingController _own;
  late GoldenCrackStatus _status;

  /// The answer that is awaited.
  Future<bool>? _answer;

  /// The text that was right.
  String? _right;

  /// Another number for each check and each reset, to know an old answer.
  late int _turn;

  TextEditingController get _text => widget.textController ?? _own;

  @override
  GoldenCrackStatus get status => _status;

  @override
  bool get isChecking => _answer != null;

  @override
  void initState() {
    super.initState();
    _own = TextEditingController();
    _status = GoldenCrackStatus.whole;
    _turn = 0;
    widget.controller?.attach(this);
  }

  @override
  void didUpdateWidget(CrackField old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller?.detach(this);
    widget.controller?.attach(this);
  }

  @override
  void dispose() {
    widget.controller?.detach(this);
    _own.dispose();
    super.dispose();
  }

  /// Shows a change here, and tells it to the controller.
  void _show(VoidCallback change) {
    setState(change);
    widget.controller?.changed();
  }

  @override
  Future<bool> submit() {
    if (_answer case final awaited?) return awaited;
    // Pressed again after the code was checked by itself.
    if (_status == GoldenCrackStatus.mended && _text.text == _right) {
      return Future.value(true);
    }
    final answer = _ask(++_turn);
    _show(() {
      _answer = answer;
    });
    return answer;
  }

  Future<bool> _ask(int turn) async {
    final text = _text.text;
    var right = false;
    try {
      // A check that throws at once is caught like a slow one.
      right = await Future.sync(() => widget.check(text));
    } finally {
      // What the check threw is for whoever wrote it; the field is usable again.
      if (mounted && turn == _turn) _show(() => _answer = null);
    }
    if (!mounted || turn != _turn) return right;
    _show(
      () =>
          _status = right ? GoldenCrackStatus.mended : GoldenCrackStatus.broken,
    );
    if (right) {
      _right = text;
      widget.onRight?.call();
    } else if (widget.length != null) {
      // A full field takes no more: the next digit starts the code again.
      _text.selection = TextSelection(baseOffset: 0, extentOffset: text.length);
    }
    return right;
  }

  @override
  void reset() {
    _turn++;
    _text.clear();
    _show(() {
      _answer = null;
      _status = GoldenCrackStatus.whole;
    });
  }

  void _changed(String text) {
    // The gold was for the text that was right.
    if (_status == GoldenCrackStatus.mended) {
      _show(() => _status = GoldenCrackStatus.whole);
    }
    if (text.characters.length == widget.length) unawaited(submit());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = switch (widget.style.color) {
      null => theme.colorScheme.onSurface,
      final color when color.computeLuminance() > 0.18 => const Color(
        0xFF16181D,
      ),
      _ => const Color(0xFFFFFFFF),
    };
    final said = switch (_status) {
      GoldenCrackStatus.whole => null,
      GoldenCrackStatus.broken => widget.wrongText,
      GoldenCrackStatus.mended => widget.rightText,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CrackSurface(
          status: _status,
          style: widget.style,
          hit: widget.hit,
          seed: widget.seed,
          haptics: widget.haptics,
          onSettled: widget.onSettled,
          child: TextField(
            controller: _text,
            readOnly: isChecking,
            onChanged: _changed,
            onSubmitted: (_) => unawaited(submit()),
            keyboardType:
                widget.keyboardType ??
                (widget.digitsOnly ? TextInputType.number : null),
            inputFormatters: [
              if (widget.digitsOnly) const DigitsOnly(),
              ...widget.inputFormatters,
              if (widget.length case final length?)
                LengthLimitingTextInputFormatter(length),
            ],
            obscureText: widget.obscureText,
            cursorColor: ink,
            style: (theme.textTheme.titleLarge ?? const TextStyle())
                .copyWith(color: ink)
                .merge(widget.textStyle),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: theme.textTheme.titleMedium?.copyWith(
                color: ink.withValues(alpha: 0.75),
              ),
              contentPadding: const EdgeInsets.all(24),
              suffixIcon: !widget.showButton
                  ? null
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: _Submit(
                        label: widget.submitLabel,
                        color: ink,
                        checking: isChecking,
                        right: _status == GoldenCrackStatus.mended,
                        onPressed: () => unawaited(submit()),
                      ),
                    ),
            ),
          ),
        ),
        if (widget.wrongText != null || widget.rightText != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _Said(text: said ?? '', status: _status),
          ),
      ],
    );
  }
}

/// The button in the field: an arrow, a wait, or a tick.
class _Submit extends StatelessWidget {
  const _Submit({
    required this.label,
    required this.color,
    required this.checking,
    required this.right,
    required this.onPressed,
  });

  final String? label;
  final Color color;
  final bool checking;
  final bool right;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label ?? MaterialLocalizations.of(context).continueButtonLabel,
    onPressed: checking ? null : onPressed,
    color: color,
    icon: checking
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
          )
        : Icon(right ? Icons.check_rounded : Icons.arrow_forward_rounded),
  );
}

/// What is said under the field; a screen reader says it by itself.
class _Said extends StatelessWidget {
  const _Said({required this.text, required this.status});

  final String text;
  final GoldenCrackStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: still ? 0 : 260),
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...previous, ?current],
        ),
        child: Text(
          text,
          key: ValueKey(status),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: status == GoldenCrackStatus.broken
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
