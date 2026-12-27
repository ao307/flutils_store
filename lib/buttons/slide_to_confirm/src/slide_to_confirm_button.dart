import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'slide_shine.dart';
import 'slide_to_confirm_controller.dart';
import 'slide_to_confirm_style.dart';
import 'slide_track_painter.dart';

/// A button that is slid, not tapped, for what should never happen by accident:
/// paying, deleting, sending an order.
///
/// Sliding to the end runs [onConfirmed]. While it runs the button closes into
/// a circle that loads; then it opens again with a tick, or shakes and goes
/// back to the start when [onConfirmed] throws.
///
/// ```dart
/// SlideToConfirm(
///   label: const Text('Slide to pay'),
///   successLabel: const Text('Paid'),
///   onConfirmed: () => pay(),
/// )
/// ```
///
/// It is as wide as it can be. A screen reader or a keyboard activates it like
/// any button.
class SlideToConfirm extends StatefulWidget {
  /// Creates a button that is slid to confirm.
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.successLabel,
    this.thumb = const Icon(Icons.arrow_forward_rounded),
    this.controller,
    this.style = const SlideToConfirmStyle(),
    this.onFinished,
    this.onFailed,
    this.onProgress,
    this.resetAfter,
    this.loadingSemanticLabel,
    this.haptics = true,
  });

  /// What it asks for, usually a `Text`. It fades as the thumb covers it.
  final Widget label;

  /// The work to do, once it is slid to the end. When it returns a future, the
  /// button loads until that ends; when it throws, the button goes back to the
  /// start. Null disables the button.
  final FutureOr<void> Function()? onConfirmed;

  /// What it says when done, beside the tick. Without it, the button stays a
  /// circle with a tick.
  final Widget? successLabel;

  /// What is on the part that is dragged.
  final Widget thumb;

  /// Moves the button from outside.
  final SlideToConfirmController? controller;

  /// The look and the feel.
  final SlideToConfirmStyle style;

  /// Called when all went well and the tick has been drawn: the moment to leave
  /// the page.
  final VoidCallback? onFinished;

  /// Called with what [onConfirmed] threw, as the button goes back. Without it
  /// the error is reported to Flutter, never hidden.
  final void Function(Object error, StackTrace stackTrace)? onFailed;

  /// Called while it is slid, from 0 at the start to 1 at the end.
  final ValueChanged<double>? onProgress;

  /// How long to show the tick before going back to the start, to be used
  /// again. Null stays done.
  final Duration? resetAfter;

  /// What a screen reader says while it loads, such as "Paying".
  final String? loadingSemanticLabel;

  /// Whether the phone gives a small knock when it is confirmed.
  final bool haptics;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with TickerProviderStateMixin
    implements SlideToConfirmHandle {
  /// Where the thumb is, 0 to 1.
  late final AnimationController _slide;

  /// 0 is the bar, 1 the circle.
  late final AnimationController _close;

  /// The colour of success and the tick.
  late final AnimationController _done;
  late final AnimationController _shake;
  late final AnimationController _spin;
  late final Listenable _motion;

  late SlideToConfirmStatus _status;
  late bool _dragging;
  late bool _focused;
  late double _travel;

  /// Grows with every start and reset: work that ends after a reset finds
  /// another number, and leaves the button alone.
  late int _run;
  Timer? _timer;
  Completer<void>? _wait;

  static const Duration _shakeTime = Duration(milliseconds: 420);
  static const Duration _spinTime = Duration(milliseconds: 1500);

  /// How far a tap pushes the thumb, to show that it slides.
  static const double _nudge = 0.12;

  SlideToConfirmStyle get _style => widget.style;

  @override
  SlideToConfirmStatus get status => _status;

  bool get _canStart =>
      _status == SlideToConfirmStatus.idle && widget.onConfirmed != null;

  @override
  void initState() {
    super.initState();
    _status = SlideToConfirmStatus.idle;
    _dragging = false;
    _focused = false;
    _travel = 1;
    _run = 0;
    _slide = AnimationController(vsync: this)..addListener(_onSlide);
    _close = AnimationController(vsync: this);
    _done = AnimationController(vsync: this);
    _shake = AnimationController(vsync: this, duration: _shakeTime);
    _spin = AnimationController(vsync: this, duration: _spinTime);
    _motion = Listenable.merge([_slide, _close, _done, _shake, _spin]);
    widget.controller?.attach(this);
  }

  @override
  void didUpdateWidget(SlideToConfirm old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.detach(this);
      widget.controller?.attach(this);
    }
    // Disabled under the finger: the drag will not report its end.
    if (_dragging && widget.onConfirmed == null) {
      _dragging = false;
      // Not now: [SlideToConfirm.onProgress] must not run while building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_dragging) _goBack();
      });
    }
  }

  @override
  void dispose() {
    widget.controller?.detach(this);
    _run++;
    _stopWaiting();
    _slide.dispose();
    _close.dispose();
    _done.dispose();
    _shake.dispose();
    _spin.dispose();
    super.dispose();
  }

  // The finger --------------------------------------------------------------

  void _onDragStart(DragStartDetails details) {
    final width = (context.findRenderObject()! as RenderBox).size.width;
    _travel = math.max(1, width - _style.thumbSize - _style.padding * 2);
    _slide.stop();
    _dragging = true;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final step = details.primaryDelta! / _travel;
    _slide.value += rtl ? -step : step;
  }

  void _onDragEnd() {
    if (!_dragging) return;
    _dragging = false;
    if (_slide.value >= _style.confirmAt && _canStart) {
      _start();
    } else {
      _goBack();
    }
  }

  void _goBack() {
    _dragging = false;
    _slide.animateTo(
      0,
      duration: _time(_style.returnDuration),
      curve: _style.returnCurve,
    );
  }

  /// A tap does not confirm, it shows what does.
  void _onTap() {
    if (_time(_style.returnDuration) == Duration.zero) return;
    _slide
        .animateTo(
          _nudge,
          duration: _style.returnDuration ~/ 2,
          curve: Curves.easeOut,
        )
        .then((_) {
          if (mounted && !_dragging && _canStart) _goBack();
        });
  }

  void _onSlide() {
    if (_status != SlideToConfirmStatus.success) {
      widget.onProgress?.call(_slide.value);
    }
  }

  // The work ----------------------------------------------------------------

  @override
  bool confirm() {
    if (!_canStart) return false;
    _dragging = false;
    _start();
    return true;
  }

  void _start() {
    final run = ++_run;
    final work = widget.onConfirmed!;
    _setStatus(SlideToConfirmStatus.loading);
    if (widget.haptics) HapticFeedback.mediumImpact();
    final left = 1 - _slide.value;
    _slide
        .animateTo(
          1,
          duration: _time(_style.returnDuration * left),
          curve: Curves.easeInOut,
        )
        .then((_) {
          if (mounted && run == _run) _work(run, work);
        });
  }

  Future<void> _work(int run, FutureOr<void> Function() work) async {
    _animate(_close, 1);
    _spin.repeat();
    final wait = _wait = Completer<void>();
    _timer = Timer(_style.minLoading, wait.complete);

    Object? error;
    StackTrace? trace;
    try {
      await work();
    } catch (thrown, stack) {
      error = thrown;
      trace = stack;
    }
    await wait.future;

    final current = mounted && run == _run;
    if (error != null) {
      final onFailed = widget.onFailed;
      if (current) _fail();
      if (mounted && onFailed != null) {
        onFailed(error, trace!);
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: trace,
            library: 'slide_to_confirm',
            context: ErrorDescription('while running onConfirmed'),
          ),
        );
      }
    } else if (current) {
      _succeed(run);
    }
  }

  void _fail() {
    _spin.stop();
    _setStatus(SlideToConfirmStatus.idle);
    _animate(_close, 0);
    _goBack();
    if (_time(_shakeTime) > Duration.zero) _shake.forward(from: 0);
  }

  void _succeed(int run) {
    _setStatus(SlideToConfirmStatus.success);
    _slide.value = 0;
    if (widget.successLabel != null) _animate(_close, 0);
    _animate(_done, 1).then((_) {
      if (!mounted || run != _run) return;
      _spin.stop();
      final resetAfter = widget.resetAfter;
      if (resetAfter != null) _timer = Timer(resetAfter, reset);
      widget.onFinished?.call();
    });
  }

  @override
  void reset() {
    _run++;
    // The thumb went back unseen, so nobody was told.
    if (_status == SlideToConfirmStatus.success) widget.onProgress?.call(0);
    _stopWaiting();
    _spin.stop();
    _animate(_close, 0);
    _animate(_done, 0);
    _goBack();
    _setStatus(SlideToConfirmStatus.idle);
  }

  void _stopWaiting() {
    _timer?.cancel();
    final wait = _wait;
    if (wait != null && !wait.isCompleted) wait.complete();
  }

  void _setStatus(SlideToConfirmStatus status) {
    if (_status == status) return;
    setState(() => _status = status);
    widget.controller?.statusChanged();
  }

  TickerFuture _animate(AnimationController controller, double to) =>
      controller.animateTo(
        to,
        duration: _time(_style.morphDuration),
        curve: _style.morphCurve,
      );

  Duration _time(Duration duration) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : duration;

  // Drawing -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.onConfirmed != null;
    final idle = _status == SlideToConfirmStatus.idle;
    final loading = _status == SlideToConfirmStatus.loading;
    final track = _style.trackColor ?? theme.colorScheme.primary;
    final ink = _style.foregroundColor ?? theme.colorScheme.onPrimary;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final text = (theme.textTheme.titleMedium ?? const TextStyle()).merge(
      _style.textStyle,
    );
    final thumb = _Thumb(
      size: _style.thumbSize,
      radius: _style.radius == null
          ? _style.thumbSize / 2
          : math.max(0, _style.radius! - _style.padding),
      color: _style.thumbColor ?? ink,
      iconColor: _style.thumbIconColor ?? track,
      onTap: _canStart ? _onTap : null,
      onDragStart: _canStart ? _onDragStart : null,
      onDragUpdate: _canStart ? _onDragUpdate : null,
      onDragEnd: _canStart ? _onDragEnd : null,
      child: widget.thumb,
    );
    final label = _Centered(
      side: _style.thumbSize + _style.padding * 2,
      child: DefaultTextStyle.merge(
        style: text.copyWith(color: _style.textStyle?.color ?? ink),
        textAlign: TextAlign.center,
        child: IconTheme.merge(
          data: IconThemeData(color: ink),
          child: SlideShine(
            active: _style.shimmer && enabled && idle && !still,
            duration: _style.shimmerDuration,
            color: ink,
            child: widget.label,
          ),
        ),
      ),
    );
    final success = _Success(
      drawn: _done,
      color: _style.onSuccessColor,
      textStyle: text.copyWith(color: _style.onSuccessColor),
      side: _style.padding * 2,
      label: widget.successLabel,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled && idle,
      liveRegion: !idle,
      label: loading ? widget.loadingSemanticLabel : null,
      onTap: _canStart ? confirm : null,
      child: FocusableActionDetector(
        enabled: _canStart,
        mouseCursor: _canStart
            ? SystemMouseCursors.grab
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => confirm(),
          ),
        },
        child: Opacity(
          opacity: enabled || !idle ? 1 : 0.45,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _motion,
              builder: (context, _) {
                final slid = _slide.value;
                final open = 1 - _close.value;
                final succeeded = _status == SlideToConfirmStatus.success;
                // As it opens on a success, only the success is in it.
                final waiting = succeeded ? 0.0 : open * (1 - _done.value);
                // The words wait until the button is wide enough for them.
                final told = succeeded && widget.successLabel != null
                    ? _done.value * ((open - 0.5) * 2).clamp(0.0, 1.0)
                    : _done.value;
                return Transform.translate(
                  offset: Offset(_shakeAt(_shake.value), 0),
                  child: CustomPaint(
                    painter: SlideTrackPainter(
                      color: Color.lerp(
                        track,
                        _style.successColor,
                        _done.value,
                      )!,
                      fillColor:
                          _style.fillColor ?? ink.withValues(alpha: 0.18),
                      ringColor: ink,
                      focusColor: _focused ? theme.colorScheme.onSurface : null,
                      closed: _close.value,
                      slid: slid,
                      ring: loading || _done.isAnimating
                          ? _close.value * (1 - _done.value * 3).clamp(0.0, 1.0)
                          : 0,
                      turn: _spin.value,
                      thumbSize: _style.thumbSize,
                      padding: _style.padding,
                      radius: _style.radius,
                      ringWidth: _style.loaderWidth,
                      rtl: Directionality.of(context) == TextDirection.rtl,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: _style.thumbSize + _style.padding * 2,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          _Layer(
                            // Gone before the thumb is half way over it.
                            opacity: waiting * (1 - slid * 1.7).clamp(0.0, 1.0),
                            readOut: idle,
                            child: label,
                          ),
                          _Layer(
                            opacity: told,
                            readOut: succeeded,
                            child: success,
                          ),
                          Positioned.fill(
                            child: Padding(
                              padding: EdgeInsets.all(_style.padding),
                              child: Align(
                                alignment: AlignmentDirectional(
                                  slid * 2 - 1,
                                  0,
                                ),
                                child: _Layer(
                                  opacity: waiting,
                                  readOut: false,
                                  child: thumb,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Three swings that die out.
  static double _shakeAt(double t) =>
      t == 0 || t == 1 ? 0 : math.sin(t * 6 * math.pi) * 9 * (1 - t);
}

/// One of the things that take turns on the button.
class _Layer extends StatelessWidget {
  const _Layer({
    required this.opacity,
    required this.readOut,
    required this.child,
  });

  final double opacity;
  final bool readOut;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: !readOut,
    child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
  );
}

/// As wide as there is room for, and as high as [child].
class _Centered extends StatelessWidget {
  const _Centered({required this.side, required this.child});

  final double side;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    heightFactor: 1,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: side, vertical: 10),
      child: child,
    ),
  );
}

class _Success extends StatelessWidget {
  const _Success({
    required this.drawn,
    required this.color,
    required this.textStyle,
    required this.side,
    required this.label,
  });

  final Animation<double> drawn;
  final Color color;
  final TextStyle textStyle;
  final double side;
  final Widget? label;

  static const double _tick = 26;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    return _Centered(
      side: side,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: drawn,
            builder: (context, _) => CustomPaint(
              size: const Size.square(_tick),
              painter: SlideTickPainter(
                color: color,
                // The colour comes first, then the tick is drawn on it.
                drawn: ((drawn.value - 0.4) / 0.6).clamp(0.0, 1.0),
              ),
            ),
          ),
          if (label != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: DefaultTextStyle.merge(style: textStyle, child: label),
            ),
          ],
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.size,
    required this.radius,
    required this.color,
    required this.iconColor,
    required this.onTap,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.child,
  });

  final double size;
  final double radius;
  final Color color;
  final Color iconColor;
  final VoidCallback? onTap;
  final GestureDragStartCallback? onDragStart;
  final GestureDragUpdateCallback? onDragUpdate;
  final VoidCallback? onDragEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onDragEnd = this.onDragEnd;
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      // The thumb stays under the finger from where it was touched.
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: onDragStart,
      onHorizontalDragUpdate: onDragUpdate,
      onHorizontalDragEnd: onDragEnd == null ? null : (_) => onDragEnd(),
      onHorizontalDragCancel: onDragEnd,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(color: iconColor),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
