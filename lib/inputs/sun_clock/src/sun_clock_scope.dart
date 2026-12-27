import 'package:flutter/material.dart';

import 'sun_light.dart';

/// The time of a page, and its light. Wrap the page in it, put a `SunClockDial`
/// anywhere inside, and each thing that should throw a shadow in a
/// `SunClockShadow`.
///
/// ```dart
/// SunClock(
///   time: time,
///   onChanged: (picked) => setState(() => time = picked),
///   child: Column(
///     children: [
///       const SunClockDial(),
///       SunClockShadow(height: 14, radius: 24, child: myCard),
///     ],
///   ),
/// )
/// ```
class SunClock extends StatefulWidget {
  /// Creates the clock.
  const SunClock({
    super.key,
    required this.time,
    required this.onChanged,
    required this.child,
    this.minuteStep = 5,
    this.moveDuration = const Duration(milliseconds: 700),
    this.moveCurve = Curves.easeInOutCubic,
  }) : assert(
         minuteStep > 0 && minuteStep <= 60 && 60 % minuteStep == 0,
         'minuteStep must divide an hour: 1, 5, 10, 15, 30...',
       );

  /// The time it shows. When you change it from outside, the sun travels there
  /// the short way round.
  final TimeOfDay time;

  /// Called with each new time as the sun is dragged. Give it back as [time].
  /// Null leaves the sun where it is.
  final ValueChanged<TimeOfDay>? onChanged;

  /// The page, or the part of it, that stands in this light.
  final Widget child;

  /// The times that can be picked, in minutes: 5 gives 6:00, 6:05, 6:10. The sun
  /// itself moves freely, and settles on one when let go.
  final int minuteStep;

  /// How long the sun takes to a [time] given from outside.
  final Duration moveDuration;

  /// The curve of [moveDuration].
  final Curve moveCurve;

  /// The light now, for anything of yours that should change with it; whoever
  /// asks is built again as the sun moves.
  static SunLight lightOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_LightScope>();
    assert(scope != null, 'There is no SunClock above this widget');
    return scope!.light;
  }

  /// The clock itself, for the dial.
  static SunClockHandle handleOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_LightScope>();
    assert(scope != null, 'A SunClockDial needs a SunClock above it');
    return scope!.handle;
  }

  @override
  State<SunClock> createState() => _SunClockState();
}

/// What the dial does to its clock.
abstract interface class SunClockHandle {
  /// Whether the time can be changed.
  bool get enabled;

  /// Turns the sky by [minutes], back or forth.
  void turn(double minutes);

  /// Settles on the nearest time that can be picked.
  void settle();

  /// Goes [steps] times forward, or back when it is below 0.
  void step(int steps);

  /// The time [steps] away from now, for a screen reader.
  TimeOfDay timeAfter(int steps);
}

class _SunClockState extends State<SunClock>
    with SingleTickerProviderStateMixin
    implements SunClockHandle {
  late final AnimationController _move;
  late double _minutes;
  double _from = 0;
  double _by = 0;

  /// What was told last, so that its return is not taken for a new time.
  late TimeOfDay _told;

  static double _minutesOf(TimeOfDay time) => time.hour * 60.0 + time.minute;

  @override
  void initState() {
    super.initState();
    _told = widget.time;
    _minutes = _minutesOf(widget.time);
    _move = AnimationController(vsync: this)
      ..addListener(() {
        setState(() => _minutes = (_from + _by * _move.value) % SunLight.day);
      });
  }

  @override
  void didUpdateWidget(SunClock old) {
    super.didUpdateWidget(old);
    if (widget.time == _told) return;
    _told = widget.time;
    _goTo(_minutesOf(widget.time), widget.moveDuration, widget.moveCurve);
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  void _goTo(double minutes, Duration time, Curve curve) {
    _move.stop();
    final far = (minutes - _minutes) % SunLight.day;
    _from = _minutes;
    _by = far > SunLight.day / 2 ? far - SunLight.day : far;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still || time == Duration.zero) {
      _minutes = minutes % SunLight.day;
      // Outside a build when it comes from a drag; in one, it is built anyway.
      (context as Element).markNeedsBuild();
      return;
    }
    _move
      ..value = 0
      ..animateTo(1, duration: time, curve: curve);
  }

  @override
  bool get enabled => widget.onChanged != null;

  @override
  void turn(double minutes) {
    if (!enabled) return;
    _move.stop();
    setState(() => _minutes = (_minutes + minutes) % SunLight.day);
    _tell(timeAfter(0));
  }

  @override
  void settle() {
    if (!enabled) return;
    _goTo(
      _minutesOf(timeAfter(0)),
      const Duration(milliseconds: 180),
      Curves.easeOut,
    );
  }

  @override
  void step(int steps) {
    if (!enabled) return;
    final time = timeAfter(steps);
    _tell(time);
    _goTo(_minutesOf(time), const Duration(milliseconds: 240), Curves.easeOut);
  }

  /// Where the sun is, or where it is on its way to: steps that come fast add
  /// up.
  double get _heading => _move.isAnimating ? _from + _by : _minutes;

  @override
  TimeOfDay timeAfter(int steps) {
    final step = widget.minuteStep;
    final at = ((_heading / step).round() + steps) * step % 1440;
    return TimeOfDay(hour: at ~/ 60, minute: at % 60);
  }

  void _tell(TimeOfDay time) {
    if (time == _told) return;
    _told = time;
    widget.onChanged!(time);
  }

  @override
  Widget build(BuildContext context) => _LightScope(
    light: SunLight(
      _minutes,
      rtl: Directionality.of(context) == TextDirection.rtl,
    ),
    handle: this,
    child: widget.child,
  );
}

class _LightScope extends InheritedWidget {
  const _LightScope({
    required this.light,
    required this.handle,
    required super.child,
  });

  final SunLight light;
  final SunClockHandle handle;

  @override
  bool updateShouldNotify(_LightScope old) => light != old.light;
}
