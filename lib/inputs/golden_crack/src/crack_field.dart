import 'dart:async';

import 'package:flutter/material.dart';

import 'crack_surface.dart';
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

  /// The text, if it is needed outside.
  final TextEditingController? controller;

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

class _CrackFieldState extends State<CrackField> {
  /// Its own text, for as long as none is given.
  TextEditingController? _own;
  GoldenCrackStatus _status = GoldenCrackStatus.whole;
  bool _checking = false;

  TextEditingController get _text =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    var right = false;
    try {
      right = await widget.check(_text.text);
      if (!mounted) return;
      setState(
        () => _status = right
            ? GoldenCrackStatus.mended
            : GoldenCrackStatus.broken,
      );
    } finally {
      // What the check threw is for whoever wrote it; the field is usable again.
      if (mounted) setState(() => _checking = false);
    }
    if (right) widget.onRight?.call();
  }

  void _changed(String _) {
    // The gold was for the text that was right.
    if (_status != GoldenCrackStatus.mended) return;
    setState(() => _status = GoldenCrackStatus.whole);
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
            readOnly: _checking,
            onChanged: _changed,
            onSubmitted: (_) => unawaited(_check()),
            keyboardType: widget.keyboardType,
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
              suffixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: _Submit(
                  label: widget.submitLabel,
                  color: ink,
                  checking: _checking,
                  right: _status == GoldenCrackStatus.mended,
                  onPressed: () => unawaited(_check()),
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
