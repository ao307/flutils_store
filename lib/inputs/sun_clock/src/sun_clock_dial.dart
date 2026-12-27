import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sun_clock_scope.dart';
import 'sun_light.dart';

/// The sky the time is picked in. Drag anywhere in it, and the sun goes round;
/// when it sets on one side, the moon comes up on the other.
///
/// It needs a `SunClock` above it, and takes the width it is given.
class SunClockDial extends StatefulWidget {
  /// Creates the sky.
  const SunClockDial({
    super.key,
    this.aspectRatio = 1.7,
    this.radius = 32,
    this.bodySize = 54,
    this.sunColor = const Color(0xFFFFD65C),
    this.moonColor = const Color(0xFFF1F3FF),
    this.semanticLabel,
    this.showTime = true,
    this.child,
  }) : assert(aspectRatio > 0, 'aspectRatio must be more than 0'),
       assert(radius >= 0, 'radius cannot be negative'),
       assert(bodySize > 0, 'bodySize must be more than 0');

  /// Its width for each unit of height.
  final double aspectRatio;

  /// The corners of the sky.
  final double radius;

  /// The width of the sun and of the moon.
  final double bodySize;

  /// The sun.
  final Color sunColor;

  /// The moon.
  final Color moonColor;

  /// What a screen reader calls it, such as "Time of the booking"; the time is
  /// said with it.
  final String? semanticLabel;

  /// Whether the time is written over the sky, as the app's language writes it.
  final bool showTime;

  /// Anything of yours over the sky, in place of the time. It does not get in
  /// the way of the finger.
  final Widget? child;

  @override
  State<SunClockDial> createState() => _SunClockDialState();
}

class _SunClockDialState extends State<SunClockDial> {
  late bool _focused;

  @override
  void initState() {
    super.initState();
    _focused = false;
  }

  @override
  Widget build(BuildContext context) {
    final clock = SunClock.handleOf(context);
    final light = SunClock.lightOf(context);
    final said = MaterialLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enabled = clock.enabled;
    final before = rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    final after = rtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;
    return Semantics(
      container: true,
      slider: true,
      enabled: enabled,
      label: widget.semanticLabel,
      value: said.formatTimeOfDay(clock.timeAfter(0)),
      increasedValue: said.formatTimeOfDay(clock.timeAfter(1)),
      decreasedValue: said.formatTimeOfDay(clock.timeAfter(-1)),
      onIncrease: enabled ? () => clock.step(1) : null,
      onDecrease: enabled ? () => clock.step(-1) : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.grab
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (shown) => setState(() => _focused = shown),
        shortcuts: {
          SingleActivator(before): const _StepIntent(-1),
          SingleActivator(after): const _StepIntent(1),
        },
        actions: {
          _StepIntent: CallbackAction<_StepIntent>(
            onInvoke: (intent) {
              clock.step(intent.steps);
              return null;
            },
          ),
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: _Turner(
              clock: clock,
              rtl: rtl,
              child: CustomPaint(
                painter: _SkyPainter(
                  light: light,
                  body: widget.bodySize,
                  sun: widget.sunColor,
                  moon: widget.moonColor,
                  focusRadius: _focused ? widget.radius : null,
                ),
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child:
                        widget.child ??
                        (widget.showTime ? const _Time() : null),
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

/// The time, on a dark pill that is read on every sky.
class _Time extends StatelessWidget {
  const _Time();

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.42),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x99101C33),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            SunClock.timeOf(context).format(context),
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: const Color(0xFFFFFFFF),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    ),
  );
}

class _StepIntent extends Intent {
  const _StepIntent(this.steps);

  final int steps;
}

/// The middle of the wheel the sun and the moon are on, for a sky of [size].
Offset _hub(Size size) => Offset(size.width / 2, size.height * 0.86);

/// How far they are from it, across and up.
Size _reach(Size size, double body) =>
    Size(size.width / 2 - body * 0.75, size.height * 0.86 - body * 0.85);

/// Turns the sky by the angle the finger makes around its hub, so the sun stays
/// with the finger wherever it was grabbed.
class _Turner extends StatefulWidget {
  const _Turner({required this.clock, required this.rtl, required this.child});

  final SunClockHandle clock;
  final bool rtl;
  final Widget child;

  @override
  State<_Turner> createState() => _TurnerState();
}

class _TurnerState extends State<_Turner> {
  double? _last;
  late bool _turned;

  double _angle(Offset at) {
    final size = context.size!;
    final from = at - _hub(size);
    // The path is wider than it is high; this makes it round again.
    return Offset(from.dx / size.width * 2, from.dy / size.height).direction;
  }

  void _start(Offset at) {
    _last = _angle(at);
    _turned = false;
  }

  void _update(Offset at) {
    final last = _last;
    if (last == null) return;
    final now = _angle(at);
    var turn = now - last;
    if (turn > math.pi) turn -= 2 * math.pi;
    if (turn < -math.pi) turn += 2 * math.pi;
    _last = now;
    _turned = true;
    widget.clock.turn(
      turn / (2 * math.pi) * SunLight.day * (widget.rtl ? -1 : 1),
    );
  }

  void _end() {
    if (_last == null) return;
    _last = null;
    // A mere touch changes nothing, not even a sun on its way.
    if (_turned) widget.clock.settle();
  }

  @override
  void initState() {
    super.initState();
    _turned = false;
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      if (widget.clock.enabled)
        _GrabRecognizer: GestureRecognizerFactoryWithHandlers<_GrabRecognizer>(
          _GrabRecognizer.new,
          (grab) => grab
            ..dragStartBehavior = DragStartBehavior.down
            ..onStart = ((details) => _start(details.localPosition))
            ..onUpdate = ((details) => _update(details.localPosition))
            ..onEnd = ((_) => _end())
            ..onCancel = _end,
        ),
    },
    child: widget.child,
  );
}

/// Takes the finger at once: the sun goes up and down as well as across, which
/// a list around it would otherwise take for a scroll.
class _GrabRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter({
    required this.light,
    required this.body,
    required this.sun,
    required this.moon,
    required this.focusRadius,
  });

  final SunLight light;
  final double body;
  final Color sun;
  final Color moon;

  /// The corners of the ring for the keyboard's focus; null without it.
  final double? focusRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light.skyTop, light.skyBottom],
          stops: const [0, 0.9],
        ).createShader(box),
    );
    final night = (-light.sunHeight * 2.4).clamp(0.0, 1.0);
    if (night > 0) _drawStars(canvas, size, night);

    final hub = _hub(size);
    final reach = _reach(size, body);
    canvas.drawArc(
      Rect.fromCenter(
        center: hub,
        width: reach.width * 2,
        height: reach.height * 2,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0x4DFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Noon is at the top; the moon is always across from the sun.
    final turn =
        (light.minutes / SunLight.day - 0.5) *
        2 *
        math.pi *
        (light.rtl ? -1 : 1);
    Offset on(double angle) =>
        hub +
        Offset(math.sin(angle) * reach.width, -math.cos(angle) * reach.height);
    _drawSun(canvas, on(turn));
    _drawMoon(canvas, on(turn + math.pi));

    // The land, which hides whichever is down.
    final land = Path()..moveTo(0, size.height);
    for (var i = 0; i <= 40; i++) {
      final x = i / 40;
      land.lineTo(
        x * size.width,
        size.height * (0.875 + 0.022 * math.sin(x * 7 + 0.6)),
      );
    }
    land
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      land,
      Paint()
        ..color = Color.lerp(
          Color.lerp(light.skyBottom, const Color(0xFF16324F), 0.72),
          const Color(0xFF0B1230),
          night * 0.7,
        )!,
    );
    if (focusRadius case final radius?) _drawFocus(canvas, size, radius);
  }

  void _drawFocus(Canvas canvas, Size size, double radius) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2),
      Radius.circular(math.max(0, radius - 2)),
    ),
    Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4,
  );

  void _drawSun(Canvas canvas, Offset at) {
    for (final (wide, faint) in [(1.6, 0.12), (1.15, 0.18), (0.76, 0.26)]) {
      canvas.drawCircle(
        at,
        body * wide,
        Paint()..color = sun.withValues(alpha: faint),
      );
    }
    canvas.drawCircle(at, body / 2, Paint()..color = sun);
  }

  void _drawMoon(Canvas canvas, Offset at) {
    canvas
      ..drawCircle(
        at,
        body * 0.85,
        Paint()..color = moon.withValues(alpha: 0.14),
      )
      ..drawCircle(at, body * 0.44, Paint()..color = moon);
    final dent = Paint()..color = const Color(0x1F1B2A6B);
    for (final (x, y, r) in [
      (-0.14, -0.1, 0.1),
      (0.13, 0.06, 0.13),
      (-0.06, 0.2, 0.06),
    ]) {
      canvas.drawCircle(at + Offset(x, y) * body, r * body, dent);
    }
  }

  void _drawStars(Canvas canvas, Size size, double shown) {
    // The same places each time.
    final place = math.Random(11);
    for (var i = 0; i < 40; i++) {
      canvas.drawCircle(
        Offset(
          place.nextDouble() * size.width,
          place.nextDouble() * size.height * 0.8,
        ),
        0.6 + place.nextDouble(),
        Paint()
          ..color = moon.withValues(
            alpha: shown * (0.3 + place.nextDouble() * 0.6),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      light != old.light ||
      body != old.body ||
      sun != old.sun ||
      moon != old.moon ||
      focusRadius != old.focusRadius;
}
