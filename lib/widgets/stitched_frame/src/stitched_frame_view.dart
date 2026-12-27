import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'seam.dart';
import 'stitch_painter.dart';
import 'stitched_frame_style.dart';

/// A patch of cloth around any widget, sewn on stitch by stitch as [progress]
/// grows.
///
/// A needle runs the seam to where the progress is and waits there. When the
/// progress goes back, the thread comes out; when it reaches 1, it is tied in a
/// bow.
///
/// ```dart
/// StitchedFrame(
///   progress: sent / total,
///   onStitched: () => showMessage('Sent'),
///   child: const Text('Sending your photos'),
/// )
/// ```
///
/// To show a number that agrees with the seam, give [builder] in place of
/// [child].
class StitchedFrame extends StatefulWidget {
  /// Creates the frame, around [child] or what [builder] makes.
  const StitchedFrame({
    super.key,
    required this.progress,
    this.child,
    this.builder,
    this.style = const StitchedFrameStyle(),
    this.semanticLabel,
    this.onProgress,
    this.onStitched,
    this.onUnravelled,
  }) : assert(
         progress >= 0 && progress <= 1,
         'progress is a share of the way round: 0 to 1',
       ),
       assert(
         (child == null) != (builder == null),
         'Give a StitchedFrame either a child or a builder',
       );

  /// How much is done, 0 to 1. The needle goes there at the speed of the style;
  /// go back to 0 to pull the thread out.
  final double progress;

  /// What is on the cloth. A plain `Text` or `Icon` is white or black, whichever
  /// reads on the cloth; one with a colour or a theme's style keeps its own.
  final Widget? child;

  /// Builds what is on the cloth as the needle moves, given how much is really
  /// sewn, 0 to 1.
  final Widget Function(BuildContext context, double sewn)? builder;

  /// The cloth, the thread and the speed.
  final StitchedFrameStyle style;

  /// What a screen reader calls the progress, such as "Sending"; the percentage
  /// is said with it.
  final String? semanticLabel;

  /// Called as the needle moves, with how much is really sewn, 0 to 1. It is
  /// behind [progress] while the needle catches up. To show it on the cloth,
  /// [builder] is enough.
  final ValueChanged<double>? onProgress;

  /// Called when the seam is closed and the bow, if there is one, is tied.
  final VoidCallback? onStitched;

  /// Called when the thread is all out after the progress went back to 0.
  final VoidCallback? onUnravelled;

  @override
  State<StitchedFrame> createState() => _StitchedFrameState();
}

class _StitchedFrameState extends State<StitchedFrame>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final ValueNotifier<double> _sewn;
  late final ValueNotifier<double> _bow;
  late Duration _last;
  late bool _still;
  late bool _unravelling;

  /// How fast the thread comes out, against the average: faster and faster.
  late double _pull;

  static const _firstPull = 0.4;

  Seam? _seam;
  Object? _seamOf;

  @override
  void initState() {
    super.initState();
    _last = Duration.zero;
    _still = false;
    _unravelling = false;
    _pull = _firstPull;
    _ticker = createTicker(_onTick);
    _sewn = ValueNotifier(widget.progress);
    _bow = ValueNotifier(widget.progress == 1 && widget.style.bow ? 1 : 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(StitchedFrame old) {
    super.didUpdateWidget(old);
    if (old.progress == widget.progress) return;
    final back = widget.progress < _sewn.value;
    if (back && !_unravelling) _pull = _firstPull;
    _unravelling = back;
    // One that is already moving goes on to the new place without a stop,
    // however often the progress changes.
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sewn.dispose();
    _bow.dispose();
    super.dispose();
  }

  void _onTick(Duration now) {
    final passed = now - _last;
    _last = now;
    final style = widget.style;
    final to = widget.progress;
    if (_bow.value > 0 && to < 1) {
      _bow.value = _toward(_bow.value, 0, passed, style.bowDuration * 0.35);
      if (_bow.value > 0) return;
    }
    if (_sewn.value != to) {
      final back = to < _sewn.value;
      if (back) _pull += passed.inMicroseconds / 1e6;
      _sewn.value = _toward(
        _sewn.value,
        to,
        back ? passed * _pull : passed,
        back ? style.unravelDuration : style.roundDuration,
      );
      widget.onProgress?.call(_sewn.value);
      if (_sewn.value != to) return;
    }
    if (to == 1 && style.bow && _bow.value < 1) {
      _bow.value = _toward(_bow.value, 1, passed, style.bowDuration);
      if (_bow.value < 1) return;
    }
    _ticker.stop();
    if (to == 1) widget.onStitched?.call();
    if (to == 0) widget.onUnravelled?.call();
  }

  /// [from], moved towards [to] at the speed that takes [whole] from 0 to 1.
  double _toward(double from, double to, Duration passed, Duration whole) {
    if (_still || whole == Duration.zero) return to;
    final step = passed.inMicroseconds / whole.inMicroseconds;
    return to > from ? math.min(to, from + step) : math.max(to, from - step);
  }

  Seam _seamFor(Size size) {
    final style = widget.style;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final of = (size, style.radius, style.inset, style.stitch, style.gap, rtl);
    if (_seam == null || _seamOf != of) {
      _seamOf = of;
      _seam = Seam(
        size: size,
        radius: style.radius,
        inset: style.inset,
        stitch: style.stitch,
        gap: style.gap,
        rtl: rtl,
      );
    }
    return _seam!;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = widget.style;
    final builder = widget.builder;
    final cloth = style.color ?? colors.surfaceContainerHigh;
    final ink = ThemeData.estimateBrightnessForColor(cloth) == Brightness.dark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF000000);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: '${(widget.progress * 100).round()}%',
      child: RepaintBoundary(
        child: CustomPaint(
          painter: ClothPainter(color: cloth, ink: ink, style: style),
          foregroundPainter: StitchPainter(
            sewn: _sewn,
            bow: _bow,
            thread: style.threadColor ?? colors.primary,
            ink: ink,
            style: style,
            unravelling: _unravelling,
            rtl: Directionality.of(context) == TextDirection.rtl,
            seamFor: _seamFor,
          ),
          child: RepaintBoundary(
            child: Padding(
              padding: style.padding ?? EdgeInsets.all(style.inset + 22),
              child: IconTheme.merge(
                data: IconThemeData(color: ink),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: ink),
                  child: builder == null
                      ? widget.child!
                      : ValueListenableBuilder(
                          valueListenable: _sewn,
                          builder: (context, sewn, _) => builder(context, sewn),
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
