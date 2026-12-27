import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'theme_reveal_style.dart';

/// Changes the theme of everything inside it from one point outwards.
///
/// Put it once around the whole app, and turn Flutter's own theme fade off so
/// the two do not mix:
///
/// ```dart
/// MaterialApp(
///   theme: ThemeData.light(),
///   darkTheme: ThemeData.dark(),
///   themeMode: mode,
///   themeAnimationDuration: Duration.zero,
///   builder: (context, child) => ThemeReveal(child: child!),
///   home: const HomePage(),
/// )
/// ```
///
/// Then change the theme through `ThemeRevealButton`, or from your own code
/// with [ThemeReveal.run].
///
/// It can also wrap a part of a page, when that part has its own `Theme`. The
/// part must paint its own background.
class ThemeReveal extends StatefulWidget {
  /// Wraps [child], usually the whole app.
  const ThemeReveal({
    super.key,
    required this.child,
    this.style = const ThemeRevealStyle(),
  });

  /// What changes theme.
  final Widget child;

  /// The speed, shape and starting point of every change below, unless one asks for its own.
  final ThemeRevealStyle style;

  /// Calls [change] and reveals what it did, starting from the widget that
  /// [context] belongs to, which must be inside the [ThemeReveal].
  ///
  /// [change] must switch the theme straight away, for example with
  /// `setState` or by updating a notifier. [style] overrides the style of the
  /// [ThemeReveal] above.
  ///
  /// The future completes when the reveal ends or is replaced by a newer one.
  /// A call made while another is still being prepared (less than a frame) is
  /// taken for a double tap and ignored, [change] included.
  ///
  /// [change] runs with no animation when there is no [ThemeReveal] above, when
  /// the user asked the system to reduce motion, or while the app is hidden.
  static Future<void> run(
    BuildContext context,
    VoidCallback change, {
    ThemeRevealStyle? style,
  }) async {
    final reveal = context.findAncestorStateOfType<_ThemeRevealState>();
    final box = context.findRenderObject();
    if (reveal == null ||
        box is! RenderBox ||
        // A hidden app draws no frames, so there is nothing to wait for.
        !SchedulerBinding.instance.framesEnabled ||
        MediaQuery.disableAnimationsOf(context)) {
      return change();
    }
    final used = style ?? reveal.widget.style;
    final start = used.from
        .resolve(Directionality.maybeOf(context))
        .alongSize(box.size);
    await reveal._run(box.localToGlobal(start), change, used);
  }

  @override
  State<ThemeReveal> createState() => _ThemeRevealState();
}

class _ThemeRevealState extends State<ThemeReveal>
    with SingleTickerProviderStateMixin {
  late final GlobalKey _contentKey;
  late final AnimationController _controller;

  /// The old theme, while it is being uncovered.
  _OldLook? _old;
  bool _preparing = false;

  @override
  void initState() {
    super.initState();
    _contentKey = GlobalKey();
    _controller = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    _old?.picture.dispose();
    super.dispose();
  }

  void _dropOld() {
    final old = _old;
    if (old == null) return;
    setState(() => _old = null);
    old.picture.dispose();
  }

  Future<void> _run(
    Offset globalStart,
    VoidCallback change,
    ThemeRevealStyle style,
  ) async {
    if (_preparing) return;
    _preparing = true;
    _controller.stop();
    _dropOld();
    // A picture can only be taken of something that is fully painted, which
    // is certain at the end of a frame.
    await WidgetsBinding.instance.endOfFrame;
    _preparing = false;
    if (!mounted) return change();

    final old = _capture(globalStart, style);
    if (old == null) return change();
    setState(() => _old = old);
    change();
    _controller.duration = style.duration;
    try {
      await _controller.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Replaced by a newer change, or taken off the screen: whoever did that
      // has already dropped the picture.
      return;
    }
    if (mounted && identical(_old, old)) _dropOld();
  }

  _OldLook? _capture(Offset globalStart, ThemeRevealStyle style) {
    final content = _contentKey.currentContext?.findRenderObject();
    if (content is! RenderRepaintBoundary) return null;
    try {
      return _OldLook(
        picture: content.toImageSync(
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        ),
        size: content.size,
        start: content.globalToLocal(globalStart),
        style: style,
      );
    } catch (error, stack) {
      // The theme still has to change, only without the animation.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'theme_reveal',
          context: ErrorDescription('while taking a picture of the old theme'),
        ),
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    // The new theme is the real, live content. The old one is a picture on
    // top of it with a growing hole.
    return Stack(
      fit: StackFit.passthrough,
      // The content fills the stack, so this only spares it from needing a text
      // direction: above MaterialApp there is none.
      alignment: Alignment.topLeft,
      children: [
        RepaintBoundary(key: _contentKey, child: widget.child),
        if (old != null)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _OldLookPainter(old, _controller)),
              ),
            ),
          ),
      ],
    );
  }
}

/// A picture of the old theme and how to uncover what is under it.
class _OldLook {
  const _OldLook({
    required this.picture,
    required this.size,
    required this.start,
    required this.style,
  });

  final ui.Image picture;
  final Size size;
  final Offset start;
  final ThemeRevealStyle style;
}

class _OldLookPainter extends CustomPainter {
  _OldLookPainter(this.old, this.progress) : super(repaint: progress);

  final _OldLook old;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    // The screen was turned or resized: the picture no longer fits it.
    if (size != old.size) return;
    final area = Offset.zero & size;
    // The furthest corner is the last point to be uncovered.
    final reach =
        [area.topLeft, area.topRight, area.bottomLeft, area.bottomRight]
            .map((corner) => (corner - old.start).distance)
            .reduce((a, b) => a > b ? a : b);
    final grown = old.style.curve.transform(progress.value).clamp(0.0, 1.0);
    // Even-odd turns the shape into a hole in the full rectangle.
    final hole = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(area)
      ..addPath(old.style.shape(old.start, reach * grown), Offset.zero);
    canvas
      ..clipPath(hole)
      ..drawImageRect(
        old.picture,
        Offset.zero &
            Size(old.picture.width.toDouble(), old.picture.height.toDouble()),
        area,
        Paint(),
      );
  }

  @override
  bool shouldRepaint(_OldLookPainter oldDelegate) => old != oldDelegate.old;
}
