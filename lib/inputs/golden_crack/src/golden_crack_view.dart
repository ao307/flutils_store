import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'crack_painter.dart';
import 'crack_shape.dart';
import 'golden_crack_style.dart';

/// What a `GoldenCrack` shows.
enum GoldenCrackStatus {
  /// Untouched.
  whole,

  /// In pieces: something is wrong.
  broken,

  /// Put together again, with gold where the cracks were.
  mended,
}

/// A surface for any widget that cracks when something is wrong, and is mended
/// with gold once it is right, as in the Japanese art of kintsugi.
///
/// It draws the background and leaves [child] whole and usable on it, so a text
/// field can be typed in while broken. Change [status] and it moves there.
///
/// ```dart
/// GoldenCrack(
///   status: wrong ? GoldenCrackStatus.broken : GoldenCrackStatus.whole,
///   child: const TextField(
///     decoration: InputDecoration(contentPadding: EdgeInsets.all(20)),
///   ),
/// )
/// ```
class GoldenCrack extends StatefulWidget {
  /// Creates the surface.
  const GoldenCrack({
    super.key,
    required this.child,
    this.status = GoldenCrackStatus.whole,
    this.style = const GoldenCrackStyle(),
    this.hit = const AlignmentDirectional(0.5, -0.15),
    this.seed = 4,
    this.haptics = true,
    this.onSettled,
  });

  /// What sits on the surface. The background and the borders that the theme
  /// gives to text fields are left out here; give it none of its own either, or
  /// the cracks cannot be seen.
  final Widget child;

  /// What to show. A change is animated; the first one is not.
  final GoldenCrackStatus status;

  /// The colours, the pieces and the speed.
  final GoldenCrackStyle style;

  /// Where it is hit, which is where the cracks start.
  final AlignmentGeometry hit;

  /// Which way it cracks. Another number, other cracks: give each field of a
  /// form its own.
  final int seed;

  /// Whether the phone knocks as it breaks.
  final bool haptics;

  /// Called when the move to a new [status] has ended: after
  /// [GoldenCrackStatus.mended], the gold is set. Not called for a move that
  /// another one cut short.
  final ValueChanged<GoldenCrackStatus>? onSettled;

  @override
  State<GoldenCrack> createState() => _GoldenCrackState();
}

class _GoldenCrackState extends State<GoldenCrack>
    with TickerProviderStateMixin {
  late final AnimationController _open;
  late final AnimationController _gold;
  int _move = 0;

  /// The pieces are cut once for each size, not for each frame.
  CrackShape? _shape;
  Object? _shapeOf;

  @override
  void initState() {
    super.initState();
    _open = AnimationController(
      vsync: this,
      value: widget.status == GoldenCrackStatus.broken ? 1 : 0,
    );
    _gold = AnimationController(
      vsync: this,
      value: widget.status == GoldenCrackStatus.mended ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(GoldenCrack old) {
    super.didUpdateWidget(old);
    if (old.status != widget.status) unawaited(_go(widget.status));
  }

  @override
  void dispose() {
    _open.dispose();
    _gold.dispose();
    super.dispose();
  }

  Future<void> _go(GoldenCrackStatus status) async {
    final move = ++_move;
    final style = widget.style;
    final broken = status == GoldenCrackStatus.broken;
    final mended = status == GoldenCrackStatus.mended;
    if (broken && widget.haptics) unawaited(HapticFeedback.heavyImpact());
    await Future.wait([
      _to(
        _open,
        broken ? 1 : 0,
        // It breaks fast and is put together with care.
        broken ? style.breakDuration : style.mendDuration * 0.3,
      ),
      _to(
        _gold,
        mended ? 1 : 0,
        mended ? style.mendDuration : style.breakDuration * 0.6,
      ),
    ]);
    if (mounted && move == _move) widget.onSettled?.call(status);
  }

  Future<void> _to(AnimationController part, double to, Duration time) async {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still || time == Duration.zero) {
      part.value = to;
      return;
    }
    // A move cut short never completes this; the next one takes over.
    await part.animateTo(to, duration: time).orCancel.catchError((_) {});
  }

  CrackShape _shapeFor(Size size) {
    final style = widget.style;
    final hit = widget.hit.resolve(Directionality.of(context));
    final of = (size, style.radius, style.cracks, hit, widget.seed);
    if (_shape == null || _shapeOf != of) {
      _shapeOf = of;
      _shape = CrackShape(
        size: size,
        radius: style.radius,
        // Cracks need room on every side to be cracks.
        hit: Alignment(
          hit.x.clamp(-0.9, 0.9),
          hit.y.clamp(-0.8, 0.8),
        ).alongSize(size),
        cracks: style.cracks,
        seed: widget.seed,
      );
    }
    return _shape!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = widget.style;
    final whole = style.color ?? colors.surfaceContainerHigh;
    final broken = style.brokenColor ?? colors.errorContainer;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _LivePainter(
          repaint: Listenable.merge([_open, _gold]),
          shapeFor: _shapeFor,
          moment: (shape) => CrackPainter(
            shape: shape,
            color: Color.lerp(whole, broken, _open.value)!,
            edgeColor:
                style.edgeColor ?? colors.onSurface.withValues(alpha: 0.12),
            gold: style.gold,
            goldEdge: style.goldEdge,
            shadow: style.shadow,
            gap: style.gap,
            tilt: style.tilt,
            seamWidth: style.seamWidth,
            crack: const Interval(
              0,
              0.5,
              curve: Curves.easeInOut,
            ).transform(_open.value),
            open: const Interval(
              0.42,
              1,
              curve: Curves.easeOutBack,
            ).transform(_open.value),
            filled: const Interval(
              0.18,
              0.8,
              curve: Curves.easeInOut,
            ).transform(_gold.value),
            glint: const Interval(0.72, 1).transform(_gold.value),
          ),
        ),
        // An app's own look for fields has a background or a border, which would
        // cover the cracks.
        child: Theme(
          data: theme.copyWith(
            inputDecorationTheme: theme.inputDecorationTheme.copyWith(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
            ),
          ),
          child: Material(type: MaterialType.transparency, child: widget.child),
        ),
      ),
    );
  }
}

/// Draws the moment the animations are at, with no widget rebuilt for it.
class _LivePainter extends CustomPainter {
  const _LivePainter({
    required Listenable repaint,
    required this.shapeFor,
    required this.moment,
  }) : super(repaint: repaint);

  final CrackShape Function(Size size) shapeFor;
  final CrackPainter Function(CrackShape shape) moment;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    moment(shapeFor(size)).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_LivePainter old) => true;
}
